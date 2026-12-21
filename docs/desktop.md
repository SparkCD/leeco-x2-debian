# 中文 Xfce、Onboard 与实机排障

## 安装桌面

以下记录早期软件渲染桌面及触摸排障。当前安装脚本已集成[桌面版 v2](v2.md)，需先准备固件、电量模块和软件包。桌面使用 Xfce，显示走 Xorg modesetting，触摸走 libinput，键盘是 Onboard。主屏幕用 GTK3 写成，源码见 [home.py](../desktop/home.py)。输入框是一次性测试区域，不会将内容存成文件。

完成 [基础系统](reproduce.md) 后，确认 /var/tmp/x2-desktop 存在且只有本次可信的文件。对比主机生成的 desktop.tar 与恢复环境中传入文件的校验值。临时目录需由 root 拥有，禁止其他用户写。请在手机的 Debian USB root 终端操作。

```bash
cd /var/tmp/x2-desktop
ls -ld .; df -h /
sha256sum -c --quiet SHA256SUMS
systemd-run --unit=x2-install bash /var/tmp/x2-desktop/install.sh
tail -f /var/log/x2-desktop-install.log
```

等待 X2_DESKTOP_DONE。Ctrl+C 退出 tail，然后检查安装情况。

```bash
dpkg --audit
locale -a | grep -i zh_CN
test -x /sbin/init
systemd-run --unit=x2-first-setup bash /var/tmp/x2-desktop/setup.sh
journalctl -b -u x2-first-setup -u x2-desktop --no-pager -n 40
systemctl is-enabled x2-desktop
```

setup.sh 只适用于干净的初装环境。已有 x2 账户、家目录、显示配置或服务时会退出。它会创建普通账户 x2，启动图形会话时不要求口令，能拿到手机的人可以使用该账户。root 仍需在 USB 串口输入密码。默认关闭 X11 TCP 监听，每次启动生成新的 Xauthority。面板放大 2 倍，关闭 Xfwm 内置合成，v2 由 Picom 接管，启用中文界面和单击打开文件。未安装拼音输入法。

原机使用 280 个初始包并补装三个键盘依赖。现在 [packages](../desktop/packages) 已将其合并，APT 解析出的总数随根目录和镜像版本变化。原 283 个文件的 SHA-256 留在 [versions.sha256](../desktop/versions.sha256) 用于查版本。新包以签名仓库和本次生成的 SHA256SUMS 为准。若恢复的是旧命令行快照，建议用与其基线一致的 chroot 解析依赖，尤其检查 systemd-sysv。原机最初只配置了 /sbin/init 链接。若安装报告缺包，不要强制跳过依赖。

## 现场碰到的问题

| 症状 | 决定下一步的证据 | 实际处理 |
|---|---|---|
| APT 报 Pathname to install is not absolute | 本地绝对路径可以完全离线解析 | 改用 /var/tmp/x2-desktop/*.deb，隔离联网源，保留 --no-remove。失败后先查日志和 dpkg --audit |
| 没有 Onboard 窗口 | 启动日志缺 org.gnome.desktop.screensaver，缺 Atspi typelib | 补 gsettings-desktop-schemas、at-spi2-core、gir1.2-atspi-2.0。gsettings 命令也未安装，改用 Python 的 Gio.Settings |
| 软件截图是桌面，实屏仍是代码 | tty7 已在前台，Xorg fbdev 的平面仍由 [fbcon] 分配，还有 FBIOPUTCMAP 错误 | 换 modesetting，指定 /dev/dri/card0，AccelMethod none、ShadowFB true、SWcursor true。debugfs 显示 allocated by = Xorg，用户确认桌面可见 |
| 桌面出现却点不动 | Xorg 已列出 TOUCHSCREEN，滑动时 rmi4_i2c 中断仍为 0 | 在 Xorg 完成模式切换后重新绑定 0-004b，再启动用户会话。计数从 0 增长到 57、266，用户确认点开文件管理器 |
| 第一次开机像黑屏 | 只有一个 CPU，字体缓存、面板和 Python 程序分阶段启动 | 等约一分钟，再看活动窗口与日志。最后一次重启约 21 秒完成 RMI4 重新探测，约 32 秒 Xorg 接入输入设备，约 77 秒检查时主屏与键盘均在 |

最后的触摸处理是一项启动时序规避措施。未证明是供电、复位线或其他单一原因。初次验证用本机串号限制设备，整理版用 leeco,x2 兼容字符串和已绑定的 0-004b 同时限制。换板时必须重新确认地址。

## 快速定位

```bash
systemctl status x2-desktop --no-pager
cat /sys/class/tty/tty0/active
head -n 8 /sys/kernel/debug/dri/0/state
grep -E 'modeset|Synaptics|TOUCHSCREEN|\\(EE\\)' /var/log/Xorg.0.log |tail -25
export DISPLAY=:0 XAUTHORITY=/run/x2-display/auth LANG=C.UTF-8
xrandr --current
xwininfo -root -tree |grep -E '主屏幕|Onboard|xfce4-panel'
grep rmi /proc/interrupts
# 用手滑动，再查同一个计数器
grep rmi /proc/interrupts
```

debugfs 未挂载时可用 root 执行 `mount -t debugfs none /sys/kernel/debug`。DRM 卡号有变化时按实际节点检查。预期 DSI-1 connected 1440x2560，底部键盘 1440×620。键盘隐藏后可点顶部键盘图标或主屏幕输入框。

仅当中断一直为零，且确认同一板型、地址和驱动时，用串口执行下列临时复位。此过程会短暂中断输入，不要在触摸终端里执行。

```bash
cd /sys/bus/i2c/drivers/rmi4_i2c
test -L 0-004b && echo 0-004b >unbind && sleep 1 && echo 0-004b >bind
dmesg |tail
```

固化位置是 /usr/local/sbin/x2-client，调用顺序为 x2-desktop.service → x2-session → xinit 启动 Xorg → x2-client 复位触摸 → runuser → dbus-run-session → xfce4-session。配置来源见 [setup.sh](../desktop/setup.sh)。管理脚本以 root 运行，桌面应用用 x2 身份。需要重启桌面先保存工作，再执行 `systemctl restart x2-desktop`。回到纯命令行用 `systemctl disable --now x2-desktop`。

最后必须在实际手机上重启，等待主屏幕出现，点击“文件”，返回主屏幕，轻触输入框，在键盘输入 abc。原机重启后已由机主确认输入成功。rootfs 尚余约 2.9 GiB，实测时已清理离线安装缓存。
