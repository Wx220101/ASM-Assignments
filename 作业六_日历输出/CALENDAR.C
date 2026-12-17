#include <stdio.h>

static const int acc_days[12] = {
    0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334
};

static const int month_days[12] = {
    31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31
};

static const char *month_names[12] = {
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
};

/* 判断闰年 */
static int is_leap(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
}

/* 求 year 年 month 月 1 日是星期几：0=周日，1=周一，...，6=周六 */
static int weekday_of_first(int year, int month) {
    long days = (long)(year - 1900) * 365;
    int y;

    for (y = 1900; y < year; y++) {
        if (is_leap(y)) {
            days++;
        }
    }

    days += acc_days[month - 1];
    if (month > 2 && is_leap(year)) {
        days++;
    }
    days += 1;                      /* 当月 1 日这一天 */

    return (int)(days % 7);
}

int main(void) {
    int year, month;
    int first, days, day, col;

    printf("Please input year (1900-2099): ");
    scanf("%d", &year);
    printf("Please input month (1-12): ");
    scanf("%d", &month);

    if (year < 1900 || year > 2099 || month < 1 || month > 12) {
        printf("Input error!\n");
        return 1;
    }

    first = weekday_of_first(year, month);

    printf("\n%d  %s\n", year, month_names[month - 1]);
    printf("Su Mo Tu We Th Fr Sa\n");

    for (col = 0; col < first; col++) {
        printf("   ");
    }

    days = month_days[month - 1];
    if (month == 2 && is_leap(year)) {
        days = 29;
    }

    col = first;
    for (day = 1; day <= days; day++) {
        printf("%2d ", day);
        col++;
        if (col == 7) {
            printf("\n");
            col = 0;
        }
    }
    if (col != 0) {
        printf("\n");
    }

    return 0;
}
