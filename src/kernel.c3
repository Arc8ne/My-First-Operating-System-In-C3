module kernel;

import debug_port;

struct CodeSegment {
  uint base;
}
struct DataSegment {
  uint base;
}
struct GdtDescriptor {
  ushort size;
  uint offset;
}
struct Multiboot2Info {
  uint total_size;
  uint reserved;
}

CodeSegment[*] code_segments = {{}};
DataSegment[*] data_segments = {{}};
const ushort GDT_SIZE = ulong::size * (1 + code_segments.len + data_segments.len);
char[GDT_SIZE] raw_gdt;
GdtDescriptor gdt_descriptor @export @asmname("gdt_descriptor") = {
  .size = GDT_SIZE - 1,
  .offset = (uint)(void*)&raw_gdt,
};
Multiboot2Info* multiboot2_info_ptr @export @asmname("multiboot2_info_ptr");
String[] interrupt_names;

fn void generic_interrupt_handler(char interrupt_number) @export @asmname("generic_interrupt_handler") {
  String interrupt_name = "unknown";
  if (interrupt_number < interrupt_names.len) {
    interrupt_name = interrupt_names[interrupt_number];
  }
  debug_port::printn("[Kernel] Interrupt: ", interrupt_number, ": ", interrupt_name);
}

fn void kernel_main() @export @asmname("kernel_main") {
  debug_port::printn("[Kernel] Hello user.");
}