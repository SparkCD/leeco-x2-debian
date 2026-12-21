# 升级 Linux 主线内核与回滚

**已安装 Debian 时，升级只需替换 boot 和本次新增的匹配模块。不要重建 system，也不要使用 9008 全量回退来测试内核。** 所有写入之前先测试临时镜像。

## v2 新增检查

先按[固件说明](v2.md)准备 out/firmware。沿用已有编译树前核对 .config，脚本只在没有 .config 时复制仓库默认配置。建议为不同构建分配不同的 LOCALVERSION。编译完成后，按 out/kernel.release 中的完整版本号将 out/x2_fg.ko 另存到目标系统 /usr/local/lib/x2-battery/对应版本/x2_fg.ko。保留旧模块，禁止强制加载。测试版应有 PCIe、ATH10K_PCI、MAC80211 和 CFG80211。升级时用自己设备的 PARTUUID。edl 模式只适合公开 9008 包对应的固定布局。

## 1. 固定已知可用的版本

在手机 USB 串口记录 uname -a、cat /proc/cmdline、findmnt /、ls /lib/modules、dmesg 和 systemctl --failed。将原始日志放在私有目录，分享前删除设备标识。查清实际 system PARTUUID 与已知可启动的 recovery。运行 `sync; systemctl reboot --reboot-argument=recovery`。

在 TWRP 读取当前 boot，保存到**新文件**，确认本机有空间。以下示例命令运行在 Linux Bash。不要把输出经过文本模式管道。

```bash
mkdir -m700 -p "$HOME/x2-backups"
old="$HOME/x2-backups/boot-$(date +%Y%m%d-%H%M%S).img"
adb shell 'readlink -f /dev/block/bootdevice/by-name/boot; blockdev --getsize64 /dev/block/bootdevice/by-name/boot; sha256sum /dev/block/bootdevice/by-name/boot'
adb exec-out 'dd if=/dev/block/bootdevice/by-name/boot bs=1048576 2>/dev/null' >"$old"
stat -c %s "$old"
sha256sum "$old"
python3 tools/inspect.py "$old"
```

原机完整 boot 为 67108864 字节。必须和手机侧额定容量、SHA-256 同时一致。若用 Windows，可在 TWRP 先复制到 RAM 中 /tmp/boot-prev.img，再用 adb pull。备份另存到电脑，不能只留在 /tmp。升级前也要备份不可丢失的用户数据，不触碰 recovery。

## 2. 先验证基线，再换版本

依赖和静态 BusyBox 见[复现指南](reproduce.md)。在独立分支和空 WORK 内操作。先确认 7.3.10 路径可编译。不要覆盖唯一可用的 out/。以下使用交互输入避免写死未来版本或使用未经核对的下载。

```bash
read -rp 'New kernel version, digits and dots: ' VERSION
read -rp 'Verified kernel.org SHA256: ' SHA256
export VERSION SHA256
export WORK="$HOME/x2-build/$VERSION"
export JOBS=8
git switch -c "kernel-$VERSION"
bash tools/kernel.sh
export K="$WORK/linux-$VERSION"
"$K/scripts/diffconfig" kernel/x2.config out/kernel.config
```

从 kernel.org 的对应版本目录核对 tarball 和签名校验清单。脚本使用 v主版本.x 目录，仅适用于常规发布版。升级前阅读目标版本变更，不要把 -rc 或厂商内核当作同一份源码。使用独立 WORK，只有新下载时才会校验压缩包，已有的树应自行核实来源。升级过程会改写 out/，保留要复用的 BB 绝对路径。

### 补丁不能直接应用时

脚本会先执行 patch --dry-run --fuzz=0。失败时保留原始树，逐个对照下表。先检查上游是否已有等价修复。禁止忽略失败或用模糊匹配强行套用。新树内手工移植后，用同版未修改源码生成差异，更新 kernel/x2.patch，在另一个空 WORK 上重新测试。

| 文件 | 升级检查 |
|---|---|
| drivers/interconnect/qcom/icc-rpm.c | 只保留 X2 的 MSM8996 A2NoC 例外。若取消，跟踪 583000 及 UFS/USB 探测是否完成 |
| drivers/phy/qualcomm/phy-qcom-qusb2.c | 参考时钟名、eFuse 顺序、寄存器枚举、单端失败后的单次差分重试 |
| drivers/input/rmi4/rmi_i2c.c | 若新驱动已管理 reset-gpios，避免重复申请或复位。观察 F12 中断 |
| drivers/gpu/drm/msm/disp/dpu1/catalog/dpu_1_7_msm8996.h | 检查 CTL_0、CTL_2 和双屏资源分配机制。该文件改动会影响相同 SoC 的其他板 |
| drivers/gpu/drm/panel/Makefile 与 panel-x2.c | DRM panel API、prepare_prev_first、双 DSI 设备注册、DCS 发送及休眠顺序 |
| 五份 DTS 源文件 | 检查 msm8996.dtsi、PMIC、供电、interconnect、PHY 时钟、pinctrl 和 graph 端点标签是否变更 |

手动移植参考流程。只在干净的新版本源码树执行。可用独立的本地 git 临时仓库仅跟踪待迁移的文件，不要把整个内核仓库推入此项目。

