# 交接给后续维护者与 AI

用户意图是保留可从 UFS 启动、可以触摸的 Debian。开始前先判断是升级、复现还是恢复。已能启动时，优先保留现有 rootfs、账户、应用与 TWRP。

1. 读 README 和 docs/bringup.md。检查当前所在分支，保留本地修改。仓库没有任何设备的通用分区号。不要将串号、真实 UUID、个人口令、终端历史、基带或完整镜像提交到 main。
2. 在 TWRP 用 adb，Fastboot 用 fastboot，Debian 用 USB ACM。三种连接不会同时出现。遇到 COM 占用先关闭当前串口客户端。需要用户按键时，先准备好命令并检查连接，明确最短松键时机。
3. 新板先走 probe，只看日志与设备。临时启动 UFS 版会挂载并写入根文件系统。刷入 boot、安装 rootfs、恢复快照是三项独立操作。未确认目标、备份和可覆盖范围前不执行会破坏数据的操作。
4. 先让已知版本通过，再逐项替换。保存原始 tarball 校验值、源码版本、补丁、最终 .config、编译器、mkbootimg 参数、串口摘要与每轮唯一变化。关注 583000.interconnect、QUSB2 PLL、UFS、panel prepare、DSI 中断和 RMI4。
5. 验收必须跨越软件与实体设备。Fastboot OKAY 仅代表载入请求成功。要求验证 PID 1、根分区、重启、DRM 平面所有者、物理屏幕刷新、滑动时中断增长、点击文件管理器、输入框实际输入。X11 截图和设备枚举均不足以单独证明成功。
6. 发生故障时按 docs/upgrade.md 先临时启动上一版。9008 是会覆盖完整 system 的恢复路径，不能作为常规升级步骤。没有对这台手机做过真实的 9008 还原试验。

## 各文件的角色

- kernel/x2.patch 直接相对于 Linux 7.3.10。包括 A2NoC、QUSB2、RMI4、DPU、面板驱动及 Makefile。kernel/ 其余五份 DTS 片段按 tools/kernel.sh 给出的顺序拼接。x2.config 为实机构建树导出。
- initramfs/probe 与 init.in 分别用于只读观察和 UFS 启动。tools/pack.py 自行产生 2 MiB 对齐入口。不要再从旧镜像截取头部。
- rootfs/ 是带密码的串口服务及原始包清单。desktop/ 含离线软件清单和配置生成脚本。桌面配置只在新系统上初始化一次。
- 实际安装曾用临时 RAM 接收器和本机专用校验脚本。仓库将它们重新整理为更便于审计的离线流程。构建、QEMU 探测与旧实机测试的范围分别记录在 docs/reproduce.md。

## 桌面版 v2

先读 [v2 复现](docs/v2.md) 和 [恢复说明](docs/recovery.md)。公开包初始密码由机主明确指定，与真机分开。只分发干净重建的 recovery-v2，禁止将历史 recovery 分支合并过来。升级时检查 Wi-Fi 板文件、电量模块版本、桌面整帧重绘和自动重连。
