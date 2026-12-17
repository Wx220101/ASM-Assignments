# 作业七：多模块实现输出日历

## 一、题目要求

1. 改写作业六，采用多模块方式（根据逻辑功能至少分为 3 个以上源程序），在多模块下尝试过程调用及宏汇编（Macro）机制的实现。
2. 比较之前在一个代码段中、多个代码段间、多个文件间 `CALL` 指令对应的机器码有什么不同；执行时 CS、IP 的保存和恢复方式有什么不同；单步执行时观察 `CALL` 和 `RET` 前后 CS、IP、SP 等相关寄存器和栈内容的变化。

## 二、模块划分

| 文件 | 段 | 职责 |
| --- | --- | --- |
| `MAIN.ASM` | `CODESEG1`（'CODE1'） | 主程序、年份输入、月份输入 |
| `DATA.ASM` | `DATASEG`（'DATA'）、`STACKSEG` | 全部公用数据、月份名表、天数表、1KB 栈 |
| `DATE.ASM` | `DATECODE`（'CODE2'） | 星期计算 `COMPUTE_WEEKDAY`、闰年判断 `IS_LEAP` |
| `DISPLAY.ASM` | `DISPCODE`（'CODE3'） | 月历输出 `PRINT_MONTH` 及数字/字符串输出 |
| `MACRO.INC` | — | 公用宏：`NEWLINE`、`PRINT_STR`、`PUTCH` |

模块之间通过 `PUBLIC` / `EXTRN` 连接：

```asm
; MAIN.ASM
EXTRN YEAR:WORD, MONTH:BYTE
EXTRN ASK_YEAR:BYTE, ASK_MONTH:BYTE, ERRMSG:BYTE
EXTRN COMPUTE_WEEKDAY:FAR, PRINT_MONTH:FAR

; DATE.ASM
PUBLIC COMPUTE_WEEKDAY, IS_LEAP

; DISPLAY.ASM
PUBLIC PRINT_MONTH
EXTRN MONTH_TAB:WORD, DAYS_TAB:BYTE, WEEKHEAD:BYTE
EXTRN IS_LEAP:FAR
```

四个模块中都写了同名的空段：

```asm
DATASEG SEGMENT PUBLIC 'DATA'
DATASEG ENDS
```

链接时同名、同类别、`PUBLIC` 组合的段会合并成一个数据段，因此 `MAIN`、`DATE`、`DISPLAY` 都能用 `DS` 访问 `DATA.ASM` 中定义的数据。

## 三、编译与链接

在 DOSBox 中：

```dos
MASM /MX MAIN.ASM;
MASM /MX DATA.ASM;
MASM /MX DATE.ASM;
MASM /MX DISPLAY.ASM;
LINK MAIN+DATA+DATE+DISPLAY, CAL7.EXE;
```

也可以直接执行 `BUILD.BAT`。

* `/MX` 让 MASM 保留大小写（本程序符号统一用大写，可省略）；
* `LINK a+b+c+d, out.exe;` 依次链接多个目标文件，生成一个 EXE；
* 链接器负责**跨模块符号解析**：`MAIN.OBJ` 中未定义的 `COMPUTE_WEEKDAY`，由 `DATE.OBJ` 的 `PUBLIC` 定义填充；`DISPLAY.OBJ` 中的 `MONTH_TAB` 由 `DATA.OBJ` 提供。

链接后得到的地址（`CAL7.MAP` 片段）：

```text
DATASEG     DATA   AUTO   0000:0000   000000f0
CODESEG1    CODE1  AUTO   0000:00f0   000000ff
STACKSEG    STACK  AUTO   0000:01f0   00000400
DATECODE    CODE2  AUTO   0000:05f0   000000db
DISPCODE    CODE3  AUTO   0000:06d0   00000165
```

在小模式下，所有段都很小，链接器把它们安排在同一 64KB 内（段地址都是 0000，偏移不同）。如果程序超过 64KB 或使用 medium/large 模式，各代码段的段地址才会明显不同。

## 四、宏汇编（Macro）

`MACRO.INC` 中定义了三个宏：

```asm
NEWLINE MACRO
    PUSH AX
    PUSH DX
    MOV  DL, 0DH
    MOV  AH, 02H
    INT  21H
    MOV  DL, 0AH
    MOV  AH, 02H
    INT  21H
    POP  DX
    POP  AX
ENDM

PRINT_STR MACRO msg
    PUSH AX
    PUSH DX
    MOV  DX, OFFSET msg
    MOV  AH, 09H
    INT  21H
    POP  DX
    POP  AX
ENDM

PUTCH MACRO ch
    PUSH AX
    PUSH DX
    MOV  DL, ch
    MOV  AH, 02H
    INT  21H
    POP  DX
    POP  AX
ENDM
```

