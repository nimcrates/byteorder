## Tests for byteorder: swap/toBE/toLE vectors, the classic
## 0x0123456789abcdef byte sequence in both endian orders, signed reads,
## exact written bytes, and writer->reader roundtrips.
import std/[syncio, assertions]
import byteorder

proc main =
  # -- swapBytes -------------------------------------------------------------
  assert swapBytes(0x2301'u16) == 0x0123'u16
  assert swapBytes(0x0123'u16) == 0x2301'u16
  assert swapBytes(0x01234567'u32) == 0x67452301'u32
  assert swapBytes(0xEFCDAB89'u32) == 0x89ABCDEF'u32
  assert swapBytes(0x0123456789ABCDEF'u64) == 0xEFCDAB8967452301'u64
  assert swapBytes(0xEFCDAB8967452301'u64) == 0x0123456789ABCDEF'u64
  assert swapBytes(int16(-2)) == -257 # 0xFFFE -> 0xFEFF
  assert swapBytes(int32(-2)) == -16777217 # 0xFFFFFFFE -> 0xFEFFFFFF
  assert swapBytes(int64(-1)) == -1 # all-ones is a fixed point
  assert swapBytes(int64(-2)) == -72057594037927937 # 0xFF..FFFE -> 0xFEFF..FFFF

  # -- toBE / toLE (host is little-endian) ------------------------------------
  assert toLE(0x0123'u16) == 0x0123'u16
  assert toBE(0x0123'u16) == 0x2301'u16
  assert toBE(0x0123456789ABCDEF'u64) == 0xEFCDAB8967452301'u64
  assert toLE(0x0123456789ABCDEF'u64) == 0x0123456789ABCDEF'u64
  assert toBE(toBE(0x0123456789ABCDEF'u64)) == 0x0123456789ABCDEF'u64
  for v in [int16(-32768), int16(-1), int16(0), int16(1), int16(32767)]:
    assert toBE(toBE(v)) == v
  for v in [int32(-2147483648), int32(-1), int32(0), int32(1), int32(2147483647)]:
    assert toBE(toBE(v)) == v
  for v in [int64(-9223372036854775808), int64(-1), int64(0), int64(1),
      int64(9223372036854775807)]:
    assert toBE(toBE(v)) == v

  # -- reader over 0x0123456789abcdef ----------------------------------------
  let data = "\x01\x23\x45\x67\x89\xab\xcd\xef"
  block:
    var r = initByteReader(data)
    assert r.readU64BE() == 0x0123456789ABCDEF'u64
    assert r.atEnd()
  block:
    var r = initByteReader(data)
    assert r.readU64LE() == 0xEFCDAB8967452301'u64
    assert r.atEnd()
  block:
    var r = initByteReader(data)
    assert r.readU32BE() == 0x01234567'u32
    assert r.readU32LE() == 0xEFCDAB89'u32
    assert r.atEnd()
  block:
    var r = initByteReader(data)
    assert r.readU32LE() == 0x67452301'u32
    assert r.readU32BE() == 0x89ABCDEF'u32
    assert r.atEnd()
  block:
    var r = initByteReader(data)
    assert r.readU16BE() == 0x0123'u16
    assert r.readU16LE() == 0x6745'u16
    assert r.remaining() == 4
    assert not r.atEnd()
    assert r.position() == 4
  block:
    var r = initByteReader(data)
    assert r.readU8() == 0x01'u8
    assert r.readU8() == 0x23'u8
    assert r.position() == 2
    assert r.remaining() == 6

  # -- signed reads -------------------------------------------------------------
  block:
    var r = initByteReader("\xff\xff")
    assert r.readI16LE() == -1'i16
    assert r.atEnd()
  block:
    var r = initByteReader("\x80\xff")
    assert r.readI16LE() == -128'i16
    assert r.atEnd()
  block:
    var r = initByteReader("\x01\x00\x00\x00")
    assert r.readI32LE() == 1'i32
    assert r.atEnd()
  block:
    var r = initByteReader("\xff\xff\xff\xff\xff\xff\xff\xff")
    assert r.readI64LE() == -1'i64
    assert r.atEnd()
  block:
    var r = initByteReader("\xff\xff\xff\xff\xff\xff\xff\xff")
    assert r.readI64BE() == -1'i64
    assert r.atEnd()

  # -- writer produces exact bytes ----------------------------------------------
  block:
    var w = initByteWriter()
    w.writeU64LE(0x0123456789ABCDEF'u64)
    let bs = w.bytes()
    assert len(bs) == 8
    assert bs[0] == 0xEF'u8 and bs[1] == 0xCD'u8 and bs[2] == 0xAB'u8 and
        bs[3] == 0x89'u8 and bs[4] == 0x67'u8 and bs[5] == 0x45'u8 and
        bs[6] == 0x23'u8 and bs[7] == 0x01'u8
  block:
    var w = initByteWriter()
    w.writeU32BE(0x01234567'u32)
    let bs = w.bytes()
    assert bs[0] == 0x01'u8 and bs[1] == 0x23'u8 and bs[2] == 0x45'u8 and
        bs[3] == 0x67'u8
  block:
    var w = initByteWriter()
    w.writeU16LE(0x2301'u16)
    let bs = w.bytes()
    assert bs[0] == 0x01'u8 and bs[1] == 0x23'u8
  block:
    var w = initByteWriter()
    w.writeU8(0x77'u8)
    assert w.byteLen() == 1

  # -- writer -> reader roundtrips ------------------------------------------------
  block:
    var w = initByteWriter()
    w.writeU16LE(0xABCD'u16)
    w.writeU16BE(0xABCD'u16)
    w.writeU32LE(0xDEADBEEF'u32)
    w.writeU32BE(0xDEADBEEF'u32)
    w.writeU64LE(0x0123456789ABCDEF'u64)
    w.writeU64BE(0x0123456789ABCDEF'u64)
    w.writeI64LE(-123'i64)
    w.writeI32BE(-5'i32)
    w.writeI8(-1'i8)
    w.writeU8(0x77'u8)
    var s = ""
    for b in w.bytes():
      s.add chr(int(b))
    var r = initByteReader(s)
    assert r.readU16LE() == 0xABCD'u16
    assert r.readU16BE() == 0xABCD'u16
    assert r.readU32LE() == 0xDEADBEEF'u32
    assert r.readU32BE() == 0xDEADBEEF'u32
    assert r.readU64LE() == 0x0123456789ABCDEF'u64
    assert r.readU64BE() == 0x0123456789ABCDEF'u64
    assert r.readI64LE() == -123'i64
    assert r.readI32BE() == -5'i32
    assert r.readI8() == -1'i8
    assert r.readU8() == 0x77'u8
    assert r.atEnd()
    assert r.remaining() == 0

  echo "byteorder: all tests passed"

main()
