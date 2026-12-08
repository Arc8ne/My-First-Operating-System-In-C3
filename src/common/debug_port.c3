module debug_port;

import io;
import std::io;

const char PORT_NUM = 0xE9;

fn void print_char(char ch) {
  io::write_byte_to_io_port(PORT_NUM, ch);
}

fn void print_string(String str) {
  foreach (char ch : str) {
    print_char(ch);
  }
}

fn void printn_string(String str) {
  print_string(str);
  print_char('\n');
}

fn String typeid_as_string(typeid type_id) {
  switch (type_id) {
    case bool: return "<bool>";
    case void: return "<void>";
    case ichar: return "<ichar>";
    case char: return "<char>";
    case short: return "<short>";
    case ushort: return "<ushort>";
    case int::typeid: return "<int>";
    case uint: return "<uint>";
    case long: return "<long>";
    case ulong: return "<ulong>";
    case int128: return "<int128>";
    case uint128: return "<uint128>";
    case iptr::typeid: return "<iptr>";
    case uptr::typeid: return "<uptr>";
    case sz::typeid: return "<sz>";
    case usz::typeid: return "<usz>";
    case float: return "<float>";
    case double: return "<double>";
    case float16: return "<float16>";
    case bfloat: return "<bfloat>";
    case float128: return "<float128>";
    case any: return "<any>";
    case typeid: return "<typeid>";
    case fault: return "<fault>";
    case ZString: return "<ZString>";
    default: return "<unrecognized type>";
  }
}

// fn void print(args...) {
//   foreach (arg : args) {
//     switch (arg.type) {
//       case String: print_string(*(String*)arg.ptr);
//       case any: print("Pointer: ", arg.ptr, "; Type: ", typeid_as_string(arg.type));
//       default: print_string(typeid_as_string(arg.type));
//     }
//   }
// }
//
// fn void printn(args...) {
//   print(...args);
//   print_char('\n');
// }

struct DebugPortStream (OutStream) {
  char _phantom;
}
fn void? DebugPortStream.write_byte(&self, char ch) @dynamic {
  print_char(ch);
}
fn sz? DebugPortStream.write(&self, char[] chars) @dynamic {
  foreach (char ch : chars) {
    self.write_byte(ch)!;
  }
  return chars.len;
}
DebugPortStream debug_port_stream;
macro void print(x) {
  if (catch err = io::fprint(&debug_port_stream, x)) {
    printn_string("An error was returned from io::fprint in debug_port::print.");
  }
}
macro void printn(x = "") {
  if (catch err = io::fprintn(&debug_port_stream, x)) {
    printn_string("An error was returned from io::fprintn in debug_port::printn.");
  }
}
fn void printf(String format, args...) {
  if (catch err = io::fprintf(&debug_port_stream, format, ...args)) {
    printn_string("An error was returned from io::fprintf in debug_port::printf.");
  }
}
fn void printfn(String format, args...) {
  if (catch err = io::fprintfn(&debug_port_stream, format, ...args)) {
    printn_string("An error was returned from io::fprintfn in debug_port::printfn.");
  }
}