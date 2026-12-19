---
title: IPv4 Packet Dissection
description: Dissecting a real 20-byte IPv4 header directly inside Markdown docs.
section: Network
order: 2
---

Use fenced `packet` blocks to turn raw packet captures into readable, auditable specification tables.

## IPv4 Header Capture

```packet
@title IPv4 Header (RFC 791)
u8   ver_ihl
u8   dscp_ecn
u16  total_len
u16  identification
u16  flags_frag
u8   ttl
u8   protocol
u16  header_checksum
ipv4 src_ip
ipv4 dst_ip
@hex
45 00 00 3c 1c 46 40 00 40 06 b1 e6 ac 10 0a 63 ac 10 0a 0c
```

## Interactive Hex View

Click any byte below to inspect its offset, binary representation, and multi-byte integer interpretations:

```hex
45 00 00 3c 1c 46 40 00 40 06 b1 e6 ac 10 0a 63
ac 10 0a 0c
```
