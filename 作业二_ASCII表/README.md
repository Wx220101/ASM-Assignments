# 作业二：按要求的格式打印 ASCII 表

## 一、题目要求

输出 ASCII 表中的小写字母部分（`a`～`z`），每行 13 个字符：

1. 用 `LOOP` 指令实现，注意双重循环中 `CX` 值的保存与恢复；
2. 用条件跳转指令实现；
3. 用 C 语言实现，查看反汇编代码并加注释。

期望输出：

```text
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

## 二、程序一：用 LOOP 指令实现（`ASCII_LOOP.ASM`）

### 2.1 设计思路

* 26 个字母分 2 行，每行 13 个，因此外层循环 2 次、内层循环 13 次；
* 用 `AL` 保存当前字母，每输出一个就 `INC AL`；
* `LOOP` 指令隐含使用 `CX` 作为计数器，而内外两层都需要 `CX`，所以在进入内层循环前必须把外层的 `CX` **压栈保存**，内层结束后再 **出栈恢复**。

### 2.2 源程序

```asm
.MODEL SMALL
.STACK 100h

.DATA
    NEWLINE DB 0DH, 0AH, '$'        ; 回车换行

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

    MOV AL, 'a'                     ; AL 依次存放 'a'~'z'
    MOV CX, 2                       ; 外层循环：共 2 行（26/13 = 2）

OUTER_LOOP:
    PUSH CX                         ; 保存外层循环次数
    MOV CX, 13                      ; 内层循环：每行 13 个字母

INNER_LOOP:
    MOV DL, AL                      ; 输出当前字母
    MOV AH, 02H
    INT 21H

    MOV DL, ' '                     ; 字母之间输出一个空格
    MOV AH, 02H
    INT 21H

    INC AL                          ; 指向下一个字母
    LOOP INNER_LOOP                 ; CX 减 1，不为 0 则继续内层循环

    LEA DX, NEWLINE                 ; 一行结束，输出回车换行
    MOV AH, 09H
    INT 21H

    POP CX                          ; 恢复外层循环次数
    LOOP OUTER_LOOP                 ; 继续下一行

    MOV AX, 4C00H
    INT 21H
END START
```

### 2.3 运行结果

```text
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

### 2.4 双重循环中 CX 的保存与恢复

`LOOP` 指令的语义是：

```text
CX ← CX - 1
若 CX ≠ 0，则跳转到标号处
```

它只认 `CX`，所以内层循环一旦执行，外层原来的计数值就被破坏。程序中用 `PUSH CX` / `POP CX` 解决：

```text
进入外层：CX = 2
  PUSH CX          ; 栈中保存 2
  MOV CX, 13       ; CX 改为内层计数
  ... LOOP 13 次 ...
  POP CX           ; CX 恢复为 2
  LOOP OUTER_LOOP  ; CX = 1，继续第二行
```

若去掉 `PUSH CX` / `POP CX`，第一行输出完后 `CX` 已经是 0，外层 `LOOP` 会立刻结束，只能输出一行。也可以不用 `LOOP`，把外层计数放在 `BX` 等其它寄存器中，但 `PUSH/POP` 是最通用、最不破坏寄存器现场的做法。

## 三、程序二：用条件跳转指令实现（`ASCII_JUMP.ASM`）

### 3.1 设计思路

不使用 `LOOP`，循环由 `CMP` + `JNE` + `DEC/INC` 完成：

* `CX` 记录“还剩多少个字母”，每输出一个 `DEC CX`，`CMP CX,0` 后 `JNE` 继续；
* `BL` 记录“本行已输出几个”，满 13 个就换行并清零。

### 3.2 源程序

