#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.16. Arrays")

#metadata(none) <array>

The `Array` type represents sequences of elements, addressable by their position in the sequence. Arrays are specially supported by Lean:

- They have a _logical model_ that specifies their behavior in terms of lists of elements, which specifies the meaning of each operation on arrays.
- They have an optimized run-time representation in compiled code as dynamic arrays, and the Lean runtime specially optimizes array operations.
- There is #link(<array-syntax>)[array literal syntax] for writing arrays.

Arrays can be vastly more efficient than lists or other sequences in compiled code. In part, this is because they offer good locality: because all the elements of the sequence are next to each other in memory, the processor's caches can be used efficiently. Even more importantly, if there is only a single reference to an array, operations that might otherwise copy or allocate a data structure can be implemented via mutation. Lean code that uses an array in such a way that there's only ever one unique reference (that is, uses it _linearly_) avoids the performance overhead of persistent data structures while still being as convenient to write, read, and prove things about as ordinary pure functional programs.

== Logical Model

`Array α` is the type of #link("https://en.wikipedia.org/wiki/Dynamic_array")[dynamic arrays] with elements
from `α`. This type has special support in the runtime.

Arrays perform best when unshared. As long as there is never more than one reference to an array,
all updates will be performed _destructively_. This results in performance comparable to mutable
arrays in imperative programming languages.

An array has a size and a capacity. The size is the number of elements present in the array, while
the capacity is the amount of memory currently allocated for elements. The size is accessible via
`Array.size`, but the capacity is not observable from Lean code. `Array.emptyWithCapacity n` creates
an array which is equal to `#[]`, but internally allocates an array of capacity `n`. When the size
exceeds the capacity, allocation is required to grow the array.

From the point of view of proofs, `Array α` is just a wrapper around `List α`.

```lean
Array.mk.{u}
```

Converts an `Array α` into a `List α` that contains the same elements in the same order.

At runtime, this is implemented by `Array.toListImpl` and is `O(n)` in the length of the
array.

The logical model of arrays is a structure that contains a single field, which is a list of elements. This is convenient when specifying and proving properties of array-processing functions at a low level.

== Run-Time Representation <array-runtime>

Lean's arrays are _dynamic arrays_, which are blocks of continuous memory with a defined capacity, not all of which is typically in use. As long as the number of elements in the array is less than the capacity, new items can be added to the end without reallocating or moving the data. Adding items to an array that has no extra space results in a reallocation that doubles the capacity. The amortized overhead scales linearly with the size of the array. The values in the array are represented as described in the #cross-link("/chapters/04-type-system/04-inductive-types.typ")[section on the foreign function interface].

Memory layout of arrays

```
open Illuminate in
open Manual.Diagram in
layoutDiagram [
  ("m_header", .header, txt "Lean object header"),
  ("m_size", .size_t, twoLine "Byte count" "size_t"),
  ("m_capacity", .size_t, twoLine "Allocated space" "size_t"),
  ("m_data", .data none, some <| .styledText (base := fieldLabelStyle) <|
    "Array data" ++ "\n" ++ "Array of " ++ family "monospace" "lean_object *")
]
```

After the object header, an array contains:

/ size: The number of objects currently stored in the array
/ capacity: The number of objects that fit in the memory allocated for the array
/ data: The values in the array

Many array functions in the Lean runtime check whether they have exclusive access to their argument by consulting the reference count in the object header. If they do, and the array's capacity is sufficient, then the existing array can be mutated rather than allocating fresh memory. Otherwise, a new array must be allocated.

=== Performance Notes <array-performance>

Despite the fact that they appear to be an ordinary constructor and projection, `Array.mk` and `Array.toList` take *time linear in the size of the array* in compiled code. This is because converting between linked lists and packed arrays must necessarily visit each element.

Mutable arrays can be used to write very efficient code. However, they are a poor persistent data structure. Updating a shared array rules out mutation, and requires time linear in the size of the array. When using arrays in performance-critical code, it's important to ensure that they are used linearly.

== Syntax <array-syntax>

Array literals allow arrays to be written directly in code. They may be used in expression or pattern contexts.

Array Literals

Array literals begin with `#[` and contain a comma-separated sequence of terms, terminating with `]`.

Array Literals

Array literals may be used as expressions or as patterns.

```lean
def oneTwoThree : Array Nat := #[1, 2, 3]

#eval
  match oneTwoThree with
  | #[x, y, z] => some ((x + z) / y)
  | _ => none
```

Additionally, #link(<subarray>)[sub-arrays] may be extracted using the following syntax:

Sub-Arrays

A start index followed by a colon constructs a sub-array that contains the values from the start index onwards (inclusive):

Providing start and end indices  constructs a sub-array that contains the values from the start index (inclusive) to the end index (exclusive):

Sub-Array Syntax

The array `ten` contains the first ten natural numbers.

```lean
def ten : Array Nat :=
  .range 10
```

A sub-array that represents the second half of `ten` can be constructed using the sub-array syntax:

```lean
#eval ten[5:]
```

#lean-output("info")[
```text
#[5, 6, 7, 8, 9].toSubarray
```
]

Similarly, sub-array that contains two through five can be constructed by providing a stopping point:

```lean
#eval ten[2:6]
```

#lean-output("info")[
```text
#[2, 3, 4, 5].toSubarray
```
]

Because sub-arrays merely store the start and end indices of interest in the underlying array, the array itself can be recovered:

```lean
#eval ten[2:6].array == ten
```

#lean-output("info")[
```text
true
```
]

== API Reference <array-api>

=== Constructing Arrays

Constructs a new empty array with initial capacity `0`.

Use `Array.emptyWithCapacity` to create an array with a greater initial capacity.

Constructs a new empty array with initial capacity `c`.

Constructs a single-element array that contains `v`.

Examples:

- `Array.singleton 5 = #[5]`
- `Array.singleton "one" = #["one"]`

Constructs an array that contains all the numbers from `0` to `n`, exclusive.

Examples:

- `Array.range 5 := #[0, 1, 2, 3, 4]`
- `Array.range 0 := #[]`
- `Array.range 1 := #[0]`

Constructs an array of numbers of size `size`, starting at `start` and increasing by
`step` at each element.

In other words, `Array.range' start size step` is `#[start, start+step, ..., start+(len-1)*step]`.

Examples:

- `Array.range' 0 3 (step := 1) = #[0, 1, 2]`
- `Array.range' 0 3 (step := 2) = #[0, 2, 4]`
- `Array.range' 0 4 (step := 2) = #[0, 2, 4, 6]`
- `Array.range' 3 4 (step := 2) = #[3, 5, 7, 9]`

Returns an array of all elements of `Fin n` in order, starting at `0`.

Examples:

- `Array.finRange 0 = (#[] : Array (Fin 0))`
- `Array.finRange 2 = (#[0, 1] : Array (Fin 2))`

Creates an array by applying `f` to each potential index in order, starting at `0`.

Examples:

- `Array.ofFn (n := 3) toString = #["0", "1", "2"]`
- `Array.ofFn (fun i => #["red", "green", "blue"].get i.val i.isLt) = #["red", "green", "blue"]`

Creates an array that contains `n` repetitions of `v`.

The corresponding `List` function is `List.replicate`.

Examples:

- `Array.replicate 2 true = #[true, true]`
- `Array.replicate 3 () = #[(), (), ()]`
- `Array.replicate 0 "anything" = #[]`

Appends two arrays. Normally used via the `++` operator.

Appending arrays takes time proportional to the length of the second array.

Examples:

- `#[1, 2, 3] ++ #[4, 5] = #[1, 2, 3, 4, 5]`.
- `#[] ++ #[4, 5] = #[4, 5]`.
- `#[1, 2, 3] ++ #[] = #[1, 2, 3]`.

