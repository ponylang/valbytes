## Fix ByteArrays joins whose size would pass USize.max_value()

Joining two `ByteArrays` with `+` or `ByteArrays(left, right)` does not copy either side. Joining a `ByteArrays` with itself doubles its size and uses little extra memory, and repeated joins of that kind could reach a size past `USize.max_value()`. When that happened, `size()` wrapped around to a small number. Later joins and reads on that tree then returned the wrong bytes or dropped bytes:

```pony
var x = ByteArrays("a".array(), "b".array())
while x.size() <= (USize.max_value() / 2) do
  x = x + x
end
let y = (x + x) + "c"
// Before: y.size() is 1 and y(0)? is 'c'.
// Now: y.size() is x.size() + 1 and y(0)? is 'a'.
```

Now `ByteArrays(left, right)` and `+` keep only the left side when the combined size would pass `USize.max_value()`, so `x + x` above has the same bytes as `x`. This matches `Array.append` in ponyc 0.78.2 and later, which leaves the array unchanged when its size would pass `USize.max_value()`.

