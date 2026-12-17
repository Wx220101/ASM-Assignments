;==============================================================
; 作业八：工资计算（王爽教材课程设计 1）
;
; 数据：1975~1995 共 21 年的收入（dd）和雇员数（dw）
; 任务：计算每年的人均收入，并按表格形式输出
;
; 表结构（每行 16 字节）：
;   0~3   年份（4 个字符）
;   4     空格
;   5~8   总收入（dword，低字在前）
;   9     空格
;   10~11 雇员数（word）
;   12    空格
;   13~14 人均收入（word）
;   15    空格
;==============================================================
STKSEG SEGMENT STACK 'STACK'
    DW 200h DUP(0)
STKSEG ENDS

DATASEG SEGMENT 'DATA'
    YEARS   DB '1975','1976','1977','1978','1979','1980','1981','1982','1983'
            DB '1984','1985','1986','1987','1988','1989','1990','1991','1992'
            DB '1993','1994','1995'

    INCOMES DD 16,22,382,1356,2390,8000,16000,24486,50065,97479,140417
            DD 197514,345980,590827,803530,1183000,1843000,2759000,3753000
            DD 4649000,5937000

    EMPLOYEES DW 3,7,9,13,28,38,130,220,476,778,1001,1442,2258,2793,4037
              DW 5635,8226,11542,14430,15257,17800

    HEADER  DB 'Year     Income  Employees  Average', 0DH, 0AH, '$'
DATASEG ENDS

TABLESEG SEGMENT 'TABLE'
    TABLE DB 21 DUP('year summ ne ?? ')
TABLESEG ENDS

CODESEG SEGMENT 'CODE'
    ASSUME CS:CODESEG, DS:DATASEG, ES:TABLESEG

START:
    MOV AX, DATASEG
    MOV DS, AX
    MOV AX, TABLESEG
    MOV ES, AX

    CALL FILL_TABLE                 ; 把年份、收入、雇员数填入表
    CALL CALC_AVERAGE               ; 计算人均收入
    CALL PRINT_TABLE                ; 输出表格

    MOV AX, 4C00H
    INT 21H

;--------------------------------------------------------------
; FILL_TABLE：把数据段中的三项数据复制到 TABLE 段
;--------------------------------------------------------------
FILL_TABLE PROC
    PUSH BX
    PUSH CX
    PUSH SI
    PUSH DI

    MOV CX, 21
    MOV SI, 0                       ; 年份在 YEARS 中的偏移
    MOV DI, 0                       ; TABLE 中的行偏移

FILL_YEAR:
    PUSH CX
    MOV CX, 4
COPY_YEAR:
    MOV AL, YEARS[SI]
    MOV ES:[DI], AL
    INC SI
    INC DI
    LOOP COPY_YEAR
    POP CX

    INC DI                          ; 跳过空格（偏移 4）

    ; 复制收入（4 字节）
    MOV AX, WORD PTR INCOMES[SI-4]  ; SI 此时 = 原 SI + 4，用 SI-4 定位本年收入
    MOV ES:[DI], AX
    MOV AX, WORD PTR INCOMES[SI-2]
    MOV ES:[DI+2], AX
    ADD DI, 4

    INC DI                          ; 跳过空格（偏移 9）

    ; 复制雇员数：雇员数数组单独用 BX 索引
    ; 这里用 (21-CX) 计算当前是第几年
    PUSH CX
    MOV AX, 21
    SUB AX, CX                      ; AX = 当前行号 0~20
    SHL AX, 1                       ; 每个雇员数占 2 字节
    MOV BX, AX
    MOV AX, EMPLOYEES[BX]
    MOV ES:[DI], AX
    POP CX

    ADD DI, 2
    INC DI                          ; 跳过空格（偏移 12）
    ADD DI, 2                       ; 跳过人均收入的位置（偏移 13~14）
    INC DI                          ; 跳过空格（偏移 15）

    LOOP FILL_YEAR

    POP DI
    POP SI
    POP CX
    POP BX
    RET
FILL_TABLE ENDP

