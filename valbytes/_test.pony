use "pony_test"
use "debug"

actor \nodoc\ Main is TestList
  new create(env: Env) =>
    PonyTest(env, this)

  fun tag tests(test: PonyTest) =>
    test(_NumericReadableTest)
    test(_ReadNumericOffsetOverflowTest)
    test(_CopyToTest)
    test(_CopyToEndOverflowTest)
    test.property(_CopyToProperty)
    test(_DebugTest)
    test(_ArraysTest)
    test(_ArraysShapesTest)
    test.property(_ArraysBalancedProperty)
    test.property(_SizeProperty)
    test.property(_HashProperty)
    test.property(_DropProperty)
    test.property(_TakeProperty)
    test.property(_SelectProperty)
    test.property(_ValuesProperty)
    test.property(_ApplyProperty)
    test.property(_TrimProperty)
    test.property(_FindProperty)
    test.property(_AddProperty)
    test.property(_ReadNumericProperty)
    test.property(_ArraysProperty)
    test.property(_SipHash24Property)
    test.property(_SipHash24StreamingProperty)
    test.property(_HalfSipHash24StreamingProperty)
    test(_JoinOverflowTest)
    test(_JoinSizeLimitTest)
    test.property(_JoinSizeProperty)

class \nodoc\ iso _DebugTest is UnitTest
  fun name(): String => "valbytes/debug"

  fun apply(h: TestHelper) =>
    h.assert_eq[String]("[[]-[]]", ByteArrays.debug(), "empty children")
    h.assert_eq[String](
      "[[]-[r]]", ByteArrays(EmptyValBytes, "r".array()).debug(), "empty left")
    h.assert_eq[String](
      "[[l]-[]]", ByteArrays("l".array()).debug(), "empty right")
    h.assert_eq[String](
      "[[ab]-[cd]]",
      ByteArrays("ab".array(), "cd".array()).debug(),
      "array leaves")
    h.assert_eq[String](
      "[[]-[]]", ByteArrays("".array(), "".array()).debug(), "empty arrays")
    h.assert_eq[String](
      "[[[a]-[b]]-[c]]",
      ByteArrays(ByteArrays("a".array(), "b".array()), "c".array()).debug(),
      "nested left")
    h.assert_eq[String](
      "[[a]-[[b]-[c]]]",
      ByteArrays("a".array(), ByteArrays("b".array(), "c".array())).debug(),
      "nested right")

class \nodoc\ iso _NumericReadableTest is UnitTest
  fun name(): String => "valbytes/numeric-readable"

  fun apply(h: TestHelper) ? =>
    let arr: Array[U8] val = [as U8: 1; 2; 3; 4]

    let ba =
      ByteArrays([as U8: 1; 2; 3], [as U8: 4])

    h.assert_eq[U8](
      arr.read_u8(0)?, ba.read_u8(0)?)
    h.assert_eq[U8](
      arr.read_u8(1)?, ba.read_u8(1)?)
    h.assert_eq[U8](
      arr.read_u8(2)?, ba.read_u8(2)?)
    h.assert_eq[U8](
      arr.read_u8(3)?, ba.read_u8(3)?)
    h.assert_error({()? => ba.read_u8(4)? })

    h.assert_eq[U16](
      arr.read_u16(0)?, ba.read_u16(0)?)
    h.assert_eq[U16](
      arr.read_u16(1)?, ba.read_u16(1)?)
    h.assert_eq[U16](
      arr.read_u16(2)?, ba.read_u16(2)?)
    h.assert_error({()? => ba.read_u16(3)? })

    h.assert_eq[U32](
      arr.read_u32(0)?, ba.read_u32(0)?)
    h.assert_error({()? => ba.read_u32(1)? })

