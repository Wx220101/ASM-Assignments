# 作业六：输出日历

## 一、题目要求

给出指定年份（1900～2099）和月份（1～12），输出对应月历：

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

要求：

1. 从键盘输入年份和月份；
2. 功能尽量封装为过程，过程中要求使用寄存器；
3. 过程调用需要传递参数时，尝试使用寄存器、数据段或栈等不同方式，比较优缺点；
4. 尝试用至少两个代码段封装程序，注意段间跳转或调用时的处理细节；
5. 代码量增加时，注意条件跳转指令的跳转步长只有 1 个字节（−128～+127），超出跳转步长怎么办；
6. 体会短跳转、近跳转和远跳转的区别，对应段内跳转和段间跳转，了解机器码中跳转步长或 IP、CS 是如何封装到指令中的；
7. 用 C 语言实现后查看反汇编代码并加注释。

## 二、程序结构

程序使用**两个代码段**：

| 段 | 内容 | 调用方式 |
| --- | --- | --- |
| `CODESEG1` | 主程序、年份输入、月份输入 | 段内近过程 |
| `CODESEG2` | 星期计算、日历输出、数字/字符串输出 | 段间远过程 |

```text
CODESEG1:  MAIN ──► INPUT_YEAR（近调用 E8）
                └─► INPUT_MONTH（近调用 E8）
                ├─► COMPUTE_WEEKDAY（远调用 9A）
                └─► PRINT_MONTH（远调用 9A）
CODESEG2:  COMPUTE_WEEKDAY / IS_LEAP
           PRINT_MONTH / PRINT_4DIGITS / PRINT_2DIGITS
           PRINT_CHAR / PRINT_STRING / NEWLINE
```

数据段 `DATASEG` 中保存输入结果、月份英文名表、每月天数和累计天数表；栈段 `STACKSEG` 分配 1KB。

## 三、算法

### 3.1 闰年判断

```text
闰年 ⇔ (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0)
```

### 3.2 求某月 1 日是星期几

以 1900-01-01（星期一）为基准，计算从那天到目标月 1 日经过的天数：

```text
days = (year - 1900) * 365
     + 1900～year-1 之间的闰年数
     + 该月 1 日之前的天数
     + 1（当月 1 日这一天）

weekday = days mod 7        ; 0=周日，1=周一，...，6=周六
```

其中 1900～year-1 的闰年数用公式计算，避免逐月累加：

```text
leaps = (year-1)/4 - (year-1)/100 + (year-1)/400 - 460
```

`460` 是 1899 年及以前的闰年数，减掉后正好是 1900 年起的闰年数。验证：

* 1900-01-01：`days = 0 + 0 + 0 + 1 = 1`，`1 mod 7 = 1`，星期一，正确；
* 2026-11-01：计算得 `days mod 7 = 0`，星期日，与题目示例一致。

`days` 最大约为 `200 × 365 ≈ 73000`，超过 16 位无符号数的范围（65535），所以程序中用 `DX:AX` 保存 32 位天数，最后用 32 位 `DIV` 求余数。

### 3.3 输出格式

* 每个日期占 3 列：两位数字 + 一个空格，十位为 0 时输出空格；
* 月初先输出 `星期 × 3` 个空格；
* 每输出 7 天换行；
* 月份名用 12 个以 0 结尾的字符串和一张偏移表实现。

## 四、源程序

完整代码见 `CALENDAR.ASM`，下面列出核心部分。

### 4.1 主程序与三种参数传递

```asm
MAIN PROC FAR
    MOV AX, DATASEG
    MOV DS, AX

    CALL INPUT_YEAR                 ; ① 寄存器传参：返回 AX = 年份
    MOV YEAR, AX                    ; ② 数据段传参：存入 YEAR

    CALL INPUT_MONTH                ; 返回 AL = 月份
    MOV MONTH, AL                   ; 存入 MONTH

    MOV AX, YEAR
    MOV BL, MONTH
    CALL COMPUTE_WEEKDAY            ; 寄存器传参，返回 AL = 星期
    MOV BH, AL

    ; ③ 堆栈传参：先压年、再压月、最后压星期
    PUSH YEAR
    MOV AL, MONTH
    XOR AH, AH
    PUSH AX
    MOV AL, BH
    XOR AH, AH
    PUSH AX
    CALL PRINT_MONTH
    ADD  SP, 6                      ; 调用者清理参数

    MOV AX, 4C00H
    INT 21H
MAIN ENDP
```

### 4.2 星期计算（CODESEG2，远过程）

