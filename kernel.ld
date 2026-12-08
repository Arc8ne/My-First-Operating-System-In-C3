ENTRY(start)
SECTIONS {
  /* Load address */
  . = 1M;
  .multiboot : { *(.multiboot) }
  .multiboot_2 : { *(.multiboot_2) }
  .init_array :
  {
    __init_array_start = .;
    *(.init_array.1)
    __init_array_end = .;
  }
  .text : { *(.text) }
  .data : { *(.data) }
  .bss : { *(.bss) }
}