module com1_serial_port;

import io;

const ushort BASE_PORT_NUM = 0x3F8;

fn void init() {
  // Disable all interrupts for the COM1 serial port by writing the specified byte to the IER (Interrupt Enable Register) of the UART (Universal Asynchronous Receiver-Transmitter) chip.
  io::write_byte_to_io_port(BASE_PORT_NUM + 1, 0);
  // Enable DLAB (Divisor Latch Access Bit) so that the baud rate divisor can be set by specifying the low and high bytes of the divisor via the ports at COM1_BASE_PORT and COM1_BASE_PORT + 1 respectively.
  io::write_byte_to_io_port(BASE_PORT_NUM + 3, 0x80);
  // Set the divisor to 1 in order to set the baud rate to 115200 bps. Formula to derive divisor: Divisor = 115200 / Desired baud rate
  io::write_byte_to_io_port(BASE_PORT_NUM, 1); // Set the low byte of the divisor.
  io::write_byte_to_io_port(BASE_PORT_NUM + 1, 0); // Set the high byte of the divisor.
  // Disable DLAB and configure the UART communication settings:
  // - Word length: 8 bits
  // - Number of stop bits: 1
  // - Parity: None
  io::write_byte_to_io_port(BASE_PORT_NUM + 3, 3);
  // Enable the 16550 UART FIFOs, clear them, and set the number of bytes required to trigger an interrupt to 14.
  io::write_byte_to_io_port(BASE_PORT_NUM + 2, 0xc7);
  // Turn on the DTR and RTS signal lines and set the OUT2 bit (bit 3) to enable interrupts from the UART to the interrupt controller (PIC/IOAPIC).
  io::write_byte_to_io_port(BASE_PORT_NUM + 4, 0xb);
  // Re-enable all interrupts (the `Received Data Available` and `Transmitter Holding Register Empty` interrupts) for the COM1 serial port.
  io::write_byte_to_io_port(BASE_PORT_NUM + 1, 3);
}

fn void print_char(char ch) {
  io::write_byte_to_io_port(BASE_PORT_NUM, ch);
}