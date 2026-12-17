;==============================================================
; 作业五：递归调用——求第 n 个斐波那契数
;   F(0)=0, F(1)=1, F(n)=F(n-1)+F(n-2)
;   1 <= n <= 100
;
; 说明：
;   F(100) = 354224848179261915075，约 3.5*10^20，超过了 32 位
;   甚至 64 位整数的范围，因此本程序用 12 字节（96 位）多精度整数
;   保存结果，并实现多精度加法与十进制输出。
;
;   递归如果直接展开，F(100) 的调用次数是天文数字；本程序用
;   “记忆化”数组 FIB_TAB 保存已经算过的结果，每个 F(n) 只算一次，
;   既保留了递归结构，又能在有限时间内完成。
;==============================================================
.MODEL SMALL
.STACK 1000h                        ; 4KB 栈：递归深度约 100 层，每层约 16 字节

.DATA
    PROMPT  DB 'Please input n (1-100): $'
    RESULT  DB 0DH, 0AH, 'F(n) = $'
    ERRMSG  DB 0DH, 0AH, 'Input error, try again!', 0DH, 0AH, '$'
    NEWLINE DB 0DH, 0AH, '$'

    ; 101 个结果，每个 12 字节（96 位），小端序：低字在前
    FIB_TAB DW 101*6 DUP(0)
    ; 记忆化标志：DONE[n] = 1 表示 F(n) 已经计算过
    DONE    DB 101 DUP(0)
    ; 输出时使用的临时缓冲区
    TEMPBUF DW 6 DUP(0)

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

INPUT_AGAIN:
    LEA DX, PROMPT
    MOV AH, 09H
    INT 21H

    XOR BX, BX                      ; BX = 输入的数
    XOR CX, CX                      ; 输入位数

READ_CHAR:
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH
    JE  CHECK_INPUT

    CMP AL, '0'
    JB  INPUT_ERROR
    CMP AL, '9'
    JA  INPUT_ERROR

    SUB AL, '0'
    XOR AH, AH
    MOV SI, AX                      ; 当前数字
    MOV AX, BX
    MOV BX, 10
    MUL BX
    ADD AX, SI
    MOV BX, AX
    INC CX
    JMP READ_CHAR

CHECK_INPUT:
    CMP CX, 0
    JE  INPUT_ERROR
    CMP BX, 1
    JL  INPUT_ERROR
    CMP BX, 100
    JG  INPUT_ERROR
    JMP DO_FIB

INPUT_ERROR:
    LEA DX, ERRMSG
    MOV AH, 09H
    INT 21H
    JMP INPUT_AGAIN

DO_FIB:
    PUSH BX                         ; 参数 n 压栈
    CALL FIB                        ; 返回 BX = 结果缓冲区偏移
    ADD  SP, 2                      ; 调用者清理参数

    MOV SI, BX                      ; SI 指向 12 字节结果
    LEA DX, RESULT
    MOV AH, 09H
    INT 21H
    CALL PRINT_BIGNUM               ; 输出多精度十进制数

    LEA DX, NEWLINE
    MOV AH, 09H
    INT 21H

    MOV AX, 4C00H
    INT 21H

;--------------------------------------------------------------
; 过程 FIB：递归计算 F(n)
; 入口：[BP+4] = n（调用者压栈）
; 出口：BX = FIB_TAB 中 F(n) 的偏移地址
; 说明：过程内使用 BX、CX、DX、SI、DI，全部保存和恢复，
;       因此递归调用不会破坏外层的数据
;--------------------------------------------------------------
FIB PROC
    PUSH BP
    MOV  BP, SP
    SUB  SP, 2                      ; [BP-2] 保存 n
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV  AX, [BP+4]
    MOV  [BP-2], AX

    CMP  AX, 0                      ; n = 0 ?
    JNE  CHECK_ONE
    MOV  BX, OFFSET FIB_TAB         ; F(0) 的存放位置
    JMP  FIB_RET

CHECK_ONE:
    CMP  AX, 1                      ; n = 1 ?
    JNE  CHECK_DONE
    MOV  BX, OFFSET FIB_TAB + 12
    MOV  WORD PTR [BX], 1           ; F(1) = 1，其余字节为 0
    JMP  FIB_RET

