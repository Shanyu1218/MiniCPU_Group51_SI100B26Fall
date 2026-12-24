# MiniCPU · HDL 阅读指南

**上板复现**　请先看 [FPGA_领板与验收.md](FPGA/FPGA_领板与验收.md) 和 [验证记录](FPGA/验证记录.md)。在 FPGA 目录运行 `.\local.cmd` 做本机自检。在 Vivado 命令环境运行 `.\board.cmd build smoke` 构建领板位流。两条命令都不连接硬件。独立工程包只含当前 HDL 代码和说明，旧版 Scala 和课程 PDF 留在原工作区。

先打开 RTL/demo.s，跟着一条指令走完汇编、执行、检查三个步骤。RTL 是当前 SystemVerilog 原型，旧版 Scala 工程见 [MiniCPU-HDL](../MiniCPU-HDL/)。课程正式要求见另存的 SI100B-miniCPU-Project.pdf，重点看 §2.1、§2.2.2、§2.3、§3 和 §4。

## 第一次阅读

1. 打开 RTL/demo.s。第一条 addi x1,x0,5 表示把 0 加 5 写进 x1。x0 恒为零。循环让 x1 从 5 减到 0，x2 累加得到 15。
2. 对照 RTL/demo.txt 的第一行 00500093。它就是上一条指令的 32 位机器码。每行占 4 字节，所以 PC 为 8 时读取第 3 行。
3. 在 RTL/cpu.sv 搜索 fi=rom，观察 PC 如何选指令。随后看 op、f、rd 和 imm，分别表示指令大类、细分功能、目的寄存器和立即数。case(op) 中的 7'h13 处理 addi 等立即数运算。
4. 搜索 sw x2,0(x0)。它把 15 写到字节地址 0。紧跟的 lw 把 15 读到 x3，下一条 add 要立刻使用它。五级流水线必须等待一拍，随后取回正确结果 30。单周期直接完成当前指令。
5. 看 RTL/tb.sv 的 check。它按顺序检查每次写内存，能抓出跳转后被错误执行的写操作。最后才看 LED。

## 当前工程的文件

| 文件 | 用途 | 修改建议 |
|---|---|---|
| RTL/demo.s | 68 条指令，包含循环、访存、比较和子程序返回 | 改程序时也要更新检查条件 |
| RTL/asm.py | Python 汇编器，先记录标签地址，再编码寄存器和立即数，支持 .word | 加指令时与 cpu.sv 一起改 |
| RTL/demo.txt | 一条指令对应一行八位小写十六进制，未补齐 | 自动生成，不手改 |
| RTL/program.hex | 将 demo.txt 用 00000013 补到 256 个字，供 $readmemh 加载 | 自动生成，仿真从 RTL 目录启动 |
| RTL/cpu.sv | cpu 处理器与 fpga_top 演示顶层 | 主要硬件源码 |
| RTL/tb.sv | 同时驱动单周期、流水线和板级顶层，检查写入顺序、暂停、LED | 仿真专用，不综合到板子 |
| RTL/run.py | 汇编器正反例、生成 ROM、调用 Verilator 和运行测试 | 默认固定 demo.s，检查长度为 68 |
| RTL/check.sh | Linux 下切换到脚本目录并启动 run.py | 复跑入口 |

## cpu.sv 如何读

- PIPE=0 选单周期，PIPE=1 选五级流水线。PC 与数据地址按字节计算，rom 和 ram 各为 256 个 32 位字。rf 是 32 个寄存器。复位清寄存器和 PC，不清 RAM，测试必须先写后读。
- IF 取指、ID 译码读寄存器、EX 计算、MEM 访存、WB 写回。dv、xv、mv、wv 指示后四级是否有效。bypass 优先用较新的 MEM 结果，再考虑 WB。stall 暂停取指和译码并向 EX 插入空拍。flush 取消跳转后已进入流水线的错误路径。
- y 是运算结果或访存地址。mask 控制写哪几个字节，shift 对齐数据。fpga_top 低有效复位，写地址 252 时更新 LED。异常显示 EE。此处 fpga_top 仅保留给旧测试。EGo1 实际综合选 FPGA/board.sv 的 board_top，独立演示选 smoke_top。
- 演示程序用 jal x0,done 自循环，tb 在指定周期后停止。课程的 .word 0x00100073 由测试电路识别。当前 RTL 没有通用停机监视器，直接运行这种结尾会触发 fault。