宏与过程的区别：

| 对比项 | 宏（Macro） | 过程（Procedure） |
| --- | --- | --- |
| 展开时机 | 汇编阶段，把宏体**原样复制**到使用处 | 运行阶段，用 `CALL` 跳转 |
| 是否产生 CALL/RET | 不产生 | 产生 |
| 执行开销 | 没有调用开销，执行快 | 有压栈、跳转、出栈开销 |
| 代码体积 | 每用一次复制一份，体积增大 | 只有一份，体积小 |
| 参数 | 汇编时的文本替换，可以是标号、立即数、寄存器名 | 运行时通过寄存器/内存/栈传递 |
| 适用场景 | 短小、频繁执行、希望展开的代码 | 较长、需要复用且希望节省空间的代码 |

本程序中 `NEWLINE` 被使用多次，每处都会展开成 14 条指令；如果改用过程，则只需一份代码，但每次要多执行 `CALL`/`RET`。宏适合这种“很短但调用频繁”的操作。

## 五、运行结果

```text
Please input year (1900-2099): 2026
Please input month (1-12): 11

2026  November
Su Mo Tu We Th Fr Sa
 1  2  3  4  5  6  7
 8  9 10 11 12 13 14
15 16 17 18 19 20 21
22 23 24 25 26 27 28
29 30
```

与单模块版本（作业六）输出完全一致。

## 六、CALL 机器码的比较

### 6.1 三种情况

| 情况 | 源程序写法 | 机器码 | 长度 | 返回指令 |
| --- | --- | --- | --- | --- |
| 同一代码段内 | `CALL INPUT_YEAR` | `E8 rel16` | 3 字节 | `RET`（`C3`） |
| 同一文件、不同代码段 | `CALL COMPUTE_WEEKDAY`（`PROC FAR`） | `9A offset seg` | 5 字节 | `RETF`（`CB`） |
| 不同文件、不同代码段 | 同上，但符号为 `EXTRN ...:FAR` | 目标文件中先填 `9A 0000 0000`，链接后由链接器填入 | 5 字节 | `RETF` |

本程序链接后的实际机器码（`CAL7.EXE`）：

```text
00F5  E8 3300             CALL INPUT_YEAR          ; 同一模块内，近调用
0108  9A F005 0000        CALL 0000:05F0           ; 跨模块，远调用 COMPUTE_WEEKDAY
011E  9A D006 0000        CALL 0000:06D0           ; 跨模块，远调用 PRINT_MONTH
0768  9A 9206 0000        CALL 0000:0692           ; DISPLAY 调用 DATE 中的 IS_LEAP
0671  CB                  RETF                     ; COMPUTE_WEEKDAY 返回
07D4  CB                  RETF                     ; PRINT_MONTH 返回
```

汇编列表文件中的目标代码（链接前）：

```text
0018  9A 0000o 0000s      CALL COMPUTE_WEEKDAY
002E  9A 0000o 0000s      CALL PRINT_MONTH
0098  9A 0000o 0000s      CALL IS_LEAP
```

`o` 表示偏移需要重定位，`s` 表示段地址需要重定位；链接器最终把它们填成 `05F0`、`06D0`、`0692` 和段地址 `0000`。

### 6.2 链接器的远调用优化

还有一个值得注意的现象：如果**不加** `OPTION NOFARCALLS`，JWlink（以及 MASM 的 LINK）会把某些 `9A` 远调用**优化成 `E8` 近调用**，因为目标段和当前段最终落在同一个 64KB 内，`CS` 相同，用近调用也能到达。

```text
优化前（目标文件）：9A 0000 0000     CALL FAR ...
优化后（可执行文件）：E8 F4 00        CALL ...
```

本程序的 `CAL7.EXE` 是用 `OPTION NOFARCALLS` 链接的，所以保留了 `9A`，便于观察段间调用。如果希望程序更短，可以让链接器优化；如果希望严格考察段间调用机制，则应关闭优化。

### 6.3 段内调用与段间调用的执行过程

**近调用 `CALL`（`E8`）**：

```text
SP ← SP - 2
[SS:SP] ← IP（返回地址）
IP ← IP + rel16
CS 不变
```

**远调用 `CALL FAR`（`9A`）**：

```text
SP ← SP - 2
[SS:SP] ← CS
SP ← SP - 2
[SS:SP] ← IP（返回地址）
IP ← 指令中的偏移
CS ← 指令中的段地址
```

