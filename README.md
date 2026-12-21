# 乐视 Le Max 2 上的 Debian 13 触屏桌面

**X2 PVT · 骁龙 820 · ARM64 · Linux 7.3.10 + 本地补丁**

从清空 Android 后反复卡在 LeEco 标志，到从 UFS 启动中文 Xfce。这台手机现在能触摸输入、打开应用、连接 Wi-Fi，并在顶栏显示电量。USB 串口保留为桌面故障时的维护入口。

[下载 9008 桌面版 v2 分卷](https://github.com/SparkCD/leeco-x2-debian/tree/recovery-v2) · [合并、校验和恢复步骤](docs/recovery.md) · [完整适配过程](docs/bringup.md) · [四核到桌面防闪](docs/v2.md)

> **刷前必读**　仅适用于已解锁、分区布局完全匹配的 X2 PVT。刷写会覆盖 boot 和整个 system，包含 Debian 用户文件。没有在真机上进行 9008 恢复测试。已有可用 Debian 时优先按[内核升级说明](docs/upgrade.md)操作。

## 首次登录

| 入口 | 桌面版 v2 的设置 |
|---|---|
| 触屏 | 自动进入普通用户 `x2` 的桌面 |
| USB 串口 | 115200、8N1，用户名 **`root`**，公开初始密码 **`leeco-x2`** |
| 首次登录 | 强制改密。按提示再输入当前密码，输入两次自己的新密码。输入时屏幕不显示字符 |
| 脱离电脑 | 改密后打开「终端」，输入 `su -`，使用新密码 |

**请先在可信电脑上改密，再联网。** 密码仅适用于新版公开包。升级内核不会更改现有口令。此包不带预设 Wi-Fi、远程登录服务或真机账户数据。旧 `recovery` 分支是桌面安装前的历史快照，含设备数据和旧凭据散列，请勿将其作为新版分发。

## 真机进展

<table><tr><td width="285"><img src="desktop/desktop-boot.jpg" width="270" alt="早期触屏桌面和 Onboard 键盘"></td><td>

| 项目 | 在开发机上的结果 |
|---|---|
| 系统 | UFS、ext4、systemd、USB ACM |
| 显示、触摸 | Truly 双 DSI 1440 × 2560，59 Hz，Synaptics X2-03-02 |
| 处理器 | 启动初期用单核，进桌面前自动启用全部四核 |
| 图形 | Adreno 530、Freedreno、Glamor，保留软件渲染回退 |
| 无线 | QCA6174，双频扫描，5 GHz 联网、重连、自动校时和 HTTPS |
| 电量 | 只读百分比，每 30 秒刷新，已与 TWRP 对照 |
| 桌面 | 中文 Xfce、Onboard、Wi-Fi 入口、Picom 整帧重绘 |

</td></tr></table>

上图是早期 X11 截图。实机后来新增了 Wi-Fi 和电量显示。下面是重启后截取的实际顶栏。

![顶部电量与时钟](desktop/battery-panel.jpg)

整帧重绘明显减轻了窗口局部闪烁，偶尔仍会闪。GPU 只启用低频档。充电管理、温度保护、深度休眠、音频、相机、蓝牙、蜂窝和拼音输入尚未完成。请在 TWRP 核查充电。当前 ramoops 占用 MBA 内存，重新规划前不要打开 modem remoteproc。

## 从哪里开始

1. 阅读[交接说明](AGENTS.md)和[启动排障](docs/bringup.md)，核对机型、板号、屏幕、PMIC 和 UFS。
2. 按[构建与安装](docs/reproduce.md)验证 probe。进入 UFS 阶段前准备[新版所需固件](docs/v2.md)。
3. 阅读[桌面故障记录](docs/desktop.md)和[新版复现步骤](docs/v2.md)。截图正常也可能是手机屏幕仍停在日志，最终要在真机点击验证。
4. 升级时保留能启动的镜像，按[升级与回滚](docs/upgrade.md)重编电量模块并临时启动。9008 仅用于需要覆盖系统的恢复场景。

上游内核与本地修改保留各自许可和署名。本项目没有宣称改动已被上游接纳。
