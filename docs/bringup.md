# 从重启循环到第一帧画面

## 1. 先区分三个系统

手机已清空 Android 的 system，TWRP 3.7.0_9-0 仍可手动进入。第一次看到反复亮 Logo，很容易误判成新内核在重启。取到的那份日志却来自旧的 3.18.140，旧 init 在约 3.86 秒退出，约 10.27 秒重启。它只能解释旧系统的行为。

我们用同机 recovery 做 `fastboot boot` 对照。再把原内核和 ramdisk 改用单个匹配的 DTB，以及与新镜像相同的地址参数。两次均能进 TWRP。之后把内存节点改成带地址的形式，移动 chosen 中的启动参数，仍然能进 TWRP。这个顺序排除了几项封装差异，避免同时改十个变量。

| 实机信息 | 核对值 |
|---|---|
| 目标 | Le Max 2，le_x2 PVT，MSM8996 v3，PMI8996 |
| 设备树 ID | msm-id 246 / 0x30001，board-id 8 / 0x2e |
| 内核基础 | Linux 7.3.10，ARM64，GCC 14.2.0，binutils 2.44 |
| 原机参考 | TWRP 运行时 FDT、启动参数、输入设备、调压器，LineageOS 18.1 的 msm8996-v3-pmi8996-le_x2-pvt.dts 与 leeco/dsi-panel-truly-dualmipi-cmd-le_x2-pvt.dtsi |
| 上游参考 | arch/arm64/boot/dts/qcom/msm8996.dtsi、msm8996-oneplus-common.dtsi、sdm845-mtp.dts，panel-truly-nt35597.c 的双主机连接方法 |

同一个下游树里有多个屏幕和触摸节点。以运行时 panel_name 和 input 设备路径为准。把原厂节点整段复制给上游驱动会遇到时钟编号、绑定名称和供电不同的问题。

## 2. 对齐与日志

| 字段 | TWRP | 本项目 |
|---|---|---|
| Android v0 页大小 | 4096 | 4096 |
| kernel_addr | 0x80008000 | 0x80008000 |
| ramdisk_addr | 0x81000000 | 0x82200000 |
| 附加设备树 | 23 个 | 1 个 |
| ARM64 text_offset | 0x80000 | 外层 0x80000，内层 0 |

TWRP 在 /proc/iomem 里显示内核代码始于 0x80080000，实际 initrd 起点为 0x82200000。引导程序不一定照搬 Android 头里的地址。我们在上游 Image 前放 0x180000 字节的 ARM64 入口和填充。若从 0x80080000 执行，分支会跳到 0x80200000，保留引导传入的寄存器。入口实现及范围检查在 [pack.py](../tools/pack.py)。

对齐后首次读到明确的 7.3.10 日志，约 0.469 秒中断。此前没有同等按键条件的日志，不能把故障全部归因于对齐。为取回崩溃信息，将 MBA 前 1 MiB 用作 ramoops，后 1 MiB 继续保留。进入 TWRP 后尽快读取 /sys/fs/pstore。再次运行旧内核可能覆盖日志。进入 Debian 后也检查 /var/lib/systemd/pstore。

## 3. 定位 A2NoC、USB 与 UFS

临时打开 initcall_debug，在驱动探测入口与出口各记一行。出错时的最后一条记录不等于出错原因，下面是做过对照的时间点。

| 内核时间 | 对照结果 |
|---|---|
| 0.548 s | 583000.interconnect 第二次探测开始，没有对应返回。第一次的 -517 是延迟探测 |
| 0.552 s | 跳过 A2NoC 的 mas_usb3、mas_ipa、mas_ufs QoS 写入后探测返回 0 |
| 0.574 s | QUSB2 PHY PLL 未锁定，DWC3 初始化失败，主机看不到 USB |
| 1.007 s | UFS 探测返回，出现多个 SCSI 逻辑单元 |
| 1.123 s | 内核执行 RAM 中的 /init，说明没有 USB 并不意味着内核没启动 |

最终补丁把跳过 QoS 的条件同时限制在 leeco,x2 和 qcom,msm8996-a2noc，沿用固件值。仍不知道三条路径中的确切故障寄存器。BAM 和 UFS 时钟门控也曾报错，观察到系统能继续启动，不代表错误均已根治。

QUSB2 通过 RPM_SMD_LN_BB_CLK 补足 iface 参考时钟。按下游依次设置 78、ac、94、cf 和 PLL_TEST 80，保留 eFuse 覆盖。先用默认参考时钟，单端锁定失败才重置并尝试一次差分模式。通过 0x4ab000 的 PS_HOLD 实现系统重启。USB2 走 peripheral 和 g_serial，Windows 可能把 0525:a4a7 显示为诊断口。使用 VID/PID 查找，COM 号不固定。

UFS 限制每方向一条 lane。启动前读出 by-name、GPT、PARTUUID、扇区大小和容量。原机 system 是空 ext4，保留文件系统、解开带所有权的 Debian 根目录，最后才更新 boot。原始实现使用 USB 分块接收器在 RAM 中校验归档。整理版改为通过 TWRP 暂存，避免开放免密串口。

## 4. 显示与触摸

屏幕停在 LeEco 时，串口已显示 systemd 是 PID 1，/proc/fb 为空。下游面板名为 le_x2_mdss_dsi_truly_qhd_dualdsi_cmd_pvt。该屏采用命令模式，需要触发刷新。主要修改见 [设备树](../kernel/x2-display.dtsi) 和 [内核补丁](../kernel/x2.patch)。

- 两路 DSI 各 4 lane，RGB888，各 720 × 2560。水平总长 1740，垂直总长 2576，像素时钟 264452 kHz。DSI0 主控，DSI1 用 DSI0 的 PLL。仅从左侧发送面板命令。
- reset 为 GPIO8，TE 为 GPIO10。DSI 供电为 L2 1.25 V、L14 1.8 V、L28 0.925 V。双串 WLED 初始亮度 480。下游复位高、低、高各 10 ms，退出休眠等 120 ms，显示开启等 32 ms。
- 首版有 fb0 却报 unable to find appropriate CTL，DPU 返回 -119。为 MSM8996 的 CTL_0、CTL_2 声明 DPU_CTL_SPLIT_DISPLAY，并用 msm.prefer_mdp5=0。此项影响该内核中整个 MSM8996 目录表，只建议用于本设备测试。
- 屏幕开始显示后仍有首条 DCS ff 20 返回 -22。设置 panel.prepare_prev_first 让 DSI 先上电。验收日志为 X2 init result 0。部分启动仍有 clk-rcg2 警告，后续升级要对照记录。
- 触控接在 0x75ba000 的 BLSP2 I²C6、地址 0x4b。GPIO125 低电平中断、GPIO89 低有效复位、L22 3.3 V。供电等待 200 ms，复位 20 ms，再等 200 ms。RMI4 F01 和 F12 报告坐标 0–1439、0–2559。首轮滑动测得 581 次中断。跨屏幕中线画线由机主确认左右连贯。

内核能画线后，桌面阶段仍有两次独立故障。请继续读 [Xorg 与触摸重置](desktop.md)。
