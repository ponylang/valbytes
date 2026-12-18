## Fix out-of-bounds reads and wrong copy_to results in ByteArrays

With ponyc 0.78.1 and earlier, `ByteArrays.read_u16`, `read_u32`, `read_u64` and `read_u128` returned bytes from memory outside the array, instead of raising an error, when the offset plus the size of the value passed `USize.max_value()`:

```pony
let bytes = ByteArrays("te".array(), "st".array())
// Before, with ponyc 0.78.1 or earlier: returns a value that includes a
// byte from outside the array. Now: raises an error.
bytes.read_u16(USize.max_value())?
```

Now a read whose end would pass `USize.max_value()` raises an error, whatever ponyc version you use.

`ByteArrays.copy_to` copied the wrong bytes, or wrote over the start of the destination, when `len` or `dst_idx` was near `USize.max_value()`:

```pony
let bytes = ByteArrays("te".array(), "st".array())
let dst = Array[U8]
bytes.copy_to(dst, 1, 0, USize.max_value())
// Before: dst holds "e". Now: dst holds "est".
```

`ByteArrays.copy_to` now does what `Array.copy_to` does. It copies the smaller of `len` and the number of bytes available from `src_idx`. It copies nothing when `src_idx` is out of bounds, when `dst_idx` is past the end of the destination, or when the copy would end past `USize.max_value()`.

