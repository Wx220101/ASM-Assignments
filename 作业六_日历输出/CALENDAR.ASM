;==============================================================
; 作业六：输出日历
;   输入年份（1900~2099）和月份（1~12），输出该月日历
;
; 结构：
;   CODESEG1：主程序 + 键盘输入（近过程）
;   CODESEG2：日期计算与输出（远过程）
;   两个代码段之间用 FAR 过程调用，CALL 的机器码为 9A（段间直接调用）
;==============================================================
STACKSEG SEGMENT STACK 'STACK'
    DW 200h DUP(0)                  ; 1KB 栈
STACKSEG ENDS

DATASEG SEGMENT 'DATA'
    ASK_YEAR  DB 'Please input year (1900-2099): $'
    ASK_MONTH DB 'Please input month (1-12): $'
    ERRMSG    DB 0DH, 0AH, 'Input error, try again!', 0DH, 0AH, '$'
    WEEKHEAD  DB 'Su Mo Tu We Th Fr Sa', 0DH, 0AH, 0

    YEAR      DW 0                  ; 数据段传递年份
    MONTH     DB 0                  ; 数据段传递月份

    MONTH_TAB DW M1, M2, M3, M4, M5, M6, M7, M8, M9, M10, M11, M12
    M1  DB 'January', 0
    M2  DB 'February', 0
    M3  DB 'March', 0
    M4  DB 'April', 0
    M5  DB 'May', 0
    M6  DB 'June', 0
    M7  DB 'July', 0
    M8  DB 'August', 0
    M9  DB 'September', 0
    M10 DB 'October', 0
    M11 DB 'November', 0
    M12 DB 'December', 0

    DAYS_TAB  DB 31,28,31,30,31,30,31,31,30,31,30,31  ; 平年每月天数
    ACC_TAB   DW 0,31,59,90,120,151,181,212,243,273,304,334
DATASEG ENDS

;==============================================================
; 代码段 1：主程序与输入
;==============================================================
CODESEG1 SEGMENT 'CODE'
    ASSUME CS:CODESEG1, DS:DATASEG, SS:STACKSEG

MAIN PROC FAR
    MOV AX, DATASEG
    MOV DS, AX

    CALL INPUT_YEAR                 ; 返回 AX = 年份
    MOV YEAR, AX

    CALL INPUT_MONTH                ; 返回 AL = 月份
    MOV MONTH, AL

    MOV AX, YEAR
    MOV BL, MONTH
    CALL COMPUTE_WEEKDAY            ; 返回 AL = 星期（0=周日）
    MOV BH, AL

    ; 堆栈传参：先压年、再压月、最后压星期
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
; INPUT_YEAR：读 4 位年份，校验 1900~2099，返回 AX
;--------------------------------------------------------------
INPUT_YEAR PROC
YEAR_AGAIN:
    LEA DX, ASK_YEAR
    MOV AH, 09H
    INT 21H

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
    LEA DX, ERRMSG
    MOV AH, 09H
    INT 21H
    JMP YEAR_AGAIN
INPUT_YEAR ENDP

;--------------------------------------------------------------
; INPUT_MONTH：读 1~2 位月份，校验 1~12，返回 AL
;--------------------------------------------------------------
INPUT_MONTH PROC
MONTH_AGAIN:
    LEA DX, ASK_MONTH
    MOV AH, 09H
    INT 21H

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
    LEA DX, ERRMSG
    MOV AH, 09H
    INT 21H
    JMP MONTH_AGAIN
INPUT_MONTH ENDP

CODESEG1 ENDS

;==============================================================
; 代码段 2：日期计算与日历输出
;==============================================================
CODESEG2 SEGMENT 'CODE'
    ASSUME CS:CODESEG2, DS:DATASEG, SS:STACKSEG

;--------------------------------------------------------------
; COMPUTE_WEEKDAY
; 入口：AX = year，BL = month
; 出口：AL = 该月 1 日的星期（0=周日 ... 6=周六）
;
; days = (year-1900)*365 + 闰年数 + 该月 1 日前的天数 + 1
; weekday = days mod 7
; 1900-01-01 是星期一，(0+1) mod 7 = 1，正好对应星期一。
; 天数最大约 73000，超过 16 位，因此用 DX:AX 保存 32 位天数。
;--------------------------------------------------------------
COMPUTE_WEEKDAY PROC FAR
    PUSH BP
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV SI, AX                      ; SI = year

    ; ---- (year-1900)*365，结果在 DX:AX ----
    MOV AX, SI
    SUB AX, 1900
    MOV CX, 365
    MUL CX
    MOV BX, AX                      ; BX = 低 16 位
    MOV BP, DX                      ; BP = 高 16 位

    ; ---- 闰年数 = (y-1)/4 - (y-1)/100 + (y-1)/400 - 460 ----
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

    ADD BX, DI                      ; 加到 32 位天数上
    ADC BP, 0

    ; ---- 加上该月 1 日前的天数 ----
    MOV AL, MONTH
    XOR AH, AH
    DEC AX
    MOV DI, AX
    SHL DI, 1                       ; ACC_TAB 是字数组，下标 ×2
    MOV AX, ACC_TAB[DI]
    ADD BX, AX
    ADC BP, 0

    ; ---- 闰年且月份大于 2，再加 1 天 ----
    CMP MONTH, 2
    JBE NO_FEB29
    MOV AX, SI
    CALL IS_LEAP
    CMP AL, 0
    JE  NO_FEB29
    ADD BX, 1
    ADC BP, 0

