## Byteorder — a port of the Rust `byteorder` crate to Nimony.
##
## Value converters (`swapBytes`, `toBE`, `toLE`) for 16/32/64-bit integers,
## plus `ByteReader`/`ByteWriter` objects over string/seq[byte] buffers with
## explicit position advancing.
##
## Port notes:
## - The Rust crate is `Read`/`Write`-trait based; this port provides reader/
##   writer objects instead. Out-of-bounds reads `assert` (a loud, immediate
##   failure); `remaining`/`atEnd` let callers check beforehand.
## - `toBE`/`toLE` assume a little-endian host (the Nimony amd64/linux
##   target): `toLE` is the identity, `toBE` is `swapBytes`.
## - No `i128`/`u128` support (Nimony has no 128-bit integers).

import std/assertions

# ---------------------------------------------------------------------------
# Value converters
# ---------------------------------------------------------------------------

func swapBytes*(x: uint16): uint16 {.inline.} =
  (x shl 8) or (x shr 8)

func swapBytes*(x: uint32): uint32 {.inline.} =
  ((x and 0xFF'u32) shl 24) or ((x and 0xFF00'u32) shl 8) or
      ((x and 0xFF0000'u32) shr 8) or (x shr 24)

func swapBytes*(x: uint64): uint64 {.inline.} =
  ((x and 0xFF'u64) shl 56) or ((x and 0xFF00'u64) shl 40) or
      ((x and 0xFF0000'u64) shl 24) or ((x and 0xFF000000'u64) shl 8) or
      ((x and 0xFF00000000'u64) shr 8) or ((x and 0xFF0000000000'u64) shr 24) or
      ((x and 0xFF000000000000'u64) shr 40) or (x shr 56)

func swapBytes*(x: int16): int16 {.inline.} =
  cast[int16](swapBytes(cast[uint16](x)))

func swapBytes*(x: int32): int32 {.inline.} =
  cast[int32](swapBytes(cast[uint32](x)))

func swapBytes*(x: int64): int64 {.inline.} =
  cast[int64](swapBytes(cast[uint64](x)))

func toLE*(x: uint16): uint16 {.inline.} = x
func toLE*(x: uint32): uint32 {.inline.} = x
func toLE*(x: uint64): uint64 {.inline.} = x
func toLE*(x: int16): int16 {.inline.} = x
func toLE*(x: int32): int32 {.inline.} = x
func toLE*(x: int64): int64 {.inline.} = x

func toBE*(x: uint16): uint16 {.inline.} = swapBytes(x)
func toBE*(x: uint32): uint32 {.inline.} = swapBytes(x)
func toBE*(x: uint64): uint64 {.inline.} = swapBytes(x)
func toBE*(x: int16): int16 {.inline.} = swapBytes(x)
func toBE*(x: int32): int32 {.inline.} = swapBytes(x)
func toBE*(x: int64): int64 {.inline.} = swapBytes(x)

# ---------------------------------------------------------------------------
# ByteReader
# ---------------------------------------------------------------------------

type
  ByteReader* = object
    ## A cursor over a string of bytes with an explicit position.
    data: string
    pos: int

proc initByteReader*(s: string): ByteReader {.inline.} =
  ByteReader(data: s, pos: 0)

func remaining*(r: ByteReader): int {.inline.} =
  ## Number of bytes left to read.
  len(r.data) - r.pos

func atEnd*(r: ByteReader): bool {.inline.} =
  ## True when all bytes have been consumed.
  r.pos >= len(r.data)

func position*(r: ByteReader): int {.inline.} =
  ## The current byte offset.
  r.pos

func bAt(r: ByteReader; i: int): uint8 {.inline.} =
  cast[uint8](r.data[i])

proc readU8*(r: var ByteReader): uint8 {.inline.} =
  assert r.pos < len(r.data), "readU8 out of bounds"
  result = bAt(r, r.pos)
  r.pos += 1

proc readU16LE*(r: var ByteReader): uint16 =
  assert r.pos + 2 <= len(r.data), "readU16LE out of bounds"
  let p = r.pos
  result = uint16(bAt(r, p)) or (uint16(bAt(r, p + 1)) shl 8)
  r.pos = p + 2

proc readU16BE*(r: var ByteReader): uint16 =
  assert r.pos + 2 <= len(r.data), "readU16BE out of bounds"
  let p = r.pos
  result = (uint16(bAt(r, p)) shl 8) or uint16(bAt(r, p + 1))
  r.pos = p + 2

proc readU32LE*(r: var ByteReader): uint32 =
  assert r.pos + 4 <= len(r.data), "readU32LE out of bounds"
  let p = r.pos
  result = uint32(bAt(r, p)) or (uint32(bAt(r, p + 1)) shl 8) or
      (uint32(bAt(r, p + 2)) shl 16) or (uint32(bAt(r, p + 3)) shl 24)
  r.pos = p + 4

proc readU32BE*(r: var ByteReader): uint32 =
  assert r.pos + 4 <= len(r.data), "readU32BE out of bounds"
  let p = r.pos
  result = (uint32(bAt(r, p)) shl 24) or (uint32(bAt(r, p + 1)) shl 16) or
      (uint32(bAt(r, p + 2)) shl 8) or uint32(bAt(r, p + 3))
  r.pos = p + 4

proc readU64LE*(r: var ByteReader): uint64 =
  assert r.pos + 8 <= len(r.data), "readU64LE out of bounds"
  let p = r.pos
  result = uint64(bAt(r, p)) or (uint64(bAt(r, p + 1)) shl 8) or
      (uint64(bAt(r, p + 2)) shl 16) or (uint64(bAt(r, p + 3)) shl 24) or
      (uint64(bAt(r, p + 4)) shl 32) or (uint64(bAt(r, p + 5)) shl 40) or
      (uint64(bAt(r, p + 6)) shl 48) or (uint64(bAt(r, p + 7)) shl 56)
  r.pos = p + 8

proc readU64BE*(r: var ByteReader): uint64 =
  assert r.pos + 8 <= len(r.data), "readU64BE out of bounds"
  let p = r.pos
  result = (uint64(bAt(r, p)) shl 56) or (uint64(bAt(r, p + 1)) shl 48) or
      (uint64(bAt(r, p + 2)) shl 40) or (uint64(bAt(r, p + 3)) shl 32) or
      (uint64(bAt(r, p + 4)) shl 24) or (uint64(bAt(r, p + 5)) shl 16) or
      (uint64(bAt(r, p + 6)) shl 8) or uint64(bAt(r, p + 7))
  r.pos = p + 8

proc readI8*(r: var ByteReader): int8 {.inline.} =
  cast[int8](readU8(r))

proc readI16LE*(r: var ByteReader): int16 {.inline.} =
  cast[int16](readU16LE(r))

proc readI16BE*(r: var ByteReader): int16 {.inline.} =
  cast[int16](readU16BE(r))

proc readI32LE*(r: var ByteReader): int32 {.inline.} =
  cast[int32](readU32LE(r))

proc readI32BE*(r: var ByteReader): int32 {.inline.} =
  cast[int32](readU32BE(r))

proc readI64LE*(r: var ByteReader): int64 {.inline.} =
  cast[int64](readU64LE(r))

proc readI64BE*(r: var ByteReader): int64 {.inline.} =
  cast[int64](readU64BE(r))

# ---------------------------------------------------------------------------
# ByteWriter
# ---------------------------------------------------------------------------

type
  ByteWriter* = object
    ## An appending writer over a `seq[byte]` buffer.
    buf: seq[byte]

proc initByteWriter*(): ByteWriter =
  result = default(ByteWriter)

func bytes*(w: ByteWriter): seq[byte] {.inline.} =
  ## The bytes written so far.
  w.buf

func byteLen*(w: ByteWriter): int {.inline.} =
  ## Number of bytes written so far.
  len(w.buf)

proc writeU8*(w: var ByteWriter; v: uint8) {.inline.} =
  w.buf.add(v)

proc writeU16LE*(w: var ByteWriter; v: uint16) {.inline.} =
  w.buf.add(uint8(v and 0xFF'u16))
  w.buf.add(uint8((v shr 8) and 0xFF'u16))

proc writeU16BE*(w: var ByteWriter; v: uint16) {.inline.} =
  w.buf.add(uint8((v shr 8) and 0xFF'u16))
  w.buf.add(uint8(v and 0xFF'u16))

proc writeU32LE*(w: var ByteWriter; v: uint32) {.inline.} =
  w.buf.add(uint8(v and 0xFF'u32))
  w.buf.add(uint8((v shr 8) and 0xFF'u32))
  w.buf.add(uint8((v shr 16) and 0xFF'u32))
  w.buf.add(uint8((v shr 24) and 0xFF'u32))

proc writeU32BE*(w: var ByteWriter; v: uint32) {.inline.} =
  w.buf.add(uint8((v shr 24) and 0xFF'u32))
  w.buf.add(uint8((v shr 16) and 0xFF'u32))
  w.buf.add(uint8((v shr 8) and 0xFF'u32))
  w.buf.add(uint8(v and 0xFF'u32))

proc writeU64LE*(w: var ByteWriter; v: uint64) {.inline.} =
  w.buf.add(uint8(v and 0xFF'u64))
  w.buf.add(uint8((v shr 8) and 0xFF'u64))
  w.buf.add(uint8((v shr 16) and 0xFF'u64))
  w.buf.add(uint8((v shr 24) and 0xFF'u64))
  w.buf.add(uint8((v shr 32) and 0xFF'u64))
  w.buf.add(uint8((v shr 40) and 0xFF'u64))
  w.buf.add(uint8((v shr 48) and 0xFF'u64))
  w.buf.add(uint8((v shr 56) and 0xFF'u64))

proc writeU64BE*(w: var ByteWriter; v: uint64) {.inline.} =
  w.buf.add(uint8((v shr 56) and 0xFF'u64))
  w.buf.add(uint8((v shr 48) and 0xFF'u64))
  w.buf.add(uint8((v shr 40) and 0xFF'u64))
  w.buf.add(uint8((v shr 32) and 0xFF'u64))
  w.buf.add(uint8((v shr 24) and 0xFF'u64))
  w.buf.add(uint8((v shr 16) and 0xFF'u64))
  w.buf.add(uint8((v shr 8) and 0xFF'u64))
  w.buf.add(uint8(v and 0xFF'u64))

proc writeI8*(w: var ByteWriter; v: int8) {.inline.} =
  writeU8(w, cast[uint8](v))

proc writeI16LE*(w: var ByteWriter; v: int16) {.inline.} =
  writeU16LE(w, cast[uint16](v))

proc writeI16BE*(w: var ByteWriter; v: int16) {.inline.} =
  writeU16BE(w, cast[uint16](v))

proc writeI32LE*(w: var ByteWriter; v: int32) {.inline.} =
  writeU32LE(w, cast[uint32](v))

proc writeI32BE*(w: var ByteWriter; v: int32) {.inline.} =
  writeU32BE(w, cast[uint32](v))

proc writeI64LE*(w: var ByteWriter; v: int64) {.inline.} =
  writeU64LE(w, cast[uint64](v))

proc writeI64BE*(w: var ByteWriter; v: int64) {.inline.} =
  writeU64BE(w, cast[uint64](v))
