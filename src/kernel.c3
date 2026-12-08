module kernel;

import multiboot_2_header;
import gdt;
import debug_port;
import com1_serial_port;
import io;
import interrupts;

const uint MULTIBOOT_2_BOOTLOADER_MAGIC_NUMBER = 0x36D76289;

char[16384] stack @export @asmname("stack") @used @nostrip @align(16);

fn void start() @naked @noreturn @export @asmname("start") @used {
  // At this point of execution:
  // - The bootloader (i.e. GRUB) has loaded the kernel into 32-bit protected mode on an x86 system.
  // - Interrupts are disabled.
  // - Paging is disabled.
  // - The processor state is as defined in the Multiboot standard.
  // - The kernel has full control of the CPU.
  // - The kernel can only make use of hardware features and any code it provides as part of itself.
  // - There are no security restrictions, safeguards, and debugging mechanisms apart from what the kernel provides itself.

  // Ensure that interrupts are disabled until we set up an IDT.
  asm("cli");

  // Set up the stack (which is required by higher-level languages like C & C3).
  asm(
    @sprintf(`
      mov $$stack, %%esp
      add $$%s, %%esp
    `, stack.len)
  );

  // At this stage, crucial processor state should be initialized before the high-level kernel is entered as it is best to minimize the early environment where crucial features are offline. Since the processor has not been fully initialized yet, features such as floating point instructions and instruction set extensions will not have been initialized yet. C++ features like global constructors and exceptions will require runtime support to work.
  // The following tasks should be completed at this stage:
  // - Loading the GDT.
  // - Enabling paging.
  // - Initialize the floating point instructions feature of the processor.
  // - Initialize the instruction set extensions of the processor.

  asm(`
    push %eax
    mov %ebx, multiboot2_info_ptr
  `);
  // Note: The ABI requires the stack to be 16-byte aligned at the time of the call instruction (which pushes a return pointer that is 4 bytes in size afterwards).
  asm("call kernel_main");
  asm(`
    halt_indefinitely:
      hlt
      jmp halt_indefinitely
  `);
}
fn void load_gdt() @naked {
  asm(@sprintf(`
    lgdtl gdt_descriptor
    ljmp $$%s, $$load_segment_registers
    load_segment_registers:
      mov $$%s, %%ax
      mov %%ax, %%ds
      mov %%ax, %%es
      mov %%ax, %%fs
      mov %%ax, %%gs
      mov %%ax, %%ss
      ret
  `, gdt::KERNEL_CODE_SEGMENT_SELECTOR, gdt::KERNEL_DATA_SEGMENT_SELECTOR));
}

struct Multiboot2Info {
  uint total_size;
  uint reserved;
}

Multiboot2Info* multiboot2_info_ptr @export @asmname("multiboot2_info_ptr") @used @nostrip;
const NUM_INTERRUPTS = 256;
String[NUM_INTERRUPTS] interrupt_names = {
  [0] = "divide_error",
  [1] = "debug_exception",
  [2] = "nmi_exception",
  [3] = "breakpoint",
  [4] = "overflow",
  [5] = "bound_range_exceeded",
  [6] = "invalid_opcode",
  [7] = "device_not_available",
  [8] = "double_fault",
  [9] = "coprocessor_segment_overrun",
  [10] = "invalid_tss",
  [11] = "segment_not_present",
  [12] = "stack_segment_fault",
  [13] = "general_protection",
  [14] = "page_fault",
  [15] = "intel_reserved",
  [16] = "x87_fpu_floating_point_error",
  [17] = "alignment_check",
  [18] = "machine_check",
  [19] = "simd_floating_point_exception",
  [20] = "virtualization_exception",
  [21] = "control_protection_exception",
  [32] = "master_pic_irq_0",
  [33] = "master_pic_irq_1",
  [34] = "master_pic_irq_2",
  [35] = "master_pic_irq_3",
  [36] = "master_pic_irq_4",
  [37] = "master_pic_irq_5",
  [38] = "master_pic_irq_6",
  [39] = "master_pic_irq_7",
  [40] = "slave_pic_irq_0",
  [41] = "slave_pic_irq_1",
  [42] = "slave_pic_irq_2",
  [43] = "slave_pic_irq_3",
  [44] = "slave_pic_irq_4",
  [45] = "slave_pic_irq_5",
  [46] = "slave_pic_irq_6",
  [47] = "slave_pic_irq_7",
};