class \nodoc\ iso _ReadNumericOffsetOverflowTest is UnitTest
  """
  An offset whose end overflows USize must error in ByteArrays itself,
  even when the child that receives the read returns a value for any
  offset.
  """
  fun name(): String => "valbytes/read-numeric/offset-overflow"

  fun apply(h: TestHelper) =>
    let ba = ByteArrays(_AnyOffsetLeaf, "ab".array())
    var k: USize = 0
    while k < 16 do
      let offset = USize.max_value() - k
      if k < 2 then
        h.assert_error({()? => ba.read_u16(offset)? }, "u16 " + k.string())
      end
      if k < 4 then
        h.assert_error({()? => ba.read_u32(offset)? }, "u32 " + k.string())
      end
      if k < 8 then
        h.assert_error({()? => ba.read_u64(offset)? }, "u64 " + k.string())
      end
      h.assert_error({()? => ba.read_u128(offset)? }, "u128 " + k.string())
      k = k + 1
    end

    // In a tree of USize.max_value() bytes, a read that ends exactly at
    // USize.max_value() is in bounds.
    let huge = ByteArrays("ab".array(), _HugeLeaf)
    let max = USize.max_value()
    h.assert_no_error({()? => huge.read_u16(max - 2)? }, "u16 end at max")
    h.assert_no_error({()? => huge.read_u32(max - 4)? }, "u32 end at max")
    h.assert_no_error({()? => huge.read_u64(max - 8)? }, "u64 end at max")
    h.assert_no_error({()? => huge.read_u128(max - 16)? }, "u128 end at max")

primitive \nodoc\ _AnyOffsetLeaf is ValBytes
  """
  A 16-byte leaf whose numeric reads return 1 for any offset, so a read
  that reaches it with a wrong offset succeeds instead of erroring. A
  wrapped read end is at most 15, so as a left child it gets every
  wrapped read.
  """
  fun size(): USize => 16

  fun apply(i: USize): U8 => 1

  fun values(): Iterator[U8] ref^ => Array[U8].init(1, 16).values()

  fun val trim(from: USize, to: USize): Array[U8] val =>
    let bytes: Array[U8] val = recover val Array[U8].init(1, 16) end
    bytes.trim(from, to)

  fun copy_to(
    dst: Array[U8],
    src_idx: USize,
    dst_idx: USize,
    len: USize)
  =>
    Array[U8].init(1, 16).copy_to(dst, src_idx, dst_idx, len)

  fun read_u8[B: U8 = U8](offset: USize): U8 => 1

  fun read_u16[B: U8 = U8](offset: USize): U16 => 1

  fun read_u32[B: U8 = U8](offset: USize): U32 => 1

  fun read_u64[B: U8 = U8](offset: USize): U64 => 1

  fun read_u128[B: U8 = U8](offset: USize): U128 => 1

class \nodoc\ iso _CopyToTest is UnitTest
  fun name(): String => "valbytes/copy-to"

  fun apply(h: TestHelper) =>
    let max = USize.max_value()
    let ba = ByteArrays("te".array(), "st".array())
    h.assert_eq[String]("est", _copy(ba, "", 1, 0, max), "len max from left")
    h.assert_eq[String]("test", _copy(ba, "", 0, 0, max), "len max from 0")
    h.assert_eq[String]("t", _copy(ba, "", 3, 0, max), "len max from right")
    h.assert_eq[String]("es", _copy(ba, "", 1, 0, 2), "straddle")
    h.assert_eq[String]("XY", _copy(ba, "XY", 1, 0, 0), "len 0")
    h.assert_eq[String]("XYst", _copy(ba, "XY", 2, 2, 5), "append")
    h.assert_eq[String](
      "XY", _copy(ba, "XY", 0, max - 1, 4), "dst past end, near max")
    h.assert_eq[String]("XY", _copy(ba, "XY", 0, 3, 4), "dst past end")
    h.assert_eq[String]("XY", _copy(ba, "XY", 4, 0, 4), "src past end")
    h.assert_eq[String]("XY", _copy(ba, "XY", max, 0, 4), "src max")
    let nested =
      ByteArrays(
        ByteArrays("a".array(), "b".array()),
        ByteArrays(EmptyValBytes, "cd".array()))
    h.assert_eq[String]("bcd", _copy(nested, "", 1, 0, max), "nested")
    h.assert_eq[String]("XYb", _copy(nested, "XY", 1, 2, 1), "dst at end")
    h.assert_eq[String]("ab", _copy(nested, "", 0, 0, 2), "left only")
    h.assert_eq[String]("cd", _copy(nested, "", 2, 0, max), "right only")
    h.assert_eq[String]("bc", _copy(nested, "", 1, 0, 2), "straddle, cut")
    let empty_leaves =
      ByteArrays(
        EmptyValBytes,
        ByteArrays(
          "ab".array(),
          ByteArrays(Array[U8], ByteArrays("cd".array(), EmptyValBytes))))
    h.assert_eq[String](
      "bcd", _copy(empty_leaves, "", 1, 0, max), "empty leaves")
    h.assert_eq[String](
      "c", _copy(empty_leaves, "", 2, 0, 1), "empty leaves, right")

  fun _copy(
    ba: ByteArrays,
    dst: String,
    src_idx: USize,
    dst_idx: USize,
    len: USize)
    : String
  =>
    let d = Array[U8] .> append(dst.array())
    ba.copy_to(d, src_idx, dst_idx, len)
    String.from_array(recover val d.clone() end)

