# OnePlus Pad 3 Pro · 主线 Linux 双系统

在一加平板 3 Pro（`OPD2513` / `iceland`）上保留 ColorOS，并从独立的 `rootfs` 分区启动 Ubuntu。设备使用 Qualcomm SM8850（`kaanapali`）和 Adreno 840。本仓库基于 SuperTurtleDev 的 `iceland-mainline`，双系统切换和笔的桌面适配是 fork 的主要改动。 [上游项目](https://github.com/SuperTurtleDev/iceland-mainline)

## 从这里开始

| 想了解什么 | 入口 |
| --- | --- |
| 主线 Linux 内核、配置和平台补丁 | [上游内核构建仓库](https://github.com/SuperTurtleDev/iceland-mainline-kernel) · [真机验证使用的 Linux 源码](https://github.com/SuperTurtleDev/iceland-mainline-kernel-linux/tree/167a75443dc61e07484982aa6ec011506f5dd2f9) |
| Adreno 840 驱动、GPU 固件和 WoA 移植参考 | [GPU 源码索引与实测](dualboot/GPU.md) |
| Android 与 Ubuntu 互切、回退及已知问题 | [双系统使用说明](dualboot/README.md) |

## 当前状态

- **已在真机验证**。ColorOS 17.0.1.200 与 Ubuntu 26.04 可以切换。Linux 7.3.6 和 Mesa 26.0.3 上确认了 Adreno 840 的硬件渲染。Ubuntu 下 Pencil 2 可书写、对齐笔尖并使用侧键右键。 [测试范围](dualboot/README.md) · [GPU 验证](dualboot/GPU.md#真机验证)
- **仍在排查**。Ubuntu 接 SuperVOOC 时曾自行重启，快充间歇且退档后功率偏低。Android 触控笔反复失效，重点排查 Ubuntu 笔桥与 Android 的跨系统状态冲突。Ubuntu 相机偏绿。 [已知问题](dualboot/README.md#已知问题)
- **适用范围**。切换脚本面向已经配置好双系统的设备，需要独立的 `rootfs` 和成对验证过的加载器与 Linux payload。完整安装流程和可分发的镜像集仍待整理。 [切换前提和回程](dualboot/README.md#启动与回程)

## English

This fork adds an experimental ColorOS/Ubuntu dual-boot workflow for the OnePlus Pad 3 Pro (`OPD2513`). Adreno 840 hardware rendering was verified on Ubuntu. For Windows-on-Arm research, the GPU notes link directly to the tested Linux driver, device tree and firmware references, and describe what remains to be implemented for Windows. [GPU notes](dualboot/GPU.md) · [Dual-boot guide and known issues](dualboot/README.md)
