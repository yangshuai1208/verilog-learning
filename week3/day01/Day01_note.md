# Week03 Day01 学习笔记与问题处理记录

日期：2026年12月14日｜数字 IC 设计与验证

## 一、今日学习内容

### 1. 数字 IC 工程基础

| 名称 | 核心作用 | 理解示例 |
|---|---|---|
| Lint | 静态代码规则检查，不需要运行功能仿真 | 检查位宽、未驱动信号、编码规范等 |
| 逻辑综合 | 将可综合 RTL 映射为目标工艺库的门级网表 | 加法器、寄存器映射为标准单元 |
| DV | 验证设计功能是否满足规格 | TB 输入读写请求并比较预期结果 |
| STA | 静态分析时序路径，不依赖功能测试激励 | 检查 setup、hold 是否满足约束 |
| LEC | 通过形式方法检查不同设计版本的逻辑等价性 | 比较综合前 RTL 与综合后网表 |
| DFT | 可测试性设计，使制造缺陷更容易被检测 | Scan、MBIST 等（概念补充） |

理解：语法分析通过不代表 DV、STA 或 LEC 通过。门级网表由单元实例及连接构成，实例名称在同一作用域内必须唯一。

### 2. SystemVerilog 教材学习

教材：Chris Spear、Greg Tumbush，《SystemVerilog for Verification》第3版。今日记录：第3、4章，第5章学习至 5.15.1。以下为根据教材整理的复习要点，未记录逐项实操结果。页码为书内印刷页码。

| 章节 | 复习要点 |
|---|---|
| Ch.3（p.69–86） | 过程语句；task/function/void function；input/output/inout/ref 参数；return；automatic 局部存储；timeunit、timeprecision、$time 与 $realtime。 |
| Ch.4（p.87–130） | DUT 与 TB 分离；interface 聚合信号；modport 约束访问方向；clocking block 组织采样/驱动时序；program 与仿真调度；即时与并发断言。 |
| Ch.5（p.131–158，止于5.15.1） | class、object、handle、new()；属性与方法；static 共享成员；this；对象组合；句柄传递及数组；浅拷贝。 |

重点理解：task 可以包含等待时钟等耗时操作；function 不得消耗仿真时间。automatic 使并发调用拥有独立的局部变量。clocking block 能规范 TB 采样与驱动时序、降低竞态风险，但不解决实际硬件 CDC 问题。

OOP 示例（复习用，未实际运行）：

```systemverilog
class Packet;
    int data;
endclass
// Inside a procedural block:
Packet a, b, c;
a = new();
a.data = 10;
b = a;        // Same object, two handles
c = new a;    // Shallow copy, new object
```

修改 b.data 会影响 a.data；修改 c.data 不会影响 a.data。若对象内还有子对象句柄，浅拷贝后子对象仍共享。深拷贝属于后续 5.15.3，本日未记录学习完成。

## 二、公司实际任务：DFT 门级网表问题修复

导师要求：将 dig_top_dft.v 复制到个人目录后修改，不直接改动原工程。原始 Innovus 日志有6处重复实例 ERROR、4处 BWEN 位宽 WARNING，最终提示网表读取失败。

| 原始行号 | 问题及处理 |
|---|---|
| 15175、15177 | WEN 两个 AND 实例改名：u_sram1_and21/22 → u_sram1_and23/24；保留原输入输出连接。 |
| 15176 | 注释第二个 u_sram1_inv21；保留15172行同输入同输出的反相器。 |
| 81668、81670 | WEN 两个 AND 实例改名：u_sram2_and1/2 → u_sram2_and3/4；保留原输入输出连接。 |
| 81669 | 注释第二个 u_sram2_inv1；保留81665行反相器。 |
| 15255、15263、81748、81756 | 将7位 SRAM 的 BWEN 重复次数由8改为7；保留其他8位 SRAM 的连接。 |

**问题原理**

- 实例重名：不同 AND 门分别产生 CEN 与 WEN 控制信号，不能因名称相同就删除；重复反相器具有相同的单元类型、输入和输出，注释其中一个以消除重复例化及该处双驱动。实际时序、驱动能力与层次引用影响仍需检查。
- 位宽不匹配：BWEN 是位写使能；报错库识别为7位，相关 ECC SRAM 的 Q 连接 [38:32] 也是7位。将 `{8{wen_h}}` 改为 `{7{wen_h}}`（低 bank 同理），与目标端口宽度一致。禁止全局替换。

