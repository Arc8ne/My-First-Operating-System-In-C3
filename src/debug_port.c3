module debug_port;

import io;

char port_num = 0xE9;

fn void print_char(char ch) {
  io::write_byte_to_io_port(port_num, ch);
}

fn void print_string(String str) {
  foreach (char ch : str) {
    print_char(ch);
  }
}

fn void print(args...) {
  foreach (arg : args) {
    switch (arg.type) {
      case String: print_string(*(String*)arg.ptr);
      default: print_string("<Unrecognized type>");
    }
  }
}

fn void printn(args...) {
  print(...args);
  print_char('\n');
}