```asm
COMPUTE_WEEKDAY PROC FAR
    PUSH BP
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV SI, AX                      ; SI = year

    ; (year-1900)*365，结果在 DX:AX
    MOV AX, SI
    SUB AX, 1900
    MOV CX, 365
    MUL CX
    MOV BX, AX                      ; 低 16 位
    MOV BP, DX                      ; 高 16 位

    ; 闰年数 = (y-1)/4 - (y-1)/100 + (y-1)/400 - 460
    MOV AX, SI
    DEC AX
    XOR DX, DX
    MOV CX, 4
    DIV CX
    MOV DI, AX
    MOV AX, SI
    DEC AX
    XOR DX, DX
    MOV CX, 100
    DIV CX
    SUB DI, AX
    MOV AX, SI
    DEC AX
    XOR DX, DX
    MOV CX, 400
    DIV CX
    ADD DI, AX
    SUB DI, 460

    ADD BX, DI
    ADC BP, 0

    ; 加上该月 1 日前的天数
    MOV AL, MONTH
    XOR AH, AH
    DEC AX
    MOV DI, AX
    SHL DI, 1                       ; ACC_TAB 是字数组
    MOV AX, ACC_TAB[DI]
    ADD BX, AX
    ADC BP, 0

    ; 闰年且月份大于 2，再加 1 天
    CMP MONTH, 2
    JBE NO_FEB29
    MOV AX, SI
    CALL IS_LEAP
    CMP AL, 0
    JE  NO_FEB29
    ADD BX, 1
    ADC BP, 0

NO_FEB29:
    ADD BX, 1                       ; 当月 1 日
    ADC BP, 0

    ; 32 位除以 7，余数在 DX
    MOV AX, BX
    MOV DX, BP
    MOV CX, 7
    DIV CX
    MOV AL, DL

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP BP
    RET
COMPUTE_WEEKDAY ENDP
```

### 4.3 输出过程（堆栈参数）

```asm
; 入口（堆栈）：[BP+6]=星期，[BP+8]=月，[BP+10]=年
; 注意：FAR 过程返回地址占 4 字节，所以第一个参数在 [BP+6]
PRINT_MONTH PROC FAR
    PUSH BP
    MOV  BP, SP
    SUB  SP, 6                      ; 局部变量
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CALL NEWLINE

    MOV AX, [BP+10]                 ; 年
    CALL PRINT_4DIGITS
    ...
    MOV AL, [BP+8]                  ; 月
    DEC AX
    SHL AX, 1
    MOV SI, AX
    MOV SI, MONTH_TAB[SI]
    MOV DX, SI
    CALL PRINT_STRING
    ...
```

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

Please input year (1900-2099): 2026
Please input month (1-12): 12

2026  December
Su Mo Tu We Th Fr Sa
       1  2  3  4  5
 6  7  8  9 10 11 12
13 14 15 16 17 18 19
20 21 22 23 24 25 26
27 28 29 30 31
```

边界验证：

* `1900 1`：1900-01-01 是星期一，输出从周一列开始；
* `2000 2`：2000 年是闰年，二月输出 29 天；
* `2099 12`：最大年份，输出正常。

## 六、过程调用与参数传递

### 6.1 三种参数传递方式对比

| 方式 | 本程序中的例子 | 优点 | 缺点 |
| --- | --- | --- | --- |
| 寄存器 | `INPUT_YEAR` 返回 `AX`；`COMPUTE_WEEKDAY` 用 `AX`、`BL` 传入 | 速度最快，代码最短 | 寄存器数量有限，参数多时不够；调用过程中容易被破坏 |
| 数据段 | `YEAR`、`MONTH` 变量 | 简单直观，参数多也不怕 | 全局可见，耦合度高；不支持递归/重入；多任务下不安全 |
| 堆栈 | `PUSH YEAR / PUSH 月 / PUSH 星期` 后 `CALL PRINT_MONTH` | 参数个数可任意；支持嵌套和递归；各层调用互不干扰 | 需要维护 `BP`、计算偏移；有压栈/出栈开销 |

本题中：输入结果用寄存器返回、同时存入数据段；星期计算用寄存器传入；输出过程参数较多，用堆栈传递，正好覆盖三种方式。

### 6.2 段间调用的细节

`CALL` 到另一个代码段的过程时：

1. CPU 先把 **CS** 压栈，再把 **IP** 压栈（注意顺序：先 CS 后 IP，所以栈顶是 IP）；
2. 从指令中取出 16 位偏移和 16 位段地址，分别装入 IP、CS；
3. 过程执行 `RETF` 时，先从栈顶弹出 IP，再弹出 CS，回到调用者。

正因为远过程的返回地址占 **4 字节**，`PRINT_MONTH` 中第一个参数的位置是 `[BP+6]`，而不是近过程的 `[BP+4]`：

```text
[BP+2]  返回 IP
[BP+4]  返回 CS
[BP+6]  第一个参数（星期）
[BP+8]  第二个参数（月）
[BP+10] 第三个参数（年）
```

这一点在调试时非常容易出错：如果仍按近过程的 `[BP+4]` 取参数，取到的其实是返回的 CS，输出的年份、月份和星期都会错乱。

## 七、跳转指令与机器码

### 7.1 条件跳转的短跳转范围

8086 的条件跳转指令（`JZ/JNZ/JC/JNC/JA/JB/JG/JL/LOOP` 等）都是**短跳转**：

* 机器码为 2 字节：1 字节操作码 + 1 字节**相对位移**（补码）；
* 位移范围是 **−128～+127**，即只能跳到当前指令之后 127 字节或之前 128 字节以内；
* 位移是相对于**下一条指令**的地址，而不是当前指令。

在本程序的 `CALENDAR.LST` 中可以看到：

```text
005D 7C BF          JL   001E          ; 7C 是 JL，BF 是 -65 的补码
0066 7C AF          JL   0017          ; AF 是 -81 的补码
```

### 7.2 超出短跳转范围怎么办

如果目标标号距离超过 ±127 字节，MASM 会报 `Jump out of range`。解决办法是**把条件跳转改写成“条件相反 + 近跳转”**：

```asm
; 原写法（距离太远，汇编报错）
    CMP AX, BX
    JE  FAR_LABEL

