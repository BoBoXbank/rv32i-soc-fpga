# crt0.S -- startup code: runs before main()
# Uses only lui/addi/jal (no la/call: they may expand to AUIPC, which this core lacks).
    .section .text.start
    .globl _start
_start:
    lui  sp, %hi(_stack_top)        # sp = top of DMEM (stack grows down)
    addi sp, sp, %lo(_stack_top)
    jal  ra, main                   # call main()
hang:
    jal  x0, hang                   # main() returned: stay here forever
