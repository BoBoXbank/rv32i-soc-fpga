"""bin2hex.py -- main.bin -> main.hex for $readmemh (one 32-bit word per line).

RISC-V is little-endian: bytes b0 b1 b2 b3 form the word b3b2b1b0.
The file is padded with 00000000 up to WORDS lines (= imem WORDS = 256),
and the build fails if the program is larger than IMEM.
Usage:  python bin2hex.py main.bin main.hex [WORDS]
"""
import sys

src, dst = sys.argv[1], sys.argv[2]
words = int(sys.argv[3]) if len(sys.argv) > 3 else 256

data = open(src, "rb").read()
data += b"\x00" * ((4 - len(data) % 4) % 4)
n = len(data) // 4
if n > words:
    print("bin2hex: ERROR program is %d words, IMEM has only %d" % (n, words))
    sys.exit(1)

with open(dst, "w") as f:
    for i in range(words):
        if i < n:
            w = int.from_bytes(data[4 * i:4 * i + 4], "little")
        else:
            w = 0
        f.write("%08x\n" % w)
print("bin2hex: %d of %d words used -> %s" % (n, words, dst))