fn void generic_interrupt_handler(uint interrupt_number) @export @asmname("generic_interrupt_handler") {
  String interrupt_name = "unknown";
  if (interrupt_number < interrupt_names.len) {
    interrupt_name = interrupt_names[interrupt_number];
  }
  debug_port::printfn("Interrupt %s (0x%x): %s", interrupt_number, interrupt_number, interrupt_name);
}

const char MASTER_PIC_COMMAND_PORT = 0x20;
const char MASTER_PIC_DATA_PORT = 0x21;
const char SLAVE_PIC_COMMAND_PORT = 0xA0;
const char SLAVE_PIC_DATA_PORT = 0xA1;
// Note: ICW stands for initialization Control Word.
const char ICW1_INIT = 0x10;
// Indicates that ICW4 will be present.
const char ICW1_ICW4 = 0x01;
const char ICW4_8086 = 0x01;
const char CASCADE_IRQ = 2;
// This assumes that the system has 2 PICs which should be the case for most BIOS and modern systems.
fn void remap_pic() {
  char master_pic_vector_offset = 0x20;
  char slave_pic_vector_offset = master_pic_vector_offset + 8;
  // Start the initialization sequence (in cascade mode).
  io::write_byte_to_io_port(MASTER_PIC_COMMAND_PORT, ICW1_INIT | ICW1_ICW4);
  io::wait();
  io::write_byte_to_io_port(SLAVE_PIC_COMMAND_PORT, ICW1_INIT | ICW1_ICW4);
  io::wait();
  io::write_byte_to_io_port(MASTER_PIC_DATA_PORT, master_pic_vector_offset);
  io::wait();
  io::write_byte_to_io_port(SLAVE_PIC_DATA_PORT, slave_pic_vector_offset);
  io::wait();
  // Indicate to the master PIC that there is a slave PIC at IRQ 2.
  io::write_byte_to_io_port(MASTER_PIC_DATA_PORT, CASCADE_IRQ << 2);
  io::wait();
  // Indicate its cascade identity to the slave PIC.
  io::write_byte_to_io_port(SLAVE_PIC_DATA_PORT, CASCADE_IRQ);
  io::wait();
  // Have both PICs use 8086 mode, not 8080 mode.
  io::write_byte_to_io_port(MASTER_PIC_DATA_PORT, ICW4_8086);
  io::wait();
  io::write_byte_to_io_port(SLAVE_PIC_DATA_PORT, ICW4_8086);
  io::wait();
  // Unmask both PICs.
  io::write_byte_to_io_port(MASTER_PIC_DATA_PORT, 0);
  io::wait();
  io::write_byte_to_io_port(SLAVE_PIC_DATA_PORT, 0);
  io::wait();
}

fn void panic(String summary, String file, String function, int line, String fmt, any[] args) {
  debug_port::printn("A panic occurred.");
  debug_port::printfn("File: %s", file);
  debug_port::printfn("Function: %s", function);
  debug_port::printfn("Line: %s", line);
  debug_port::printfn("Format string: %s", fmt);
  if (args.len > 0) {
    debug_port::printn("Format string arguments:");
    foreach (any arg : args) {
      debug_port::printfn("- %s", arg);
    }
  } else {
    debug_port::printn("No arguments passed with format string.");
  }
  asm("xchg %bx, %bx");
  breakpoint();
}