Appends an array and a list.

Takes time proportional to the length of the list..

Examples:

- `#[1, 2, 3].appendList [4, 5] = #[1, 2, 3, 4, 5]`.
- `#[].appendList [4, 5] = #[4, 5]`.
- `#[1, 2, 3].appendList [] = #[1, 2, 3]`.

Pads `xs : Array α` on the left with repeated occurrences of `a : α` until it is of size `n`. If `xs`
already has at least `n` elements, it is returned unmodified.

Examples:

- `#[1, 2, 3].leftpad 5 0 = #[0, 0, 1, 2, 3]`
- `#["red", "green", "blue"].leftpad 4 "blank" = #["blank", "red", "green", "blue"]`
- `#["red", "green", "blue"].leftpad 3 "blank" = #["red", "green", "blue"]`
- `#["red", "green", "blue"].leftpad 1 "blank" = #["red", "green", "blue"]`

Pads `xs : Array α` on the right with repeated occurrences of `a : α` until it is of length `n`. If
`l` already has at least `n` elements, it is returned unmodified.

Examples:

- `#[1, 2, 3].rightpad 5 0 = #[1, 2, 3, 0, 0]`
- `#["red", "green", "blue"].rightpad 4 "blank" = #["red", "green", "blue", "blank"]`
- `#["red", "green", "blue"].rightpad 3 "blank" = #["red", "green", "blue"]`
- `#["red", "green", "blue"].rightpad 1 "blank" = #["red", "green", "blue"]`

=== Size

Gets the number of elements stored in an array.

This is a cached value, so it is `O(1)` to access. The space allocated for an array, referred to as
its _capacity_, is at least as large as its size, but may be larger. The capacity of an array is an
internal detail that's not observable by Lean code.

Returns the size of the array as a platform-native unsigned integer.

This is a low-level version of `Array.size` that directly queries the runtime system's
representation of arrays. While this is not provable, `Array.usize` always returns the exact size of
the array since the implementation only supports arrays of size less than `USize.size`.

Checks whether an array is empty.

An array is empty if its size is `0`.

Examples:

- `(#[] : Array String).isEmpty = true`
- `#[1, 2].isEmpty = false`
- `#[()].isEmpty = false`

=== Lookups

Returns the slice of `as` from indices `start` to `stop` (exclusive). The resulting array has size
`(min stop as.size) - start`.

If `start` is greater or equal to `stop`, the result is empty. If `stop` is greater than the size of
`as`, the size is used instead.

Examples:

- `#[0, 1, 2, 3, 4].extract 1 3 = #[1, 2]`
- `#[0, 1, 2, 3, 4].extract 1 30 = #[1, 2, 3, 4]`
- `#[0, 1, 2, 3, 4].extract 0 0 = #[]`
- `#[0, 1, 2, 3, 4].extract 2 1 = #[]`
- `#[0, 1, 2, 3, 4].extract 2 2 = #[]`
- `#[0, 1, 2, 3, 4].extract 2 3 = #[2]`
- `#[0, 1, 2, 3, 4].extract 2 4 = #[2, 3]`

Returns the element at the provided index, counting from `0`. Returns the fallback value `v₀` if the
index is out of bounds.

To return an `Option` depending on whether the index is in bounds, use `a[i]?`. To panic if the
index is out of bounds, use `a[i]!`.

Examples:

- `#["spring", "summer", "fall", "winter"].getD 2 "never" = "fall"`
- `#["spring", "summer", "fall", "winter"].getD 0 "never" = "spring"`
- `#["spring", "summer", "fall", "winter"].getD 4 "never" = "never"`

Low-level indexing operator which is as fast as a C array read.

This avoids overhead due to unboxing a `Nat` used as an index.

Returns the last element of an array, given a proof that the array is not empty.

See `Array.back!` for the version that panics if the array is empty, or `Array.back?` for the
version that returns an option.

Returns the last element of an array, or `none` if the array is empty.

See `Array.back!` for the version that panics if the array is empty, or `Array.back` for the version
that requires a proof the array is non-empty.

Returns the last element of an array, or panics if the array is empty.

Safer alternatives include `Array.back`, which requires a proof the array is non-empty, and
`Array.back?`, which returns an `Option`.

Returns the largest element of the array, as determined by the comparison `lt`, or `none` if
the array is empty.

Examples:

- `(#[] : Array Nat).getMax? (· < ·) = none`
- `#["red", "green", "blue"].getMax? (·.length < ·.length) = some "green"`
- `#["red", "green", "blue"].getMax? (· < ·) = some "red"`

=== Queries

Counts the number of times an element occurs in an array.

Examples:

- `#[1, 1, 2, 3, 5].count 1 = 2`
- `#[1, 1, 2, 3, 5].count 5 = 1`
- `#[1, 1, 2, 3, 5].count 4 = 0`

Counts the number of elements in the array `as` that satisfy the Boolean predicate `p`.

Examples:

- `#[1, 2, 3, 4, 5].countP (· % 2 == 0) = 2`
- `#[1, 2, 3, 4, 5].countP (· < 5) = 4`
- `#[1, 2, 3, 4, 5].countP (· > 5) = 0`

Returns the index of the first element equal to `a`, or the size of the array if no element is equal
to `a`.

Examples:

- `#["carrot", "potato", "broccoli"].idxOf "carrot" = 0`
- `#["carrot", "potato", "broccoli"].idxOf "broccoli" = 2`
- `#["carrot", "potato", "broccoli"].idxOf "tomato" = 3`
- `#["carrot", "potato", "broccoli"].idxOf "anything else" = 3`

Returns the index of the first element equal to `a`, or `none` if no element is equal to `a`.

Examples:

- `#["carrot", "potato", "broccoli"].idxOf? "carrot" = some 0`
- `#["carrot", "potato", "broccoli"].idxOf? "broccoli" = some 2`
- `#["carrot", "potato", "broccoli"].idxOf? "tomato" = none`
- `#["carrot", "potato", "broccoli"].idxOf? "anything else" = none`

Returns the index of the first element equal to `a`, or `none` if no element is equal
to `a`. The index is returned as a `Fin`, which guarantees that it is in bounds.

Examples:

- `#["carrot", "potato", "broccoli"].finIdxOf? "carrot" = some 0`
- `#["carrot", "potato", "broccoli"].finIdxOf? "broccoli" = some 2`
- `#["carrot", "potato", "broccoli"].finIdxOf? "tomato" = none`
- `#["carrot", "potato", "broccoli"].finIdxOf? "anything else" = none`

=== Conversions

Converts an `Array α` into a `List α` that contains the same elements in the same order.

At runtime, this is implemented by `Array.toListImpl` and is `O(n)` in the length of the
array.

Converts an array to a list that contains the same elements in the opposite order.

This is equivalent to, but more efficient than, `Array.toList ∘ List.reverse`.

Examples:

- `#[1, 2, 3].toListRev = [3, 2, 1]`
- `#["blue", "yellow"].toListRev = ["yellow", "blue"]`

Prepends an array to a list. The elements of the array are at the beginning of the resulting list.

Equivalent to `as.toList ++ l`.

Examples:

- `#[1, 2].toListAppend [3, 4] = [1, 2, 3, 4]`
- `#[1, 2].toListAppend [] = [1, 2]`
- `#[].toListAppend [3, 4, 5] = [3, 4, 5]`

Converts an array to a vector. The resulting vector's size is the array's size.

Returns a subarray of an array, with the given bounds.

If `start` or `stop` are not valid bounds for a subarray, then they are clamped to array's size.
Additionally, the starting index is clamped to the ending index.

Allocates a new array that contains the contents of the subarray.

=== Modification

Adds an element to the end of an array. The resulting array's size is one greater than the input
array. If there are no other references to the array, then it is modified in-place.

