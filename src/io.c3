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