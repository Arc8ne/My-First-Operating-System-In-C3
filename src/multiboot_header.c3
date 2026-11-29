module multiboot_header;

struct MultibootHeader @packed {
  uint magic;
  uint flags;
  uint checksum;
}
const ALIGN_LOADED_MODULES_ON_PAGE_BOUNDARIES = 1;
const PROVIDE_MEMORY_MAP = 1 << 1;
const uint MAGIC = 0x1badb002;
const uint FLAGS = ALIGN_LOADED_MODULES_ON_PAGE_BOUNDARIES | PROVIDE_MEMORY_MAP;
const MultibootHeader HEADER @section(".multiboot") @used @nostrip = {
  .magic = MAGIC,
  .flags = FLAGS,
  .checksum = -(MAGIC + FLAGS),
};