This takes amortized `O(1)` time because `Array α` is represented by a dynamic array.

Examples:

- `#[].push "apple" = #["apple"]`
- `#["apple"].push "orange" = #["apple", "orange"]`

Removes the last element of an array. If the array is empty, then it is returned unmodified. The
modification is performed in-place when the reference to the array is unique.

Examples:

- `#[1, 2, 3].pop = #[1, 2]`
- `#["orange", "yellow"].pop = #["orange"]`
- `(#[] : Array String).pop = #[]`

Removes all the elements that satisfy a predicate from the end of an array.

The longest contiguous sequence of elements that all satisfy the predicate is removed.

Examples:

- `#[0, 1, 2, 3, 4].popWhile (· > 2) = #[0, 1, 2]`
- `#[3, 2, 3, 4].popWhile (· > 2) = #[3, 2]`
- `(#[] : Array Nat).popWhile (· > 2) = #[]`

Removes the first occurrence of a specified element from an array, or does nothing if it is not
present.

This function takes worst-case `O(n)` time because it back-shifts all later elements.

Examples:

- `#[1, 2, 3].erase 2 = #[1, 3]`
- `#[1, 2, 3].erase 5 = #[1, 2, 3]`
- `#[1, 2, 3, 2, 1].erase 2 = #[1, 3, 2, 1]`
- `(#[] : List Nat).erase 2 = #[]`

Removes the first element that satisfies the predicate `p`. If no element satisfies `p`, the array
is returned unmodified.

This function takes worst-case `O(n)` time because it back-shifts all later elements.

Examples:

- `#["red", "green", "", "blue"].eraseP (·.isEmpty) = #["red", "green", "blue"]`
- `#["red", "green", "", "blue", ""].eraseP (·.isEmpty) = #["red", "green", "blue", ""]`
- `#["red", "green", "blue"].eraseP (·.length % 2 == 0) = #["red", "green"]`
- `#["red", "green", "blue"].eraseP (fun _ => true) = #["green", "blue"]`
- `(#[] : Array String).eraseP (fun _ => true) = #[]`

Removes the element at a given index from an array without a run-time bounds check.

This function takes worst-case `O(n)` time because it back-shifts all elements at positions
greater than `i`.

Examples:

- `#["apple", "pear", "orange"].eraseIdx 0 = #["pear", "orange"]`
- `#["apple", "pear", "orange"].eraseIdx 1 = #["apple", "orange"]`
- `#["apple", "pear", "orange"].eraseIdx 2 = #["apple", "pear"]`

Removes the element at a given index from an array. Panics if the index is out of bounds.

This function takes worst-case `O(n)` time because it back-shifts all elements at positions
greater than `i`.

Removes the element at a given index from an array. Does nothing if the index is out of bounds.

This function takes worst-case `O(n)` time because it back-shifts all elements at positions greater
than `i`.

Examples:

- `#["apple", "pear", "orange"].eraseIdxIfInBounds 0 = #["pear", "orange"]`
- `#["apple", "pear", "orange"].eraseIdxIfInBounds 1 = #["apple", "orange"]`
- `#["apple", "pear", "orange"].eraseIdxIfInBounds 2 = #["apple", "pear"]`
- `#["apple", "pear", "orange"].eraseIdxIfInBounds 3 = #["apple", "pear", "orange"]`
- `#["apple", "pear", "orange"].eraseIdxIfInBounds 5 = #["apple", "pear", "orange"]`

Erases repeated elements, keeping the first element of each run.

`O(|as|)`.

Example:

- `#[1, 3, 2, 2, 2, 3, 3, 5].eraseReps = #[1, 3, 2, 3, 5]`

Swaps two elements of an array. The modification is performed in-place when the reference to the
array is unique.

Examples:

- `#["red", "green", "blue", "brown"].swap 0 3 = #["brown", "green", "blue", "red"]`
- `#["red", "green", "blue", "brown"].swap 0 2 = #["blue", "green", "red", "brown"]`
- `#["red", "green", "blue", "brown"].swap 1 2 = #["red", "blue", "green", "brown"]`
- `#["red", "green", "blue", "brown"].swap 3 0 = #["brown", "green", "blue", "red"]`

Swaps two elements of an array, returning the array unchanged if either index is out of bounds. The
modification is performed in-place when the reference to the array is unique.

Examples:

- `#["red", "green", "blue", "brown"].swapIfInBounds 0 3 = #["brown", "green", "blue", "red"]`
- `#["red", "green", "blue", "brown"].swapIfInBounds 0 2 = #["blue", "green", "red", "brown"]`
- `#["red", "green", "blue", "brown"].swapIfInBounds 1 2 = #["red", "blue", "green", "brown"]`
- `#["red", "green", "blue", "brown"].swapIfInBounds 0 4 = #["red", "green", "blue", "brown"]`
- `#["red", "green", "blue", "brown"].swapIfInBounds 9 2 = #["red", "green", "blue", "brown"]`

Swaps a new element with the element at the given index.

Returns the value formerly found at `i`, paired with an array in which the value at `i` has been
replaced with `v`.

Examples:

- `#["spinach", "broccoli", "carrot"].swapAt 1 "pepper" = ("broccoli", #["spinach", "pepper", "carrot"])`
- `#["spinach", "broccoli", "carrot"].swapAt 2 "pepper" = ("carrot", #["spinach", "broccoli", "pepper"])`

Swaps a new element with the element at the given index. Panics if the index is out of bounds.

Returns the value formerly found at `i`, paired with an array in which the value at `i` has been
replaced with `v`.

Examples:

- `#["spinach", "broccoli", "carrot"].swapAt! 1 "pepper" = (#["spinach", "pepper", "carrot"], "broccoli")`
- `#["spinach", "broccoli", "carrot"].swapAt! 2 "pepper" = (#["spinach", "broccoli", "pepper"], "carrot")`

Replaces the first occurrence of `a` with `b` in an array. The modification is performed in-place
when the reference to the array is unique. Returns the array unmodified when `a` is not present.

Examples:

- `#[1, 2, 3, 2, 1].replace 2 5 = #[1, 5, 3, 2, 1]`
- `#[1, 2, 3, 2, 1].replace 0 5 = #[1, 2, 3, 2, 1]`
- `#[].replace 2 5 = #[]`

Replaces the element at a given index in an array.

No bounds check is performed, but the function requires a proof that the index is in bounds. This
proof can usually be omitted, and will be synthesized automatically.

The array is modified in-place if there are no other references to it.

Examples:

- `#[0, 1, 2].set 1 5 = #[0, 5, 2]`
- `#["orange", "apple"].set 1 "grape" = #["orange", "grape"]`

Set an element in an array, or panic if the index is out of bounds.

This will perform the update destructively provided that `a` has a reference
count of 1 when called.

Replaces the element at the provided index in an array. The array is returned unmodified if the
index is out of bounds.

The array is modified in-place if there are no other references to it.

Examples:

- `#[0, 1, 2].setIfInBounds 1 5 = #[0, 5, 2]`
- `#["orange", "apple"].setIfInBounds 1 "grape" = #["orange", "grape"]`
- `#["orange", "apple"].setIfInBounds 5 "grape" = #["orange", "apple"]`

Low-level modification operator which is as fast as a C array write. The modification is performed
in-place when the reference to the array is unique.

This avoids overhead due to unboxing a `Nat` used as an index.

Replaces the element at the given index, if it exists, with the result of applying `f` to it. If the
index is invalid, the array is returned unmodified.

Examples:

- `#[1, 2, 3].modify 0 (· * 10) = #[10, 2, 3]`
- `#[1, 2, 3].modify 2 (· * 10) = #[1, 2, 30]`
- `#[1, 2, 3].modify 3 (· * 10) = #[1, 2, 3]`

