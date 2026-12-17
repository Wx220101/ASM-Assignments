;==============================================================
; 作业一：Hello world
; 传统方式：源程序 -> MASM 汇编 -> LINK 链接 -> 生成 HELLO.EXE
;==============================================================
.MODEL SMALL                    ; 小内存模型：代码段与数据段各不超过 64KB
.STACK 100h                     ; 堆栈段 256 字节

.DATA
    HELLO DB 'Hello world!', 0DH, 0AH, '$'   ; 0DH 回车，0AH 换行，'$' 为 9 号功能的结束符

.CODE
START:
    MOV AX, @DATA               ; 取数据段段基址（链接后由重定位表填入）
    MOV DS, AX                  ; DS 指向数据段

    MOV DX, OFFSET HELLO        ; DX = 字符串首地址（偏移量）
    MOV AH, 09H                 ; DOS 功能号 09H：输出以 '$' 结尾的字符串
    INT 21H

    MOV AX, 4C00H               ; DOS 功能号 4CH：带返回码结束程序
    INT 21H
END START                       ; 入口点为 START
