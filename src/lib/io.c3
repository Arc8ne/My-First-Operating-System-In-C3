module io;

fn void write_byte_to_io_port(ushort io_port_num, char byte) {
  asm {
    movw $dx, io_port_num;
    movb $al, byte;
  }
  asm("outb %al, %dx");
}

fn char read_byte_from_io_port(ushort io_port_num) {
  char byte;
  asm {
    movw $dx, io_port_num;
  }
  asm("inb %dx, %al");
  asm {
    movb byte, $al;
  }
  return byte;
}

// Simulates a delay of roughly 1 to 4 milliseconds by writing a byte to an unused port (such as 0x80 as used by the Linux kernel).
fn void wait() {
  write_byte_to_io_port(0x80, 0);
}