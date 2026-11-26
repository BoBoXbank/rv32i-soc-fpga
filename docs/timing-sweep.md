# PLL clock sweep (earlier LED version of the core)

This sweep was run on the earlier version of this design (same single-cycle core, LED output only, before the 7-segment GPIO was added). It shows how far the single-cycle datapath can be clocked on the Cyclone II EP2C20F484C7 (Slow Model, 85 °C).

| Run | CPU clock source | Freq (MHz) | Period (ns) | Fitter effort | Setup slack (ns) | Fmax (MHz) | Hold slack (ns) | Result |
|---|---|---|---|---|---|---|---|---|
| 0 | CLOCK_50 direct | 50.000 | 20.000 | Auto | -7.013 | 37.02 | - | FAIL |
| 1 | Counter clock divider /2 | 25.000 | 40.000 | Auto | +7.586 | 30.85 | +0.445 | pass (replaced by PLL) |
| 2 | ALTPLL ×18/25 | 36.000 | 27.777 | Auto | +0.393 | 36.52 | +0.445 | pass |
| 3 | ALTPLL ×8/11 | 36.364 | 27.500 | Auto | -2.069 | 33.82 | +0.445 | FAIL (Auto Fit stopped optimizing) |
| 4 | ALTPLL ×8/11 | 36.364 | 27.500 | Standard | +0.204 | 36.64 | +0.445 | pass |
| 5 | ALTPLL ×19/26 | 36.538 | 27.368 | Standard | +0.399 | 37.08 | +0.445 | pass |
| 6 | **ALTPLL ×17/23** | **36.957** | **27.058** | **Standard** | **+0.048** | **37.02** | **+0.445** | **final** |

- Critical path (run 6): `pc → imem → regfile/ALU → regfile write`, data delay 27.047 ns.
- The next PLL setting above 36.957 MHz is 37.037 MHz (×20/27, 27.000 ns), which is shorter than the 27.047 ns data delay, so it cannot pass.
- Constraints: `create_clock` on CLOCK_50 (20 ns) + `derive_pll_clocks`.

The current SoC in this repository runs at 25 MHz (PLL ×1/2) as required by the lab sheet; see `docs/sta.summary.txt` (setup slack +6.175 ns).