class \nodoc\ iso _CopyToProperty is
  Property[((Array[U8] val, ByteArrays), (USize, USize, USize, USize))]
  """
  ByteArrays.copy_to leaves the destination in the same state as
  Array.copy_to on the same bytes, including for indexes and lengths
  near USize.max_value().
  """
  fun name(): String => "valbytes/copy-to/property"

  fun gen()
    : Generator[((Array[U8] val, ByteArrays), (USize, USize, USize, USize))]
  =>
    Generators.zip2[(Array[U8] val, ByteArrays), (USize, USize, USize, USize)](
      _ByteArrayAndSourceGen(where max_size = 100),
      Generators.zip4[USize, USize, USize, USize](
        _index(110), _index(12), _index(120), Generators.usize(0, 10)))

  fun _index(small_max: USize): Generator[USize] =>
    let max = USize.max_value()
    Generators.frequency[USize](
      [ as WeightedGenerator[USize]:
        (3, Generators.usize(0, small_max))
        (1, Generators.usize(max - 16, max))
      ])

  fun property(
    sample: ((Array[U8] val, ByteArrays), (USize, USize, USize, USize)),
    h: PropertyHelper)
  =>
    (let flat, let ba) = sample._1
    (let src_idx, let dst_idx, let len, let prefix) = sample._2
    let expected = Array[U8].init('_', prefix)
    let actual = Array[U8].init('_', prefix)
    flat.copy_to(expected, src_idx, dst_idx, len)
    ba.copy_to(actual, src_idx, dst_idx, len)
    h.assert_array_eq[U8](
      expected,
      actual,
      "src_idx=" + src_idx.string() + " dst_idx=" + dst_idx.string() +
        " len=" + len.string() + " prefix=" + prefix.string() +
        " tree=" + ba.debug())

class \nodoc\ iso _CopyToEndOverflowTest is UnitTest
  """
  A copy whose end would pass USize.max_value() copies nothing.
  """
  fun name(): String => "valbytes/copy-to/end-overflow"

  fun apply(h: TestHelper) =>
    let max = USize.max_value()
    let ba = ByteArrays("ab".array(), _HugeLeaf)
    let past = Array[U8] .> append("XY".array())
    ba.copy_to(past, 0, 2, max)
    h.assert_eq[String](
      "XY", String.from_array(recover val past.clone() end))
    let at = Array[U8]
    ba.copy_to(at, 0, 0, max)
    h.assert_eq[String](
      "abZ", String.from_array(recover val at.clone() end))

primitive \nodoc\ _HugeLeaf is ValBytes
  """
  A leaf that reports USize.max_value() - 2 bytes. Its copy_to appends
  one 'Z' to show that a copy reached it.
  """
  fun size(): USize => USize.max_value() - 2

  fun apply(i: USize): U8 => 'Z'

  fun values(): Iterator[U8] ref^ => Array[U8].values()

  fun val trim(from: USize, to: USize): Array[U8] val =>
    recover Array[U8] end

  fun copy_to(
    dst: Array[U8],
    src_idx: USize,
    dst_idx: USize,
    len: USize)
  =>
    dst.push('Z')

  fun read_u8[B: U8 = U8](offset: USize): U8 => 'Z'

  fun read_u16[B: U8 = U8](offset: USize): U16 => 'Z'

  fun read_u32[B: U8 = U8](offset: USize): U32 => 'Z'

  fun read_u64[B: U8 = U8](offset: USize): U64 => 'Z'

  fun read_u128[B: U8 = U8](offset: USize): U128 => 'Z'