注意压栈顺序：**先压 CS，再压 IP**，所以栈顶是 IP。返回时：

```text
RET  （C3）：IP ← [SS:SP],  SP ← SP + 2
RETF （CB）：IP ← [SS:SP],  SP ← SP + 2
             CS ← [SS:SP],  SP ← SP + 2
```

这也解释了为什么远过程 `PRINT_MONTH` 的参数在 `[BP+6]` 而不是 `[BP+4]`：

```text
[BP+2]  返回 IP
[BP+4]  返回 CS
[BP+6]  第一个参数
[BP+8]  第二个参数
[BP+10] 第三个参数
```

### 6.4 宏与调用的对比（机器码层面）

宏 `NEWLINE` 在使用处直接展开，**没有 `CALL` 指令**，也没有 `RET`；反汇编中看到的是一串 `PUSH/MOV/INT/POP`。因此：

* 宏：代码中没有调用指令，执行时没有栈帧和跳转开销，但代码重复；
* 过程：代码中有 `E8`/`9A` 和 `C3`/`CB`，执行时有压栈、跳转、出栈开销，但代码只有一份。

## 七、单步观察 CS、IP、SP 的变化

在 DOSBox 中：

```dos
debug cal7.exe
-u                      ; 查看主程序
-t                      ; 单步
-r                      ; 查看 CS:IP、SS:SP
-d ss:sp                ; 查看栈顶
```

单步执行到 `CALL PRINT_MONTH` 前后，可以记录：

| 时刻 | CS | IP | SP | 栈顶内容 |
| --- | --- | --- | --- | --- |
| 执行 CALL 前 | 1000 | 011E | 05F0 | — |
| 执行 CALL 后 | 1000 | 06D0 | 05EC | 返回 IP、返回 CS |
| 进入 PRINT_MONTH、`PUSH BP` 后 | 1000 | 06D2 | 05EA | 旧 BP |
| 执行 RETF 前 | 1000 | 07D4 | 05EC | 返回 IP、返回 CS |
| 执行 RETF 后 | 1000 | 011E+5 | 05F0 | — |

说明：

* 远调用一次让 `SP` 减少 4（CS、IP 各 2 字节），近调用只减少 2；
* `RETF` 一次让 `SP` 增加 4，`RET` 只增加 2；
* 在本程序的小模式下，各代码段被链接到同一个 64KB 内，段地址都是 `0000`，所以 `CS` 的数值看起来没变；但 CPU 仍然按远调用规则压入了 CS 和 IP。如果代码段超过 64KB 或使用更大的内存模型，`CS` 的数值会在 `CALL FAR` 时明显改变。

## 八、学习笔记

把日历拆成四个文件，本来以为只是把代码剪开再粘过去，结果第一个拦路虎就是 `EXTRN` 和 `PUBLIC`。我在定义变量的文件里又写了一遍 `EXTRN`，汇编器直接说符号重定义；有的符号忘了 `PUBLIC`，链接的时候又找不到。来回改了几次，才把“谁定义、谁引用”这件事理清楚。

链接出来的机器码也让我困惑了一阵。目标文件里明明是 `9A`，链接完用 `DEBUG` 一看变成了 `E8`，我第一反应是远调用丢了，段地址都没了。后来看 `MAP` 文件才明白，链接器发现目标在同一个 64KB 内，就把远调用优化成了近调用。为了在报告里保留 `9A`，我加了 `nofarcalls` 选项。可运行时 `CS` 还是 `1000`，跟我预想的不一样——我以为远调用 `CS` 一定会变。想通之后才明白，`CALL FAR` 压不压 `CS` 是一回事，两个段是不是真的落在不同段地址是另一回事。

宏的部分倒是挺直观。`NEWLINE` 这种宏展开之后就是几条 `MOV`/`INT`，没有 `CALL`，也没有栈操作，代码短的时候很舒服。但每个地方都展开一遍，EXE 明显变大。过程和宏怎么选，这题之后我大概有个自己的判断了：常用的短操作写宏，逻辑复杂、需要复用的写过程。

## 文件清单

| 文件 | 说明 |
| --- | --- |
| `MAIN.ASM` | 主模块：主程序、年份/月份输入 |
| `DATA.ASM` | 公用数据段与栈段 |
| `DATE.ASM` | 日期计算模块 |
| `DISPLAY.ASM` | 日历显示模块 |
| `MACRO.INC` | 公用宏定义 |
| `BUILD.BAT` | 批量汇编、链接脚本 |
| `CAL7.EXE` | 链接生成的可执行文件 |
| `CAL7.MAP` | 链接映射文件（段地址、符号地址） |
| `README.md` | 本实验报告 |
