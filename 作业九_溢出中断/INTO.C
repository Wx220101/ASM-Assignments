#include <stdio.h>
#include <dos.h>

/* Turbo C 2.0 下编译；使用内联汇编检查 OF，不使用 JO / JNO */

static int a = 32767;               /* 7FFFH */
static int b = 1;
static unsigned int flags;
static int overflow_happened = 0;

/* 自定义 4 号中断服务程序：记录溢出已经发生 */
void interrupt new_int4(void) {
    overflow_happened = 1;
}

int main(void) {
    void interrupt (*old_handler)(void);

    old_handler = getvect(4);       /* 保存旧的 INTO 向量 */
    setvect(4, new_int4);           /* 安装新的 INTO 向量 */

    /* 内联汇编完成有符号加法，并取出标志寄存器 */
    asm mov ax, a
    asm add ax, b          /* 7FFFH + 1 -> OF = 1 */
    asm pushf
    asm pop flags

    /* 用 TEST 检查第 11 位（OF），不采用 JO / JNO */
    if (flags & 0x0800) {
        printf("OF=1: signed overflow detected (checked by TEST)\n");
    } else {
        printf("OF=0: no signed overflow\n");
    }

    /* 重新制造溢出，然后执行 INTO 指令 */
    a = 32767;
    b = 1;
    asm mov ax, a
    asm add ax, b
    geninterrupt(4);                /* 等价于 INTO */

    if (overflow_happened) {
        printf("INT 4 handler executed\n");
    }

    asm xor ax, ax                  /* 清 CF、OF，避免误触发 */
    setvect(4, old_handler);        /* 恢复旧向量 */

    return 0;
}