NO_FEB29:
    ADD BX, 1                       ; 当月 1 日这一天
    ADC BP, 0

    ; ---- 32 位除以 7，余数在 DX ----
    MOV AX, BX
    MOV DX, BP
    MOV CX, 7
    DIV CX
    MOV AL, DL                      ; AL = 星期

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP BP
    RET
COMPUTE_WEEKDAY ENDP

;--------------------------------------------------------------
; IS_LEAP：入口 AX=year，出口 AL=1 闰年 / 0 平年
;--------------------------------------------------------------
IS_LEAP PROC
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

;--------------------------------------------------------------
; PRINT_MONTH
; 入口（堆栈）：[BP+6]=星期，[BP+8]=月，[BP+10]=年
; 注意：FAR 过程的返回地址占 4 字节（IP、CS），所以第一个
;       参数在 [BP+6]，而不是近过程的 [BP+4]。
;--------------------------------------------------------------
PRINT_MONTH PROC FAR
    PUSH BP
    MOV  BP, SP
    SUB  SP, 6                      ; 局部变量：[BP-2]天数，[BP-4]日，[BP-6]列
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CALL NEWLINE                    ; 标题前空一行

    ; ---- 年份 ----
    MOV AX, [BP+10]
    CALL PRINT_4DIGITS

    MOV DL, ' '
    CALL PRINT_CHAR
    MOV DL, ' '
    CALL PRINT_CHAR

    ; ---- 月份英文名 ----
    MOV AL, [BP+8]
    XOR AH, AH
    DEC AX
    SHL AX, 1
    MOV SI, AX
    MOV SI, MONTH_TAB[SI]
    MOV DX, SI
    CALL PRINT_STRING

    CALL NEWLINE
    LEA DX, WEEKHEAD
    CALL PRINT_STRING

    ; ---- 月初空格：星期 * 3 ----
    MOV AL, [BP+6]
    XOR AH, AH
    MOV CX, AX
    CMP CX, 0
    JE  NO_LEADING
    MOV DX, 3
    MUL DX
    MOV CX, AX
LEAD_LOOP:
    MOV DL, ' '
    CALL PRINT_CHAR
    LOOP LEAD_LOOP

NO_LEADING:
    ; ---- 本月天数 ----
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
    MOV WORD PTR [BP-4], 1          ; 当前日
    MOV AL, [BP+6]
    XOR AH, AH
    MOV [BP-6], AX                  ; 当前列

DAY_LOOP:
    MOV AX, [BP-4]
    CMP AX, [BP-2]
    JA  DAYS_END

    CALL PRINT_2DIGITS

    MOV DL, ' '
    CALL PRINT_CHAR

    INC WORD PTR [BP-6]
    CMP WORD PTR [BP-6], 7
    JNE NEXT_DAY
    CALL NEWLINE
    MOV WORD PTR [BP-6], 0

NEXT_DAY:
    INC WORD PTR [BP-4]
    JMP DAY_LOOP

DAYS_END:
    CALL NEWLINE

PRINT_DONE:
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
; PRINT_4DIGITS：输出 AX 中的 4 位十进制数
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
    CALL PRINT_CHAR
    LOOP P4_PRINT

    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_4DIGITS ENDP

;--------------------------------------------------------------
; PRINT_2DIGITS：输出 AX 中的 2 位十进制数（十位为 0 时输出空格）
;--------------------------------------------------------------
PRINT_2DIGITS PROC
    PUSH AX
    PUSH BX
    PUSH DX

    MOV BX, 10
    DIV BL                          ; AL=十位，AH=个位
    MOV BL, AH

    MOV DL, AL
    ADD DL, '0'
    CMP AL, 0
    JNE P2_TENS
    MOV DL, ' '
P2_TENS:
    CALL PRINT_CHAR

    MOV DL, BL
    ADD DL, '0'
    CALL PRINT_CHAR

    POP DX
    POP BX
    POP AX
    RET
PRINT_2DIGITS ENDP

;--------------------------------------------------------------
; PRINT_CHAR：输出 DL 中的一个字符
;--------------------------------------------------------------
PRINT_CHAR PROC
    PUSH AX
    MOV AH, 02H
    INT 21H
    POP AX
    RET
PRINT_CHAR ENDP

;--------------------------------------------------------------
; PRINT_STRING：输出 DX 指向的以 0 结尾的字符串
;--------------------------------------------------------------
PRINT_STRING PROC FAR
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
PRINT_STRING ENDP

;--------------------------------------------------------------
; NEWLINE：输出回车换行
;--------------------------------------------------------------
NEWLINE PROC FAR
    PUSH AX
    PUSH DX
    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H
    POP DX
    POP AX
    RET
NEWLINE ENDP

CODESEG2 ENDS

END MAIN
