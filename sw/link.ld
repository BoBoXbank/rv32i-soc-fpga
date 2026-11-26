/* link.ld -- software view of the SoC memory map (must match soc_top.v)
 *   IMEM : 0x0000_0000, 256 words = 1 KB   (imem #(.WORDS(256)))
 *   DMEM : 0x1000_0000,  64 words = 256 B  (dmem #(.WORDS(64)))
 */
OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY {
    IMEM (rx) : ORIGIN = 0x00000000, LENGTH = 1K
    DMEM (rw) : ORIGIN = 0x10000000, LENGTH = 256
}

_stack_top = ORIGIN(DMEM) + LENGTH(DMEM);   /* 0x1000_0100 */

SECTIONS {
    .text : {
        *(.text.start)                  /* _start must be at address 0 */
        *(.text*)
    } > IMEM
    .rodata : { *(.rodata*) *(.srodata*) } > IMEM
    .data   : { *(.data*)   *(.sdata*)   } > DMEM
    .bss    : { *(.bss*) *(.sbss*) *(COMMON) } > DMEM
    /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) *(.riscv.attributes) }
}

/* The data bus cannot read IMEM, and crt0 does not copy .data or clear .bss. */
ASSERT(SIZEOF(.rodata) == 0, "ERROR: const data in IMEM - CPU cannot read IMEM through data bus")
ASSERT(SIZEOF(.data)   == 0, "ERROR: initialized global variable is not supported")
ASSERT(SIZEOF(.bss)    == 0, "ERROR: global variable - crt0 does not clear .bss, use locals")
