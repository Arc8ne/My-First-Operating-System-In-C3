module interrupts;

import gdt;
import debug_port;

alias InterruptServiceRoutine = fn void();
constset GateType : char {
  TASK_GATE = 0x5,
  SIXTEEN_BIT_INTERRUPT_GATE = 0x6,
  SIXTEEN_BIT_TRAP_GATE = 0x7,
  THIRTY_TWO_BIT_INTERRUPT_GATE = 0xE,
  THIRTY_TWO_BIT_TRAP_GATE = 0xF,
}
struct InterruptDescriptor @packed {
  ushort offset_part_1;
  ushort segment_selector;
  char reserved;
  char gate_type_reserved_dpl_and_present_byte;
  ushort offset_part_2;
}
struct IdtDescriptor @packed {
  ushort size;
  uint offset;
}

const sz NUM_INTERRUPTS = 256;

<* Note: `privilege_level` must be a value from 0 to 3. *>
fn InterruptDescriptor create_interrupt_descriptor(InterruptServiceRoutine isr, ushort segment_selector, GateType gate_type, char privilege_level) {
  uint isr_offset = (uint)(uptr)isr;
  return {
    .offset_part_1 = (ushort)isr_offset,
    .segment_selector = segment_selector,
    .gate_type_reserved_dpl_and_present_byte = (char)gate_type | (privilege_level << 5) | 0b10000000,
    .offset_part_2 = (ushort)(isr_offset >> 16),
  };
}
fn void default_isr() <INTERRUPT_NUMBER> @naked {
  asm(@sprintf(`
    pushal
    pushl $$%s
    call generic_interrupt_handler
    add $$4, %%esp
    popal
    iret
  `, INTERRUPT_NUMBER));
}
macro InterruptServiceRoutine[*] @generate_isrs() {
  InterruptServiceRoutine[NUM_INTERRUPTS] $isrs;
  $for var $i = 0; $i < $isrs.len; $i++:
    $isrs[$i] = &default_isr{$i};
  $endfor
  return $isrs;
}

InterruptServiceRoutine[NUM_INTERRUPTS] isrs = @generate_isrs();
InterruptDescriptor[NUM_INTERRUPTS] idt @export @asmname("idt") @used @nostrip;
IdtDescriptor idt_descriptor @export @asmname("idt_descriptor") @used @nostrip = {
  .size = idt.len * InterruptDescriptor::size - 1,
  .offset = (uint)(uptr)&idt,
};

fn void init_idt() {
  for (sz i = 0; i < idt.len; i++) {
    idt[i] = create_interrupt_descriptor(isrs[i], gdt::KERNEL_CODE_SEGMENT_SELECTOR, THIRTY_TWO_BIT_INTERRUPT_GATE, 0);
  }
}
fn void load_idt() @naked {
  asm(`
    lidt idt_descriptor
    sti
    ret
  `);
}