primitive \nodoc\ _ByteArrayAndSourceGen
  """
  Generator that returns a continuous byte array
  and a ByteArrays instance made from random
  splits of the first array.

  TODO: create a separate generator using
  non-consecutive source arrays.
  """
  fun apply(
    min_size: USize = 0,
    max_size: USize = 100)
    : Generator[(Array[U8] val, ByteArrays)]
  =>
    let size_gen =
      Generators.usize(min_size, max_size)
    let array_and_splits_gen
      : Generator[(Array[U8] iso, Array[USize] iso)] =

      size_gen
        .flat_map[(Array[U8] iso, Array[USize] iso)](
        {(size: USize)
          : Generator[(Array[U8] iso, Array[USize] iso)]
        =>
          let array_gen
            : Generator[Array[U8] iso] =

            Generators.iso_seq_of[U8, Array[U8] iso](
              Generators.u8('a', 'z'),
              size,
              size)
          let split_gen =
            Generators
              .iso_seq_of[USize, Array[USize] iso](
                Generators.usize(
                  where from = 0, to = size),
                size,
                size * 10)
              .filter({(arr) =>
                var sum = USize(0)
                var i = USize(0)
                try
                  while i < arr.size() do
                    let elem = arr(i)?
                    sum = sum + elem
                    i = i + 1
                  end
                end
                (consume arr, sum >= size)
              })
          Generators
            .zip2[Array[U8] iso, Array[USize] iso](
              array_gen,
              split_gen)
        })
    array_and_splits_gen
      .map[(Array[U8] val, ByteArrays)](
      {(arg: (Array[U8] iso, Array[USize] iso)) =>
        (let immutable_arr: Array[U8] val,
          let splits: Array[USize] val) =
            recover val consume arg end
        var running_sum: USize = 0
        var ba = ByteArrays
        for split in (consume splits).values() do
          let trim =
            immutable_arr
              .trim(
                running_sum,
                running_sum + split)
          ba = ba + recover val trim.clone() end
          running_sum = running_sum + split
          if running_sum >= immutable_arr.size() then
            break
          end
        end
        (immutable_arr, ba)
      })

class \nodoc\ iso _SizeProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/size/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    h.assert_eq[USize](
      sample._1.size(), sample._2.size())
    h.assert_array_eq[U8](
      sample._1, sample._2.array())

class \nodoc\ iso _HashProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/hash/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    h.assert_eq[USize](
      String.from_array(sample._1).hash(),
      sample._2.hash()
    )

class \nodoc\ iso _DropProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/drop/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    h.assert_eq[USize](
      sample._1.size(), sample._2.drop(0).size())
    if sample._1.size() > 0 then
      h.assert_eq[USize](
        sample._1.size() - 1,
        sample._2.drop(1).size())
    end
    h.assert_array_eq[U8](
      sample._1, sample._2.drop(0).array())
    h.assert_eq[USize](
      0, sample._2.drop(sample._2.size()).size())
    h.assert_eq[USize](
      0,
      sample._2.drop(sample._2.size() + 1).size())

    let middle = sample._1.size() / 2
    h.assert_array_eq[U8](
      sample._1.trim(middle, sample._1.size()),
      sample._2.drop(middle).array())

class \nodoc\ iso _TakeProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/take/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    h.assert_eq[USize](
      sample._1.size(),
      sample._2.take(sample._1.size()).size())
    h.assert_eq[USize](0, sample._2.take(0).size())

    h.assert_array_eq[U8](
      sample._1,
      sample._2.take(sample._1.size()).array())
    h.assert_array_eq[U8](
      sample._1,
      sample._2.take(sample._1.size() + 1).array())

    let middle = sample._1.size() / 2
    h.assert_array_eq[U8](
      sample._1.trim(0, middle),
      sample._2.take(middle).array())

class \nodoc\ iso _SelectProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/select/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=100)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    let sample_size = sample._1.size()
    h.assert_array_eq[U8](
      sample._1, sample._2.select().array())
    let some = USize(10).min(sample_size)
    h.assert_array_eq[U8](
      sample._1.trim(0, some),
      sample._2.select(0, some).array())
    h.assert_array_eq[U8](
      sample._1.trim(some),
      sample._2.select(some, -1).array())

    h.assert_array_eq[U8](
      sample._1.trim(some, sample_size),
      sample._2.select(some, sample_size))

class \nodoc\ iso _ValuesProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/values/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper) ?
  =>
    let array_iter = sample._1.values()
    let ba_iter = sample._2.values()

    var i = USize(0)
    while array_iter.has_next() and
      ba_iter.has_next()
    do
      let array_elem = array_iter.next()?
      let ba_elem = ba_iter.next()?

      h.assert_eq[U8](
        array_elem,
        ba_elem,
        "differing elements at index: " +
          i.string())
      i = i + 1
    end
    if array_iter.has_next() or
      ba_iter.has_next()
    then
      h.fail(
        "ByteArrays.values() longer than " +
          "Array.values().")
    end