Replaces the element at the given index, if it exists, with the result of applying the monadic
function `f` to it. If the index is invalid, the array is returned unmodified and `f` is not called.

Examples:

```lean
#eval #[1, 2, 3, 4].modifyM 2 fun x => do
  IO.println s!"It was {x}"
  return x * 10
```

```lean
It was 3
```

```lean
#[1, 2, 30, 4]
```

```lean
#eval #[1, 2, 3, 4].modifyM 6 fun x => do
  IO.println s!"It was {x}"
  return x * 10
```

```lean
#[1, 2, 3, 4]
```

Replaces the element at the given index, if it exists, with the result of applying `f` to it. If the
index is invalid, the array is returned unmodified.

Examples:

- `#[1, 2, 3].modifyOp 0 (· * 10) = #[10, 2, 3]`
- `#[1, 2, 3].modifyOp 2 (· * 10) = #[1, 2, 30]`
- `#[1, 2, 3].modifyOp 3 (· * 10) = #[1, 2, 3]`

Inserts an element into an array at the specified index. If the index is greater than the size of
the array, then the array is returned unmodified.

In other words, the new element is inserted into the array `as` after the first `i` elements of
`as`.

This function takes worst case `O(n)` time because it has to swap the inserted element into place.

Examples:

- `#["tues", "thur", "sat"].insertIdx 1 "wed" = #["tues", "wed", "thur", "sat"]`
- `#["tues", "thur", "sat"].insertIdx 2 "wed" = #["tues", "thur", "wed", "sat"]`
- `#["tues", "thur", "sat"].insertIdx 3 "wed" = #["tues", "thur", "sat", "wed"]`

Inserts an element into an array at the specified index. Panics if the index is greater than the
size of the array.

In other words, the new element is inserted into the array `as` after the first `i` elements of
`as`.

This function takes worst case `O(n)` time because it has to swap the inserted element into place.
`Array.insertIdx` and `Array.insertIdxIfInBounds` are safer alternatives.

Examples:

- `#["tues", "thur", "sat"].insertIdx! 1 "wed" = #["tues", "wed", "thur", "sat"]`
- `#["tues", "thur", "sat"].insertIdx! 2 "wed" = #["tues", "thur", "wed", "sat"]`
- `#["tues", "thur", "sat"].insertIdx! 3 "wed" = #["tues", "thur", "sat", "wed"]`

Inserts an element into an array at the specified index. The array is returned unmodified if the
index is greater than the size of the array.

In other words, the new element is inserted into the array `as` after the first `i` elements of
`as`.

This function takes worst case `O(n)` time because it has to swap the inserted element into place.

Examples:

- `#["tues", "thur", "sat"].insertIdxIfInBounds 1 "wed" = #["tues", "wed", "thur", "sat"]`
- `#["tues", "thur", "sat"].insertIdxIfInBounds 2 "wed" = #["tues", "thur", "wed", "sat"]`
- `#["tues", "thur", "sat"].insertIdxIfInBounds 3 "wed" = #["tues", "thur", "sat", "wed"]`
- `#["tues", "thur", "sat"].insertIdxIfInBounds 4 "wed" = #["tues", "thur", "sat"]`

Reverses an array by repeatedly swapping elements.

The original array is modified in place if there are no other references to it.

Examples:

- `(#[] : Array Nat).reverse = #[]`
- `#[0, 1].reverse = #[1, 0]`
- `#[0, 1, 2].reverse = #[2, 1, 0]`

Returns a new array that contains the first `i` elements of `xs`. If `xs` has fewer than `i`
elements, the new array contains all the elements of `xs`.

The returned array is always a new array, even if it contains the same elements as the input array.

Examples:

- `#["red", "green", "blue"].take 1 = #["red"]`
- `#["red", "green", "blue"].take 2 = #["red", "green"]`
- `#["red", "green", "blue"].take 5 = #["red", "green", "blue"]`

Returns a new array that contains the longest prefix of elements that satisfy the predicate `p` from
an array.

Examples:

- `#[0, 1, 2, 3, 2, 1].takeWhile (· < 2) = #[0, 1]`
- `#[0, 1, 2, 3, 2, 1].takeWhile (· < 20) = #[0, 1, 2, 3, 2, 1]`
- `#[0, 1, 2, 3, 2, 1].takeWhile (· < 0) = #[]`

Removes the first `i` elements of `xs`. If `xs` has fewer than `i` elements, the new array is empty.

The returned array is always a new array, even if it contains the same elements as the input array.

Examples:

- `#["red", "green", "blue"].drop 1 = #["green", "blue"]`
- `#["red", "green", "blue"].drop 2 = #["blue"]`
- `#["red", "green", "blue"].drop 5 = #[]`

Returns the first `n` elements of an array. The resulting array is produced by repeatedly calling
`Array.pop`. If `n` is greater than the size of the array, it is returned unmodified.

If the reference to the array is unique, then this function uses in-place modification.

Examples:

- `#[0, 1, 2, 3, 4].shrink 2 = #[0, 1]`
- `#[0, 1, 2, 3, 4].shrink 0 = #[]`
- `#[0, 1, 2, 3, 4].shrink 10 = #[0, 1, 2, 3, 4]`

Appends the contents of array of arrays into a single array. The resulting array contains the same
elements as the nested arrays in the same order.

Examples:

- `#[#[5], #[4], #[3, 2]].flatten = #[5, 4, 3, 2]`
- `#[#[0, 1], #[], #[2], #[1, 0, 1]].flatten = #[0, 1, 2, 1, 0, 1]`
- `(#[] : Array Nat).flatten = #[]`

Returns a new array that contains the elements at even indices in `as`, starting with the element at
index `0`.

Examples:

- `#[0, 1, 2, 3, 4].getEvenElems = #[0, 2, 4]`
- `#[1, 2, 3, 4].getEvenElems = #[1, 3]`
- `#["red", "green", "blue"].getEvenElems = #["red", "blue"]`
- `(#[] : Array String).getEvenElems = #[]`

=== Sorted Arrays

In-place quicksort.

`qsort as lt lo hi` sorts the subarray `as[lo...=hi]` in-place using `lt` to compare elements.

Sort an array using `compare` to compare elements.

Sorts an array using insertion sort.

The optional parameter `lt` specifies an ordering predicate. It defaults to `LT.lt`, which must be
decidable to be used for sorting.

Inserts an element into a sorted array such that the resulting array is sorted. If the element is
already present in the array, it is not inserted.

The ordering predicate `lt` should be a total order on elements, and the array `as` should be sorted
with respect to `lt`.

`Array.binInsertM` is a more general operator that provides greater control over the handling of
duplicate elements in addition to running in a monad.

Examples:

- `#[0, 1, 3, 5].binInsert (· < ·) 2 = #[0, 1, 2, 3, 5]`
- `#[0, 1, 3, 5].binInsert (· < ·) 1 = #[0, 1, 3, 5]`
- `#[].binInsert (· < ·) 1 = #[1]`

Inserts an element `k` into a sorted array `as` such that the resulting array is sorted.

The ordering predicate `lt` should be a total order on elements, and the array `as` should be sorted
with respect to `lt`.

If an element that `lt` equates to `k` is already present in `as`, then `merge` is applied to the
existing element to determine the value of that position in the resulting array. If no element equal
to `k` is present, then `add` is used to determine the value to be inserted.

Binary search for an element equivalent to `k` in the sorted array `as`. Returns the element from
the array, if it is found, or `none` otherwise.

The array `as` must be sorted according to the comparison operator `lt`, which should be a total
order.

The optional parameters `lo` and `hi` determine the region of the array indices to be searched. Both
are inclusive, and default to searching the entire array.

