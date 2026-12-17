# 作业九：重写溢出中断服务程序

## 一、题目要求

### 背景

1. 了解标志寄存器；
2. 了解中断服务程序的调用过程，中断号和中断向量在实模式下的对应关系；
3. 了解重写中断服务程序的基本流程；
4. 理解一次计算，硬件会同时根据运算结果置进位/借位标志 CF（无符号数）和溢出标志 OF（有符号数），当 OF 被置 1 表示运算结果错误；
5. 计算时发生“除零中断”和“溢出中断”异常时分析：
   * A）硬件层面的处理；
   * B）操作系统层的处理；
   * C）语言层的处理（比较常见 C、Java 和 Python 等）；
6. C 语言对溢出是 NB（未定义）行为，程序会有一定风险。

### 基本要求

1. C 语言中用内联汇编解决溢出报错；
2. 不用 `JO` 或 `JNO` 逻辑；
3. 要求重写 `INTO`（4 号中断）的中断服务程序。目前 `INTO` 中断服务程序没实际内容，只是一条 `IRET`。

## 二、标志寄存器

8086 的标志寄存器是 16 位，本作业关心其中两位：

| 位 | 名称 | 含义 |
| --- | --- | --- |
| 0 | CF（Carry Flag） | 进位/借位标志，表示**无符号数**运算是否越界 |
| 2 | PF | 奇偶标志 |
| 4 | AF | 辅助进位标志 |
| 6 | ZF | 零标志 |
| 7 | SF | 符号标志（结果最高位） |
| 8 | TF | 单步标志 |
| 9 | IF | 中断允许标志 |
| 10 | DF | 方向标志 |
| 11 | OF（Overflow Flag） | 溢出标志，表示**有符号数**运算是否越界 |

### CF 与 OF 的区别

| 运算 | 结果（16 位） | CF | OF | 解释 |
| --- | --- | --- | --- | --- |
| `0FFFFH + 1` | `0000H` | 1 | 0 | 无符号数 65535+1 超出 16 位，进位；有符号数 −1+1=0，没有溢出 |
| `7FFFH + 1` | `8000H` | 0 | 1 | 无符号数 32767+1=32768，没有进位；有符号数 32767+1 超出 +32767，溢出 |
| `8000H + 0FFFFH` | `7FFFH` | 1 | 1 | 无符号和有符号都越界 |

结论：**同一条 `ADD` 指令会同时设置 CF 和 OF**，判断“结果是否错误”要看数据是有符号还是无符号：

* 无符号数看 CF；
* 有符号数看 OF。

## 三、实模式下的中断与中断向量

### 3.1 中断向量表

实模式下，内存最低的 1KB（`00000H`～`003FFH`）是中断向量表，共 256 个表项，每个表项 4 字节：偏移（2 字节）+ 段地址（2 字节）。

中断号 n 的向量地址为：

```text
向量地址 = n × 4
```

例如：

| 中断号 | 向量地址 | 用途 |
| --- | --- | --- |
| 0 | `0000:0000` | 除法错误（除零） |
| 4 | `0000:0010` | 溢出（`INTO`） |
| 21H | `0000:0084` | DOS 系统调用 |

4 号中断的向量就在 `0000:0010`～`0000:0013`，内容为 4 号中断服务程序的偏移和段地址。

### 3.2 中断的进入与返回

执行 `INT n`（或 `INTO` 且 OF=1）时，硬件自动完成：

```text
① SP ← SP - 2，[SS:SP] ← FLAGS
② 清 IF、TF（屏蔽可屏蔽中断、关闭单步）
③ SP ← SP - 2，[SS:SP] ← CS
④ SP ← SP - 2，[SS:SP] ← IP（返回地址）
⑤ IP ← [n×4]，CS ← [n×4+2]
```

注意压栈顺序：**FLAGS → CS → IP**，所以栈顶是 IP。

中断服务程序末尾的 `IRET` 与 `INT` 相反：

```text
① IP ← [SS:SP]，SP ← SP + 2
② CS ← [SS:SP]，SP ← SP + 2
③ FLAGS ← [SS:SP]，SP ← SP + 2
```

`INTO` 是一条特殊指令：**只有 OF=1 时才产生 4 号中断**，否则相当于空操作。DOS 默认的 4 号中断服务程序通常只有一条 `IRET`，所以默认情况下有符号溢出会被“悄悄忽略”。

## 四、程序实现（`INTO.ASM`）

### 4.1 总体流程

```text
START
  ├─ 用 INT 21H 的 35H 功能保存旧 4 号中断向量
  ├─ 用 INT 21H 的 25H 功能把 4 号向量指向 NEW_INTO
  ├─ 演示无符号进位：FFFFH + 1，输出 CF=1 OF=0
  ├─ 演示有符号溢出：7FFFH + 1，输出 CF=0 OF=1
  ├─ 再次制造 OF=1，执行 INTO，进入 NEW_INTO
  ├─ 返回后输出标志，验证 OF 已被清 0
  └─ 恢复旧 4 号中断向量，结束
```