class \nodoc\ iso _ApplyProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/apply/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper) ?
  =>
    var i = USize(0)
    while i < sample._1.size() do
      h.assert_eq[U8](
        sample._1(i)?,
        sample._2(i)?,
        "Differing result from apply at index " +
          i.string())
      i = i + 1
    end

class \nodoc\ iso _TrimProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/trim/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    let middle = sample._1.size() / 2
    h.assert_array_eq[U8](
      sample._1.trim(0, middle),
      sample._2.trim(0, middle))
    h.assert_array_eq[U8](
      sample._1.trim(middle),
      sample._2.trim(middle))
    h.assert_eq[USize](
      0, sample._2.trim(0, 0).size())
    h.assert_array_eq[U8](
      sample._1, sample._2.trim())

class \nodoc\ iso _ReadNumericProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String =>
    "valbytes/read-numeric/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where min_size=16)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper) ?
  =>
    h.assert_eq[U8](
      sample._1.read_u8(0)?,
      sample._2.read_u8(0)?)
    h.assert_eq[U16](
      sample._1.read_u16(0)?,
      sample._2.read_u16(0)?)
    h.assert_eq[U32](
      sample._1.read_u32(0)?,
      sample._2.read_u32(0)?)
    h.assert_eq[U64](
      sample._1.read_u64(0)?,
      sample._2.read_u64(0)?)
    h.assert_eq[U128](
      sample._1.read_u128(0)?,
      sample._2.read_u128(0)?)

