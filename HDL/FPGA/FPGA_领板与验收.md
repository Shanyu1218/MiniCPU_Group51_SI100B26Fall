# MiniCPU ｜ EGo1 领板与验收手册

**2026 年 12 月 24 日已完成现场验收。** 结果见[验证记录](验证记录.md)。下文保留领板流程和演示步骤，供复现使用。课程要求见课程 PDF §3.5、§3.6、§4。

可通过 Hardware Manager 选择 [预构建位流](../bitstreams/)，使用自动下载脚本时先本地构建。现场使用包含 READY、inputs 和报告的完整目录。烧录前请按实板修订版核对引脚及配置电压，详见[验证记录](验证记录.md)。

## 1　构建板卡自检电路

1. 本机已验证 Windows Vivado 2025.2 和 Artix-7 构建，已检测到 Digilent、FTDI 和 Xilinx 驱动包。若换电脑，需另行确认工具和驱动。准备支持数据传输的 USB 线，接口按实板丝印选。工程放在本地短英文路径，保留 FPGA 和 RTL 两个并列目录。
2. 打开 Vivado 已加入 PATH 的命令提示符，进入 HDL 下的 FPGA 目录。先执行以下三条命令，只做构建，不接板也能运行。

```bat
where vivado
vivado -version
.\board.cmd build smoke
```

3. 要看到 BUILT、build\smoke\READY 内容为 smoke、同目录 smoke.bit 非空。复核 io.rpt 的 26 个端口、clocks.rpt 的 10 ns 输入时钟、route.rpt 的布线状态、drc.rpt 的错误及 timing.rpt 中的 WNS、WHS 和脉宽，检查 checks.rpt 的时钟和未约束路径。负裕量、时钟缺失、管脚冲突须解决后重建。脚本失败后旧 .bit 可能仍在，不能只看文件名。
4. 带整份 HDL 目录，包括 build\smoke\inputs、READY、位流、报告和日志。换电脑时原样复制，避免换行转换导致输入快照不一致。备份一份。演示当天用同一台电脑再核对一次。CPU 镜像可提前构建，出现问题不影响独立小模块。
5. 三人建议分工为一人操作 Vivado，一人看板卡对照灯位，一人记录版本、现象和失败日志。每人至少练一次从打开终端到解释复位，分工以实际贡献为准。

## 2　现场一分钟展示

**开场白，生成位流之后使用**

> 助教您好，我们先用一个独立模块验证烧录链路。这个工程针对 xc7a35tcsg324-1，输入时钟 100 MHz。我们每数 2500 万拍移动一次亮灯，所以每秒走四格。另一排灯显示八个开关的状态。这里是约束、实现报告和生成好的位流。现在我会确认 JTAG 目标，下载后请您任选一个开关，再按复位看它是否重新从第一盏开始。

1. 获准后连接一块 EGo1，确认供电和带 JTAG 标记的数据口。不要把只供电或仅 UART 的口当下载口。先看板上现状，确认可以覆盖当前易失配置。关闭其他占用目标的 Hardware Manager 会话。
2. 执行 `.\board.cmd program smoke`。脚本检查输入快照、位流、唯一目标和器件型号，然后执行 JTAG 配置，不写 Flash。用肉眼核对，不以命令返回替代观察。
3. 按住逻辑 RST，灯应清零。松开后 D2_0 先亮，依次轮换，每格约 0.25 秒，两秒一圈。依次拨 SW0、SW7，D1_0、D1_7 应对应变化。让助教指定任意组合。不要把 PROG 当作 RST。
4. 若助教要求图形界面，打开 Vivado 的 Hardware Manager，依次选 Open Target、Auto Connect，核对 xc7a35t，右键 Program Device，选择已核验的 build\smoke\smoke.bit，执行 Program。无调试核时不需要探针文件。多目标或型号不符先停下确认。

**能解释的四件事**

| 助教可能问 | 可以怎样回答 |
|---|---|
| .hex 和 .bit 各自装什么 | .hex 是 CPU 指令存储器的初始化数据，.bit 用来配置 FPGA 上的整个电路。小模块不读指令。 |
| 为什么不直接用按键当时钟 | 板载时钟驱动寄存器，按键只用于复位。开关经过两级同步，降低亚稳态传播风险。同步不能保证多个拨码同时切换，读稳定结果。 |
| 怎么知道程序真的运行了 | 先展示板级测试对每次写地址和数据的检查，再指出汇编中的 lw、计算循环和 sw，最后用助教临时选的输入核对结果。 |
| 断电之后会怎样 | JTAG 下载到易失配置，断电后本次配置丢失。重新上电也可能出现板上 Flash 原有程序。现场无需修改 Flash。 |