### 4.2 保存和设置中断向量

```asm
; 取旧向量：ES:BX = 4 号中断向量
MOV AX, 3504H
INT 21H
MOV OLD_OFS, BX
MOV OLD_SEG, ES

; 设置新向量：DS:DX = 新服务程序地址
PUSH DS
MOV AX, CS
MOV DS, AX
MOV DX, OFFSET NEW_INTO
MOV AX, 2504H
INT 21H
POP DS
```

`NEW_INTO` 在代码段，而 `INT 21H` 的 25H 功能要求 `DS:DX` 指向服务程序，所以先把 `DS` 临时改成 `CS`。

### 4.3 不用 JO/JNO 判断 OF

`JO`/`JNO` 直接根据 OF 跳转，但题目要求不使用它们。程序中用 `PUSHF` 把标志寄存器压栈，再 `POP` 到通用寄存器，用 `TEST` 检查第 11 位：

```asm
MOV AX, 7FFFH
ADD AX, 1                       ; OF=1
PUSHF
POP BX                          ; BX = 标志寄存器
TEST BX, 0800H                  ; 检查第 11 位（OF）
JZ   OF_ZERO
MOV  DL, '1'                    ; OF=1
...
```

同理，CF 是第 0 位，用 `TEST BX, 0001H` 检查。

### 4.4 中断服务程序

```asm
NEW_INTO PROC FAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DS
    PUSH ES
    PUSH SI
    PUSH DI
    PUSH BP

    MOV  BP, SP
    ; 9 个寄存器共 18 字节；栈顶之上依次是 IP(2)、CS(2)、FLAGS(2)
    ; 所以 FLAGS 在 [BP+22]，清掉第 11 位 OF
    AND  WORD PTR [BP+22], 0F7FFH

    PUSH CS                         ; 让 DS 指向代码段
    POP  DS
    LEA  DX, MSG_ISR
    MOV  AH, 09H
    INT  21H

    MOV  BYTE PTR CS:[OVF_FLAG], 1

    POP  BP
    POP  DI
    POP  SI
    POP  ES
    POP  DS
    POP  DX
    POP  CX
    POP  BX
    POP  AX
    IRET
NEW_INTO ENDP
```

### 4.5 服务程序中的栈布局

进入 `NEW_INTO` 时（还没执行 `PUSH`）：

```text
SP+0   IP        ← 返回地址
SP+2   CS
SP+4   FLAGS     ← OF 就在这一字中
```

执行 9 次 `PUSH` 后，`SP` 减少 18，`BP = SP`：

```text
[BP+0]  保存的 BP
[BP+2]  保存的 DI
...
[BP+16] 保存的 AX
[BP+18] IP
[BP+20] CS
[BP+22] FLAGS
```

所以 `AND WORD PTR [BP+22], 0F7FFH` 清除的是**将要被 `IRET` 恢复的那份 FLAGS** 中的 OF，而不是当前标志。这一点非常关键：

* 如果直接 `POPF` 或修改当前标志，`IRET` 仍会从栈中恢复原来的 OF=1；
* 只有修改栈中的标志字，才能真正让返回后的 OF=0。

### 4.6 运行结果

```text
INT 4 (INTO) demo
CF is for unsigned carry, OF is for signed overflow.
CF=1  OF=0

7FFFh + 1 = 8000h (signed overflow)
CF=0  OF=1
Now execute INTO ...
INT 4 handler: signed overflow was detected!
Back from INT 4 handler.
CF=0  OF=0
Old INT 4 vector restored. Bye.
```

最后一行 `OF=0` 证明服务程序确实清除了返回标志中的 OF。

## 五、除零中断与溢出中断的层次分析

### 5.1 硬件层

| 异常 | 触发条件 | 硬件动作 |
| --- | --- | --- |
| 除法错误（中断 0） | `DIV`/`IDIV` 的除数为 0，或商超出目标寄存器范围 | 自动压 FLAGS、CS、IP，转入 0 号中断向量 |
| 溢出（中断 4） | 有符号运算结果超出范围，OF=1，且执行 `INTO` | 自动压 FLAGS、CS、IP，转入 4 号中断向量 |

硬件只负责“置标志”和“按向量跳转”，**是否处理、如何处理由服务程序决定**。如果向量指向的只是一条 `IRET`，异常就被忽略。

### 5.2 操作系统层

* **DOS（实模式）**：0 号中断的默认服务程序会输出 `Divide overflow` 并终止程序；4 号中断默认只有 `IRET`，溢出不会报错。DOS 不提供进程隔离，服务程序可以直接改中断向量。
* **现代操作系统（保护模式）**：除法错误对应 `#DE` 异常，溢出对应 `#OF` 异常（`INTO` 在 64 位模式下不可用），内核会向当前进程发送信号（如 Linux 的 `SIGFPE`），默认行为是终止进程并可能生成 core dump。
* 操作系统还负责保存/恢复中断现场、切换栈、权限检查等，应用程序通常不能直接改中断向量，而要通过系统调用注册信号处理函数。

