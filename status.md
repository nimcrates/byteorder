# byteorder

> Compiler: Nimony 6.0.0 (commit `a02d1c5c4`, 2026-12-29). Usage and API: [README.md](README.md).

Port of the Rust `byteorder` crate to Nimony: byte-order value converters
and buffered readers/writers for 16/32/64-bit integers in both endian
orders. Tests cover swap/toBE/toLE vectors (including signed values), the
classic 0x0123456789abcdef byte sequence read little- and big-endian,
exact written bytes, and full writer->reader roundtrips.

Deviations from the Rust crate:
- The Rust crate extends the `Read`/`Write` traits; this port provides
  `ByteReader` (cursor over a string with explicit position) and
  `ByteWriter` (appends to a `seq[byte]`) instead.
- Out-of-bounds reads `assert` (immediate failure); `remaining`/`atEnd`
  are provided for callers that need to check. The Rust crate returns
  `io::Result` instead.
- `toBE`/`toLE` assume a little-endian host (the amd64/linux target);
  `swapBytes` is host-independent.
- No `i128`/`u128`, and no `ByteOrder` trait/marker types (free functions
  per width instead).
