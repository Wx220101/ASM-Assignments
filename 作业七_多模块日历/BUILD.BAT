@ECHO OFF
REM ============================================================
REM 作业七：多模块日历的编译与链接
REM 在 DOSBox 中把本目录挂载为 C: 后执行 BUILD.BAT
REM ============================================================
MASM /MX MAIN.ASM;
MASM /MX DATA.ASM;
MASM /MX DATE.ASM;
MASM /MX DISPLAY.ASM;

REM 把 4 个目标文件链接成一个可执行文件 CAL7.EXE
LINK MAIN+DATA+DATE+DISPLAY, CAL7.EXE;

ECHO.
ECHO Build finished: CAL7.EXE