### 5.3 语言层

| 语言 | 有符号整数溢出 | 除零 |
| --- | --- | --- |
| C/C++ | **未定义行为（UB）**，编译器可以假设不会发生，可能优化掉溢出检查；无符号整数按模 2^n 回绕 | 除零是 UB，通常触发硬件异常，进程崩溃 |
| Java | `int`/`long` 溢出**静默回绕**（补码），不抛异常；`Math.addExact` 可抛出 `ArithmeticException` | 整数除零抛 `ArithmeticException` |
| Python | `int` 是任意精度，**不会溢出**；浮点数溢出可能得到 `inf` 或抛 `OverflowError` | 整数除零抛 `ZeroDivisionError` |
| C# | 默认 `unchecked` 回绕；`checked` 上下文抛 `OverflowException` | 除零抛 `DivideByZeroException` |

C 语言把有符号溢出定为未定义行为，编译器可以据此做激进优化（例如认为 `x+1 > x` 恒成立），所以“溢出后程序还能按预期运行”是不可依赖的。本题用汇编/内联汇编显式检查 OF，就是为了在 C 中安全地发现溢出。

## 六、C 语言中的内联汇编实现（`INTO.C`）

```c
#include <stdio.h>
#include <dos.h>

static int a = 32767;
static int b = 1;
static unsigned int flags;
static int overflow_happened = 0;

void interrupt new_int4(void) {
    overflow_happened = 1;
}

int main(void) {
    void interrupt (*old_handler)(void);

    old_handler = getvect(4);
    setvect(4, new_int4);

    asm mov ax, a
    asm add ax, b          /* 7FFFH + 1 -> OF = 1 */
    asm pushf
    asm pop flags

    if (flags & 0x0800) {           /* 用 TEST 的思路检查 OF */
        printf("OF=1: signed overflow detected (checked by TEST)\n");
    } else {
        printf("OF=0: no signed overflow\n");
    }

    a = 32767;
    b = 1;
    asm mov ax, a
    asm add ax, b
    geninterrupt(4);                /* 等价于 INTO */

    if (overflow_happened) {
        printf("INT 4 handler executed\n");
    }

    asm xor ax, ax                  /* 清 CF、OF */
    setvect(4, old_handler);

    return 0;
}
```

说明：

* `getvect(4)` / `setvect(4, ...)` 是 Turbo C 提供的读写中断向量的库函数，内部就是 `INT 21H` 的 35H/25H 功能；
* `asm pushf` / `asm pop flags` 把标志寄存器取到 C 变量，再用 `flags & 0x0800` 检查 OF，等价于汇编中的 `TEST`，没有使用 `JO`/`JNO`；
* `geninterrupt(4)` 生成 `INT 4` 指令；
* `void interrupt` 让 Turbo C 生成保存现场、`IRET` 返回的中断服务程序框架。

> 该程序需在 Turbo C 2.0（DOS）下编译运行。不同 C 编译器的内联汇编语法不同，GCC 使用 `__asm__`，MSVC 使用 `__asm`。

## 七、学习笔记

这题一开始我有个误解，以为只要加法溢出，CPU 就会自动进 4 号中断。写了半天才发现，`INTO` 得自己执行，而且默认的 INT 4 处理程序只有一条 `IRET`，什么也不做。也就是说，溢出在 8086 上默认是被忽略的，想处理就得自己换向量。这个认识一改，后面的代码才顺起来。

CF 和 OF 也是这题才分清楚。`FFFFH+1` 我一开始觉得肯定溢出，结果 `OF=0`，因为把 `FFFFH` 当有符号数是 `-1`，`-1+1=0` 完全没溢出；`7FFFH+1` 才是真的从 32767 变成 -32768。以前看到“溢出”两个字就只想到进位，没想过还要看有没有符号。

中断服务程序里清 OF 这件事，我绕了最大的弯。想当然地以为在 ISR 里把当前标志位改掉就行，可 `IRET` 恢复的是进入中断时压栈的那份 `FLAGS`，当前标志改了也白改。最后是 `MOV BP,SP` 之后按 `[BP+22]` 找到栈里的标志字，用 `AND` 把第 11 位清掉。为了确认这个偏移，我在纸上把 9 个 `PUSH`、返回地址和 FLAGS 一个个排了一遍，排完才敢下笔。汇编里这种“差两个字节就全错”的地方，真是让人又烦又服气。

## 文件清单

| 文件 | 说明 |
| --- | --- |
| `INTO.ASM` | 重写 4 号中断的汇编程序 |
| `INTO.EXE` | 对应的可执行文件 |
| `INTO.C` | Turbo C 内联汇编版本 |
| `README.md` | 本实验报告 |
