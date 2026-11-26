"""check_isa.py -- fail the build if main.lst uses an instruction the core lacks.

The list must match control.v (not the full RV32I list): GCC compiles for
-march=rv32i, which also allows BLT/BGEU/SLTU/AUIPC/LB/SH ... that this CPU
does not implement.  Usage:  python check_isa.py main.lst
"""
import re
import sys

# exactly what control.v decodes
OK = {
    "add", "sub", "and", "or", "xor", "slt", "sll", "srl",
    "addi", "andi", "ori", "xori", "slti", "slli", "srli",
    "lw", "sw", "beq", "bne", "lui", "jal", "jalr",
}

# objdump line:  "   1c:\t00a00513          \taddi\ta0,zero,10"
LINE = re.compile(r"^\s*([0-9a-f]+):\s+([0-9a-f]{8})\s+(\S+)")

bad = []
count = 0
with open(sys.argv[1] if len(sys.argv) > 1 else "main.lst") as f:
    for line in f:
        m = LINE.match(line)
        if not m:
            continue
        count += 1
        if m.group(3) not in OK:
            bad.append(line.rstrip())

if count == 0:
    print("check_isa: ERROR no instructions found (wrong file?)")
    sys.exit(1)
if bad:
    print("check_isa: FAIL - unsupported instruction(s):")
    for b in bad:
        print("  " + b)
    sys.exit(1)
print("check_isa: OK (%d instructions)" % count)
