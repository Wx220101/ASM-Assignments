;==============================================================
; DISPLAY.ASM：显示模块
;   PRINT_MONTH：远过程，输出整个月历
;   参数通过堆栈传递，内部用宏完成换行和单字符输出
;==============================================================
EXTRN MONTH_TAB:WORD, DAYS_TAB:BYTE, WEEKHEAD:BYTE
EXTRN IS_LEAP:FAR

PUBLIC PRINT_MONTH

INCLUDE MACRO.INC

DATASEG SEGMENT PUBLIC 'DATA'
DATASEG ENDS

DISPCODE SEGMENT PARA PUBLIC 'CODE3'
    ASSUME CS:DISPCODE, DS:DATASEG

;--------------------------------------------------------------
; PRINT_MONTH
; 入口（堆栈）：[BP+6]=星期，[BP+8]=月，[BP+10]=年
; FAR 过程返回地址占 4 字节，所以第一个参数在 [BP+6]
;--------------------------------------------------------------
PRINT_MONTH PROC FAR
    PUSH BP
    MOV  BP, SP
    SUB  SP, 6                      ; [BP-2]天数，[BP-4]日，[BP-6]列
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    NEWLINE

    ; 年份
    MOV AX, [BP+10]
    CALL PRINT_4DIGITS

    PUTCH ' '
    PUTCH ' '

    ; 月份英文名
    MOV AL, [BP+8]
    XOR AH, AH
    DEC AX
    SHL AX, 1
    MOV SI, AX
    MOV SI, MONTH_TAB[SI]
    MOV DX, SI
    CALL PRINT_STRING0

    NEWLINE
    MOV DX, OFFSET WEEKHEAD
    CALL PRINT_STRING0

    ; 月初空格：星期 * 3
    MOV AL, [BP+6]
    XOR AH, AH
    MOV CX, AX
    CMP CX, 0
    JE  NO_LEADING
    MOV DX, 3
    MUL DX
    MOV CX, AX
LEAD_LOOP:
    PUTCH ' '
    LOOP LEAD_LOOP

NO_LEADING:
    ; 本月天数
    MOV AL, [BP+8]
    XOR AH, AH
    DEC AX
    MOV DI, AX
    MOV AL, DAYS_TAB[DI]
    XOR AH, AH
    MOV [BP-2], AX

    CMP WORD PTR [BP+8], 2
    JNE DAYS_READY
    MOV AX, [BP+10]
    CALL IS_LEAP
    CMP AL, 0
    JE  DAYS_READY
    MOV WORD PTR [BP-2], 29

DAYS_READY:
    MOV WORD PTR [BP-4], 1
    MOV AL, [BP+6]
    XOR AH, AH
    MOV [BP-6], AX

DAY_LOOP:
    MOV AX, [BP-4]
    CMP AX, [BP-2]
    JA  DAYS_END

    CALL PRINT_2DIGITS
    PUTCH ' '

    INC WORD PTR [BP-6]
    CMP WORD PTR [BP-6], 7
    JNE NEXT_DAY
    NEWLINE
    MOV WORD PTR [BP-6], 0

NEXT_DAY:
    INC WORD PTR [BP-4]
    JMP DAY_LOOP

DAYS_END:
    NEWLINE

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    MOV SP, BP
    POP BP
    RET
PRINT_MONTH ENDP

;--------------------------------------------------------------
; PRINT_4DIGITS：输出 AX 中 4 位十进制数
;--------------------------------------------------------------
PRINT_4DIGITS PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV CX, 4
    MOV BX, 10
P4_CONVERT:
    XOR DX, DX
    DIV BX
    PUSH DX
    LOOP P4_CONVERT

    MOV CX, 4
P4_PRINT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP P4_PRINT

    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_4DIGITS ENDP

;--------------------------------------------------------------
; PRINT_2DIGITS：输出 AX 中 2 位十进制数
;--------------------------------------------------------------
PRINT_2DIGITS PROC
    PUSH AX
    PUSH BX
    PUSH DX

    MOV BX, 10
    DIV BL
    MOV BL, AH

    MOV DL, AL
    ADD DL, '0'
    CMP AL, 0
    JNE P2_TENS
    MOV DL, ' '
P2_TENS:
    MOV AH, 02H
    INT 21H

    MOV DL, BL
    ADD DL, '0'
    MOV AH, 02H
    INT 21H

    POP DX
    POP BX
    POP AX
    RET
PRINT_2DIGITS ENDP

;--------------------------------------------------------------
; PRINT_STRING0：输出 DX 指向的以 0 结尾的字符串
;--------------------------------------------------------------
PRINT_STRING0 PROC
    PUSH AX
    PUSH DX
    PUSH SI

    MOV SI, DX
PS_LOOP:
    MOV DL, [SI]
    CMP DL, 0
    JE  PS_DONE
    MOV AH, 02H
    INT 21H
    INC SI
    JMP PS_LOOP

PS_DONE:
    POP SI
    POP DX
    POP AX
    RET
PRINT_STRING0 ENDP

DISPCODE ENDS

END