class \nodoc\ iso _SkipProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/skip/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(
      where min_size=2, max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    // TODO
    None

class \nodoc\ iso _FindProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/find/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(
      where min_size=2, max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    let head = sample._1.trim(0, 2)
    match sample._2.find(head)
    | (true, let index: USize) =>
      h.assert_eq[USize](
        0, index, "found at wrong index.")
    else
      h.fail("find did not find existing content.")
    end
    h.assert_false(sample._2.find("")._1)

    match sample._2.find(sample._1)
    | (true, 0) =>
      h.log("OK found its whole content.")
    else
      h.fail("unable to find its whole content.")
    end

class \nodoc\ iso _AddProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/add/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=1000)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    let add_me: Array[U8] val =
      [as U8: 'A'; 'B'; 'C'; 'D']
    let added_array =
      recover val
        sample._1.clone() .> append(add_me)
      end
    let added_ba = sample._2 + add_me
    h.assert_array_eq[U8](
      added_array, added_ba.array())

class \nodoc\ iso _ArraysProperty is Property[(Array[U8] val, ByteArrays)]
  fun name(): String => "valbytes/arrays/property"

  fun gen(): Generator[(Array[U8] val, ByteArrays)] =>
    _ByteArrayAndSourceGen(where max_size=100)

  fun property(
    sample: (Array[U8] val, ByteArrays),
    h: PropertyHelper)
  =>
    h.log(sample._2.debug())
    let acc: Array[U8] iso =
      recover iso Array[U8](sample._1.size()) end
    for array in sample._2.arrays().values() do
      acc.append(array)
    end
    h.assert_array_eq[U8](
      sample._1, consume acc)

class \nodoc\ iso _ArraysShapesTest is UnitTest
  fun name(): String => "valbytes/arrays/shapes"

  fun apply(h: TestHelper) =>
    _check(
      h,
      ByteArrays(
        ByteArrays("a".array(), "b".array()),
        ByteArrays("c".array(), "d".array())),
      ["a"; "b"; "c"; "d"],
      "ByteArrays on both sides")
    _check(
      h,
      ByteArrays(
        ByteArrays(
          "a".array(),
          ByteArrays("b".array(), ByteArrays("c".array(), "d".array()))),
        "e".array()),
      ["a"; "b"; "c"; "d"; "e"],
      "right-nested under a left child")
    _check(
      h,
      ByteArrays(
        ByteArrays(EmptyValBytes, "a".array()),
        ByteArrays("b".array(), EmptyValBytes)),
      ["a"; "b"],
      "empty leaves")
    _check(
      h,
      ByteArrays(
        ByteArrays(_TwoByteLeaf, "a".array()),
        ByteArrays("b".array(), _TwoByteLeaf)),
      ["xy"; "a"; "b"; "xy"],
      "other ValBytes leaves")
    let p = ByteArrays("a".array(), "b".array())
    let q = ByteArrays("c".array(), "d".array())
    _check(h, p + q, ["a"; "b"; "c"; "d"], "joined with +")
    _check(
      h,
      ByteArrays("".array(), ByteArrays("a".array(), "".array())),
      [""; "a"; ""],
      "zero-size arrays")
    _check(h, ByteArrays, [], "empty tree")
    _check(
      h, ByteArrays("ab".array(), _TwoByteLeaf), ["ab"; "xy"], "leaf at root")
    _check(
      h,
      ByteArrays("a".array(), "b".array()) + _TwoByteLeaf,
      ["a"; "b"; "xy"],
      "leaf after +")

  fun _check(
    h: TestHelper,
    ba: ByteArrays,
    expected: Array[String] val,
    msg: String)
  =>
    let actual = Array[String]
    for a in ba.arrays().values() do
      actual.push(String.from_array(a))
    end
    h.assert_array_eq[String](expected, actual, msg)

primitive \nodoc\ _TwoByteLeaf is ValBytes
  """
  A ValBytes leaf that is not a ByteArrays, an Array[U8] val or
  EmptyValBytes. Its bytes are "xy".
  """
  fun _bytes(): Array[U8] val => "xy".array()

  fun size(): USize => 2

  fun apply(i: USize): U8 ? => _bytes()(i)?

  fun values(): Iterator[U8] ref^ => _bytes().values()

  fun val trim(from: USize, to: USize): Array[U8] val =>
    _bytes().trim(from, to)

  fun copy_to(
    dst: Array[U8],
    src_idx: USize,
    dst_idx: USize,
    len: USize)
  =>
    _bytes().copy_to(dst, src_idx, dst_idx, len)

  fun read_u8[B: U8 = U8](offset: USize): U8 ? => _bytes().read_u8(offset)?

  fun read_u16[B: U8 = U8](offset: USize): U16 ? => _bytes().read_u16(offset)?

  fun read_u32[B: U8 = U8](offset: USize): U32 ? => _bytes().read_u32(offset)?

  fun read_u64[B: U8 = U8](offset: USize): U64 ? => _bytes().read_u64(offset)?

  fun read_u128[B: U8 = U8](offset: USize): U128 ? =>
    _bytes().read_u128(offset)?

class \nodoc\ iso _ArraysBalancedProperty is Property[Array[U8] val]
  """
  For a tree with ByteArrays children on both sides, joining the arrays
  that arrays() returns gives the tree's bytes in order.
  """
  fun name(): String => "valbytes/arrays/balanced/property"

  fun gen(): Generator[Array[U8] val] =>
    Generators.map2[U8, USize, Array[U8] val](
      Generators.u8(),
      Generators.usize(0, 200),
      {(fill, len) =>
        recover val
          let a = Array[U8](len)
          var i: USize = 0
          while i < len do
            a.push(fill + i.u8())
            i = i + 1
          end
          a
        end
      })

  fun property(flat: Array[U8] val, h: PropertyHelper) =>
    let tree = _balanced(flat, 0, flat.size())
    let joined = Array[U8]
    for a in tree.arrays().values() do
      joined.append(a)
    end
    h.assert_array_eq[U8](flat, joined, tree.debug())

  fun _balanced(flat: Array[U8] val, from: USize, to: USize): ByteArrays =>
    """
    Split flat[from, to) in half until each part has at most 3 bytes.
    """
    if (to - from) <= 3 then
      ByteArrays(flat.trim(from, to))
    else
      let mid = from + ((to - from) / 2)
      ByteArrays(_balanced(flat, from, mid), _balanced(flat, mid, to))
    end

class \nodoc\ iso _ArraysTest is UnitTest
  fun name(): String => "valbytes/arrays"

  fun apply(h: TestHelper) ? =>
    let ba =
      ByteArrays(
        "abc".array(),
        ByteArrays("def".array()))
    let arrs = ba.arrays()
    h.assert_eq[USize](2, arrs.size())
    h.assert_array_eq[U8](
      "abc".array(), arrs(0)?)
    h.assert_array_eq[U8](
      "def".array(), arrs(1)?)

class \nodoc\ iso _SipHash24Property is Property[String]
  """
  checks conformance with stdlib implementation.
  """

  fun name(): String => "siphash24/property"

  fun gen(): Generator[String] =>
    Generators.byte_string(
      Generators.u8(),
      0,
      100000
    )

  fun property(sample: String, h: PropertyHelper) =>
    let my_siphash =
      ifdef ilp32 then
        HalfSipHash24
          .apply[String](sample).usize()
      else
        SipHash24.apply[String](sample).usize()
      end
    h.assert_eq[USize](my_siphash, sample.hash())

class \nodoc\ iso _SipHash24StreamingProperty is Property[Array[U8]]
  fun name(): String =>
    "siphash24/streaming/property"

  fun gen(): Generator[Array[U8]] =>
    let size_gen =
      Generators.usize(where from = 0, to = 100)
    size_gen.flat_map[Array[U8]](
      {(size: USize) =>
        let arr_size = size * 8
        Generators.array_of[U8](
          Generators.u8()
            where from = arr_size,
            to = arr_size)
      })

  fun property(
    sample: Array[U8],
    h: PropertyHelper) ?
  =>
    var i: USize = 0
    let endi =
      sample.size() - (sample.size() % 8)
    let sip = SipHash24Streaming.create()

    while i < endi do
      let m = sample.read_u64(i)?
      sip.update(m)
      i = i + 8
    end
    let streaming_hash = sip.finish()
    let array_hash =
      SipHash24.apply[Array[U8]](sample)
    h.assert_eq[U64](
      array_hash, streaming_hash)

class \nodoc\ iso _HalfSipHash24StreamingProperty is Property[Array[U8]]
  fun name(): String =>
    "halfsiphash24/streaming/property"

  fun gen(): Generator[Array[U8]] =>
    let size_gen =
      Generators.usize(where from = 0, to = 100)
    size_gen.flat_map[Array[U8]](
      {(size: USize) =>
        let arr_size = size * 4
        Generators.array_of[U8](
          Generators.u8()
            where from = arr_size,
            to = arr_size)
      })

  fun property(
    sample: Array[U8],
    h: PropertyHelper) ?
  =>
    var i: USize = 0
    let endi =
      sample.size() - (sample.size() % 4)
    h.log("size: " + sample.size().string())
    let sip = HalfSipHash24Streaming.create()

    while i < endi do
      let m = sample.read_u32(i)?
      sip.update(m)
      i = i + 4
    end
    let streaming_hash = sip.finish()
    let array_hash =
      HalfSipHash24.apply[Array[U8]](sample)
    h.assert_eq[U32](
      array_hash, streaming_hash)

class \nodoc\ iso _JoinOverflowTest is UnitTest
  """
  Joining a tree with itself until the size would pass USize.max_value()
  keeps the left side, and later joins and reads return the correct bytes.
  """
  fun name(): String => "valbytes/join/overflow"

  fun apply(h: TestHelper) ? =>
    let half = USize.max_value() / 2
    var x = ByteArrays("a".array(), "b".array())
    var rounds = USize(0)
    while (x.size() <= half) and (rounds < USize(0).bitwidth()) do
      x = x + x
      rounds = rounds + 1
    end
    if not h.assert_true(x.size() > half, "doubling reached half the limit")
    then
      return
    end
    let x_size = x.size()
    h.assert_eq[USize](x_size, (x + x).size(), "x + x")
    h.assert_eq[USize](x_size, ByteArrays(x, x).size(), "ByteArrays(x, x)")

    let y = (x + x) + "c"
    h.assert_eq[USize](x_size + 1, y.size(), "(x + x) + c")
    h.assert_eq[U8]('a', y(0)?, "first byte")
    h.assert_eq[U8]('b', y(x_size - 1)?, "last byte of x")
    h.assert_eq[U8]('c', y(x_size)?, "joined byte")
    h.assert_error({()? => y(x_size + 1)? }, "read past the end")

    (let found, let at) = y.find("bc", x_size - 1)
    h.assert_true(found, "find")
    h.assert_eq[USize](x_size - 1, at, "find index")
    h.assert_eq[String]("c", y.drop(x_size).string(), "drop")
    h.assert_eq[String]("bc", y.string(x_size - 1), "string")
    h.assert_eq[USize](x_size, y.skip("b", x_size - 1), "skip")
    let dst = Array[U8]
    y.copy_to(dst, x_size - 1, 0, 2)
    h.assert_eq[String](
      "bc", String.from_array(recover val dst.clone() end), "copy_to")

class \nodoc\ iso _JoinSizeLimitTest is UnitTest
  """
  A join whose size is USize.max_value() keeps both sides. A join whose size
  would be one more keeps only the left side.
  """
  fun name(): String => "valbytes/join/size-limit"

  fun apply(h: TestHelper) ? =>
    let max = USize.max_value()
    let left = _SizedLeaf(max - 1, 'L')
    _check(
      h,
      "create",
      ByteArrays(left, _SizedLeaf(1, 'R')),
      ByteArrays(left, _SizedLeaf(2, 'R')),
      'L')?

    let left_only = ByteArrays(left)
    _check(
      h,
      "add with empty right",
      left_only + _SizedLeaf(1, 'R'),
      left_only + _SizedLeaf(2, 'R'),
      'L')?

    let both = ByteArrays(_SizedLeaf(max - 2, 'L'), _SizedLeaf(1, 'M'))
    _check(
      h,
      "add with non-empty right",
      both + _SizedLeaf(1, 'R'),
      both + _SizedLeaf(2, 'R'),
      'M')?

  fun _check(
    h: TestHelper,
    how: String,
    fits: ByteArrays,
    over: ByteArrays,
    last_left: U8)
    ?
  =>
    let max = USize.max_value()
    h.assert_eq[USize](max, fits.size(), how + ": size of max")
    h.assert_eq[U8]('R', fits(max - 1)?, how + ": last byte of max")
    h.assert_eq[USize](max - 1, over.size(), how + ": size past max")
    h.assert_eq[U8](last_left, over(max - 2)?, how + ": last byte past max")
    h.assert_error({()? => over(max - 1)? }, how + ": read past max")
    h.assert_true(over.right() is EmptyValBytes, how + ": right() past max")

class \nodoc\ iso _JoinSizeProperty is Property[(USize, USize)]
  """
  A join's size is the sum of its two sides' sizes when the sum fits in a
  USize, and its left side's size otherwise.
  """
  fun name(): String => "valbytes/join/size/property"

  fun gen(): Generator[(USize, USize)] =>
    let max = USize.max_value()
    Generators.frequency[(USize, USize)](
      [ as WeightedGenerator[(USize, USize)]:
        (1, Generators.zip2[USize, USize](
          Generators.usize(), Generators.usize()))
        (1, Generators.map2[USize, USize, (USize, USize)](
          Generators.usize(),
          Generators.usize(0, 3),
          {(left, offset) => (left, ((max - left) + offset) - 1) }))
        (1, Generators.zip2[USize, USize](
          Generators.one_of[USize]([as USize: 0; 1; max - 1; max]),
          Generators.usize()))
      ])

  fun ref property(sample: (USize, USize), h: PropertyHelper) =>
    (let left, let right) = sample
    (let sum, let overflow) = left.addc(right)
    let expected = if overflow then left else sum end
    h.assert_eq[USize](
      expected,
      ByteArrays(_SizedLeaf(left, 'L'), _SizedLeaf(right, 'R')).size())

class \nodoc\ val _SizedLeaf is ValBytes
  """
  A leaf that reports `size'` bytes, each equal to `byte'`, without storing
  them. `apply` returns those bytes. Its other methods return no bytes or
  raise an error.
  """
  let _size: USize
  let _byte: U8

  new val create(size': USize, byte': U8) =>
    _size = size'
    _byte = byte'

  fun size(): USize => _size

  fun apply(i: USize): U8 ? =>
    if i < _size then _byte else error end

  fun values(): Iterator[U8] ref^ => Array[U8].values()

  fun val trim(from: USize, to: USize): Array[U8] val =>
    recover Array[U8] end

  fun copy_to(
    dst: Array[U8],
    src_idx: USize,
    dst_idx: USize,
    len: USize)
  =>
    None

  fun read_u8[B: U8 = U8](offset: USize): U8 ? => error

  fun read_u16[B: U8 = U8](offset: USize): U16 ? => error

  fun read_u32[B: U8 = U8](offset: USize): U32 ? => error

  fun read_u64[B: U8 = U8](offset: USize): U64 ? => error

  fun read_u128[B: U8 = U8](offset: USize): U128 ? => error
