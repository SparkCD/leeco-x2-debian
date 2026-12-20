# 原机 9008 恢复点

这份 ZIP 是**安装触屏桌面之前**的 boot 和 system 快照。恢复后可进入 Debian 命令行，保留当时的触摸及显示驱动。图形桌面、Onboard 和后来的触摸重置脚本需要重新安装。仅需回滚内核时优先用[旧 boot](upgrade.md)，不必覆盖整个系统。

## 取得原包

[进入 recovery 分支](https://github.com/SparkCD/leeco-x2-debian/tree/recovery)。它有独立历史，不要向 main 合并。如果只下载源码，可用 GitHub 在 main 的 Download ZIP 或 git clone --single-branch --branch main。

在有本仓库权限的电脑运行以下命令。Git 仓库使用 SHA-256 对象格式，若本机 Git 太旧，可在网页切换到 recovery 分支下载分支 ZIP，先解开外层，再执行同一份 restore.py。

```bash
git clone --single-branch --branch recovery git@github.com:SparkCD/leeco-x2-debian.git x2-recovery
cd x2-recovery
python3 restore.py
```

Windows 可用 `py -3 restore.py`。脚本只在电脑合并三个文件，核对原始长度、SHA-256 和 ZIP CRC，不会触发刷写。

| 字段 | 值 |
|---|---|
| 文件 | X2-Debian13-9008-pre-desktop.zip |
| 字节数 | 108364425 |
| SHA-256 | `03f5d43ad054ec7cd741b8b5b165f615e89577337cf7e6976795c591cdb9ba40` |
| 完整 boot | `647530f6060a979d9106c6ac20c1a22c96b7617d10971925ff92f0909fb86648` |
| 完整 system | `de33efd71cd67b9044b7fc5a197d2bf0fff453ed116880815f742099aa8bccb6` |

## 包是如何生成的

1. 在 TWRP 确认目标没有挂载。交叉核对 by-name、sysfs 中的逻辑单元号与块大小、主 GPT 的头 CRC 和分区条目 CRC。sysfs 的 start/size 按 512 字节计，XML 按 4096 字节计，本机需要除以 8。
2. 从本机读取完整 64 MiB boot；将 4 GiB system 块流通过 pigz 从标准输入压缩到 RAM，传到电脑。直接把块设备路径当 pigz 的常规文件参数曾被跳过，必须检查输出和退出码。
3. 顺序解压，拆成四个 1 GiB 原始块。rawprogram4.xml 先写四段 system，再写一段 boot，均为原始扇区，file_sector_offset 为 0。patch4.xml 是空列表。未包含 erase、重分区或 GPT 写入。
4. 按 XML 序列重新计算每个文件的长度和连续区间，重构分区校验值与手机端原值比较，再打包。GitHub 里的三段是 ZIP 的拆分，与包内四段 system 不同。上传后从远端另取一份 recovery 分支，合并校验通过。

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

## 为什么必须私有

完整分区里可能含 /etc/shadow 的口令散列、/etc/machine-id、系统日志、命令历史以及空闲块残留。口令散列本身可以用于离线猜测密码。Windows 登录脚本使用的本机受保护凭据不在包内；保留原登录环境或另行安全保存密码。包未包含 userdata、recovery 或基带备份。若以后开放源码，请新建一个只含 main 导出文件的新仓库，不要直接把本仓库改为公开。
