;==============================================================
; DATE.ASM：日期计算模块
;   COMPUTE_WEEKDAY：远过程，供其它模块调用
;   IS_LEAP：远过程，供 DISPLAY.ASM 调用
;==============================================================
EXTRN MONTH:BYTE

PUBLIC COMPUTE_WEEKDAY, IS_LEAP

; 本模块只定义空的数据段，与 DATA.ASM 中的 DATASEG 合并
DATASEG SEGMENT PUBLIC 'DATA'
DATASEG ENDS

DATECODE SEGMENT PARA PUBLIC 'CODE2'
    ASSUME CS:DATECODE, DS:DATASEG

;--------------------------------------------------------------
; COMPUTE_WEEKDAY
; 入口：AX = year，BL = month
; 出口：AL = 该月 1 日的星期（0=周日 ... 6=周六）
;--------------------------------------------------------------
COMPUTE_WEEKDAY PROC FAR
    PUSH BP
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV SI, AX

    ; (year-1900)*365 -> DX:AX
    MOV AX, SI
    SUB AX, 1900
    MOV CX, 365
    MUL CX
    MOV BX, AX
    MOV BP, DX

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

    ; 加上该月 1 日前的天数（ACC_TAB 直接在本模块计算）
    MOV AL, MONTH
    XOR AH, AH
    DEC AX
    MOV DI, AX
    CALL MONTH_ACC               ; 返回 AX = 累计天数
    ADD BX, AX
    ADC BP, 0

    ; 闰年且 month > 2
    CMP MONTH, 2
    JBE NO_FEB29
    MOV AX, SI
    CALL IS_LEAP
    CMP AL, 0
    JE  NO_FEB29
    ADD BX, 1
    ADC BP, 0

NO_FEB29:
    ADD BX, 1
    ADC BP, 0

    ; 32 位除以 7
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

;--------------------------------------------------------------
; MONTH_ACC：入口 DI = 月份-1，出口 AX = 该月 1 日前的天数
; 用跳转表实现，展示另一种“数据驱动”的写法
;--------------------------------------------------------------
MONTH_ACC PROC
    SHL DI, 1
    MOV AX, CS:ACC_TAB[DI]
    RET
MONTH_ACC ENDP

ACC_TAB DW 0,31,59,90,120,151,181,212,243,273,304,334

;--------------------------------------------------------------
; IS_LEAP：入口 AX=year，出口 AL=1 闰年 / 0 平年
;--------------------------------------------------------------
IS_LEAP PROC FAR
    PUSH BX
    PUSH CX
    PUSH DX

    MOV BX, AX
    MOV AX, BX
    XOR DX, DX
    MOV CX, 4
    DIV CX
    CMP DX, 0
    JNE NOT_LEAP

    MOV AX, BX
    XOR DX, DX
    MOV CX, 100
    DIV CX
    CMP DX, 0
    JNE YES_LEAP

    MOV AX, BX
    XOR DX, DX
    MOV CX, 400
    DIV CX
    CMP DX, 0
    JNE NOT_LEAP

YES_LEAP:
    MOV AL, 1
    JMP LEAP_RET

NOT_LEAP:
    XOR AL, AL

LEAP_RET:
    POP DX
    POP CX
    POP BX
    RET
IS_LEAP ENDP

DATECODE ENDS

END
