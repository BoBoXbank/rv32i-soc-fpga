@echo off
rem sim.bat -- run the whole-SoC test with Icarus Verilog (needs ..\main.hex from sw\build.bat)
setlocal
cd /d "%~dp0"
set RTL=../soc_top.v ../rv32i_core.v ../control.v ../alu.v ../imm_gen.v ../next_pc.v ../regfile.v ../imem.v ../dmem.v ../addr_decoder.v ../gpio.v ../hex7seg.v
iverilog -g2005 -o tb_soc.vvp tb_soc.v pll25_sim.v %RTL% || goto :fail
vvp -n tb_soc.vvp || goto :fail
exit /b 0
:fail
echo sim: FAILED
exit /b 1