Binary search for an element equivalent to `k` in the sorted array `as`. Returns `true` if the
element is found, or `false` otherwise.

The array `as` must be sorted according to the comparison operator `lt`, which should be a total
order.

The optional parameters `lo` and `hi` determine the region of the array indices to be searched. Both
are inclusive, and default to searching the entire array.

=== Iteration

Returns a finite iterator for the given array.
The iterator yields the elements of the array in order and then terminates.

The monadic version of this iterator is `Array.iterM`.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator for the given array starting at the given index.
The iterator yields the elements of the array in order and then terminates.

The monadic version of this iterator is `Array.iterFromIdxM`.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite monadic iterator for the given array.
The iterator yields the elements of the array in order and then terminates. There are no side
effects.

The pure version of this iterator is `Array.iter`.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite monadic iterator for the given array starting at the given index.
The iterator yields the elements of the array in order and then terminates.

The pure version of this iterator is `Array.iterFromIdx`.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Folds a function over an array from the right, accumulating a value starting with `init`. The
accumulated value is combined with the each element of the array in reverse order, using `f`.

The optional parameters `start` and `stop` control the region of the array to be folded. Folding
proceeds from `start` (exclusive) to `stop` (inclusive), so no folding occurs unless `start > stop`.
By default, the entire array is used.

Examples:

- `#[a, b, c].foldr f init  = f a (f b (f c init))`
- `#[1, 2, 3].foldr (toString · ++ ·) "" = "123"`
- `#[1, 2, 3].foldr (s!"({·} {·})") "!" = "(1 (2 (3 !)))"`

Folds a monadic function over an array from the right, accumulating a value starting with `init`.
The accumulated value is combined with the each element of the list in reverse order, using `f`.

The optional parameters `start` and `stop` control the region of the array to be folded. Folding
proceeds from `start` (exclusive) to `stop` (inclusive), so no folding occurs unless `start > stop`.
By default, the entire array is folded.

Examples:

```
example [Monad m] (f : α → β → m β) :
  Array.foldrM (m := m) f x₀ #[a, b, c] = (do
    let x₁ ← f c x₀
    let x₂ ← f b x₁
    let x₃ ← f a x₂
    pure x₃)
  := by rfl
```

```
example [Monad m] (f : α → β → m β) :
  Array.foldrM (m := m) f x₀ #[a, b, c] (start := 2) = (do
    let x₁ ← f b x₀
    let x₂ ← f a x₁
    pure x₂)
  := by rfl
```

Folds a function over an array from the left, accumulating a value starting with `init`. The
accumulated value is combined with the each element of the array in order, using `f`.

The optional parameters `start` and `stop` control the region of the array to be folded. Folding
proceeds from `start` (inclusive) to `stop` (exclusive), so no folding occurs unless `start < stop`.
By default, the entire array is used.

Examples:

- `#[a, b, c].foldl f z  = f (f (f z a) b) c`
- `#[1, 2, 3].foldl (· ++ toString ·) "" = "123"`
- `#[1, 2, 3].foldl (s!"({·} {·})") "" = "((( 1) 2) 3)"`

Folds a monadic function over a list from the left, accumulating a value starting with `init`. The
accumulated value is combined with the each element of the list in order, using `f`.

The optional parameters `start` and `stop` control the region of the array to be folded. Folding
proceeds from `start` (inclusive) to `stop` (exclusive), so no folding occurs unless `start < stop`.
By default, the entire array is folded.

Examples:

```
example [Monad m] (f : α → β → m α) :
    Array.foldlM (m := m) f x₀ #[a, b, c] = (do
      let x₁ ← f x₀ a
      let x₂ ← f x₁ b
      let x₃ ← f x₂ c
      pure x₃)
  := by rfl
```

```
example [Monad m] (f : α → β → m α) :
    Array.foldlM (m := m) f x₀ #[a, b, c] (start := 1) = (do
      let x₁ ← f x₀ b
      let x₂ ← f x₁ c
      pure x₂)
  := by rfl
```

Applies the monadic action `f` to each element of an array, in order.

The optional parameters `start` and `stop` control the region of the array to which `f` should be
applied. Iteration proceeds from `start` (inclusive) to `stop` (exclusive), so `f` is not invoked
unless `start < stop`. By default, the entire array is used.

Applies the monadic action `f` to each element of an array from right to left, in reverse order.

The optional parameters `start` and `stop` control the region of the array to which `f` should be
applied. Iteration proceeds from `start` (exclusive) to `stop` (inclusive), so no `f` is not invoked
unless `start > stop`. By default, the entire array is used.

Maps `f` over the array and collects the results with `<|>`. The result for the end of the array is
`failure`.

Examples:

- `#[[], [1, 2], [], [2]].firstM List.head? = some 1`
- `#[[], [], []].firstM List.head? = none`
- `#[].firstM List.head? = none`

Computes the sum of the elements of an array.

Examples:

- `#[a, b, c].sum = a + (b + (c + 0))`
- `#[1, 2, 5].sum = 8`

=== Transformation

Applies a function to each element of the array, returning the resulting array of values.

Examples:

- `#[a, b, c].map f = #[f a, f b, f c]`
- `#[].map Nat.succ = #[]`
- `#["one", "two", "three"].map (·.length) = #[3, 3, 5]`
- `#["one", "two", "three"].map (·.reverse) = #["eno", "owt", "eerht"]`

Applies a function to each element of an array, returning the array of results. The function is
monomorphic: it is required to return a value of the same type. The internal implementation uses
pointer equality, and does not allocate a new array if the result of each function call is
pointer-equal to its argument.

Applies the monadic action `f` to every element in the array, left-to-right, and returns the array
of results.

Applies the monadic action `f` to every element in the array, left-to-right, and returns the array
of results. Furthermore, the resulting array's type guarantees that it contains the same number of
elements as the input array.

Applies a monadic function to each element of an array, returning the array of results. The function is
monomorphic: it is required to return a value of the same type. The internal implementation uses
pointer equality, and does not allocate a new array if the result of each function call is
pointer-equal to its argument.

Applies a function to each element of the array along with the index at which that element is found,
returning the array of results.

`Array.mapFinIdx` is a variant that additionally provides the function with a proof that the index
is valid.

Applies the monadic action `f` to every element in the array, along with the element's index, from
left to right. Returns the array of results.

Applies a function to each element of the array along with the index at which that element is found,
returning the array of results. In addition to the index, the function is also provided with a proof
that the index is valid.

`Array.mapIdx` is a variant that does not provide the function with evidence that the index is
valid.

Applies the monadic action `f` to every element in the array, along with the element's index and a
proof that the index is in bounds, from left to right. Returns the array of results.

Applies a function that returns an array to each element of an array. The resulting arrays are
appended.

Examples:

- `#[2, 3, 2].flatMap Array.range = #[0, 1, 0, 1, 2, 0, 1]`
- `#[['a', 'b'], ['c', 'd', 'e']].flatMap List.toArray = #['a', 'b', 'c', 'd', 'e']`

Applies a monadic function that returns an array to each element of an array, from left to right.
The resulting arrays are appended.

Combines two arrays into an array of pairs in which the first and second components are the
corresponding elements of each input array. The resulting array is the length of the shorter of the
input arrays.

Examples:

- `#["Mon", "Tue", "Wed"].zip #[1, 2, 3] = #[("Mon", 1), ("Tue", 2), ("Wed", 3)]`
- `#["Mon", "Tue", "Wed"].zip #[1, 2] = #[("Mon", 1), ("Tue", 2)]`
- `#[x₁, x₂, x₃].zip #[y₁, y₂, y₃, y₄] = #[(x₁, y₁), (x₂, y₂), (x₃, y₃)]`

Applies a function to the corresponding elements of two arrays, stopping at the end of the shorter
array.

Examples:

- `#[1, 2].zipWith (· + ·) #[5, 6] = #[6, 8]`
- `#[1, 2, 3].zipWith (· + ·) #[5, 6, 10] = #[6, 8, 13]`
- `#[].zipWith (· + ·) #[5, 6] = #[]`
- `#[x₁, x₂, x₃].zipWith f #[y₁, y₂, y₃, y₄] = #[f x₁ y₁, f x₂ y₂, f x₃ y₃]`

Applies a function to the corresponding elements of both arrays, stopping when there are no more
elements in either array. If one array is shorter than the other, the function is passed `none` for
the missing elements.

Examples:

- `#[1, 6].zipWithAll min #[5, 2] = #[some 1, some 2]`
- `#[1, 2, 3].zipWithAll Prod.mk #[5, 6] = #[(some 1, some 5), (some 2, some 6), (some 3, none)]`
- `#[x₁, x₂].zipWithAll f #[y] = #[f (some x₁) (some y), f (some x₂) none]`

Pairs each element of an array with its index, optionally starting from an index other than `0`.

Examples:

- `#[a, b, c].zipIdx = #[(a, 0), (b, 1), (c, 2)]`
- `#[a, b, c].zipIdx 5 = #[(a, 5), (b, 6), (c, 7)]`

Separates an array of pairs into two arrays that contain the respective first and second components.

Examples:

- `#[("Monday", 1), ("Tuesday", 2)].unzip = (#["Monday", "Tuesday"], #[1, 2])`
- `#[(x₁, y₁), (x₂, y₂), (x₃, y₃)].unzip = (#[x₁, x₂, x₃], #[y₁, y₂, y₃])`
- `(#[] : Array (Nat × String)).unzip = ((#[], #[]) : List Nat × List String)`

=== Filtering

Returns the array of elements in `as` for which `p` returns `true`.

Only elements from `start` (inclusive) to `stop` (exclusive) are considered. Elements outside that
range are discarded. By default, the entire array is considered.

Examples:

- `#[1, 2, 5, 2, 7, 7].filter (· > 2) = #[5, 7, 7]`
- `#[1, 2, 5, 2, 7, 7].filter (fun _ => false) = #[]`
- `#[1, 2, 5, 2, 7, 7].filter (fun _ => true) = #[1, 2, 5, 2, 7, 7]`
- `#[1, 2, 5, 2, 7, 7].filter (· > 2) (start := 3) = #[7, 7]`
- `#[1, 2, 5, 2, 7, 7].filter (fun _ => true) (start := 3) = #[2, 7, 7]`
- `#[1, 2, 5, 2, 7, 7].filter (fun _ => true) (stop := 3) = #[1, 2, 5]`

Applies the monadic predicate `p` to every element in the array, in order from left to right, and
returns the array of elements for which `p` returns `true`.

Only elements from `start` (inclusive) to `stop` (exclusive) are considered. Elements outside that
range are discarded. By default, the entire array is checked.

Example:

```lean
#eval #[1, 2, 5, 2, 7, 7].filterM fun x => do
  IO.println s!"Checking {x}"
  return x < 3
```

```lean
Checking 1
Checking 2
Checking 5
Checking 2
Checking 7
Checking 7
```

```lean
#[1, 2, 2]
```

Applies the monadic predicate `p` on every element in the array in reverse order, from right to
left, and returns those elements for which `p` returns `true`. The elements of the returned list are
in the same order as in the input list.

Only elements from `start` (exclusive) to `stop` (inclusive) are considered. Elements outside that
range are discarded. Because the array is examined in reverse order, elements are only examined when
`start > stop`. By default, the entire array is considered.

Example:

```lean
#eval #[1, 2, 5, 2, 7, 7].filterRevM fun x => do
  IO.println s!"Checking {x}"
  return x < 3
```

```lean
Checking 7
Checking 7
Checking 2
Checking 5
Checking 2
Checking 1
```

```lean
#[1, 2, 2]
```

Applies a function that returns an `Option` to each element of an array, collecting the non-`none`
values.

Example:

```lean
#eval #[1, 2, 5, 2, 7, 7].filterMap fun x =>
  if x > 2 then some (2 * x) else none
```

```lean
#[10, 14, 14]
```

Applies a monadic function that returns an `Option` to each element of an array, collecting the
non-`none` values.

Only elements from `start` (inclusive) to `stop` (exclusive) are considered. Elements outside that
range are discarded. By default, the entire array is considered.

Example:

```lean
#eval #[1, 2, 5, 2, 7, 7].filterMapM fun x => do
  IO.println s!"Examining {x}"
  if x > 2 then return some (2 * x)
  else return none
```

```lean
Examining 1
Examining 2
Examining 5
Examining 2
Examining 7
Examining 7
```

```lean
#[10, 14, 14]
```

Filters an array of syntax, treating every other element as a separator rather than an element to
test with the predicate `p`. The resulting array contains the tested elements for which `p` returns
`true`, separated by the corresponding separator elements.

Filters an array of syntax, treating every other element as a separator rather than an element to
test with the monadic predicate `p`. The resulting array contains the tested elements for which `p`
returns `true`, separated by the corresponding separator elements.

=== Partitioning

Returns a pair of arrays that together contain all the elements of `as`. The first array contains
those elements for which `p` returns `true`, and the second contains those for which `p` returns
`false`.

`as.partition p` is equivalent to `(as.filter p, as.filter (not ∘ p))`, but it is
more efficient since it only has to do one pass over the array.

Examples:

- `#[1, 2, 5, 2, 7, 7].partition (· > 2) = (#[5, 7, 7], #[1, 2, 2])`
- `#[1, 2, 5, 2, 7, 7].partition (fun _ => false) = (#[], #[1, 2, 5, 2, 7, 7])`
- `#[1, 2, 5, 2, 7, 7].partition (fun _ => true) = (#[1, 2, 5, 2, 7, 7], #[])`

Groups the elements of an array `xs` according to the function `key`, returning a hash map in which
each group is associated with its key. Groups preserve the relative order of elements in `xs`.

Example:

```lean
#eval #[0, 1, 2, 3, 4, 5, 6].groupByKey (· % 2)
```

```lean
Std.HashMap.ofList [(0, #[0, 2, 4, 6]), (1, #[1, 3, 5])]
```

=== Element Predicates

Checks whether `a` is an element of `as`, using `==` to compare elements.

`Array.elem` is a synonym that takes the element before the array.

Examples:

- `#[1, 4, 2, 3, 3, 7].contains 3 = true`
- `Array.contains #[1, 4, 2, 3, 3, 7] 5 = false`

Checks whether `a` is an element of `as`, using `==` to compare elements.

`Array.contains` is a synonym that takes the array before the element.

For verification purposes, `Array.elem` is simplified to `Array.contains`.

Example:

- `Array.elem 3 #[1, 4, 2, 3, 3, 7] = true`
- `Array.elem 5 #[1, 4, 2, 3, 3, 7] = false`

Returns the first element of the array for which the predicate `p` returns `true`, or `none` if no
such element is found.

Examples:

- `#[7, 6, 5, 8, 1, 2, 6].find? (· < 5) = some 1`
- `#[7, 6, 5, 8, 1, 2, 6].find? (· < 1) = none`

Returns the last element of the array for which the predicate `p` returns `true`, or `none` if no
such element is found.

Examples:

- `#[7, 6, 5, 8, 1, 2, 6].findRev? (· < 5) = some 2`
- `#[7, 6, 5, 8, 1, 2, 6].findRev? (· < 1) = none`

Returns the index of the first element for which `p` returns `true`, or the size of the array if
there is no such element.

Examples:

- `#[7, 6, 5, 8, 1, 2, 6].findIdx (· < 5) = 4`
- `#[7, 6, 5, 8, 1, 2, 6].findIdx (· < 1) = 7`

