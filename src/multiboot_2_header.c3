module multiboot_2_header;

const MAGIC = 0xe85250d6;
const ARCHITECTURE_FLAGS = 0;

struct Multiboot2Header @packed @align(8) {
  uint magic;
  uint architecture_flags;
  uint length;
  uint checksum;
  Multiboot2InformationRequestTag information_request_tag;
  Multiboot2FramebufferTag framebuffer_tag;
  Multiboot2TagBase termination_tag;
}
struct Multiboot2TagBase @packed @align(8) {
  ushort type;
  ushort flags;
  uint size;
}
struct Multiboot2InformationRequestTag @packed @align(8) {
  Multiboot2TagBase base;
  uint[1] multiboot_info_tag_types;
}
struct Multiboot2FramebufferTag @packed @align(8) {
  Multiboot2TagBase base;
  <* Set to 0 if none. *>
  uint preferred_width;
  <* Set to 0 if none. *>
  uint preferred_height;
  <* Set to 0 if none. *>
  uint preferred_depth;
}

const Multiboot2Header HEADER @section(".multiboot_2") @used @nostrip = {
  .magic = MAGIC,
  .architecture_flags = ARCHITECTURE_FLAGS,
  .length = (uint)Multiboot2Header::size,
  .checksum = -(MAGIC + ARCHITECTURE_FLAGS + (uint)Multiboot2Header::size),
  .information_request_tag = {
    .base = {
      .type = 1,
      .flags = 0,
      .size = (uint)Multiboot2InformationRequestTag::size,
    },
    .multiboot_info_tag_types = {
      15, // ACPI new RSDP
    },
  },
  .framebuffer_tag = {
    .base = {
      .type = 5,
      .flags = 0,
      .size = (uint)Multiboot2FramebufferTag::size,
    },
    .preferred_width = 0,
    .preferred_height = 0,
    .preferred_depth = 0,
  },
  .termination_tag = {
    .type = 0,
    .flags = 0,
    .size = (uint)Multiboot2TagBase::size,
  },
};