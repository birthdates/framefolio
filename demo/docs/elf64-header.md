---
title: ELF64 Header Layout
description: Inspecting C-style struct alignment and padding for ELF64 binaries.
section: Memory
order: 3
---

framefolio computes natural alignment and flags implicit padding bytes so subtle ABI bugs never slip past code review.

## ELF64 Identification & Header

```struct
@title Elf64_Ehdr (partial)
bytes[4] e_ident_magic   // 0x7f 'E' 'L' 'F'
u8       e_class         // 2 = 64-bit
u8       e_data          // 1 = little-endian
u16      e_type          // 2 = ET_EXEC, 3 = ET_DYN
u16      e_machine       // 0x3e = x86_64, 0xb7 = aarch64
u32      e_version       // 1 = current
u64      e_entry         // virtual entry point
u64      e_phoff         // program header offset
```

> Notice how framefolio automatically calculates byte offsets, alignment, and total struct size.
