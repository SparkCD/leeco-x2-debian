# 本机私有恢复点 · 桌面安装前

**请保持整个仓库私有。** 此分支包含完整的旧 system、设备标识、日志和口令散列。其他分支没有隔离权限。不要向外分享原包或此仓库的完整克隆。仅分享 main 的源码导出文件。

在此分支的本地目录运行以下命令。Windows 可使用 `py -3 restore.py`。

```sh
python3 restore.py
```

脚本只合并三段并校验 ZIP，不连接手机。需要约 110 MB 空间保存 ZIP，解压另留 5 GiB。原包为 108364425 字节。SHA-256 如下。

```text
03f5d43ad054ec7cd741b8b5b165f615e89577337cf7e6976795c591cdb9ba40
```

解压后先读 README.txt 和运行 Verify.ps1。包内的 boot 为 7.3.10-leeco-display1，system 为 Debian 13 ARM64 命令行，有显示和触摸支持，未安装 Xfce。恢复后需要根据 main 的文档重新装桌面。保留原 Windows 登录环境或另外安全保管本机密码。

只适用于原机、原分区布局、完好引导链。QFIL 下载会覆盖 boot 和整个 system，包括用户新增文件。没有 GPT、基带、TWRP 或 userdata 镜像。两个 Firehose 文件来自原工作区，未在手机上验证 9008 握手和刷写。没有进行过破坏性恢复测试。若布局不一致或加载器拒绝握手，停止操作。

[返回源码和排障文档](https://github.com/SparkCD/leeco-x2-debian/tree/main)
