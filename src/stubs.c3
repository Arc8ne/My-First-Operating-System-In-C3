<** Stubs to allow the standard library to be used without linker errors. *>
module stubs;

import debug_port;

<* Similar to `memcpy` except `src` and `dest` might overlap. *>
fn void* memmove(void* dest, void* src, usz n) @export @cname("memmove") {
  if (src <= dest) {
    // Performs a left to right copy.
    for (usz i = 0; i < n; i++) {
      *((char*)dest + i) = *((char*)src + i);
    }
  } else {
    // Performs a right to left copy.
    for (usz i = n; i > 0; i--) {
      *((char*)dest + i - 1) = *((char*)src + i - 1);
    }
  }
  return dest;
}

// Note: I was initially planning on implementing the below functions (compiler built-ins) myself, but after further research I noted that the community generally discouraged re-implementing these functions because of the numerous optimizations and edge cases that one would have to account for and due to the fact that the time could be better spent on actually working on the kernel. Hence, I paused work on my implementations and decided to use LLVM's implementation of these compiler built-ins for now so I could focus on kernel development.
// <* Used to perform 64-bit division on 32-bit systems that do not natively support this type of division. *>
// fn ulong __udivdi3(ulong dividend, ulong divisor) @export @cname("__udivdi3") {
//   if (divisor > dividend) return 0;
//   if ((divisor >> 32) == 0) {
//     if ((dividend >> 32) == 0) return (ulong)((uint)dividend / (uint)divisor);
//     $if env::ARCH_TYPE == ArchType.X86:
//       uint quotient;
//       // Perform hardware-assisted partial division.
//       asm {
//         pushl $eax;
//         pushl $edx;
//         pushl $ebx;
//         movl $eax, ((uint)dividend);
//         movl $edx, ((uint)(dividend >> 32));
//         movl $ebx, ((uint)divisor);
//         divl $ebx;
//         movl quotient, $eax;
//         popl $ebx;
//         popl $edx;
//         popl $eax;
//       }
//       return quotient;
//     $endif
//   }
//   ulong quotient = 0;
//   char bit_position = 64;
//   // TODO: Implement binary division algorithm.
//   debug_port::printn("[Kernel - Warning] Binary division has not been implemented in the __udivdi3 function yet.");
//   return quotient;
// }

// fn ulong __umoddi3(ulong dividend, ulong divisor) @export @cname("__umoddi3") {
// }