;--------------------------------------------------------------
; CALC_AVERAGE：人均收入 = 总收入 / 雇员数
; 收入是 32 位，雇员数是 16 位，用 DIV BX（DX:AX / BX）
;--------------------------------------------------------------
CALC_AVERAGE PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI

    MOV CX, 21
    MOV DI, 0

AVG_LOOP:
    MOV AX, ES:[DI+5]               ; 收入低 16 位
    MOV DX, ES:[DI+7]               ; 收入高 16 位
    MOV BX, ES:[DI+10]              ; 雇员数
    DIV BX                          ; AX = 商（人均收入）
    MOV ES:[DI+13], AX

    ADD DI, 16
    LOOP AVG_LOOP

    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
CALC_AVERAGE ENDP

;--------------------------------------------------------------
; PRINT_TABLE：输出表头与 21 行数据
;--------------------------------------------------------------
PRINT_TABLE PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    LEA DX, HEADER
    MOV AH, 09H
    INT 21H

    MOV CX, 21
    MOV DI, 0

ROW_LOOP:
    ; 年份（4 个字符）
    PUSH CX
    MOV CX, 4
    MOV SI, DI
PRINT_YEAR:
    MOV DL, ES:[SI]
    MOV AH, 02H
    INT 21H
    INC SI
    LOOP PRINT_YEAR
    POP CX

    CALL PRINT_2SP

    ; 总收入（32 位，宽度 9）
    MOV AX, ES:[DI+5]
    MOV DX, ES:[DI+7]
    MOV BX, 9
    CALL PRINT_U32W

    CALL PRINT_2SP

    ; 雇员数（16 位，宽度 9）
    MOV AX, ES:[DI+10]
    MOV BX, 9
    CALL PRINT_U16W

    CALL PRINT_2SP

    ; 人均收入（16 位，宽度 7）
    MOV AX, ES:[DI+13]
    MOV BX, 7
    CALL PRINT_U16W

    CALL NEWLINE

    ADD DI, 16
    LOOP ROW_LOOP

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_TABLE ENDP

;--------------------------------------------------------------
; PRINT_U32W：输出 DX:AX 中的 32 位无符号数，字段宽度为 BX
;--------------------------------------------------------------
PRINT_U32W PROC
    PUSH BP
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV BP, BX                      ; BP = 字段宽度
    XOR SI, SI                      ; SI = 位数
    MOV CX, 10

U32_CONVERT:
    MOV BX, AX                      ; 保存低 16 位
    MOV AX, DX                      ; 高 16 位
    XOR DX, DX
    DIV CX                          ; 高 16 位 / 10
    XCHG AX, BX                     ; AX = 低 16 位，BX = 高位的商
    DIV CX                          ; DX:AX / 10，DX = 当前最低位
    PUSH DX                         ; 余数入栈
    INC SI
    MOV DX, BX                      ; DX = 高位的商

    MOV BX, AX
    OR  BX, DX                      ; 商是否已经为 0
    JNZ U32_CONVERT

    ; 前导空格
    MOV AX, BP
    SUB AX, SI
    JLE U32_PRINT
    MOV CX, AX
U32_SPACE:
    MOV DL, ' '
    MOV AH, 02H
    INT 21H
    LOOP U32_SPACE

U32_PRINT:
    MOV CX, SI
U32_DIGIT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP U32_DIGIT

    POP SI
    POP DX
    POP CX
    POP BX
    POP BP
    RET
PRINT_U32W ENDP

;--------------------------------------------------------------
; PRINT_U16W：输出 AX 中的 16 位无符号数，宽度为 BX
;--------------------------------------------------------------
PRINT_U16W PROC
    XOR DX, DX
    CALL PRINT_U32W
    RET
PRINT_U16W ENDP

;--------------------------------------------------------------
; PRINT_2SP：输出两个空格
;--------------------------------------------------------------
PRINT_2SP PROC
    PUSH AX
    PUSH DX
    MOV DL, ' '
    MOV AH, 02H
    INT 21H
    MOV DL, ' '
    MOV AH, 02H
    INT 21H
    POP DX
    POP AX
    RET
PRINT_2SP ENDP

;--------------------------------------------------------------
; NEWLINE：输出回车换行
;--------------------------------------------------------------
NEWLINE PROC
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

CODESEG ENDS

END START
