# 从空工作目录复现

此页分为电脑构建、只读探测、首次安装和验证。已有 Debian 的机器直接看[升级流程](upgrade.md)。本文以 Debian 13 x86_64 为构建机。在 Windows 可用 WSL2 构建、Windows 原生 adb 和 fastboot 连接手机。源码树、rootfs、临时文件放在 Linux ext4 上，避免 NTFS 的权限和符号链接差异。

## 1. 记录硬件和可恢复范围

先确认可解锁启动、能进 TWRP、USB 数据线稳定、电池充足。解锁本身可能清除用户数据，本项目没有解锁脚本。连接多台设备时必须用 adb -s 和 fastboot -s 明确目标。下文命令假定只连了一台。

```bash
adb devices
adb shell 'cat /proc/device-tree/model; cat /sys/class/graphics/fb0/msm_fb_panel_info'
adb shell 'cat /proc/bus/input/devices; cat /sys/class/power_supply/battery/capacity'
adb shell 'ls -l /dev/block/bootdevice/by-name; cat /proc/mounts'
adb shell 'for n in boot system recovery; do p=$(readlink -f /dev/block/bootdevice/by-name/$n); echo "$n $p"; blockdev --getsize64 "$p"; cat /sys/class/block/${p##*/}/uevent; done'
```

如 TWRP 无 PARTUUID 字段，用有权限的只读 Linux 环境查 `lsblk -o NAME,SIZE,PARTLABEL,PARTUUID,UUID,FSTYPE`。也可对已确认的 UFS 逻辑单元导出 GPT 头部，在主机解析。原机逻辑扇区 4096，LUN 4 映射 sde，GPT 主表完整落在前 6 个扇区。下例只适用核对过的该布局，命令在 Linux Bash 执行，避免旧 PowerShell 将二进制输出转成文本。

```bash
adb shell 'cat /sys/block/sde/queue/logical_block_size; readlink -f /sys/block/sde/device'
adb exec-out 'dd if=/dev/block/sde bs=4096 count=6 2>/dev/null' > /tmp/x2-gpt.raw
python3 tools/gpt.py /tmp/x2-gpt.raw
```

取 **system 这一行的 PARTUUID**。ext4 的 UUID 是另一种标识。原机的分区号与起点只作比对，不能套用到布局不同的手机。保存原 boot、可启动的 recovery、需要保留的 system，以及本机专有的 modem、modemst1、modemst2、fsg、fsc。每份都对比手机端 sha256sum 和主机文件 SHA-256。不要读写已挂载的活动系统镜像。基带备份不要上传。先确认恢复路径，任何无法恢复的覆盖都需要所有者确认。

## 2. 主机环境

```bash
sudo apt update
sudo apt install git make gcc gcc-aarch64-linux-gnu libc6-dev-arm64-cross binutils-aarch64-linux-gnu \
  bc bison flex libssl-dev libelf-dev libncurses-dev build-essential patch curl xz-utils \
  cpio gzip python3 debootstrap qemu-user qemu-user-binfmt qemu-system-arm binfmt-support \
  device-tree-compiler mkbootimg ca-certificates adb fastboot picocom
export WORK="$PWD/work"
mkdir -p "$WORK/bb"
sudo dpkg --add-architecture arm64
sudo apt update
(cd "$WORK/bb" && apt download busybox-static:arm64 && dpkg-deb -x busybox-static*arm64.deb .)
export BB="$WORK/bb/usr/bin/busybox"
test -x "$BB" || export BB="$WORK/bb/bin/busybox"
test -x "$BB"
cat /proc/sys/fs/binfmt_misc/qemu-aarch64
```

BusyBox 应为静态 ARM64。跨架构 debootstrap 需要可用的 qemu-aarch64 binfmt，检查 enabled 和 F 标志。若仓库源限制架构，给 Debian 源启用 arm64。没有 mkbootimg 命令时可将 Debian mkbootimg 包解开，把 MKBOOTIMG 指向其中 usr/bin/mkbootimg 的绝对路径。

## 3. 编译与 RAM 探测