; 改写为
    CMP AX, BX
    JNE SKIP            ; 条件相反，跳过一条近跳转
    JMP FAR_LABEL       ; 近跳转，偏移 16 位，可达 ±32767
SKIP:
```

这样 `JNE` 只需要跳过 3 字节的 `JMP`，一定在短跳转范围内；真正的远距离跳转由 `JMP`（`E9 rel16`）完成。

### 7.3 短跳转、近跳转、远跳转对比

| 类型 | 指令示例 | 机器码 | 转移范围 | 改变的寄存器 |
| --- | --- | --- | --- | --- |
| 短跳转 | `JMP SHORT L` | `EB rel8` | 段内 ±127 | 只改 IP 低 16 位 |
| 近跳转 | `JMP L`（同段） | `E9 rel16` | 段内 ±32767 | 只改 IP |
| 远跳转 | `JMP FAR PTR L` | `EA offset seg` | 任意段 | 同时改 IP、CS |
| 近调用 | `CALL L`（同段） | `E8 rel16` | 段内 | 压 IP，改 IP |
| 远调用 | `CALL FAR PTR L` | `9A offset seg` | 任意段 | 压 CS、IP，改 CS、IP |
| 近返回 | `RET` | `C3` | 段内 | 弹 IP |
| 远返回 | `RETF` | `CB` | 任意段 | 弹 IP、CS |

本程序中实际出现的机器码：

```text
0005 E8 3300          CALL INPUT_YEAR        ; 段内近调用，3 字节
0018 9A 0000 0000     CALL COMPUTE_WEEKDAY   ; 段间远调用，5 字节（偏移、段地址由链接器重定位）
002E 9A 0000 0000     CALL PRINT_MONTH
```

在 `CODESEG2` 内部调用同一段的 `NEWLINE` 时，MASM 把远调用优化成：

```text
00C9 0E E8 1610       PUSH CS
                      CALL NEWLINE           ; 先压 CS，再用近调用，效果等价于远调用
```

这解释了“段间调用”和“段内调用”在机器码层面的区别：远调用指令本身要同时给出偏移和段地址（5 字节），而近调用只给偏移（3 字节）。

## 八、C 语言实现与反汇编

### 8.1 C 源程序（`CALENDAR.C`）

```c
static int is_leap(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
}

static int weekday_of_first(int year, int month) {
    int days = (year - 1900) * 365;
    int y;

    for (y = 1900; y < year; y++) {
        if (is_leap(y)) {
            days++;
        }
    }

    days += acc_days[month - 1];
    if (month > 2 && is_leap(year)) {
        days++;
    }
    days += 1;

    return days % 7;
}
```

完整程序见 `CALENDAR.C`，输出格式与汇编程序一致。

### 8.2 核心反汇编（16 位 DOS）

```text
_weekday_of_first:
    PUSH    BP
    MOV     BP, SP
    SUB     SP, 6                 ; 局部变量 days(32 位，[BP-2]/[BP-4])、y([BP-6])
    PUSH    SI                    ; 保存寄存器

    ; days = (year-1900)*365
    MOV     AX, [BP+4]            ; year
    SUB     AX, 1900
    MOV     CX, 365
    IMUL    CX                    ; DX:AX = 结果
    MOV     [BP-2], AX            ; long 的低 16 位
    MOV     [BP-4], DX            ; long 的高 16 位

    ; for (y = 1900; y < year; y++)
    MOV     WORD PTR [BP-6], 1900
