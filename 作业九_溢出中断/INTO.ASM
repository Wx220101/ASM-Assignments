;==============================================================
; 作业九：重写溢出中断服务程序（INT 4 / INTO）
;
; 背景：
;   8086 在执行有符号运算时，若结果超出表示范围，会把标志寄存器
;   的 OF（Overflow Flag，第 11 位）置 1。INTO 指令在 OF=1 时
;   产生 4 号中断；默认的 4 号中断服务程序只有一条 IRET，什么
;   也不做，所以溢出会被“悄悄忽略”。
;
; 本程序：
;   1. 保存旧的 4 号中断向量；
;   2. 把 4 号中断向量指向自己编写的 NEW_INTO；
;   3. 用 PUSHF/POPF 和 TEST 检查 CF、OF（不使用 JO/JNO）；
;   4. 制造有符号溢出，执行 INTO，观察自定义中断服务程序的执行；
;   5. 恢复旧的 4 号中断向量。
;==============================================================
.MODEL SMALL
.STACK 200h

.DATA
    OLD_OFS   DW ?                      ; 旧 4 号中断向量的偏移
    OLD_SEG   DW ?                      ; 旧 4 号中断向量的段地址

    MSG_INTRO DB 'INT 4 (INTO) demo', 0DH, 0AH
              DB 'CF is for unsigned carry, OF is for signed overflow.', 0DH, 0AH, '$'
    MSG_CF    DB 'CF=$'
    MSG_OF    DB '  OF=$'
    MSG_SIGN  DB 0DH, 0AH, '7FFFh + 1 = 8000h (signed overflow)', 0DH, 0AH, '$'
    MSG_INTO  DB 'Now execute INTO ...', 0DH, 0AH, '$'
    MSG_AFTER DB 'Back from INT 4 handler.', 0DH, 0AH, '$'
    MSG_DONE  DB 'Old INT 4 vector restored. Bye.', 0DH, 0AH, '$'
    NEWLINE   DB 0DH, 0AH, '$'

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

    LEA DX, MSG_INTRO
    MOV AH, 09H
    INT 21H

;--------------------------------------------------------------
; 1. 保存旧的 4 号中断向量：INT 21H 的 35H 功能
;    返回 ES:BX = 中断向量
;--------------------------------------------------------------
    MOV AX, 3504H
    INT 21H
    MOV OLD_OFS, BX
    MOV OLD_SEG, ES

;--------------------------------------------------------------
; 2. 设置新的 4 号中断向量：INT 21H 的 25H 功能
;    入口 DS:DX = 新中断服务程序地址
;    NEW_INTO 在代码段，所以要让 DS = CS 再调用
;--------------------------------------------------------------
    PUSH DS
    MOV AX, CS
    MOV DS, AX
    MOV DX, OFFSET NEW_INTO
    MOV AX, 2504H
    INT 21H
    POP DS

;--------------------------------------------------------------
; 3. 无符号溢出：0FFFFH + 1 = 1 0000H
;    CF=1（无符号进位），OF=0（有符号没有溢出）
;--------------------------------------------------------------
    MOV AX, 0FFFFH
    ADD AX, 1
    PUSHF
    POP BX                          ; BX = 标志寄存器
    CALL PRINT_FLAGS

;--------------------------------------------------------------
; 4. 有符号溢出：7FFFH + 1 = 8000H
;    正数加正数得到负数，OF=1，CF=0
;    （这里不使用 JO / JNO，用 TEST 检查第 11 位）
;--------------------------------------------------------------
    LEA DX, MSG_SIGN
    MOV AH, 09H
    INT 21H

    MOV AX, 7FFFH
    ADD AX, 1
    PUSHF
    POP BX
    CALL PRINT_FLAGS

;--------------------------------------------------------------
; 5. 再次制造 OF=1，然后执行 INTO，进入自定义的 4 号中断
;--------------------------------------------------------------
    LEA DX, MSG_INTO
    MOV AH, 09H
    INT 21H

    MOV AX, 7FFFH
    ADD AX, 1                       ; OF=1
    INTO                            ; OF=1 时产生 4 号中断

    LEA DX, MSG_AFTER
    MOV AH, 09H
    INT 21H

    ; 中断服务程序已把返回标志中的 OF 清 0，这里验证一下
    PUSHF
    POP BX
    CALL PRINT_FLAGS

;--------------------------------------------------------------
; 6. 恢复旧的 4 号中断向量
;--------------------------------------------------------------
    PUSH DS
    MOV DX, OLD_OFS
    MOV AX, OLD_SEG
    MOV DS, AX
    MOV AX, 2504H
    INT 21H
    POP DS

    LEA DX, MSG_DONE
    MOV AH, 09H
    INT 21H

    MOV AX, 4C00H
    INT 21H

;--------------------------------------------------------------
; PRINT_FLAGS：输出 BX 中的 CF 和 OF
; 使用 TEST 检查标志位，不使用 JO / JNO
;--------------------------------------------------------------
PRINT_FLAGS PROC
    PUSH AX
    PUSH DX

    LEA DX, MSG_CF
    MOV AH, 09H
    INT 21H

    TEST BX, 0001H                  ; CF 是第 0 位
    JZ   CF_ZERO
    MOV  DL, '1'
    JMP  CF_SHOW
CF_ZERO:
    MOV  DL, '0'
CF_SHOW:
    MOV  AH, 02H
    INT  21H

    LEA DX, MSG_OF
    MOV AH, 09H
    INT 21H

    TEST BX, 0800H                  ; OF 是第 11 位（0x0800）
    JZ   OF_ZERO
    MOV  DL, '1'
    JMP  OF_SHOW
OF_ZERO:
    MOV  DL, '0'
OF_SHOW:
    MOV  AH, 02H
    INT  21H

    LEA DX, NEWLINE
    MOV AH, 09H
    INT 21H

    POP DX
    POP AX
    RET
PRINT_FLAGS ENDP

;--------------------------------------------------------------
; NEW_INTO：自定义的 4 号中断服务程序（溢出中断）
;
; 进入时栈顶依次为：IP、CS、FLAGS（由 CPU 自动压入）
; 服务程序必须：
;   1. 保存自己要用到的寄存器；
;   2. 处理溢出；
;   3. 清除返回标志中的 OF，避免返回后再次触发；
;   4. 用 IRET 返回（IRET 会弹出 IP、CS、FLAGS）
;--------------------------------------------------------------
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

    PUSH CS                         ; 让 DS 指向代码段，取出提示信息
    POP  DS
    LEA  DX, MSG_ISR
    MOV  AH, 09H
    INT  21H

    MOV  BYTE PTR CS:[OVF_FLAG], 1  ; 记录“中断已执行”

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

; 中断服务程序使用的数据放在代码段，用 CS 寻址
MSG_ISR  DB 'INT 4 handler: signed overflow was detected!', 0DH, 0AH, '$'
OVF_FLAG DB 0

END START
