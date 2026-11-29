import std::io;

fn void main() {
  const NUM_INTERRUPTS = 256;
  for (int interrupt_number = 1; interrupt_number <= NUM_INTERRUPTS; interrupt_number++) {
    io::printfn("extern fn void int_%s_isr();", interrupt_number);
  }
  io::printn();
  io::printn("InterruptDescriptor[*] interrupt_descriptors = {");
  for (int interrupt_number = 1; interrupt_number <= NUM_INTERRUPTS; interrupt_number++) {
    io::printn("  {");
    io::printfn("    .offset = (uint)(uptr)&int_%s_isr,", interrupt_number);
    io::printn("    .segment_selector = kernel_code_segment_selector,");
    io::printn("    .gate_type = THIRTY_TWO_BIT_INTERRUPT_GATE,");
    io::printn("    .privilege_level = 0,");
    io::printn("  },");
  }
  io::printn("};");
}