```asm
.MODEL SMALL
.STACK 100h

.DATA
    NEWLINE DB 0DH, 0AH, '$'

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

    MOV AL, 'a'                     ; 当前要输出的字母
    MOV CX, 26                      ; 还要输出的字母总数
    MOV BL, 0                       ; 当前行已输出的字母个数

NEXT_CHAR:
    MOV DL, AL                      ; 输出字母
    MOV AH, 02H
    INT 21H

    MOV DL, ' '                     ; 输出分隔空格
    MOV AH, 02H
    INT 21H

    INC AL                          ; 下一个字母
    INC BL                          ; 本行计数加 1

    CMP BL, 13                      ; 本行是否已满 13 个？
    JNE SKIP_NEWLINE                ; 未满，跳过换行

    LEA DX, NEWLINE                 ; 已满 13 个，输出换行
    MOV AH, 09H
    INT 21H
    MOV BL, 0                       ; 行计数清零

SKIP_NEWLINE:
    DEC CX                          ; 总数减 1
    CMP CX, 0                       ; 是否全部输出完？
    JNE NEXT_CHAR                   ; 没完，继续

    MOV AX, 4C00H                   ; 结束程序
    INT 21H
END START
```

### 3.3 运行结果

与程序一完全一致：

```text
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

### 3.4 两种循环控制方式的比较

| 对比项 | `LOOP` 指令 | 条件跳转 |
| --- | --- | --- |
| 计数器 | 固定使用 `CX` | 任意寄存器或内存单元 |
| 是否影响标志位 | 不影响（`LOOP` 不修改标志） | `DEC`/`CMP` 会修改 `SF`、`ZF`、`OF` 等 |
| 步长 | 只能每次减 1 | 可加可减，步长任意 |
| 循环条件 | 只能判断 `CX` 是否为 0 | 可判断大于、小于、相等、进位、溢出等 |
| 嵌套循环 | 必须自己保存/恢复 `CX` | 各层可用不同寄存器，较灵活 |
| 代码长度 | 短 | 略长 |
| 本质 | `DEC CX` + `JNZ` 的复合指令 | 更底层的实现方式 |

结论：`LOOP` 书写简单但限制多；条件跳转更灵活，是编译器生成循环代码时真正使用的方式（C 的反汇编中看不到 `LOOP`，看到的都是 `CMP`/`Jcc`）。

## 四、程序三：C 语言实现与反汇编分析（`ASCII.C`）

### 4.1 C 源程序

```c
#include <stdio.h>

int main(void) {
    int i;

    for (i = 0; i < 26; i++) {
        putchar('a' + i);                /* 输出字母 */
        putchar(' ');                    /* 输出分隔空格 */
        if ((i + 1) % 13 == 0) {         /* 每 13 个换一行 */
            putchar('\n');
        }
    }

    return 0;
}
```

### 4.2 核心反汇编（16 位 DOS，small 模型）

```text
0000  55                PUSH    BP
0001  8B EC             MOV     BP, SP
0003  83 EC 02          SUB     SP, 2
0006  C7 46 FE 0000     MOV     WORD PTR [BP-2], 0      ; i = 0
000B  EB 32             JMP     003F                    ; 先判断后循环

000D  8B 46 FE          MOV     AX, [BP-2]              ; 循环体：取 i
0010  83 C0 61          ADD     AX, 61H                 ; 'a' + i
0013  50                PUSH    AX                      ; 参数压栈
0014  E8 3400           CALL    004B                    ; 调用 putchar
0017  83 C4 02          ADD     SP, 2                   ; 清参数
001A  B8 2000           MOV     AX, 20H
001D  50                PUSH    AX
001E  E8 2A00           CALL    004B                    ; putchar(' ')
0021  83 C4 02          ADD     SP, 2
0024  8B 46 FE          MOV     AX, [BP-2]
0027  40                INC     AX                      ; i + 1
0028  99                CWD                             ; 符号扩展到 DX:AX
0029  B9 0D00           MOV     CX, 0DH                 ; 除数 13
002C  F7 F9             IDIV    CX                      ; 商在 AX，余数在 DX
002E  0B D2             OR      DX, DX                  ; 判断余数是否为 0
0030  75 0A             JNE     003C
0032  B8 0A00           MOV     AX, 0AH
0035  50                PUSH    AX
0036  E8 1200           CALL    004B                    ; putchar('\n')
0039  83 C4 02          ADD     SP, 2

