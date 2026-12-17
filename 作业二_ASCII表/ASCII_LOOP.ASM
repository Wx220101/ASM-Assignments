;==============================================================
; 作业二（1）：用 LOOP 指令输出 ASCII 表中的小写字母
; 每行 13 个字符，共两行
; 重点：双重循环中 CX 的保存与恢复
;==============================================================
.MODEL SMALL
.STACK 100h

.DATA
    NEWLINE DB 0DH, 0AH, '$'        ; 回车换行

.CODE
START:
    MOV AX, @DATA
    MOV DS, AX

    MOV AL, 'a'                     ; AL 依次存放 'a'~'z'
    MOV CX, 2                       ; 外层循环：共 2 行（26/13 = 2）

OUTER_LOOP:
    PUSH CX                         ; 保存外层循环次数
    MOV CX, 13                      ; 内层循环：每行 13 个字母

INNER_LOOP:
    MOV DL, AL                      ; 输出当前字母
    MOV AH, 02H
    INT 21H

    MOV DL, ' '                     ; 字母之间输出一个空格
    MOV AH, 02H
    INT 21H

    INC AL                          ; 指向下一个字母
    LOOP INNER_LOOP                 ; CX 减 1，不为 0 则继续内层循环

    LEA DX, NEWLINE                 ; 一行结束，输出回车换行
    MOV AH, 09H
    INT 21H

    POP CX                          ; 恢复外层循环次数
    LOOP OUTER_LOOP                 ; 继续下一行

    MOV AX, 4C00H
    INT 21H
END START