CHECK_DONE:
    ; 计算 n*12，得到 F(n) 的存放偏移
    MOV  AX, [BP-2]
    MOV  CX, 12
    MUL  CX
    MOV  SI, AX                     ; SI = 目标偏移

    ; 已经计算过就直接返回
    MOV  DI, OFFSET DONE
    ADD  DI, [BP-2]
    CMP  BYTE PTR [DI], 0
    JNE  HAVE_RESULT

    ; ---- 先算 F(n-1)，并把结果复制到 FIB_TAB[n] ----
    MOV  AX, [BP-2]
    DEC  AX
    PUSH AX
    CALL FIB
    ADD  SP, 2                      ; BX = F(n-1) 的偏移

    MOV  DI, OFFSET FIB_TAB
    ADD  DI, SI                     ; DI = 目标
    MOV  CX, 6                      ; 复制 6 个字
COPY_LOOP:
    MOV  AX, [BX]
    MOV  [DI], AX
    ADD  BX, 2
    ADD  DI, 2
    LOOP COPY_LOOP

    ; ---- 再算 F(n-2)，把结果加到 FIB_TAB[n] 上 ----
    MOV  AX, [BP-2]
    SUB  AX, 2
    PUSH AX
    CALL FIB
    ADD  SP, 2                      ; BX = F(n-2) 的偏移

    MOV  DI, OFFSET FIB_TAB
    ADD  DI, SI                     ; DI = 目标
    MOV  CX, 6
    CLC                             ; 多精度加法从最低位开始，先清进位
ADD_LOOP:
    MOV  AX, [BX]
    ADC  [DI], AX                   ; 带进位加
    INC  BX                         ; INC 不影响 CF，不能用 ADD BX,2
    INC  BX
    INC  DI
    INC  DI
    LOOP ADD_LOOP

    ; 设置“已计算”标志
    MOV  DI, OFFSET DONE
    ADD  DI, [BP-2]
    MOV  BYTE PTR [DI], 1

HAVE_RESULT:
    MOV  BX, OFFSET FIB_TAB
    ADD  BX, SI                     ; 返回 F(n) 的偏移
    JMP  FIB_RET

FIB_RET:
    MOV  [BP-2], BX                  ; 暂存返回值（n 已不再使用）
    POP  DI
    POP  SI
    POP  DX
    POP  CX
    POP  BX                          ; 恢复调用者的 BX
    MOV  BX, [BP-2]                  ; 取回返回值
    MOV  SP, BP
    POP  BP
    RET
FIB ENDP

;--------------------------------------------------------------
; 过程 PRINT_BIGNUM：输出 SI 指向的 12 字节无符号整数（十进制）
; 方法：把 12 字节数复制到 TEMPBUF，反复除以 10，余数入栈，
;       最后逆序弹出输出
;--------------------------------------------------------------
PRINT_BIGNUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI
    PUSH SI

    ; 复制到临时缓冲区，避免破坏 FIB_TAB 中的结果
    MOV  DI, OFFSET TEMPBUF
    MOV  CX, 6
COPY_BUF:
    MOV  AX, [SI]
    MOV  [DI], AX
    ADD  SI, 2
    ADD  DI, 2
    LOOP COPY_BUF

    MOV  BX, 10                     ; 除数
    XOR  CX, CX                     ; 十进制位数

DIV_LOOP:
    XOR  DX, DX                     ; 最高字之前的余数为 0
    MOV  DI, 10                     ; 从最高字（第 5 个字）开始

DIV_WORD:
    MOV  AX, TEMPBUF[DI]
    DIV  BX                         ; DX:AX / 10
    MOV  TEMPBUF[DI], AX            ; 商写回
    SUB  DI, 2
    JNS  DIV_WORD                   ; 处理完最低字后 DI = -2，退出

    PUSH DX                         ; 余数（当前最低位十进制数字）
    INC  CX

    ; 判断商是否已经为 0
    MOV  AX, TEMPBUF
    OR   AX, TEMPBUF+2
    OR   AX, TEMPBUF+4
    OR   AX, TEMPBUF+6
    OR   AX, TEMPBUF+8
    OR   AX, TEMPBUF+10
    JNZ  DIV_LOOP

PRINT_DIGITS:
    POP  DX
    ADD  DL, '0'
    MOV  AH, 02H
    INT  21H
    LOOP PRINT_DIGITS

    POP  SI
    POP  DI
    POP  DX
    POP  CX
    POP  BX
    POP  AX
    RET
PRINT_BIGNUM ENDP

END START