Returns the index of the first element for which `p` returns `true`, or `none` if there is no such
element.

Examples:

- `#[7, 6, 5, 8, 1, 2, 6].findIdx (· < 5) = some 4`
- `#[7, 6, 5, 8, 1, 2, 6].findIdx (· < 1) = none`

Finds the index of the first element of an array for which the monadic predicate `p` returns `true`.
Elements are examined in order from left to right, and the search is terminated when an element that
satisfies `p` is found. If no such element exists in the array, then `none` is returned.

Returns the index of the first element for which `p` returns `true`, or `none` if there is no such
element. The index is returned as a `Fin`, which guarantees that it is in bounds.

Examples:

- `#[7, 6, 5, 8, 1, 2, 6].findFinIdx? (· < 5) = some (4 : Fin 7)`
- `#[7, 6, 5, 8, 1, 2, 6].findFinIdx? (· < 1) = none`

Returns the first element of the array for which the monadic predicate `p` returns `true`, or `none`
if no such element is found. Elements of the array are checked in order.

The monad `m` is restricted to `Type → Type` to avoid needing to use `ULift Bool` in `p`'s type.

Example:

```lean
#eval #[7, 6, 5, 8, 1, 2, 6].findM? fun i => do
  if i < 5 then
    return true
  if i ≤ 6 then
    IO.println s!"Almost! {i}"
  return false
```

```lean
Almost! 6
Almost! 5
```

```lean
some 1
```

Returns the last element of the array for which the monadic predicate `p` returns `true`, or `none`
if no such element is found. Elements of the array are checked in reverse, from right to left..

The monad `m` is restricted to `Type → Type` to avoid needing to use `ULift Bool` in `p`'s type.

Example:

```lean
#eval #[7, 5, 8, 1, 2, 6, 5, 8].findRevM? fun i => do
  if i < 5 then
    return true
  if i ≤ 6 then
    IO.println s!"Almost! {i}"
  return false
```

```lean
Almost! 5
Almost! 6
```

```lean
some 2
```

Returns the first non-`none` result of applying the function `f` to each element of the
array, in order. Returns `none` if `f` returns `none` for all elements.

Example:

```lean
#eval #[7, 6, 5, 8, 1, 2, 6].findSome? fun i =>
  if i < 5 then
    some (i * 10)
  else
    none
```

```lean
some 10
```

Returns the first non-`none` result of applying the function `f` to each element of the
array, in order. Panics if `f` returns `none` for all elements.

Example:

```lean
#eval #[7, 6, 5, 8, 1, 2, 6].findSome? fun i =>
  if i < 5 then
    some (i * 10)
  else
    none
```

```lean
some 10
```

Returns the first non-`none` result of applying the monadic function `f` to each element of the
array, in order. Returns `none` if `f` returns `none` for all elements.

Example:

```lean
#eval #[7, 6, 5, 8, 1, 2, 6].findSomeM? fun i => do
  if i < 5 then
    return some (i * 10)
  if i ≤ 6 then
    IO.println s!"Almost! {i}"
  return none
```

```lean
Almost! 6
Almost! 5
```

```lean
some 10
```

Returns the first non-`none` result of applying `f` to each element of the array in reverse order,
from right to left. Returns `none` if `f` returns `none` for all elements of the array.

Examples:

- `#[7, 6, 5, 8, 1, 2, 6].findSome? (fun x => if x < 5 then some (10 * x) else none) = some 10`
- `#[7, 6, 5, 8, 1, 2, 6].findSome? (fun x => if x < 1 then some (10 * x) else none) = none`

Returns the first non-`none` result of applying the monadic function `f` to each element of the
array in reverse order, from right to left. Once a non-`none` result is found, no further elements
are checked. Returns `none` if `f` returns `none` for all elements of the array.

Examples:

```lean
#eval #[1, 2, 0, -4, 1].findSomeRevM? (m := Except String) fun x => do
  if x = 0 then throw "Zero!"
  else if x < 0 then return (some x)
  else return none
```

```lean
Except.ok (some (-4))
```

```lean
#eval #[1, 2, 0, 4, 1].findSomeRevM? (m := Except String) fun x => do
  if x = 0 then throw "Zero!"
  else if x < 0 then return (some x)
  else return none
```

```lean
Except.error "Zero!"
```

Returns `true` if `p` returns `true` for every element of `as`.

Short-circuits upon encountering the first `false`.

The optional parameters `start` and `stop` control the region of the array to be checked. Only the
elements with indices from `start` (inclusive) to `stop` (exclusive) are checked. By default, the
entire array is checked.

Examples:

- `#[a, b, c].all p = (p a && (p b && p c))`
- `#[2, 4, 6].all (· % 2 = 0) = true`
- `#[2, 4, 5, 6].all (· % 2 = 0) = false`

Returns `true` if the monadic predicate `p` returns `true` for every element of `as`.

Short-circuits upon encountering the first `false`. The elements in `as` are examined in order from
left to right.

The optional parameters `start` and `stop` control the region of the array to be checked. Only the
elements with indices from `start` (inclusive) to `stop` (exclusive) are checked. By default, the
entire array is checked.

Returns `true` if `p` returns `true` for any element of `as`.

Short-circuits upon encountering the first `true`.

The optional parameters `start` and `stop` control the region of the array to be checked. Only the
elements with indices from `start` (inclusive) to `stop` (exclusive) are checked. By default, the
entire array is checked.

Examples:

- `#[2, 4, 6].any (· % 2 = 0) = true`
- `#[2, 4, 6].any (· % 2 = 1) = false`
- `#[2, 4, 5, 6].any (· % 2 = 0) = true`
- `#[2, 4, 5, 6].any (· % 2 = 1) = true`

Returns `true` if the monadic predicate `p` returns `true` for any element of `as`.

Short-circuits upon encountering the first `true`. The elements in `as` are examined in order from
left to right.

The optional parameters `start` and `stop` control the region of the array to be checked. Only the
elements with indices from `start` (inclusive) to `stop` (exclusive) are checked. By default, the
entire array is checked.

Returns `true` if no two elements of `as` are equal according to the `==` operator.

Examples:

- `#["red", "green", "blue"].allDiff = true`
- `#["red", "green", "red"].allDiff = false`
- `(#[] : Array Nat).allDiff = true`

Returns `true` if `as` and `bs` have the same length and they are pairwise related by `eqv`.

Short-circuits at the first non-related pair of elements.

Examples:

- `#[1, 2, 3].isEqv #[2, 3, 4] (· < ·) = true`
- `#[1, 2, 3].isEqv #[2, 2, 4] (· < ·) = false`
- `#[1, 2, 3].isEqv #[2, 3] (· < ·) = false`

=== Comparisons

Return `true` if `as` is a prefix of `bs`, or `false` otherwise.

Examples:

- `#[0, 1, 2].isPrefixOf #[0, 1, 2, 3] = true`
- `#[0, 1, 2].isPrefixOf #[0, 1, 2] = true`
- `#[0, 1, 2].isPrefixOf #[0, 1] = false`
- `#[].isPrefixOf #[0, 1] = true`

Compares arrays lexicographically with respect to a comparison `lt` on their elements.

Specifically, `Array.lex as bs lt` is true if

- `bs` is larger than `as` and `as` is pairwise equivalent via `==` to the initial segment of `bs`,
  or
- there is an index `i` such that `lt as[i] bs[i]`, and for all `j < i`, `as[j] == bs[j]`.

=== Termination Helpers

“Attaches” the proof that the elements of `xs` are in fact elements of `xs`, producing a new array with
the same elements but in the subtype `{ x // x ∈ xs }`.

`O(1)`.

