;==============================================================
; DATA.ASM：公用数据段
; 四个模块通过同名的 DATASEG（PUBLIC 组合）合并成一个数据段
;==============================================================
PUBLIC YEAR, MONTH
PUBLIC ASK_YEAR, ASK_MONTH, ERRMSG, WEEKHEAD
PUBLIC MONTH_TAB, DAYS_TAB

STACKSEG SEGMENT STACK 'STACK'
    DW 200h DUP(0)
STACKSEG ENDS

DATASEG SEGMENT PUBLIC 'DATA'
    ASK_YEAR  DB 'Please input year (1900-2099): $'
    ASK_MONTH DB 'Please input month (1-12): $'
    ERRMSG    DB 0DH, 0AH, 'Input error, try again!', 0DH, 0AH, '$'
    WEEKHEAD  DB 'Su Mo Tu We Th Fr Sa', 0DH, 0AH, 0

    YEAR      DW 0
    MONTH     DB 0

    MONTH_TAB DW M1, M2, M3, M4, M5, M6, M7, M8, M9, M10, M11, M12
    M1  DB 'January', 0
    M2  DB 'February', 0
    M3  DB 'March', 0
    M4  DB 'April', 0
    M5  DB 'May', 0
    M6  DB 'June', 0
    M7  DB 'July', 0
    M8  DB 'August', 0
    M9  DB 'September', 0
    M10 DB 'October', 0
    M11 DB 'November', 0
    M12 DB 'December', 0

    DAYS_TAB DB 31,28,31,30,31,30,31,31,30,31,30,31
DATASEG ENDS

END
