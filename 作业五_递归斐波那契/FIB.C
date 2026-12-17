#include <stdio.h>

/*
 * F(100) = 354224848179261915075，需要约 69 位二进制，
 * 用 3 个 32 位无符号数（96 位）表示，低字在前。
 *
 * 说明：本程序在 gcc/clang 等 32/64 位编译器下编译（unsigned int 为 32 位）。
 * Turbo C 2.0 的 unsigned int 只有 16 位，若要在 TC 下运行，需要把
 * limb 改为 unsigned long，并把 64 位的进位/除法改成 16 位分段处理。
 */
#define LIMBS 3

typedef struct {
    unsigned int limb[LIMBS];
} BigInt;

static BigInt memo[101];        /* 记忆化：保存已经算过的 F(n) */
static int computed[101];       /* 标记 F(n) 是否已经计算 */

/* 把 a 清零 */
static void big_zero(BigInt *a) {
    int i;
    for (i = 0; i < LIMBS; i++) {
        a->limb[i] = 0;
    }
}

/* 把 src 复制到 dst */
static void big_copy(BigInt *dst, const BigInt *src) {
    int i;
    for (i = 0; i < LIMBS; i++) {
        dst->limb[i] = src->limb[i];
    }
}

/* dst = dst + src，多精度加法 */
static void big_add(BigInt *dst, const BigInt *src) {
    unsigned long long carry = 0;
    int i;
    for (i = 0; i < LIMBS; i++) {
        unsigned long long sum = (unsigned long long)dst->limb[i]
                               + src->limb[i] + carry;
        dst->limb[i] = (unsigned int)(sum & 0xFFFFFFFFu);
        carry = sum >> 32;
    }
}

/* 递归求 F(n)，返回指向 memo[n] 的指针 */
static BigInt *fib(int n) {
    if (n < 2) {
        big_zero(&memo[n]);
        memo[n].limb[0] = (unsigned int)n;
        computed[n] = 1;
        return &memo[n];
    }
    if (computed[n]) {
        return &memo[n];        /* 已经算过，直接返回 */
    }
    big_copy(&memo[n], fib(n - 1));
    big_add(&memo[n], fib(n - 2));
    computed[n] = 1;
    return &memo[n];
}

/* 输出 96 位无符号整数的十进制形式 */
static void print_big(const BigInt *value) {
    BigInt t = *value;
    char buf[40];
    int k = 0;
    int i;

    do {
        unsigned long long rem = 0;
        for (i = LIMBS - 1; i >= 0; i--) {
            unsigned long long cur = (rem << 32) | t.limb[i];
            t.limb[i] = (unsigned int)(cur / 10);
            rem = cur % 10;
        }
        buf[k++] = (char)('0' + (int)rem);
    } while (!(t.limb[0] == 0 && t.limb[1] == 0 && t.limb[2] == 0));

    while (k > 0) {
        putchar(buf[--k]);
    }
    putchar('\n');
}

int main(void) {
    int n;
    BigInt *result;

    do {
        printf("Please input n (1-100): ");
        scanf("%d", &n);
        if (n < 1 || n > 100) {
            printf("Input error, try again!\n");
        }
    } while (n < 1 || n > 100);

    result = fib(n);
    printf("F(n) = ");
    print_big(result);

    return 0;
}
