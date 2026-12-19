# framefolio

[![CI](https://github.com/birthdates/framefolio/actions/workflows/ci.yml/badge.svg)](https://github.com/birthdates/framefolio/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

A **Zig** static documentation generator built for **binary formats, network packets, and memory layouts** — featuring live hot-reload preview, lifecycle plugin hooks, and interactive hex/struct/packet inspection widgets right inside your Markdown.

![framefolio preview](assets/preview.svg)

## Why I built this

Most static-site generators assume you're writing prose or REST API docs. When documenting wire protocols, ELF headers, or binary file formats, you end up hand-drawing brittle ASCII boxes that go stale the moment a field shifts by a byte. **framefolio** turns `struct`, `hex`, and `packet` fenced blocks into live, offset-checked, clickable inspection widgets compiled at native Zig speed with zero external dependencies.

## Features

| Feature | Description |
| :--- | :--- |
| **`struct` Layout Blocks** | Computes exact byte offsets, natural alignment, and implicit padding bytes with color-coded visual maps |
| **`hex` Interactive Viewer** | Click any byte to inspect offset, binary, decimal, `u16le`/`u16be`, and `u32be` values |
| **`packet` Dissection** | Decodes raw hex payloads against protocol schemas (`u8`, `u16`, `u32`, `ipv4`, `mac`, `ascii[N]`) |
| **Live Hot-Reload Server** | Built-in HTTP + Server-Sent Events (SSE) preview server that rebuilds and reloads on save |
| **Plugin Hooks** | Shell-based lifecycle hooks (`pre_build`, `post_page`, `post_build`) via `framefolio.toml` |
| **Instant Search & Themes** | Generated `search-index.json`, `midnight`/`paper`/`terminal` themes, and `?` shortcuts overlay |
| **Local Persistence** | Build timing/state persisted to `.framefolio/history.json` |
| **CLI Hex Inspector** | `framefolio inspect <file>` for fast terminal hex+ASCII dumps |

## Quick Start

```bash
# Run unit tests
make test

# Build ReleaseSafe binary
make build

# Build and serve the preloaded demo site with live hot-reload
make demo
```

Or run commands directly:

```bash
./zig-out/bin/framefolio init my-docs
./zig-out/bin/framefolio build demo
./zig-out/bin/framefolio serve demo --port 4173
./zig-out/bin/framefolio inspect ./demo/framefolio.toml
./zig-out/bin/framefolio bench 1000
```

## Configuration (`framefolio.toml`)

```toml
title = "Framefolio Demo Docs"
description = "Interactive binary format, network packet, and memory layout documentation"
theme = "midnight" # midnight | paper | terminal
docs_dir = "docs"
out_dir = "public"
port = 4173

[[plugins]]
name = "banner"
event = "pre_build"
command = "sh plugins/banner.sh"

[[plugins]]
name = "wordcount"
event = "post_build"
command = "sh plugins/wordcount.sh"
```

## License

Licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](LICENSE).
