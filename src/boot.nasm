%include "src/multiboot-header.nasm"
%include "src/multiboot-2-header.nasm"

%define MULTIBOOT2_BOOTLOADER_MAGIC 0x36d76289

extern kernel_main
extern generic_interrupt_handler

extern multiboot2_info_ptr

; Export all functions defined in this file with their respective sizes as it is required by the ELF format. This is done because it could be useful when debugging or implementing call tracing.
global start:function start_func_size
global enable_paging:function enable_paging_func_size
global init_gdtr:function

section .text
start:
  ; At this point of execution:
  ; - The bootloader (i.e. GRUB) has loaded the kernel into 32-bit protected mode on an x86 system.
  ; - Interrupts are disabled.
  ; - Paging is disabled.
  ; - The processor state is as defined in the Multiboot standard.
  ; - The kernel has full control of the CPU.
  ; - The kernel can only make use of hardware features and any code it provides as part of itself.
  ; - There are no security restrictions, safeguards, and debugging mechanisms apart from what the kernel provides itself.

  ; Ensure that interrupts are disabled until we set up an IDT.
  cli

  ; Set up the stack (which is required by higher-level languages like C).
  mov esp, stack_top

  ; At this stage, crucial processor state should be initialized before the high-level kernel is entered as it is best to minimize the early environment where crucial features are offline. Since the processor has not been fully initialized yet, features such as floating point instructions and instruction set extensions will not have been initialized yet. C++ features like global constructors and exceptions will require runtime support to work.
  ; The following tasks should be completed at this stage:
  ; - Loading the GDT.
  ; - Enabling paging.
  ; - Initialize the floating point instructions feature of the processor.
  ; - Initialize the instruction set extensions of the processor.

  cmp eax, MULTIBOOT2_BOOTLOADER_MAGIC
  ; TODO: Handle case where the register does not contain the above value.

  mov [multiboot2_info_ptr], ebx

  ; The ABI requires the stack to be 16-byte aligned at the time of the call instruction (which pushes a return pointer that is 4 bytes in size afterwards). Since the stack was originally 16-byte aligned and we have pushed 0 (which is a multiple of 16) bytes of data onto it so far, the alignment has been preserved and thus the call is well-defined.
  call kernel_main

  .halt:
    hlt
    jmp .halt
start_func_size equ $ - start

; Note: It is recommended that interrupts be disabled prior to loading the GDT.
init_gdtr:
  %define CODE_SEGMENT_SELECTOR [esp + 4]
  %define DATA_SEGMENT_SELECTOR [esp + 8]

  ; It is important to reload the segment registers after this instruction.
  lgdt [gdt_descriptor]

  mov ax, CODE_SEGMENT_SELECTOR
  mov [post_lgdt_far_jmp_params + 4], ax
  ; Perform a far jump to the last instruction of this function to reload the code segment register.
  jmp far [post_lgdt_far_jmp_params]
  ; jmp 0x8:.load_segment_registers

  .load_segment_registers:
    mov ax, DATA_SEGMENT_SELECTOR
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    ret

  %undef CODE_SEGMENT_SELECTOR
  %undef DATA_SEGMENT_SELECTOR

; This function enables paging in protected mode.
; Parameters:
; - The page directory's physical address (4 bytes)
enable_paging:
  ; Load the CR3 register with the page directory's address.
  mov eax, [esp + 4]
  mov cr3, eax

  ; Set the paging (PG) and protection (PE) bits of the CR0 register.
  mov eax, cr0
  or eax, 0b10000000000000000000000000000001
  mov cr0, eax

  ret
enable_paging_func_size equ $ - enable_paging

; --- Start of interrupt service routines ---
%macro isr_for_int_with_err_code 1
int_%{1}_isr:
  pushad
  push %1
  call generic_interrupt_handler
  add esp, 4
  popad
  iret
global int_%{1}_isr:function
%endmacro

%macro isr_for_int_with_no_err_code 1
int_%{1}_isr:
  pushad
  push %1
  call generic_interrupt_handler
  add esp, 4
  popad
  iret
global int_%{1}_isr:function
%endmacro

%assign i 0
%rep 8
  isr_for_int_with_no_err_code i
  %assign i i + 1
%endrep

isr_for_int_with_err_code 8

isr_for_int_with_no_err_code 9

%assign i 10
%rep 5
  isr_for_int_with_err_code i
  %assign i i + 1
%endrep

%assign i 15
%rep 2
  isr_for_int_with_no_err_code i
  %assign i i + 1
%endrep

isr_for_int_with_err_code 17

%assign i 18
%rep 3
  isr_for_int_with_no_err_code i
  %assign i i + 1
%endrep

isr_for_int_with_err_code 21

%assign i 22
%rep 234
  isr_for_int_with_no_err_code i
  %assign i i + 1
%endrep
; --- End of interrupt service routines ---

section .data
extern gdt_descriptor

post_lgdt_far_jmp_params:
; Offset (4 bytes) - The address to far jump to after executing the `lgdt` instruction.
dd init_gdtr.load_segment_registers
; Code segment selector (2 bytes)
dw 0

section .bss
align 16
stack_bottom:
; Stack size: 16 KiB
resb 16384
stack_top:
