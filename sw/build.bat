@echo off
rem build.bat -- main.c -> main.hex (copied to the Quartus project folder)
rem Run from anywhere:  sw\build.bat
rem Toolchain prefix: set CROSS before running if yours is different, e.g.
rem   set CROSS=riscv64-unknown-elf-
setlocal
cd /d "%~dp0"
if "%CROSS%"=="" set CROSS=riscv-none-elf-

%CROSS%gcc -march=rv32i -mabi=ilp32 -O0 -ffreestanding -nostdlib -T link.ld crt0.S main.c -o main.elf || goto :fail
%CROSS%objdump -d -M no-aliases main.elf > main.lst || goto :fail
python check_isa.py main.lst || goto :fail
%CROSS%objcopy -O binary main.elf main.bin || goto :fail
python bin2hex.py main.bin main.hex 256 || goto :fail
copy /y main.hex ..\main.hex > nul || goto :fail
echo build: done  (main.hex copied to the project folder)
exit /b 0

:fail
echo build: FAILED
exit /b 1