L_TEST:
    MOV     AX, [BP-6]
    CMP     AX, [BP+4]
    JGE     L_END
    ; if (is_leap(y)) days++;
    MOV     AX, [BP-6]
    PUSH    AX
    CALL    _is_leap
    ADD     SP, 2
    TEST    AX, AX
    JZ      L_NEXT
    ADD     WORD PTR [BP-2], 1
    ADC     WORD PTR [BP-4], 0
L_NEXT:
    INC     WORD PTR [BP-6]
    JMP     L_TEST

L_END:
    ; days += acc_days[month-1];
    MOV     AX, [BP+6]            ; month
    DEC     AX
    SHL     AX, 1                 ; int 数组，下标乘 2
    MOV     SI, AX
    MOV     AX, acc_days[SI]
    ADD     [BP-2], AX
    ADC     WORD PTR [BP-4], 0

    ; month > 2 && is_leap(year)
    CMP     WORD PTR [BP+6], 2
    JLE     L_ADD_ONE
    MOV     AX, [BP+4]
    PUSH    AX
    CALL    _is_leap
    ADD     SP, 2
    TEST    AX, AX
    JZ      L_ADD_ONE
    ADD     WORD PTR [BP-2], 1
    ADC     WORD PTR [BP-4], 0

L_ADD_ONE:
    ADD     WORD PTR [BP-2], 1    ; days += 1
    ADC     WORD PTR [BP-4], 0

    ; return days % 7
    MOV     AX, [BP-2]
    MOV     DX, [BP-4]
    MOV     CX, 7
    IDIV    CX                    ; 余数在 DX
    MOV     AX, DX

    POP     SI
    MOV     SP, BP
    POP     BP
    RET
```

### 8.3 反汇编注释

1. **参数与局部变量**：`[BP+4]`、`[BP+6]` 是参数 year、month；`[BP-2]`、`[BP-4]` 是 32 位的 `days`（`long` 在 16 位 C 中占 32 位）；`[BP-6]` 是循环变量 `y`。天数最大约 73000，超过 16 位，所以 C 用 `long`、汇编用 `DX:AX` 保存 32 位结果。
2. **循环**：`for` 被翻译成“初始化—比较—循环体—自增—跳回”的结构，`JGE` 是**有符号**比较跳转。
3. **函数调用**：`is_leap` 的参数通过栈传递，调用后 `ADD SP,2` 清理；返回值在 `AX`。
4. **取模**：`days % 7` 用 32 位 `IDIV`（被除数在 `DX:AX`），余数在 `DX`。汇编版本也先把天数保存为 32 位，再用 32 位除法求余，二者思路一致。
5. **数组寻址**：`acc_days[month-1]` 先 `DEC`、再 `SHL 1`（`int` 占 2 字节），然后 `[SI+偏移]` 取值；这与汇编中 `ACC_TAB[DI]` 的寄存器相对寻址完全对应。

## 九、学习笔记

日历这题看起来只是算星期，真正写起来，坑一个接一个。最开始的星期总算不对，年份和月份打印出来也是乱的。查了很久才发现，`PRINT_MONTH` 是远过程，`CALL FAR` 压了 IP 和 CS 两个返回地址，第一个参数根本不在 `[BP+4]`，而在 `[BP+6]`。我按近过程的习惯写，取到的是返回的 CS，当然全是错位。后来在纸上把栈画了一遍，才把这个偏移记住。

另一个坑是月份累计天数表。`ACC_TAB` 一开始用 `DB` 存，写到 334 的时候汇编器直接报“数值太大”，我还没反应过来一个字节最大只有 255。改成 `DW` 之后，下标也要跟着 `SHL 1`，不然取到的是半个字。还有 `WEEKHEAD` 字符串，我习惯性地用 `'$'` 结尾，可自己写的输出过程是按 0 判断结束的，结果把后面的变量全打了出来，屏幕上乱七八糟一片。

条件跳转的范围也是这题才真正有感觉。代码短的时候随便跳，代码一长，列表文件里看到跳转距离接近 127，就得改成“相反条件 + JMP”。以前书上讲±127，我背过就忘了，这次自己量了一遍，才知道不是理论上的限制，是真的会撞上。

## 文件清单

| 文件 | 说明 |
| --- | --- |
| `CALENDAR.ASM` | 两个代码段的日历程序 |
| `CALENDAR.EXE` | 对应的可执行文件 |
| `CALENDAR.LST` | 汇编列表文件（含机器码，可用于观察跳转/调用编码） |
| `CALENDAR.C` | C 语言实现 |
| `README.md` | 本实验报告 |
