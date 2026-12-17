;==============================================================
; 作业二（2）：用条件跳转指令输出 ASCII 表中的小写字母
; 每行 13 个字符，共两行
; 不使用 LOOP 指令，循环完全由 CMP / JNE / JMP 等条件跳转实现
;==============================================================
.MODEL SMALL
.STACK 100h

.DATA
    NEWLINE DB 0DH, 0AH, '$'

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

    MOV AL, 'a'                     ; 当前要输出的字母
    MOV CX, 26                      ; 还要输出的字母总数
    MOV BL, 0                       ; 当前行已输出的字母个数

NEXT_CHAR:
    MOV DL, AL                      ; 输出字母
    MOV AH, 02H
    INT 21H

    MOV DL, ' '                     ; 输出分隔空格
    MOV AH, 02H
    INT 21H

    INC AL                          ; 下一个字母
    INC BL                          ; 本行计数加 1

    CMP BL, 13                      ; 本行是否已满 13 个？
    JNE SKIP_NEWLINE                ; 未满，跳过换行

    LEA DX, NEWLINE                 ; 已满 13 个，输出换行
    MOV AH, 09H
    INT 21H
    MOV BL, 0                       ; 行计数清零

SKIP_NEWLINE:
    DEC CX                          ; 总数减 1
    CMP CX, 0                       ; 是否全部输出完？
    JNE NEXT_CHAR                   ; 没完，继续

    MOV AX, 4C00H                   ; 结束程序
    INT 21H
END START
