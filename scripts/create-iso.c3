import std::io;
import std::os::process;
import std::collections;
import std::io::file;
import std::io::path;

fn int main() {
  List{String} cmd;
  $switch (env::OS_TYPE):
    $case WIN32:
      cmd.push_all({"wsl", "grub-mkrescue"});
    $case LINUX:
      cmd.push("grub2-mkrescue");
    $default:
      io::eprintn("Unsupported OS detected.");
      return 1;
  $endswitch
  cmd.push_all({"-o", "os.iso", "../iso"});
  int? cmd_exit_code = process::run(cmd.array_view(), INHERIT_STDIO | INHERIT_ENV);
  if (catch err = cmd_exit_code) {
    io::eprintfn("Command failed with error: %s", err);
    return 1;
  }
  return cmd_exit_code;
}