## 复跑

在 HDL/RTL 下使用 Python 3.12 和标准库。

```sh
python3 run.py --asm-only
python3 asm.py demo.s output.txt
```

第一条重新生成 demo.txt 和 program.hex。第二条只输出未补齐的文本，适合检查汇编器。Windows 可以把 python3 换成本机 Python 3.12 解释器路径。请勿用 python -O，避免关闭断言。

课程要求原生 Linux 或 WSL，Verilator 至少 5.020，并需要 C++ 编译器和 make。执行以下命令，构建产物位于 obj_dir。

```sh
sh check.sh
```

预期写入依次为地址 0 写 15、地址 4 写 30、地址 1 写单字节 FF、地址 2 写半字 FFFF、地址 252 写 90。第一个字最终为 FFFFFF0F。预期 3 次暂停、LED 为 5A。只有实际出现 PASS 并正常退出才算本例通过。

## FPGA 目录

| 文件 | 作用 |
|---|---|
| FPGA_领板与验收.md、board_record.csv | 现场操作、排错及实测表 |
| inputs.sv、ego1.xdc | 复位释放同步、拨码两级同步、26 个管脚和输入时钟 |
| smoke.sv | 100 MHz 独立演示，计数器使能流水灯，另一排回显拨码 |
| board.sv | 五级 CPU 顶层，综合分支用 MMCM 和 BUFG 生成 25 MHz，仿真直接输入时钟 |
| result.s、interactive.s | 求和与翻倍、拨码取数与循环乘法的源码 |
| 同名 .txt、.hex | 未填充的机器码、补齐至 256 个字的 CPU 镜像 |
| prepare.py | 对照固定管脚表和时钟校验 XDC 文本，汇编两个程序，检查基础指令名称 |
| tb_board.sv | 三套独立自检，故意缩短流水灯计时间隔 |
| verify.py、check.sh、local.cmd | Linux 的 Verilator 主入口与 Windows 的 Icarus 快检 |
| synth_check.py | 可选的 Yosys XC7 综合检查，不生成 .bit |
| board.cmd、common.tcl、build.tcl、program.tcl | Windows 入口、输入快照、Vivado 实现与报告、单板 JTAG 易失性下载 |
| 验证记录.md、rtl_trace.txt | 预验证结论及实际仿真摘录 |
| build/ | 自动生成的仿真、综合、实现与现场烧录文件，不纳入源码包 |

## FPGA 复跑与证据

在 FPGA 下执行 `sh check.sh`。课程要求原生 Linux 或 WSL 3.0.1 及以上、Verilator ≥5.020、C++、make、uv 和 Python 3.12。Windows 本机可先用 `.\local.cmd`，原工作区已放置 MSYS2 UCRT64 Icarus 13 的本地副本，分发包不附工具。在其他 Windows 机器需预先安装对应版本并加入 PATH。普通 Icarus 可用 `uv run --no-project --python 3.12 verify.py --icarus`。使用 Yosys 的机器可另跑 `python3 synth_check.py`，或装有 yowasp-yosys 时运行 `python3 synth_check.py --wasm`。

回归先重建三个 ROM，运行原始 tb，再依次运行 tb_smoke、tb_result 和 tb_interactive。机器码和各组测试日志分别在源码目录和 build/sim 下。仅 board_top 开启 MMIO。读取 248 至 251 地址对应的字返回同步开关，向 252 整字写入时 LED 捕获低 16 位，RAM 保留写入值。旧仿真使用普通 RAM 和独立的 8 位输出包装。

本次 FPGA 工作未加入 RV32M、硬件乘除法、GCC 联调，未改用 SpinalHDL。运行用例通过也不代表所有指令边界已覆盖。按课程要求如实披露 AI 辅助和成员贡献。