```bash
JOBS=8 bash tools/kernel.sh
sudo bash tools/initrd.sh probe "$BB"
python3 tools/pack.py
python3 tools/inspect.py out/boot.img
bash tools/qemu-probe.sh
cp out/boot.img out/x2-probe.img
```

脚本从 kernel.org 获取 linux-7.3.10.tar.xz，验证固定 SHA-256，零 fuzz 试打补丁，复制实机配置，执行 olddefconfig，拼接 DTS 并编译。内核树位于 WORK，打包输入固定为仓库 out/ 下的 Image、x2.dtb 和 initrd.gz。每次打包会更新 boot.img 和 boot.sha256，保留上一版请另存。

正常输出包含 v0、page=4096、外层 offset=0x80000、Image+0x180000、一个 X2 DTB、Remaining bytes: 0。QEMU 从生成的镜像中解出对齐后的内核，配套使用同一轮的 initrd。出现 X2_PROBE_READY 后由 timeout 停止，约 28 秒。probe 只输出信息，无安装、分区挂载和写入逻辑。手机在 Fastboot 时执行：

```bash
fastboot devices
fastboot boot out/x2-probe.img
```

观察屏幕与 USB ACM，每五秒可读到内核、fb 和输入设备清单。probe 不会自动进入桌面。测试结束后手动进 TWRP。需要按键时，电源和音量上同时按，振动后松电源，看到 TWRP 后松开音量上。若无 USB，先抓取 pstore，参见[实验过程](bringup.md)。

## 4. 仅首次创建全新根目录

**v2 前置步骤**　按[固件清单](v2.md)运行 tools/firmware.sh。确认 out/gpu、out/firmware、out/x2_fg.ko 和 out/kernel.release 已生成。

在同一个 Bash 会话中执行。脚本只操作电脑目录。root 密码在终端交互设置，不把密码写入源码。注意归档中含口令散列。WORK/rootfs 已存在时脚本会退出。

```bash
read -rp 'system PARTUUID (lowercase): ' ROOT_PARTUUID
sudo env WORK="$WORK" bash tools/rootfs.sh "$ROOT_PARTUUID"
sudo env WORK="$WORK" bash tools/desktop-bundle.sh
sudo bash tools/initrd.sh "$ROOT_PARTUUID" "$BB"
python3 tools/pack.py
python3 tools/inspect.py out/boot.img
sudo sha256sum out/base.tgz out/desktop.tar out/boot.img
```

整理版直接安装 systemd-sysv 提供 /sbin/init，原机初装时手动设置过链接，后来安装桌面时由 Debian 接管。初装参考清单为 [base-packages.tsv](../rootfs/base-packages.tsv)，滚动的 trixie 镜像可能带来版本变化。先建基础包再下载桌面，保持两边依赖状态一致。不要把生成物加入 git。

## 5. 安装到确认空白的 ext4 system

下列路径仅针对保留原 ext4 且只有空 lost+found 的设备。**发现数据、只读文件系统、加密、动态分区或目标不匹配时停止。** 本流程不格式化、不改 GPT、不清除 userdata。恢复系统中 /tmp 必须容得下文件。TWRP 的 tar 可能不保留 Linux 权限，使用刚下载的 ARM64 静态 BusyBox。临时目录应当为空，传输后核对与步骤 4 完全相同的校验值。

```bash
sudo chown "$(id -u):$(id -g)" out/base.tgz
chmod 600 out/base.tgz
adb push out/base.tgz /tmp/base.tgz
adb push out/desktop.tar /tmp/desktop.tar
adb push "$BB" /tmp/x2bb
adb shell 'chmod 755 /tmp/x2bb; /tmp/x2bb sha256sum /tmp/base.tgz /tmp/desktop.tar'
adb shell
```

以下在 TWRP 的 root shell 执行。用前面记录的真实路径和容量替换变量。示例 sde19 仅适用于原布局。

