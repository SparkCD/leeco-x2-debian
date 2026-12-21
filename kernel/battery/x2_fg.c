// SPDX-License-Identifier: GPL-2.0-only
// Read-only LeEco X2 fuel gauge. SOC conversion follows LineageOS qpnp-fg.
#include <linux/module.h>
#include <linux/of.h>
#include <linux/power_supply.h>
#include <linux/regmap.h>
#include <linux/spmi.h>
#include <linux/workqueue.h>

static struct spmi_device *pmic;
static struct regmap *map;
static struct power_supply *bat;
static int last;

static int capacity(void)
{
 u8 v[2];
 int i, rc;
 for (i = 0; i < 5; i++) {
  rc = regmap_bulk_read(map, 0x4009, v, 2);
  if (rc)
   return rc;
  if (v[0] == v[1]) {
   if (!v[0]) return 0;
   if (v[0] == 255) return 100;
   return 1 + DIV_ROUND_CLOSEST(((int)v[0] - 1) * 98, 253);
  }
 }
 return -EAGAIN;
}

static int get_prop(struct power_supply *psy, enum power_supply_property prop,
                    union power_supply_propval *val)
{
 int n;
 if (prop != POWER_SUPPLY_PROP_CAPACITY)
  return -EINVAL;
 n = capacity();
 if (n < 0) return n;
 val->intval = n;
 return 0;
}

static const enum power_supply_property props[] = { POWER_SUPPLY_PROP_CAPACITY };
static const struct power_supply_desc desc = {
 .name = "BAT0", .type = POWER_SUPPLY_TYPE_BATTERY,
 .properties = props, .num_properties = ARRAY_SIZE(props), .get_property = get_prop,
};

static void poll_soc(struct work_struct *work)
{
 int n = capacity();
 if (n >= 0 && n != last) {
  last = n;
  power_supply_changed(bat);
 }
 schedule_delayed_work(to_delayed_work(work), 30 * HZ);
}
static DECLARE_DELAYED_WORK(poll_job, poll_soc);

static int __init x2_start(void)
{
 struct device_node *node;
 unsigned int subtype;
 int rc = -ENODEV;
 node = of_find_node_by_path("/");
 if (!node) return -ENODEV;
 if (!of_device_is_compatible(node, "leeco,x2")) {
  of_node_put(node);
  return -ENODEV;
 }
 of_node_put(node);
 for_each_compatible_node(node, NULL, "qcom,pmi8994") {
  pmic = spmi_find_device_by_of_node(node);
  if (!pmic) continue;
  if (pmic->usid == 2) {
   of_node_put(node);
   break;
  }
  put_device(&pmic->dev);
  pmic = NULL;
 }
 if (!pmic) return -ENODEV;
 map = dev_get_regmap(&pmic->dev, NULL);
 if (!map || regmap_read(map, 0x4005, &subtype) || subtype != 9)
  goto fail;
 last = capacity();
 if (last < 0) {
  rc = last;
  goto fail;
 }
 bat = power_supply_register(&pmic->dev, &desc, NULL);
 if (IS_ERR(bat)) {
  rc = PTR_ERR(bat);
  goto fail;
 }
 schedule_delayed_work(&poll_job, 30 * HZ);
 return 0;
fail:
 put_device(&pmic->dev);
 return rc;
}
static void __exit x2_stop(void)
{
 cancel_delayed_work_sync(&poll_job);
 power_supply_unregister(bat);
 put_device(&pmic->dev);
}
module_init(x2_start);
module_exit(x2_stop);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("LeEco X2 PMI8996 read-only battery percentage");
