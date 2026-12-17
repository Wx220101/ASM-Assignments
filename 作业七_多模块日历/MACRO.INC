;==============================================================
; MACRO.INC：公用宏定义
; 宏在汇编阶段直接展开，不产生 CALL/RET，因此没有调用开销，
; 但每使用一次就会复制一份代码，代码体积会增大。
;==============================================================

; 输出回车换行
NEWLINE MACRO
    PUSH AX
    PUSH DX
    MOV  DL, 0DH
    MOV  AH, 02H
    INT  21H
    MOV  DL, 0AH
    MOV  AH, 02H
    INT  21H
    POP  DX
    POP  AX
ENDM

; 输出以 '$' 结尾的字符串，参数为字符串标号
PRINT_STR MACRO msg
    PUSH AX
    PUSH DX
    MOV  DX, OFFSET msg
    MOV  AH, 09H
    INT  21H
    POP  DX
    POP  AX
ENDM

; 输出一个字符，参数为字符或 ASCII 码
PUTCH MACRO ch
    PUSH AX
    PUSH DX
    MOV  DL, ch
    MOV  AH, 02H
    INT  21H
    POP  DX
    POP  AX
ENDM