```sh
set -e
bb=/tmp/x2bb
dev=$($bb readlink -f /dev/block/bootdevice/by-name/system)
test "$dev" = /dev/block/sde19
test "$(blockdev --getsize64 "$dev")" = 4294967296
! $bb grep -q 'sde19 ' /proc/mounts || exit 1
mkdir -p /tmp/x2root
mount -t ext4 -o ro,noload "$dev" /tmp/x2root
$bb ls -la /tmp/x2root
test -z "$($bb find /tmp/x2root -mindepth 1 ! -path /tmp/x2root/lost+found -print)"
umount /tmp/x2root
```

仅在已验证、已授权写入后继续。空目录检查不通过时，不要自行删除文件绕过检查。

```sh
mount -t ext4 -o rw,noatime,nodiscard "$dev" /tmp/x2root
test -z "$($bb find /tmp/x2root -mindepth 1 ! -path /tmp/x2root/lost+found -print)"
cd /tmp/x2root
umask 022
$bb tar --numeric-owner -xzf /tmp/base.tgz
$bb tar --numeric-owner -xf /tmp/desktop.tar -C var/tmp
$bb chroot /tmp/x2root /bin/sh -c 'test -x /sbin/init && test -x /usr/local/sbin/x2-login && test -f /etc/x2-debian && dpkg --audit'
$bb ls -ld tmp var/tmp etc/shadow usr/bin/passwd
$bb cat etc/fstab
cd /
sync
umount /tmp/x2root
exit
```

核查 tmp 与 var/tmp 为 1777、shadow 为受限权限、passwd 有正确 setuid 位，目录和程序均保留正确的 UID/GID。任何 tar 报错都要先排查。需要时在具备 GNU tar 的可信 Linux 救援环境用 --numeric-owner -xzpf 解包。主机若用 sudo 生成了仅 root 可读的文件，可在上传前将单个归档所有权改回当前用户并保持 0600。

## 6. 先临时启动，再考虑持久化

```bash
adb reboot bootloader
fastboot devices
fastboot boot out/boot.img
```

此处 UFS 版临时启动不会刷 boot，但正常运行的 Debian 会写 system。串口用 `picocom -b 115200 /dev/ttyACM0` 或 Windows 串口终端，以 root 和刚设置的密码登录。检查：

```bash
uname -r
cat /etc/x2-debian /proc/1/comm /proc/fb
findmnt -no SOURCE,FSTYPE /
systemctl --failed
df -h /
dmesg | grep -Ei 'X2 PLL|X2 init|RMI device|msmdrmfb|ufs'
```

预期为 7.3.10-leeco-wifi1、systemd、目标 ext4、msmdrmfb 和 X2 init result 0。若失败，保存日志，先回 recovery，保留原 boot。若通过，按[持久化与回滚](upgrade.md)操作，再按[桌面安装](desktop.md)继续。

## 复现验证边界

桌面版 v2 使用 27502600 字节的 Image 和 67381 字节的 DTB，DTB SHA-256 为 `dbb9974a08e34777ba8c1170d5ea4803056186374c91d39df5c7a1c230456b8b`。打包脚本已验证 Android v0 布局，QEMU 虚拟磁盘快照测试了登录及强制改密。详见[恢复说明](recovery.md)。

### 历史基线 display1（未加入 GPU 和 Wi-Fi）

重新解压校验后的 Linux 7.3.10，从空树应用仓库六处文件修改后编译通过。最终 .config 与实机树相同，Image 长度为 25485320 字节，DTB 长度为 65665 字节、SHA-256 为 `203528a5feeb81ae002990bed559402e4c08c2eeb1d469c2336c0b761f123fa2`，与原件完全一致。Image 包含构建时间和构建编号，未要求哈希相同。使用原 Image 和 DTB 时，新打包器输出的 Image.gz-dtb 与原件一致。新编译 Image 通过 QEMU RAM 探测。

原始硬件和桌面路径已实测。整理后的 debootstrap、TWRP 解包及离线依赖打包流程没有在第二台空机完整重装，未为验证文档而擦除工作中的手机。QEMU 不能证明 USB、UFS、DSI、充电、触摸或 9008 可用。
