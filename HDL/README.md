# MiniCPU · SystemVerilog 与 EGo1

同一份 [CPU 源码](RTL/cpu.sv) 支持单周期和五级流水线。EGo1 上的两个 CPU 演示均使用五级流水线，另有一个独立的板卡自检电路。2026-12-24 已完成现场演示，操作者确认验收通过。照片与视频单独留存。

| 构建目标 | 入口 | 实机观察 |
|---|---|---|
| smoke | [smoke_top](FPGA/smoke.sv) | LD2 每 0.25 秒移动一格，LD1 显示开关输入。可在排查 CPU 前独立测试时钟和 I/O。 |
| result | [board_top](FPGA/board.sv) + [result.s](FPGA/result.s) | 累加 1 至 5 得 15，存入内存再读回，加倍得 30。LD2 和 LD1 合读为 `0F1E`。 |
| interactive | [board_top](FPGA/board.sv) + [interactive.s](FPGA/interactive.s) | 从字节地址 248 读取两个四位数，以循环加法求积，写到 252。输入 `34`、`43` 分别显示 `340C`、`430C`。 |

LD2 为高字节，LD1 为低字节。交互程序用基础指令实现乘法，没有使用 RV32M 硬件乘法指令。

## 复现

1. 查看 [HDL 阅读指南](README_HDL.md) 了解汇编器、指令和流水线。仿真程序 `RTL/demo.s` 的结束签名是 `005A`，与板上程序分开检查。
2. 在 Linux 或 WSL 准备 uv、Python 3.12、Verilator ≥ 5.020、make 和 C++ 编译器，从本目录执行 `sh FPGA/check.sh`。已有测试结果和待复跑项见[验证记录](FPGA/验证记录.md)。
3. 在 Windows Vivado 2025.2 命令环境中准备 uv、Python 3.12 和 Artix-7 支持，在 HDL 目录按需运行下列构建命令。构建无需接板。

```bat
cd FPGA
board.cmd build smoke
board.cmd build result
board.cmd build interactive
```

4. 确认板型、引脚和配置电压，查看 [EGo1 操作手册](FPGA/FPGA_领板与验收.md)。通过 JTAG 下载所选的 `FPGA/build/<目标>/<目标>.bit`，对照[实测表](FPGA/board_record.csv)检查灯位。

## 预构建位流

[smoke.bit](bitstreams/smoke.bit) · [result.bit](bitstreams/result.bit) · [interactive.bit](bitstreams/interactive.bit) · [SHA-256](bitstreams/SHA256SUMS)

适用于本次验证的 EGo1（xc7a35tcsg324-1）。确认板型与约束后，用 Vivado Hardware Manager 的 Program Device 选择对应文件。构建缓存及课程报告不包含在本目录中。
