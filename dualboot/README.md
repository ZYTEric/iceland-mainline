# OnePlus Pad 3 Pro 双系统开发预览

这套方案在上游 `iceland-mainline` 基础上保留 ColorOS 的 `super` 和 `userdata`，用当前槽的 `boot` 在 ColorOS 和 U-Boot 加载器之间切换。Ubuntu 从独立的 ext4 `rootfs` 启动。以下记录来自一台 OPD2513，实测为 ColorOS 17.0.1.200 与 Ubuntu 26.04、Linux 7.3.6。

## 启动与回程

1. 在已配置双系统的设备上，从 Android 运行 [`enter-linux.sh`](enter-linux.sh)。它将当前槽的 Android 启动镜像保存到 `/boot/android-boot.img`，把槽位记录在 `/boot/android-slot`，再把与 Linux payload 配套的加载器写入同一槽。这样 Ubuntu 意外复位后仍可进入 Ubuntu 继续采样。
2. 调试时可从 ABL Fastboot 临时启动已验证的配套加载器。启动分区仍保留 Android 镜像时，正常重启会回到 Android。
3. Ubuntu 端先用 `sudo ./return-android.sh --check` 核对槽位、镜像大小和哈希，然后用 `sudo ./return-android.sh` 返回。脚本会在需要时写回镜像并验证回读，最后请求系统重启。使用 APatch 或 KernelSU 时，备份必须对应当前 Android 槽和当前的 Root 配置。

进入脚本要求预先配对并临时启动验证过的 U-Boot 加载器和 Linux payload，也要求 `rootfs` 已存在。它使用 `rootfs` 上已有的 `/boot/linux-payload.img`，不涉及分区表调整。Ubuntu payload 使用 Android boot header v2 封装内核、initramfs 和 DTB。加载器绑定 payload 布局，替换内核或 initramfs 时需要重建配套加载器。上游默认的启动产物和安装流程有其自身的分区及格式要求，直接照用会改变此处的双系统前提。

在 Android 的 root shell 中运行以下命令。三个哈希分别来自已验证的加载器、配套 payload 和当前槽的 Android 启动镜像。保留经过验证的 Android 镜像副本和可用的 ABL Fastboot 恢复路径。

```sh
sh /data/local/tmp/enter-linux.sh /data/local/tmp/linux-loader.img \
  "$loader_sha256" "$payload_sha256" "$android_boot_sha256"
```

## 已知问题

| 项目 | 实测现象和证据 |
| --- | --- |
| Ubuntu 充电与复位 | 原装 SuperVOOC 会间歇退出或重新探测，退档后可能出现低功率甚至电池净放电。接原装头时已多次出现非计划复位。两次夜测的最后一条样本仍显示 SuperVOOC 运行并净充电，故障瞬间的供电和复位原因尚未捕获。 |
| Android 触控笔 | 在使用这套双系统的设备上反复失效，表现为断笔或完全无笔迹。按日常使用观察频繁发生，尚无受控发生率。用 APatch 与 KernelSU 都出现过。一轮完整关机后恢复，一次短程 Ubuntu 往返未复现。主要排查方向是 Ubuntu 笔桥与 Android 的触控控制器状态或 BLE 重连时序发生跨系统冲突，目前仍缺少足以确定具体触发步骤的对照。 |
| Ubuntu 相机 | 实测画面偏绿，色彩校正仍待完成。 |
| Ubuntu 启动 | 测试设备的 ext4 根分区出现过块位图校验错误，另观察到 `systemd-journald` 启动超时、重试后才成功。二者的因果关系未确认。 |
| Android 数据访问 | 未实现 Ubuntu 直接挂载正在由 Android 管理并加密的 `userdata`。该功能不在当前预览中。 |

Ubuntu 已验证 Pencil 2 的基本书写、笔尖对齐和侧键右键。`pencil/` 包含在 `iceland-pencild` 之上使用的 GNOME/libwacom 接入与侧键转发配置。侧键桥依赖测试内核的 NT36536 接口以及已安装的 `nvtctl`、`iceland-pencild`，不能单独提供手写笔支持。