```bash
P=$PWD
cd "$WORK/linux-$VERSION"
git init -q
git add drivers/interconnect/qcom/icc-rpm.c drivers/phy/qualcomm/phy-qcom-qusb2.c \
 drivers/input/rmi4/rmi_i2c.c drivers/gpu/drm/msm/disp/dpu1/catalog/dpu_1_7_msm8996.h \
 drivers/gpu/drm/panel/Makefile
git commit -m "Pristine upstream $VERSION paths"
# 人工合并上述驱动逻辑，加入 panel-x2.c；路径变化时调整清单
git add -N drivers/gpu/drm/panel/panel-x2.c
git diff --check
git diff >"$P/kernel/x2.patch"
cd "$P"
export WORK="$HOME/x2-build/$VERSION-clean"
bash tools/kernel.sh
```

如需调整配置，在新树运行以下命令。olddefconfig 会让新增选项取默认值，不能替代审核。

```bash
export K="$WORK/linux-$VERSION"
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
make -C "$K" menuconfig
make -C "$K" olddefconfig
make -s -C "$K" kernelrelease
"$K/scripts/diffconfig" kernel/x2.config "$K/.config"
bash tools/kernel.sh
```

检查 CONFIG_LOCALVERSION，建议给测试版独立后缀。USB gadget、QUSB2、时钟、互连、UFS PHY、SCSI、ext4、DRM DPU、DSI、面板、WLED、I²C、RMI4、evdev 和串口登录依赖需要内建。现有 initramfs 只携带无线固件，不加载内核模块。若新增非引导必需模块，先检查磁盘空间，再将其安装到暂存目录：

```bash
make -C "$K" -j"$JOBS" modules
make -C "$K" INSTALL_MOD_PATH="$WORK/modules" INSTALL_MOD_STRIP=1 modules_install
du -sh "$WORK/modules"
```

只传需要的模块和依赖到目标 /lib/modules/对应内核版本，根目录启用 usrmerge 时确认目录归属。用 depmod 按完整 release 建索引，保留旧版本。不要把 x86_64 主机模块拷进手机。

## 3. 两轮试启动

```bash
sudo bash tools/initrd.sh probe "$BB"
python3 tools/pack.py
bash tools/qemu-probe.sh
cp out/boot.img "out/probe-$VERSION.img"
# 在 Fastboot 中临时验证 probe，返回 TWRP 后再进 Fastboot
fastboot boot "out/probe-$VERSION.img"
```

保留对齐范围检查。若新 Image 的有效占用到达 0x82000000，先精简非必要配置并复核内存图，不能删掉检查。保留 maxcpus=1、cpuidle.off=1、clk_ignore_unused、pd_ignore_unused、fw_devlink=permissive、msm.prefer_mdp5=0。逐项撤销调试开关应作为独立实验。

```bash
read -rp 'Existing system PARTUUID: ' ROOT_PARTUUID
sudo bash tools/initrd.sh "$ROOT_PARTUUID" "$BB"
python3 tools/pack.py
python3 tools/inspect.py out/boot.img
(cd out && sha256sum -c boot.sha256)
fastboot boot out/boot.img
```

UFS 版会正常挂载 ext4。验收要覆盖启动、rootfs、USB 登录、重启、面板、跨中心线触摸、实屏文件管理器和屏幕键盘。参阅[桌面检查命令](desktop.md)。在电脑保留本轮配置、补丁、内核版本及镜像。

## 4. 持久化与回滚

先确认磁盘布局、已校验备份、TWRP 可用、电量充足，且确实同意覆盖当前 boot。**以下写入仅针对已确认的原机 boot。** TWRP 中先 adb push out/boot.img /tmp/x2-new.img，再开 adb shell。若系统版本没有可用 blockdev 或按原机布局检查失败，停止。原机 TWRP 的 grep -w 曾崩溃，dd 不支持 conv=notrunc，因此显式检查目标为块设备。

```sh
set -e
b=$(readlink -f /dev/block/bootdevice/by-name/boot)
test "$b" = /dev/block/sde18
test -b "$b"
test "$(blockdev --getsize64 "$b")" = 67108864
test "$(readlink -f /dev/block/bootdevice/by-name/recovery)" = /dev/block/sde20
sha256sum "$b" /tmp/x2-new.img
wc -c </tmp/x2-new.img
```

将上面旧分区的 SHA-256 与已保存文件、传入文件的 SHA-256 与 out/boot.sha256 分别比对。只有全部匹配后才在**同一个 shell** 继续。不能写入整个 sde。以下写入后如读回不符，留在 TWRP，不能直接重启。

```sh
n=$(wc -c </tmp/x2-new.img)
test "$n" -gt 4096 && test "$n" -le 67108864 && test "$((n%4096))" -eq 0 || exit 1
test "$b" = /dev/block/sde18 && test -b "$b" || exit 1
dd if=/tmp/x2-new.img of="$b" bs=4096
sync
blockdev --flushbufs "$b"
dd if="$b" bs=4096 count=$((n/4096)) 2>/dev/null | sha256sum
```

读回范围是镜像实际长度，不能直接和整个 64 MiB 的哈希混比。重启后再次检查 uname -r 与触摸。失败时先用 Fastboot 临时启动已知正常的旧镜像，或进 TWRP 把同机升级前完整 boot 备份作为 /tmp/x2-new.img，核对后按同一受限流程回写并验证完整 64 MiB。原厂 Android boot 无法启动 Debian。回滚内核不会还原后来更改的用户空间。
