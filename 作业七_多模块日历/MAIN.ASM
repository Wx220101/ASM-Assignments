;==============================================================
; MAIN.ASM：主模块
;   主程序 + 年份/月份输入
;==============================================================
EXTRN YEAR:WORD, MONTH:BYTE
EXTRN ASK_YEAR:BYTE, ASK_MONTH:BYTE, ERRMSG:BYTE
EXTRN COMPUTE_WEEKDAY:FAR, PRINT_MONTH:FAR

INCLUDE MACRO.INC

DATASEG SEGMENT PUBLIC 'DATA'
DATASEG ENDS

CODESEG1 SEGMENT PARA PUBLIC 'CODE1'
    ASSUME CS:CODESEG1, DS:DATASEG

MAIN PROC FAR
    MOV AX, DATASEG
    MOV DS, AX

    CALL INPUT_YEAR
    MOV YEAR, AX

    CALL INPUT_MONTH
    MOV MONTH, AL

    MOV AX, YEAR
    MOV BL, MONTH
    CALL COMPUTE_WEEKDAY            ; 远调用，返回 AL = 星期
    MOV BH, AL

    ; 堆栈传参：年、月、星期
    PUSH YEAR
    MOV AL, MONTH
    XOR AH, AH
    PUSH AX
    MOV AL, BH
    XOR AH, AH
    PUSH AX
    CALL PRINT_MONTH
    ADD  SP, 6

    MOV AX, 4C00H
    INT 21H
MAIN ENDP

;--------------------------------------------------------------
; INPUT_YEAR：读 4 位年份，返回 AX
;--------------------------------------------------------------
INPUT_YEAR PROC
YEAR_AGAIN:
    PRINT_STR ASK_YEAR

    XOR BX, BX
    XOR CX, CX

YEAR_READ:
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH
    JE  YEAR_CHECK

    CMP AL, '0'
    JB  YEAR_BADCHAR
    CMP AL, '9'
    JA  YEAR_BADCHAR

    SUB AL, '0'
    XOR AH, AH
    MOV SI, AX
    MOV AX, BX
    MOV DI, 10
    MUL DI
    ADD AX, SI
    MOV BX, AX
    INC CX
    CMP CX, 4
    JA  YEAR_BADCHAR
    JMP YEAR_READ

YEAR_BADCHAR:
YEAR_FLUSH:
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH
    JNE YEAR_FLUSH
    JMP YEAR_ERROR

YEAR_CHECK:
    CMP CX, 4
    JB  YEAR_ERROR
    CMP BX, 1900
    JB  YEAR_ERROR
    CMP BX, 2099
    JA  YEAR_ERROR
    MOV AX, BX
    RET

YEAR_ERROR:
    PRINT_STR ERRMSG
    JMP YEAR_AGAIN
INPUT_YEAR ENDP

;--------------------------------------------------------------
; INPUT_MONTH：读 1~2 位月份，返回 AL
;--------------------------------------------------------------
INPUT_MONTH PROC
MONTH_AGAIN:
    PRINT_STR ASK_MONTH

    XOR BX, BX
    XOR CX, CX

MONTH_READ:
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH
    JE  MONTH_CHECK

    CMP AL, '0'
    JB  MONTH_BADCHAR
    CMP AL, '9'
    JA  MONTH_BADCHAR

    SUB AL, '0'
    XOR AH, AH
    MOV SI, AX
    MOV AX, BX
    MOV DI, 10
    MUL DI
    ADD AX, SI
    MOV BX, AX
    INC CX
    CMP CX, 2
    JA  MONTH_BADCHAR
    JMP MONTH_READ

MONTH_BADCHAR:
MONTH_FLUSH:
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH
    JNE MONTH_FLUSH
    JMP MONTH_ERROR

MONTH_CHECK:
    CMP CX, 0
    JE  MONTH_ERROR
    CMP BX, 1
    JB  MONTH_ERROR
    CMP BX, 12
    JA  MONTH_ERROR
    MOV AX, BX
    RET

MONTH_ERROR:
    PRINT_STR ERRMSG
    JMP MONTH_AGAIN
INPUT_MONTH ENDP

CODESEG1 ENDS

END MAIN
