ENTRY(start)
SECTIONS {
  /* Load address */
  . = 1M;
  .multiboot : { *(.multiboot) }
  .multiboot_2 : { *(.multiboot_2) }
  .text : { *(.text) }
  .data : { *(.data) }
  .bss : { *(.bss) }
}