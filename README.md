# 乐视 Le Max 2 · Debian 13 触屏桌面 9008 包 v2

[使用说明、分区范围与风险](https://github.com/SparkCD/leeco-x2-debian/blob/main/docs/recovery.md) · [项目首页](https://github.com/SparkCD/leeco-x2-debian)

只适用于已解锁且 GPT 完全匹配的 X2 PVT。**恢复会清空 boot 和整个 system，包括原 Debian 的文件和账户。** 真机 9008 写入、加载器握手未验证。没有 GPT 或基带分区恢复功能。

1. [下载本分支 ZIP](https://github.com/SparkCD/leeco-x2-debian/archive/refs/heads/recovery-v2.zip) 并解开外层，或单独克隆 recovery-v2 分支。需包含全部 11 个分卷。预留 6 GiB 以上空间。
2. 在分卷文件夹执行 `py -3 restore.py` 或 `python3 restore.py`。此脚本仅在电脑合并并校验，不访问手机。保留原分卷直到完成。
3. 解开合并出的 X2-Debian13-9008-Desktop-v2.zip，阅读 README.txt 并执行 Verify.ps1。核对 UFS LUN 4、4096 字节扇区以及分区起点和长度后才可考虑恢复。
4. USB 串口初始用户 **root**，密码 **leeco-x2**。首次登录强制修改，请先改密再联网。普通桌面用户为 x2。

完整 ZIP 共 395569265 字节，SHA-256 为 `6b7f84b6289516ce75e93ef677f14fa6bae28acd1663920e1dd219e58f959e22`。四核、Adreno 530、Wi-Fi、触摸键盘、电量和 Picom 已配置。公开版从干净系统重建，不含个人网络配置。
