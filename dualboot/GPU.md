# Adreno 840 源码索引与 WoA 移植参考

设备是 OnePlus Pad 3 Pro（`OPD2513` / `iceland`），SoC 是 SM8850（`kaanapali`），GPU 是 Adreno 840。内核用 `gen80200` 命名这代 GPU 的固件。下面的驱动和设备树链接固定在本项目 Linux 7.3.6 真机测试所用的源码提交 `167a75443dc6`。 [固定版本的 Linux 源码](https://github.com/SuperTurtleDev/iceland-mainline-kernel-linux/tree/167a75443dc61e07484982aa6ec011506f5dd2f9)

## 源码入口

| 路径 | 可以查到什么 |
| --- | --- |
| [MSM DRM Adreno 目录](https://github.com/SuperTurtleDev/iceland-mainline-kernel-linux/tree/167a75443dc61e07484982aa6ec011506f5dd2f9/drivers/gpu/drm/msm/adreno) | 驱动目录。`a8xx_gpu.c` 是 A8xx 初始化入口，`a8xx_preempt.c` 处理抢占。 |
| [芯片与固件表 `a6xx_catalog.c`](https://github.com/SuperTurtleDev/iceland-mainline-kernel-linux/blob/167a75443dc61e07484982aa6ec011506f5dd2f9/drivers/gpu/drm/msm/adreno/a6xx_catalog.c) · [GMU `a6xx_gmu.c`](https://github.com/SuperTurtleDev/iceland-mainline-kernel-linux/blob/167a75443dc61e07484982aa6ec011506f5dd2f9/drivers/gpu/drm/msm/adreno/a6xx_gmu.c) | A8xx 仍复用这些文件中的代码。搜索 `gen80200` 可定位固件表，再看 GMU 启动、电源投票和消息队列。 |
| [SoC 设备树 `kaanapali.dtsi`](https://github.com/SuperTurtleDev/iceland-mainline-kernel-linux/blob/167a75443dc61e07484982aa6ec011506f5dd2f9/arch/arm64/boot/dts/qcom/kaanapali.dtsi) · [平板设备树 `kaanapali-oneplus-iceland.dts`](https://github.com/SuperTurtleDev/iceland-mainline-kernel-linux/blob/167a75443dc61e07484982aa6ec011506f5dd2f9/arch/arm64/boot/dts/qcom/kaanapali-oneplus-iceland.dts) | GPU 和 GMU 的寄存器窗口、IRQ、时钟、电源域、GPU SMMU，以及这块平板的启用配置。可先找 `gpu@3d00000`、`gmu@3d37000` 和 `qcom,adreno-smmu`。 |
| [内核构建仓库](https://github.com/SuperTurtleDev/iceland-mainline-kernel) · [SM8850 7.3 补丁集](https://github.com/SuperTurtleDev/iceland-mainline-kernel/tree/ccefb2f905b90da3aa1ccca86865e1a6d611dcf3/patches/platform-sm8850-7.3/apply) | 构建配置和补丁历史。补丁集里可追查 GPU SMMU、GMU 地址、OPP 表和电源投票的调整。 |
| [上游固件目录](https://github.com/SuperTurtleDev/iceland-mainline-kernel-firmware/tree/d0c0f18ae9c3f27f1a543f080f6d89c467a196dc/qcom) | `gen80200_sqe.fw`、`gen80200_gmu.bin` 和 `gen80200_aqe.fw`。 |
| [Mesa Freedreno 文档](https://docs.mesa3d.org/drivers/freedreno.html) · [Mesa 26.0.3 源码](https://gitlab.freedesktop.org/mesa/mesa/-/tree/mesa-26.0.3/src/freedreno) | Linux 用户态渲染和 Adreno 硬件说明。 |

## 真机验证

在 Ubuntu 26.04、Linux 7.3.6 和 Mesa 26.0.3 上，确认三个 `gen80200` 固件均已加载，GNOME Shell 使用 DRM 渲染节点，Mesa 渲染器报告 `Adreno (TM) 840`。`glmark2-es2-wayland` 实测完成过一轮，得分 9463。这个结果只覆盖测试用的 Linux 图形栈及该次运行。

## WoA 从哪里入手

1. **先看硬件初始化。** 从设备树和 `a8xx_gpu.c` 找寄存器、时钟、电源域和中断，再沿 `a6xx_gmu.c` 核对上电顺序、固件加载和 GMU 通信。核对具体平板的配置时，把 SoC 定义和板级设备树一起看。
2. **再追内存映射和命令提交。** 参考 GPU SMMU 的设备树节点、MSM DRM 的内存映射和 A8xx 的命令环。把能否提交并完成一个最小任务与能否在 Windows 桌面显示图像分开验证。
3. **Windows 侧需要 WDDM 接入。** Linux 的 DRM/KMS 内核驱动和 Mesa 用户态驱动可以提供硬件行为参考。Windows 图形栈仍需要对应的内核态显示 miniport 驱动和用户态驱动接入。当前仓库尚未实现或验证 WoA 下的 GPU 加速。 [Microsoft WDDM 架构](https://learn.microsoft.com/windows-hardware/drivers/display/windows-vista-and-later-display-driver-model-architecture)
