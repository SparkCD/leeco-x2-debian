# 把乐视 Le Max 2 变成一台能触摸的 Debian 小电脑

**X2 PVT · MSM8996 v3 · Debian 13 ARM64 · Linux 7.3.10 + 本地补丁**

从一台清空 Android、只剩 TWRP 能用的手机开始。现在按电源键可以从内置 UFS 启动 Debian，进入中文 Xfce，手指点开文件管理器，用底部键盘输入文字。最后一次重启后，机主在手机上确认可以输入。USB 仍然能独立登录，桌面出问题也有维护入口。

<table>
<tr><td width="300"><img src="desktop/desktop-boot.jpg" width="288" alt="Xfce 中文主屏幕和 Onboard 底部键盘的 X11 截图"></td>
<td>

**已在本机跑通**

<ul>
<li>单通道 UFS 上的 ext4 根文件系统和 systemd</li>
<li>Truly 双 DSI 命令模式面板，1440 × 2560，59 Hz 模式</li>
<li>Synaptics X2-03-02、背光和 USB ACM</li>
<li>中文界面、文件管理、终端、Mousepad 和 Onboard</li>
</ul>

**仍有局限**

<ul>
<li>只有一个 CPU 运行，Xorg 走软件渲染，开机约一分钟</li>
<li>未完成电池、充电、休眠、无线网络、音频、相机或蜂窝通信</li>
<li>未配置拼音输入法，已验证字母输入</li>
</ul>

</td></tr></table>

图为 X11 画面。我们曾经拿到这张桌面截图，但手机仍显示内核日志。最终改用 DRM modesetting 接管扫描输出，再由机主确认屏幕真的刷新了。[查看这次排障](docs/desktop.md)

## 从哪里开始

| 目标 | 建议顺序 |
|---|---|
| 了解从卡 Logo 到进入系统的过程 | [实验过程与证据](docs/bringup.md) → [桌面故障与修复](docs/desktop.md) |
| 人或 AI 从零复现 | [交接与边界](AGENTS.md) → [构建、模拟和真机安装](docs/reproduce.md) → [安装桌面](docs/desktop.md) |
| 在已安装的机器上升级内核 | [迁移补丁、编译、试启动和回滚](docs/upgrade.md) |
| 找回桌面安装前的系统 | [9008 恢复指南](docs/recovery.md) → [私有 recovery 分支](https://github.com/SparkCD/leeco-x2-debian/tree/recovery) |

## 先在电脑上试跑

已装依赖的 Debian 13 主机可直接构建探测镜像。请使用 Linux 文件系统。先按[环境准备](docs/reproduce.md)取得 ARM64 静态 BusyBox。

```bash
bash tools/kernel.sh
sudo bash tools/initrd.sh probe "$PWD/work/bb/usr/bin/busybox"
python3 tools/pack.py
python3 tools/inspect.py out/boot.img
bash tools/qemu-probe.sh
```

看到 `X2_PROBE_READY` 表示入口和 RAM 用户空间可运行。QEMU virt 不模拟这台手机的外设。探测版没有安装逻辑，也没有免密 root shell。

## 请先看风险

- 本项目只实测过 X2 PVT 的一个硬件组合。先核对面板、板号、PMIC、引导器解锁状态、分区布局和可用的救援入口。别在其他骁龙 820 手机上照搬。
- 当前 ramoops 占用了 MBA 内存区域，禁止在未重新规划内存前启用 modem remoteproc。低电量请进 TWRP 确认充电。
- **请保持仓库私有。** recovery 分支含原机完整系统分区和口令校验值。分支没有独立访问控制。给其他 AI 时，只导出 main 的内容，例如 `git archive -o ../x2-source.zip main`，不要交出完整 .git 或认证信息。
- 此仓库使用上游 Linux 源码和设备专用修改。没有宣称补丁已经合入上游。各源文件保留原有许可和署名。
