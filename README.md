# MiniCPU_inHDL

## 2026-12-30 · GCCM 实板验证通过

EGo1 上运行 GCC 编译的 RV32IM 程序。开关输入 `0xC3`，即 12 和 3，实测 LED 为 `0x2440`。高字节 `0x24` 表示积 36，低字节 `0x40` 表示商 4、余数 0。单周期和五级流水线仿真均得到相同结果，另通过 256 种输入、两次启动的仿真回归。

[实板照片与指令分析](evidence/gccm-1230/GCCM.md) · [实测记录](evidence/gccm-1230/board.csv) · [仿真摘录](evidence/gccm-1230/gccm-sim.txt)

[组员 A · Result](MiniCPU_Agent_A_1230.zip) 和 [组员 B · Interactive](MiniCPU_Agent_B_1230.zip) 均包含完整工程和本次实测证据。解压后从 `START.md` 开始。两组共学 GCCM，分别完成固定结果和开关交互实验。

[12 月 28 日 RV32IM 工程](MiniCPU_RV32IM_1228.zip) 保留发布时的源码和位流。包内待上板说明记录的是当时状态，最新实测见上方链接。

## 1228 Update

我们完成了GCC part和RV32M的bonus部分，目前bouns除了Spinal HDL都已完成；并且都在Linux上跑通测试。

现在的问题基本就是face check和report了。

## 1224 Update

已成功拿到板子并完成测试，基本可以宣布项目的初步建构完成，之后的重心放到答辩、report和检验提交上，我们仍然要完全理解这个项目，或者至少看起来完全理解了这个项目。

学习文件什么的等晚上quiz完再传。

## 2026-12-24 · EGo1 实机验收

当前工程见 **[HDL](HDL/)**，包含 SystemVerilog CPU、独立流水灯自检、固定程序和开关交互演示。可直接查看[三份位流](HDL/bitstreams/)与[验证记录](HDL/FPGA/验证记录.md)。下方保留早期学习资料和 Scala 版本。

---

For 2026 Fall SI100B project
大狗叫！

## 12.12 Update

鉴于目前项目文件已发布，我已让GPT 6.3 Astra完成了几乎全部的工作，以HDL的项目文件即为MiniCPU_Routes.zip，以Logisim的项目文件为MiniCPU_Logisim.zip；status文件为目前各个方向完成度的记录。

虽然写在这里很怪，但目前来看我们可能会把重心改到学习和理解这个项目上，也没必要搞分工了，我们现在都需要学习和理解这个项目。

你们两位现在可以把“1212 Study To Survive”这次提交的文件喂给Agent，然后输入这个prompt：

“请阅读压缩包中的 MiniCPU_HDL_Syllabus.md，并将其作为我们接下来学习 MiniCPU 项目的长期教学大纲。
我们最终选择 HDL 路线。我的目标是理解整个项目的设计原理、阅读和修改源码、独立运行测试并完成现场答辩。
请严格结合压缩包中的实际工程教学，按照大纲进行，每次只讲解一个知识点，通过提问确认我是否真正理解，并在每次教学结束后记录学习进度。
请先检查我的知识基础，然后开始第一课。”

教学大纲和项目相关文件已经在你需要喂给agent的东西里了，之后让你的agent一步步教你就好。

emmmmm，大概就这样，如果有什么问题或者需要帮忙弄些新的agent什么的随时联系我就好。

By Shanyu1218 26.12.12