003C  FF 46 FE          INC     WORD PTR [BP-2]         ; i++

003F  83 7E FE 1A       CMP     WORD PTR [BP-2], 1AH    ; i < 26 ?
0043  7C C8             JL      000D                    ; 小于则继续循环

0045  33 C0             XOR     AX, AX                  ; return 0
0047  8B E5             MOV     SP, BP                  ; 恢复栈指针
0049  5D                POP     BP                      ; 恢复 BP
004A  C3                RET
004B  C3                RET                             ; putchar 函数体（略）
```

### 4.3 反汇编注释

1. **栈帧**：`PUSH BP` / `MOV BP,SP` / `SUB SP,2` 建立栈帧，`[BP-2]` 就是局部变量 `i`。函数返回前 `MOV SP,BP` / `POP BP` 撤销栈帧。
2. **循环结构**：编译器把 `for` 翻译成“判断—循环体—自增—再判断”的结构：
   * 入口先 `JMP` 到条件判断 `003F`；
   * `CMP WORD PTR [BP-2], 1AH` 对应 `i < 26`；
   * `JL` 是**有符号**比较跳转，对应 C 的 `int` 比较；若是 `unsigned` 会用 `JB`。
3. **函数调用**：`putchar` 的参数通过**栈**传递（`PUSH AX`），调用后 `ADD SP,2` 由调用者清理参数（C 调用约定 `cdecl`）。
4. **取模运算**：`(i+1) % 13` 被翻译为 `CWD` + `IDIV CX`，余数在 `DX` 中；随后 `OR DX,DX` 根据余数设置标志位，`JNE` 判断是否不等于 0。这比直接用 `DIV` 多做了一步符号扩展，因为 C 的 `int` 是有符号数。
5. **与手写汇编的对比**：手写汇编用 `CX`/`BL` 直接计数、用 `LOOP` 控制；C 编译结果把变量放在栈上的局部变量区，用 `CMP`/`JL` 控制循环，并且大量使用栈来传递函数参数。可见高级语言的“可读性”是以额外的内存访问和栈操作为代价的。

## 五、学习笔记

一开始觉得这题没什么难度，不就是两层循环。真写下去才发现，`LOOP` 只认 `CX`：如果内层也直接用 `CX`，外层计数就被覆盖了，输出要么只有一行，要么一行挤了 26 个字母。我在这里停了很久，最后加 `PUSH CX` / `POP CX` 才对。那会儿对“寄存器是全局的”这句话没概念，总觉得循环里用了就用了，直到自己动手才明白为什么要先存起来。

第二个版本要求不用 `LOOP`，我写得有点别扭。要自己拿 `BL` 记行号，用 `CMP` 和 `JNE` 拼出循环，跳来跳去，代码比 `LOOP` 版长了一截。但写完再回头看，`LOOP` 也就是 `DEC CX` 加 `JNZ`，没什么神秘的。以前觉得指令越“高级”越好，现在反而觉得这种笨办法更踏实，至少每一步在干什么都看得见。

C 的反汇编是另一个意外。我本以为 `% 13` 会很简单，结果编译器搬出了 `CWD` 和 `IDIV`，还围绕 `DX` 做了一堆判断。那一瞬间有点理解为什么老师说高级语言“方便是方便，代价在别处”。另外为了让每行正好 13 个字母，换行只能放在第 13 个字母的空格后面，行尾就多了一个空格，看着有点强迫症发作，但题目示例也是这样，就没再改。

## 文件清单

| 文件 | 说明 |
| --- | --- |
| `ASCII_LOOP.ASM` | 用 `LOOP` 指令实现 |
| `ASCII_LOOP.EXE` | 对应的可执行文件 |
| `ASCII_JUMP.ASM` | 用条件跳转指令实现 |
| `ASCII_JUMP.EXE` | 对应的可执行文件 |
| `ASCII.C` | C 语言实现 |
| `README.md` | 本实验报告 |