## 3　领到板后，按顺序完成两项验证

**第一次拿到板的前 10 分钟**　记录板号和修订版，复烧 smoke，拍下复位和两端拨码对应关系。记录 D1_0 和 D2_0 的实际方位。下面统一按 D2_7…D2_0、D1_7…D1_0 读，亮灯为 1。

**CPU 运行测试，目标 +10**　有 uv 和 Python 3.12 后执行以下命令。已构建且源码无变化时直接用 program。

```bat
.\board.cmd build result
.\board.cmd program result
```

result.s 含全部 13 条基础指令，另用 slli 打包结果。五级 CPU 把 5 加到 1，先将 15 写入地址 0，再读回并加倍得到 30。把 15 左移 8 位，与 30 按位或，最后向字节地址 252 写 0x0F1E。D2 应显示 00001111，D1 应显示 00011110。按住 RST 清零，松开后重现。FFFF 表示软件检查失败，FFEE 表示 CPU fault。旧 RTL/demo.s 的 005A 是另一份仿真签名，别混用。

**外设交互，目标 +5**　继续使用同一份 CPU 和同一套引脚，改用另一份 ROM。

```bat
.\board.cmd build interactive
.\board.cmd program interactive
```

SW7…4 表示 A，SW3…0 表示 B。CPU 从地址 248 读一次，循环把 A 累加 B 次，把原输入和积打包成一个字写到 252。D2 是 CPU 回写的输入，D1 是乘积。这个程序用软件循环，不能据此声称实现 RV32M。现场先拨 34，再交换成 43，让助教看到上排输入改变而下排乘积保持 0C。最后用 FF 验证最大值。以下均为十六进制，等开关稳定再读。

| SW | 十进制运算 | D2 | D1 | 亮灯读数 |
|---|---|---|---|---|
| 07 | 0 × 7 | 07 | 00 | 0700 |
| 30 | 3 × 0 | 30 | 00 | 3000 |
| 34 | 3 × 4 | 34 | 0C | 340C |
| 43 | 4 × 3 | 43 | 0C | 430C |
| AB | 10 × 11 | AB | 6E | AB6E |
| FF | 15 × 15 | FF | E1 | FFE1 |

**留下验收证据**　每次构建保留版本、日志、引脚、资源、时序和 .bit。视频中同时拍到下载成功、开关、LED 和复位。保留课程要求的 Verilator 自检日志，把仿真和实测并排列入报告。现场目录包含位流，最终 Gradescope 源码 ZIP 排除编译产物，二者分别整理。1 月 3 日 23:59 前按课规提交。

## 4　现场排错

| 现象 | 优先处理 |
|---|---|
| 找不到 vivado | 从对应版本的 Vivado 命令环境启动，或在 cmd 调用安装目录内 settings64.bat，重查 where vivado。 |
| 找不到器件、没有位流 | 检查 Artix-7 支持和首条 ERROR，查看 build.log。先让 smoke 独立完成。 |
| 没有目标或连接失败 | 查电源、数据线、接口、驱动、hw_server 及目标占用。型号不符不烧录。 |
| 不允许 program | 检查 READY、源码及 inputs 快照。修改过源码或位流就重建对应目标。 |
| 全灭、灯位相反 | 先烧 smoke，查 RST 是否释放、P17 时钟、SW0 和 D1_0 方位。按板卡修订版核对引脚。 |
| smoke 正常，CPU 失败 | 查 clocks.rpt 的 25 MHz 派生时钟、MMCM 锁定、ROM 文件及流水线日志。FFFF 查程序分支，FFEE 查非法指令、越界和未对齐访问。 |

## 资料

- 本课程项目 PDF 第 5、9、10 页，分别规定 HDL 自检、领板与验收、开发环境和提交内容。
- [依元素 EGo1 v2.2 手册](https://e-elements.readthedocs.io/zh/ego1_v2.2/EGo1.html) 的时钟、复位、LED、开关与 USB 接口。
- AMD [非工程模式构建](https://docs.amd.com/r/2026.1-English/ug892-vivado-design-flows-overview/Non-Project-Mode-Tcl-Script-Example)、[综合选项](https://docs.amd.com/r/2023.2-English/ug835-vivado-tcl-commands/synth_design)、[硬件配置](https://docs.amd.com/r/en-US/ug908-vivado-programming-debugging/Programming-the-Hardware-Device)、[MMCME2_BASE](https://docs.amd.com/r/2024.2-English/ug953-vivado-7series-libraries/MMCME2_BASE)。