alias InitFn = fn void();
extern InitFn __init_array_start @asmname("__init_array_start");
extern InitFn __init_array_end @asmname("__init_array_end");
<* Required to be able to use C3 interfaces (dynamic dispatch) without panics at runtime due to uninitialized function/method pointers (uninitialized vtables). *>
fn void call_all_init_functions() {
  for (InitFn* init_fn = &__init_array_start; init_fn < &__init_array_end; init_fn++) {
    (*init_fn)();
  }
}

struct Multiboot2InfoTagHeader {
  uint type;
  uint size;
}
constset Multiboot2BootInfoTagType : uint {
  ACPI_OLD_RSDP = 14,
}
alias Multiboot2VisitorCallback = fn bool(Multiboot2InfoTagHeader* multiboot2_info_tag_header);
fn void visit_multiboot2_info(Multiboot2VisitorCallback callback) {
  for (uptr curr = (uptr)multiboot2_info_ptr + Multiboot2Info::size; curr < (uptr)multiboot2_info_ptr + multiboot2_info_ptr.total_size;) {
    Multiboot2InfoTagHeader* curr_multiboot2_info_tag_header = (Multiboot2InfoTagHeader*)curr;
    bool should_continue = callback(curr_multiboot2_info_tag_header);
    if (!should_continue) break;
    curr += curr_multiboot2_info_tag_header.size;
    while (curr % 8 != 0) curr++;
  }
}

struct SdtHeader @packed {
  char[4] signature;
  uint length;
  char revision;
  char checksum;
  char[6] oem_id;
  char[8] oem_table_id;
  uint oem_revision;
  uint creator_id;
  uint creator_revision;
}
<* Can be used when verifying the checksum of an SDT containing this header. *>
fn char SdtHeader.get_sum(&self) {
  char sum = 0;
  char* base = (char*)self;
  for (sz i = 0; i < SdtHeader::size; i++) {
    sum += *(base + i);
  }
  return sum;
}
struct AcpiRsdt @packed {
  SdtHeader sdt_header;
}
fn uint AcpiRsdt.num_entries(&self) {
  return (self.sdt_header.length - SdtHeader::size) / 4;
}
struct Acpi1Rsdp @packed {
  char[8] signature;
  char checksum;
  char[6] oem_id;
  char revision;
  AcpiRsdt* rsdt;
}
fn bool rsdp_seeker(Multiboot2InfoTagHeader* multiboot2_info_tag_header) {
  if (multiboot2_info_tag_header.type != (uint)Multiboot2BootInfoTagType.ACPI_OLD_RSDP) return true;
  debug_port::printn("Found ACPI RSDP.");
  return false;
}

fn void kernel_main(uint received_multiboot_2_magic_number) @export @asmname("kernel_main") {
  builtin::panic = &panic;
  call_all_init_functions();
  if (received_multiboot_2_magic_number == MULTIBOOT_2_BOOTLOADER_MAGIC_NUMBER) {
    debug_port::printn("Multiboot2 bootloader magic number check passed.");
  } else {
    debug_port::printfn("Multiboot2 bootloader magic number check failed. EAX register contained 0x%x instead.", received_multiboot_2_magic_number);
  }
  debug_port::printn("Initializing COM1 serial port...");
  com1_serial_port::init();
  debug_port::printn("Done.");
  debug_port::printn("Loading GDT...");
  load_gdt();
  debug_port::printn("Done.");
  debug_port::printn("Remapping PIC...");
  remap_pic();
  debug_port::printn("Done.");
  debug_port::printn("Loading IDT...");
  interrupts::init_idt();
  interrupts::load_idt();
  debug_port::printn("Done.");
  debug_port::printfn("Total size of Multiboot2 information structure: %s", multiboot2_info_ptr.total_size);
  debug_port::printn("Finding ACPI RSDP...");
  visit_multiboot2_info(&rsdp_seeker);
}
