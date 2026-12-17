;==============================================================
; 作业三（2）：从键盘输入 n（1~100），求 1 + 2 + ... + n
; 并按十进制输出结果
; 使用 INT 21H 的 01H（输入字符）、02H（输出字符）、09H（输出字符串）
;==============================================================
.MODEL SMALL
.STACK 100h

.DATA
    PROMPT  DB 'Please input n (1-100): $'
    RESULT  DB 0DH, 0AH, '1+2+...+n = $'
    ERRMSG  DB 0DH, 0AH, 'Input error, try again!', 0DH, 0AH, '$'
    NEWLINE DB 0DH, 0AH, '$'

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

INPUT_AGAIN:
    LEA DX, PROMPT                  ; 输出提示
    MOV AH, 09H
    INT 21H

    XOR BX, BX                      ; BX 存放输入的数
    XOR CX, CX                      ; CX 记录输入位数

READ_CHAR:
    MOV AH, 01H                     ; 读一个字符到 AL（带回显）
    INT 21H
    CMP AL, 0DH                     ; 回车表示输入结束
    JE  CHECK_INPUT

    CMP AL, '0'                     ; 非数字字符按输入错误处理
    JB  INPUT_ERROR
    CMP AL, '9'
    JA  INPUT_ERROR

    SUB AL, '0'                     ; ASCII -> 数字
    XOR AH, AH
    MOV SI, AX                      ; SI = 当前数字
    MOV AX, BX
    MOV BX, 10
    MUL BX                          ; AX = 原数 * 10
    ADD AX, SI                      ; 加上当前数字
    MOV BX, AX                      ; 存回 BX
    INC CX
    JMP READ_CHAR

CHECK_INPUT:
    CMP CX, 0                       ; 一个数字都没输入
    JE  INPUT_ERROR
    CMP BX, 1                       ; 小于 1
    JL  INPUT_ERROR
    CMP BX, 100                     ; 大于 100
    JG  INPUT_ERROR
    JMP DO_SUM

INPUT_ERROR:
    LEA DX, ERRMSG
    MOV AH, 09H
    INT 21H
    JMP INPUT_AGAIN

DO_SUM:
    MOV CX, BX                      ; 循环次数 = n
    XOR AX, AX                      ; AX = 累加和

SUM_LOOP:
    ADD AX, CX
    LOOP SUM_LOOP                   ; n + (n-1) + ... + 1

    PUSH AX                         ; 保存结果（同时演示栈的使用）

    LEA DX, RESULT
    MOV AH, 09H
    INT 21H

    POP AX                          ; 取回结果
    CALL PRINT_DEC                  ; 十进制输出

    LEA DX, NEWLINE
    MOV AH, 09H
    INT 21H

    MOV AX, 4C00H
    INT 21H

;--------------------------------------------------------------
; 过程 PRINT_DEC：把 AX 中的无符号数按十进制输出
;--------------------------------------------------------------
PRINT_DEC PROC
    PUSH BX
    PUSH CX
    PUSH DX

    MOV CX, 0
    MOV BX, 10

CONVERT_LOOP:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE CONVERT_LOOP

PRINT_LOOP:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PRINT_LOOP

    POP DX
    POP CX
    POP BX
    RET
PRINT_DEC ENDP

END START
