## Fix ByteArrays.arrays() never returning for some tree shapes

`ByteArrays.arrays()` never returned when the tree held a `ByteArrays` node with another `ByteArrays` on each side. Joining two `ByteArrays` with `+` can build such a node:

```pony
let ab = ByteArrays("a".array(), "b".array())
let cd = ByteArrays("c".array(), "d".array())
// Before: never returns. Now: returns the arrays "a", "b", "c" and "d".
(ab + cd).arrays()
```

It also failed when the tree held a `ValBytes` child of a type other than `ByteArrays`, `Array[U8] val` or `EmptyValBytes`. Depending on where that child was in the tree, `arrays()` either never returned or returned arrays that left out the child's bytes. `arrays()` now returns the tree's arrays in byte order for every tree. A child of another `ValBytes` type adds one array that holds its bytes.
