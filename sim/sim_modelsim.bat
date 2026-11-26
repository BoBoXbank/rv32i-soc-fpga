@echo off
rem sim_modelsim.bat -- run the whole-SoC test with ModelSim-Altera (needs ..\main.hex)
rem Usage: sim\sim_modelsim.bat   (vlib/vlog/vsim must be on PATH)
setlocal
cd /d "%~dp0"
set RTL=../soc_top.v ../rv32i_core.v ../control.v ../alu.v ../imm_gen.v ../next_pc.v ../regfile.v ../imem.v ../dmem.v ../addr_decoder.v ../gpio.v ../hex7seg.v
if not exist work vlib work || goto :fail
vlog -quiet tb_soc.v pll25_sim.v %RTL% || goto :fail
vsim -c tb_soc -do "run -all; quit -f" || goto :fail
exit /b 0
:fail
echo sim: FAILED
exit /b 1
