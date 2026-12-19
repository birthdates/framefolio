---
title: Getting Started
description: Static documentation built for binary formats, packets, and memory layouts.
section: Guide
order: 1
---

Welcome to **framefolio** — a fast, zero-dependency static documentation generator written in **Zig**.

Unlike generic Markdown doc tools, framefolio treats binary layouts, raw hex dumps, and network packets as first-class documentation blocks:

- `struct` blocks render color-coded byte-offset diagrams with **automatic alignment and padding calculation**
- `hex` blocks render interactive hex + ASCII viewers where clicking any byte inspects its binary, decimal, `u16be`/`u16le`, and `u32be` values
- `packet` blocks dissect raw hex payloads against a protocol schema
- Built-in **live hot-reload preview** via Server-Sent Events (SSE)
- Lifecycle **plugin hooks** (`pre_build`, `post_page`, `post_build`)

## Quick Example

```struct
@title FrameHeader
bytes[4] magic     // "FRME" protocol signature
u8       version   // format version (1)
u16      flags     // bit flags (auto-padded for 2B align)
u32      length    // payload size in bytes
u32      crc32     // CRC-32 checksum
```

## Keyboard Shortcuts

Press `?` anywhere in the preview UI to open the shortcuts overlay:

- `/` focuses instant full-text search
- `T` cycles between `midnight`, `paper`, and `terminal` themes
- `Esc` closes modals and search results
