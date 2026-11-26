# SV32IO.sdc -- timing constraints for TimeQuest
# CLOCK_50 is the 50 MHz board oscillator (period 20 ns).
create_clock -name CLOCK_50 -period 20.000 [get_ports CLOCK_50]
# Let TimeQuest create the PLL output clock (c0 = 25 MHz, 40 ns) from pll25's settings.
derive_pll_clocks
derive_clock_uncertainty
