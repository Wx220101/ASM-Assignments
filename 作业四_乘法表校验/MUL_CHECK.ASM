;==============================================================
; 作业四：九九乘法表纠错
; 检查 9*9 乘法表内的数据是否正确，把错误位置显示在屏幕上
; 要求：
;   1) 用 CALL / RET 实现过程调用，过程中使用主过程的寄存器，
;      并掌握调用前后的保存与恢复
;   2) 复习双重循环
;   3) 注意数据段的寻址方式
;==============================================================
.MODEL SMALL
.STACK 100h

.DATA
    ; 9*9 乘法表数据，每行 9 个字节；其中被改错的位置已标出
    TABLE DB 7,2,3,4,5,6,7,8,9
          DB 2,4,7,8,10,12,14,16,18
          DB 3,6,9,12,15,18,21,24,27
          DB 4,8,12,16,7,24,28,32,36
          DB 5,10,15,20,25,30,35,40,45
          DB 6,12,18,24,30,7,42,48,54
          DB 7,14,21,28,35,42,49,56,63
          DB 8,16,24,32,40,48,56,7,72
          DB 9,18,27,36,45,54,63,72,81

    HEAD    DB 'x  y', 0DH, 0AH, '$'
    ERRMSG  DB '  error', 0DH, 0AH, '$'
    DONE    DB 'accomplish!', 0DH, 0AH, '$'

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

    LEA DX, HEAD                    ; 输出表头
    MOV AH, 09H
    INT 21H

    MOV CX, 9                       ; 外层循环 9 行
    MOV BX, 1                       ; BX = x（行号 1~9）
    MOV SI, 0                       ; SI = 表内偏移

OUTER_LOOP:
    PUSH CX                         ; 保存外层循环计数
    MOV CX, 9                       ; 内层循环 9 列
    MOV DI, 1                       ; DI = y（列号 1~9）

INNER_LOOP:
    MOV AL, BL                      ; AL = x
    MUL DI                          ; AX = x * y（8 位乘法，结果在 AX）
    CMP AL, TABLE[SI]               ; 与表中数据比较（寄存器相对寻址）
    JE  NEXT_ITEM                   ; 相等，检查下一项

    CALL PRINT_ERROR                ; 不相等，调用过程输出错误位置

NEXT_ITEM:
    INC SI                          ; 指向下一个表项
    INC DI                          ; y++
    LOOP INNER_LOOP                 ; 内层循环

    POP CX                          ; 恢复外层计数
    INC BX                          ; x++
    LOOP OUTER_LOOP                 ; 外层循环

    LEA DX, DONE                    ; 输出完成提示
    MOV AH, 09H
    INT 21H

    MOV AX, 4C00H
    INT 21H

;--------------------------------------------------------------
; 过程 PRINT_ERROR
; 入口：BX = x，DI = y
; 功能：输出 "x  y  error"
; 说明：过程内部要用 AX、CX、DX，其中 CX 是主过程的循环计数器，
;       所以进入过程后先 PUSH，返回前按相反顺序 POP，保护主过程现场
;--------------------------------------------------------------
PRINT_ERROR PROC
    PUSH AX                         ; 保存主过程寄存器
    PUSH CX
    PUSH DX

    MOV AX, BX                      ; 输出 x
    ADD AL, '0'
    MOV DL, AL
    MOV AH, 02H
    INT 21H

    MOV DL, ' '                     ; 输出两个空格
    INT 21H
    INT 21H

    MOV AX, DI                      ; 输出 y
    ADD AL, '0'
    MOV DL, AL
    MOV AH, 02H
    INT 21H

    LEA DX, ERRMSG                  ; 输出 "  error"
    MOV AH, 09H
    INT 21H

    POP DX                          ; 按相反顺序恢复
    POP CX
    POP AX
    RET
PRINT_ERROR ENDP

END START