This function is primarily used to allow definitions by #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=well-founded-recursion")[well-founded
recursion] that use higher-order functions (such as
`Array.map`) to prove that an value taken from a list is smaller than the list. This allows the
well-founded recursion mechanism to prove that the function terminates.

“Attaches” individual proofs to an array of values that satisfy a predicate `P`, returning an array
of elements in the corresponding subtype `{ x // P x }`.

`O(1)`.

Maps an array of terms in a subtype to the corresponding terms in the type by forgetting that they
satisfy the predicate.

This is the inverse of `Array.attachWith` and a synonym for `xs.map (·.val)`.

Mostly this should not be needed by users. It is introduced as an intermediate step by lemmas such
as `map_subtype`, and is ideally subsequently simplified away by `unattach_attach`.

This function is usually inserted automatically by Lean as an intermediate step while proving
termination. It is rarely used explicitly in code. It is introduced as an intermediate step during
the elaboration of definitions by #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=well-founded-recursion")[well-founded
recursion]. If this function is encountered in a proof
state, the right approach is usually the tactic `simp [Array.unattach, -Array.map_subtype]`.

Maps a partially defined function (defined on those terms of `α` that satisfy a predicate `P`) over
an array `xs : Array α`, given a proof that every element of `xs` in fact satisfies `P`.

`Array.pmap`, named for “partial map,” is the equivalent of `Array.map` for such partial functions.

== Subarrays <subarray>

The type `Subarray α` is an abbreviations for `Std.Slice α`. This means that, in addition to the operators in this section, generalized field notation can be used to call functions in the `Std.Slice` namespace, such as `Std.Slice.foldl`.

A region of some underlying array.

A subarray contains an array together with the start and end indices of a region of interest.
Subarrays can be used to avoid copying or allocating space, while being more convenient than
tracking the bounds by hand. The region of interest consists of every index that is both greater
than or equal to `start` and strictly less than `stop`.

The empty subarray.

This empty subarray is backed by an empty array.

=== Array Data

The underlying array.

The starting index of the region of interest (inclusive).

The ending index of the region of interest (exclusive).

The starting index is no later than the ending index.

The ending index is exclusive. If the starting and ending indices are equal, then the subarray is
empty.

The stopping index is no later than the end of the array.

The ending index is exclusive. If it is equal to the size of the array, then the last element of
the array is in the subarray.

=== Resizing

Removes the first `i` elements of the subarray. If there are `i` or fewer elements, the resulting
subarray is empty.

Keeps only the first `i` elements of the subarray. If there are `i` or fewer elements, the resulting
subarray is empty.

Shrinks the subarray by incrementing its starting index if possible, returning it unchanged if not.

Examples:

- `#[1,2,3].toSubarray.popFront.toArray = #[2, 3]`
- `#[1,2,3].toSubarray.popFront.popFront.toArray = #[3]`
- `#[1,2,3].toSubarray.popFront.popFront.popFront.toArray = #[]`
- `#[1,2,3].toSubarray.popFront.popFront.popFront.popFront.toArray = #[]`

Splits a subarray into two parts, the first of which contains the first `i` elements and the second
of which contains the remainder.

=== Lookups

Extracts an element from the subarray.

The index is relative to the start of the subarray, rather than the underlying array.

Extracts an element from the subarray, or returns a default value when the index is out of bounds.

The index is relative to the start and end of the subarray, rather than the underlying array. The
default value is that provided by the `Inhabited α` instance.

Extracts an element from the subarray, or returns a default value `v₀` when the index is out of
bounds.

The index is relative to the start and end of the subarray, rather than the underlying array.

=== Iteration

Folds an operation from right to left over the elements in a subarray.

An accumulator of type `β` is constructed by starting with `init` and combining each element of the
subarray with the current accumulator value in turn, moving from the end to the start.

Examples:

- `#["red", "green", "blue"].toSubarray.foldr (·.length + ·) 0 = 12`
- `#["red", "green", "blue"].toSubarray.popFront.foldr (·.length + ·) 0 = 9`

Folds a monadic operation from right to left over the elements in a subarray.

An accumulator of type `β` is constructed by starting with `init` and monadically combining each
element of the subarray with the current accumulator value in turn, moving from the end to the
start. The monad in question may permit early termination or repetition.

Examples:

```lean
#eval #["red", "green", "blue"].toSubarray.foldrM (init := "") fun x acc => do
  let l ← Option.guard (· ≠ 0) x.length
  return s!"{acc}({l}){x} "
```

```lean
some "(4)blue (5)green (3)red "
```

```
#eval #["red", "green", "blue"].toSubarray.foldrM (init := 0) fun x acc => do
  let l ← Option.guard (· ≠ 5) x.length
  return s!"{acc}({l}){x} "
```

```lean
none
```

Runs a monadic action on each element of a subarray.

The elements are processed starting at the lowest index and moving up.

Runs a monadic action on each element of a subarray, in reverse order.

The elements are processed starting at the highest index and moving down.

The implementation of `ForIn.forIn` for `Subarray`, which allows it to be used with `for` loops in
`do`-notation.

=== Element Predicates

Tests each element in a subarray with a Boolean predicate in reverse order, stopping at the first
element that satisfies the predicate. The element that satisfies the predicate is returned, or
`none` if no element satisfies the predicate.

Examples:

- `#["red", "green", "blue"].toSubarray.findRev? (·.length ≠ 4) = some "green"`
- `#["red", "green", "blue"].toSubarray.findRev? (fun _ => true) = some "blue"`
- `#["red", "green", "blue"].toSubarray 0 0 |>.findRev? (fun _ => true) = none`

Applies a monadic Boolean predicate to each element in a subarray in reverse order, stopping at the
first element that satisfies the predicate. The element that satisfies the predicate is returned, or
`none` if no element satisfies it.

Example:

```lean
#eval #["red", "green", "blue"].toSubarray.findRevM? fun x => do
  IO.println x
  return (x.length = 5)
```

```lean
blue
green
```

```lean
some 5
```

Applies a monadic function to each element in a subarray in reverse order, stopping at the first
element for which the function succeeds by returning a value other than `none`. The succeeding value
is returned, or `none` if there is no success.

Example:

```lean
#eval #["red", "green", "blue"].toSubarray.findSomeRevM? fun x => do
  IO.println x
  return Option.guard (· = 5) x.length
```

```lean
blue
green
```

```lean
some 5
```

Checks whether all of the elements in a subarray satisfy a Boolean predicate.

The elements are tested starting at the lowest index and moving up. The search terminates as soon as
an element that does not satisfy the predicate is found.

Checks whether all of the elements in a subarray satisfy a monadic Boolean predicate.

The elements are tested starting at the lowest index and moving up. The search terminates as soon as
an element that does not satisfy the predicate is found.

Example:

```lean
#eval #["red", "green", "blue", "orange"].toSubarray.popFront.allM fun x => do
  IO.println x
  pure (x.length == 5)
```

```lean
green
blue
```

```lean
false
```

Checks whether any of the elements in a subarray satisfy a Boolean predicate.

The elements are tested starting at the lowest index and moving up. The search terminates as soon as
an element that satisfies the predicate is found.

Checks whether any of the elements in a subarray satisfy a monadic Boolean predicate.

The elements are tested starting at the lowest index and moving up. The search terminates as soon as
an element that satisfies the predicate is found.

Example:

```lean
#eval #["red", "green", "blue", "orange"].toSubarray.popFront.anyM fun x => do
  IO.println x
  pure (x == "blue")
```

```lean
green
blue
```

```lean
true
```

== FFI <array-ffi>

The representation of arrays in C. See #link(<array-runtime>)[the description of run-time `Array`s] for more details.

Returns `true` if `o` is an array, or `false` otherwise.

Performs a runtime check that `o` is indeed an array. If `o` is not an array, an assertion fails.