**验证结果**

| 检查项 | 实际状态 |
|---|---|
| 网表副本及原始备份 | 已建立，两个文件均约11 MB |
| diff 差异 | 截图显示10行修改，符合预期 |
| VCS vlogan | S-2021.09_Full64；语法分析结束，CPU time 1.817 s；syntax.log 搜索 error/warning 无输出 |
| Innovus | 已定位21.16-s001可执行文件；尚未重新加载网表 |
| 工艺库 | 当前搜索范围仅找到4096×7、4096×8 的 LEF/LIB；尚未定位所需1536规格及原加载配置 |
| 功能、等价与时序 | 尚未验证，不能宣称正式修复验收通过 |

报错编号：IMPVL-209（解析问题）、IMPVL-347（重复实例）、IMPVL-361（位宽不符）、IMPVL-902（网表读取失败）。

## 三、今日命令与工程操作

个人工程：`~/job/week03/day01/dft_fix/`，其中 `dig_top_dft.v` 为修改版、`dig_top_dft.v.bak` 为备份、`syntax.log` 为语法日志；差异文件 `dft_fix.diff` 为建议归档项，尚未确认生成。

| 命令 | 用途 |
|---|---|
| `cd 路径`、`pwd`、`ls -lh` | 切换、确认目录及查看文件大小 |
| `mkdir -p 目录`、`cp -i 源文件 目标` | 创建目录、交互式复制备份 |
| `vim +15175 dig_top_dft.v` | 打开文件并定位指定行 |
| `:set nu`、`:81668`、`:w`、`:wq` | 显示行号、跳转、保存、保存退出 |
| `:15255s/{8{/{7{/` | 只在指定行替换重复次数 |
| `grep -nE '模式' 文件` | 正则搜索并显示行号 |
| `sed -n '15168,15177p' dig_top_dft.v` | 查看指定行范围 |
| `diff -u dig_top_dft.v.bak dig_top_dft.v` | 核对原始版本与修改版 |
| `which vlogan`、`which innovus` | 查找工具命令位置 |
| `find .. -iname '*W1536B7*'` | 查找对应 SRAM 文件 |

实际语法分析命令（在个人 dft_fix 目录下执行）：

```bash
bsub -Is vlogan -full64 +v2k dig_top_dft.v -l syntax.log
grep -niE 'error|warning' syntax.log
```

bsub -Is 提交交互式作业；vlogan 进行 Verilog 分析，-full64 使用64位模式，+v2k 启用 Verilog-2001 相关支持，-l 指定日志。grep 无匹配不等于完整功能验证。

路径错误复盘：`david_chan` 中间是下划线；绝对路径以 `/` 开头。路径误输空格会导致 `Too many arguments`；直接输入目录而不加 cd 可能出现 `Command not found`。

## 四、后续事项与工作总结

- 已查到 `syn/dc.tcl` 使用 stdlib_path、sramlib_path、ss_lib、sram_lib 变量，下一步用 `grep -nE 'stdlib_path|sramlib_path|ss_lib|sram_lib' syn/dc.tcl` 追踪实际库路径（尚未执行确认）。
- 向导师确认 Innovus 原始加载脚本及匹配的技术 LEF、标准单元和 SRAM 库；在个人工作目录使用相同配置重新加载修改版，核查原错误与警告，再按需要开展 LEC、时序与功能验证。
- 导师反馈：SAR ADC 与偏移补偿需考虑 CPU 寄存器时钟和模拟工作时钟不同。后续确认各时钟频率、相位及同步关系，设计控制命令同步、配置与结果一致性机制；本日仅记录需求，尚未开展新的 CDC 实现或验证。
- 教材下一步：继续 5.15.2、5.15.3，复习浅拷贝与深拷贝，再推进第6章随机化。

**今日一句话工作总结：** 完成 SystemVerilog 第3、4章及第5章至5.15.1的学习记录，协助排查 DFT 门级网表6处实例重名和4处 BWEN 位宽问题，在个人副本完成10行修改、差异检查及 VCS 语法分析；Innovus 加载与正式功能及时序验证仍待完成。

资料依据：day01.txt；《SystemVerilog for Verification》第3版目录及相关章节；2026-12-14 导师反馈与个人终端、Vim、diff、VCS 截图。仅供公司授权范围内学习及工作归档，不对外发布内部网表或路径。
