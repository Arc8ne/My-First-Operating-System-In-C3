module gdt;

struct GdtEntry @packed {
  ushort limit_part_1;
  ushort base_part_1;
  char base_part_2;
  char access_byte;
  char limit_part_2_and_flags;
  char base_part_3;
}
struct GdtDescriptor @packed {
  ushort size;
  uint offset;
}
constset SegmentBitness : char {
  SIXTEEN = 0,
  THIRTY_TWO = 0b01000000,
}
constset SegmentGranularity : char {
  ONE_BYTE = 0,
  FOUR_KILOBYTES = 0b10000000,
}
constset DataSegmentGrowthDirection : char {
  UP = 0,
  DOWN = 0b100,
}
<*
@require $privilege_level >= 0, $privilege_level <= 3 : "$privilege_level must be a value from 0 to 3"
*>
macro GdtEntry @create_code_segment(uint $base, uint $limit, bool $readable, bool $conforming, char $privilege_level, bool $long_mode, SegmentBitness $bitness, SegmentGranularity $granularity) {
  return {
    .limit_part_1 = (ushort)($limit & 0xFFFF),
    .base_part_1 = (ushort)($base & 0xFFFF),
    .base_part_2 = (char)($base >> 16 & 0xFF),
    .access_byte = 0b10011001 | ($readable ? 0b10 : 0) | ($conforming ? 0b100 : 0) | ($privilege_level), // TODO: privilege_level needs to be bit-shifted
    .limit_part_2_and_flags = (char)($limit >> 16 & 0xF) | ($long_mode ? 0b00100000 : 0) | (char)$bitness | (char)$granularity,
    .base_part_3 = (char)($base >> 24 & 0xFF),
  };
}
<*
@require $privilege_level >= 0, $privilege_level <= 3 : "$privilege_level must be a value from 0 to 3"
*>
macro GdtEntry @create_data_segment(uint $base, uint $limit, bool $writable, DataSegmentGrowthDirection $growth_direction, char $privilege_level, SegmentBitness $bitness, SegmentGranularity $granularity) {
  return {
    .limit_part_1 = (ushort)($limit & 0xFFFF),
    .base_part_1 = (ushort)($base & 0xFFFF),
    .base_part_2 = (char)($base >> 16 & 0xFF),
    .access_byte = 0b10010001 | ($writable ? 0b10 : 0) | (char)$growth_direction | $privilege_level,
    .limit_part_2_and_flags = (char)($limit >> 16 & 0xF) | (char)$bitness | (char)$granularity,
    .base_part_3 = (char)($base >> 24 & 0xFF),
  };
}
GdtEntry[*] gdt = {
  {}, // Entry 0 (null segment)
  // Kernel-mode code segment
  @create_code_segment(
    $base: 0,
    $limit: 0xFFFFF,
    $readable: true,
    $conforming: true,
    $privilege_level: 0,
    $long_mode: false,
    $bitness: THIRTY_TWO,
    $granularity: FOUR_KILOBYTES
  ),
  // Kernel-mode data segment
  @create_data_segment(
    $base: 0,
    $limit: 0xFFFFF,
    $writable: true,
    $growth_direction: UP,
    $privilege_level: 0,
    $bitness: THIRTY_TWO,
    $granularity: FOUR_KILOBYTES
  ),
};
GdtDescriptor descriptor @export @asmname("gdt_descriptor") @used @nostrip = {
  .size = gdt.len * GdtEntry::size - 1,
  .offset = (uint)(uptr)&gdt,
};
const ushort KERNEL_CODE_SEGMENT_INDEX = 1;
const ushort KERNEL_DATA_SEGMENT_INDEX = 2;
const ushort KERNEL_CODE_SEGMENT_SELECTOR = ulong::size * KERNEL_CODE_SEGMENT_INDEX;
const ushort KERNEL_DATA_SEGMENT_SELECTOR = ulong::size * KERNEL_DATA_SEGMENT_INDEX;