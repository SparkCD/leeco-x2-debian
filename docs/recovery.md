# 9008 桌面恢复包 v2

**会覆盖 boot 和整个 system。** 这是从干净 Debian 根目录构建的初装和恢复包。已有系统升级请看[内核迁移](upgrade.md)。旧 recovery 快照有独立历史，不能与本版分卷混用。

## 下载与验证

[下载 recovery-v2 分支 ZIP](https://github.com/SparkCD/leeco-x2-debian/archive/refs/heads/recovery-v2.zip) 后先解开外层。也可以用支持 SHA-256 仓库的 Git 取得分卷。

```bash
git clone --single-branch --branch recovery-v2 https://github.com/SparkCD/leeco-x2-debian.git
cd leeco-x2-debian
python3 restore.py
```

在 Windows 可在含有 11 个分卷的文件夹运行 `py -3 restore.py`。脚本核对分卷 SHA-256、合并 ZIP、验证完整长度、SHA-256 和 ZIP CRC，不操作手机。解开内层后运行 Verify.ps1，或在 Linux 用 `sha256sum -c SHA256SUMS`。不要把 Git 分卷交给 QFIL。

| 对象 | 字节数 | SHA-256 |
|---|---:|---|
| X2-Debian13-9008-Desktop-v2.zip | 395569265 | `6b7f84b6289516ce75e93ef677f14fa6bae28acd1663920e1dd219e58f959e22` |
| boot | 67108864 | `bdf4ec10551002570323939cb2ed1a66836485b692c4b53fd7667eefc5c2e70b` |
| system | 4294967296 | `b16d91b311eed890d23edeedb1b896e0d7a69ace57d039dbb5ed064695d5dd8a` |

## 刷前核对

仅支持解锁的 X2 PVT 匹配布局。扇区大小为 4096 字节。Linux sysfs 的 start 和 size 则以 512 字节为单位。可使用 [gpt.py](../tools/gpt.py) 检查已有的 LUN4 主 GPT 只读转储。任一项不匹配就停止。

| 文件 | LUN | 首扇区 | 扇区数 |
|---|---:|---:|---:|
| system_0.bin | 4 | 60170 | 262144 |
| system_1.bin | 4 | 322314 | 262144 |
| system_2.bin | 4 | 584458 | 262144 |
| system_3.bin | 4 | 846602 | 262144 |
| boot.img | 4 | 43786 | 16384 |

## 恢复边界

**实机 9008 握手、Firehose 认证和下载没有测试。** 没有为验证包而覆盖正在使用的手机。这是针对原机和原布局的分区恢复包，无法补齐丢失的 GPT、引导链、基带或解锁状态。两份 8996 UFS 加载器是原工作区已有文件；不能仅凭文件名保证适配。遇到认证失败、LUN 不符或扇区尺寸不符应停止。

需要恢复时，先将原 ZIP 解至有至少 5 GiB 可用空间的 NTFS 路径，阅读里面的 README.txt，运行 Verify.ps1。优先用仍可工作的 TWRP 做数据保全。若确实需要 QFIL，在原机已处于 9008 模式时使用 Flat Build、UFS、匹配的签名加载器，核对分区管理器显示的起点和长度与表格相同。只选 rawprogram4.xml 和空 patch4.xml，禁止全盘擦除。执行 Download 会覆盖 boot 和整个 system，包括 /home 和 /root 里的新文件。只有已接受丢失这些数据或已另存后才可执行。

## 登录与验证范围

USB 串口 115200、8N1。初始登录为 **root / leeco-x2**，强制首次改密。改密后使用新密码。图形会话自动以 x2 身份启动，未预置私人网络。改密前不要接入不可信设备或网络。

开发机分阶段验证了四核、GPU、显示、触摸、Wi-Fi 重连及电量。公开包采用新建的 ext4，并按布局定位 system，不带原机 PARTUUID。打包时检查 ext4、Android v0、DTB、XML 区间及分区回读摘要。另在 QEMU virt 上以快照模式挂载 system.img，使用包内内核和虚拟串口测试登录、首次改密。虚拟机跳过手机引导器、UFS initramfs、显示、电量驱动及真实 USB。没有把这个公开包刷回开发机。

## 如何制作同类包

按 [v2 说明](v2.md)准备固件与内核。使用 `sudo bash tools/initrd.sh edl "$BB"`、`python3 tools/pack.py` 生成按本页布局检查的启动镜像。新建空目录，将 out/boot.img 复制为该目录下的 boot.img，复制后用 `truncate -s 64M boot.img` 将短镜像尾部补零。不要对分区设备执行 truncate。

从干净的 ARM64 根目录安装 [离线包](../desktop/v2/packages.sha256)，运行 locale-gen 并配置 zh_CN.UTF-8。参照 [rootfs.sh](../tools/rootfs.sh) 配置 USB 及 systemd，把 fstab 的根改为 `LABEL=X2DEBIAN`。将 desktop 目录、out/gpu、out/x2_fg.ko 和 out/kernel.release 按 [desktop-bundle.sh](../tools/desktop-bundle.sh) 布局放入临时目录。安装成功并通过 dpkg --audit 后确保存在桌面安装完成标记，使用 `X2_OFFLINE=1 bash setup.sh` 在新根内初始化。仅在公开版新根中用 passwd 设置初始密码并用 `chage -d 0 root` 令其过期。

不要以日常手机快照为输入。把新根的运行时目录、个人文件、历史、设备标识、机器密钥、无线配置、密码备份和日志排除，清空 /etc/machine-id。用空的 4 GiB 普通文件创建文件系统，例如 `mkfs.ext4 -L X2DEBIAN -m 1 -b 4096 -d clean system.img`，再执行 `e2fsck -fn system.img`。将两份已核实的 Firehose 候选加载器和上述两个镜像放在同一目录。在仓库根执行 `python3 tools/pack-9008.py /absolute/path/to/directory`。需要 Python 3.11 以上。脚本仅处理本地文件。不同的密码盐、文件系统元数据与构建时间会使新包摘要发生变化。
