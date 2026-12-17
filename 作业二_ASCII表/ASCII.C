#include <stdio.h>

int main(void) {
    int i;

    for (i = 0; i < 26; i++) {
        putchar('a' + i);                /* 输出字母 */
        putchar(' ');                    /* 输出分隔空格 */
        if ((i + 1) % 13 == 0) {         /* 每 13 个换一行 */
            putchar('\n');
        }
    }

    return 0;
}
