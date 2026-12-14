#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "12.2. Reference Counting")

#metadata(none) <reference-counting>

Lean uses _reference counting_ for memory management. Each allocated object maintains a count of how many other objects refer to it. When a new reference is added, the count is incremented, and when a reference is dropped, the count is decremented. When a reference count reaches zero, the object is no longer reachable and can play no part in the further execution of the program. It is deallocated and all of its references to other objects are dropped, which may trigger further deallocations.

Reference counting provides a number of benefits:

/ Reuse of Memory: If an object's reference count drops to zero just as another of the same size is to be allocated, then the original object's memory can be safely reused for the new object. As a result, many common data-structure traversals (such as `List.map`) do not need to allocate memory when there is exactly one reference to the data structure to be traversed.
/ Opportunistic In-Place Updates: Primitive types, such as #cross-link("/chapters/21-basic-types/08-string.typ")[strings] and #cross-link("/chapters/21-basic-types/16-array.typ")[arrays], may provide operations that copy shared data but modify unshared data in-place. As long as they hold the only reference to the value being modified, many operations on these primitive types will modify it rather than copy it. This can lead to substantial performance benefits. Carefully-written `Array` code avoids the performance overhead of immutable data structures while maintaining the ease of reasoning provided by pure functions.
/ Predictability: Reference counts are decremented at predictable times. As a result, reference-counted objects can be used to manage other resources, such as file handles. In Lean, a `Handle` does not need to be explicitly closed because it is closed immediately when it is no longer accessible.
/ Simpler FFI: Objects managed with reference counting don't need to be relocated as part of reclaiming unused memory. This greatly simplifies interaction with code written in other languages, such as C.

The traditional drawbacks of reference counting include the performance overhead due to updating reference counts along with the inability to recognize and deallocate cyclic data. The former drawback is minimized by an analysis based on _borrowing_ that allows many reference count updates to be elided. Nevertheless, multi-threaded code requires that reference count updates are synchronized between threads, which also imposes a substantial overhead. To reduce this overhead, Lean values are partitioned into those which are reachable from multiple threads and those which are not. Single-threaded reference counts can be updated much faster than multi-threaded reference counts, and many values are accessed only on a single thread. Together, these techniques greatly reduce the performance overhead of reference counting. Because the verifiable fragment of Lean cannot create cyclic data, the Lean runtime does not have a technique to detect it.  provide more details on the implementation of reference counting in Lean.

== Observing Uniqueness

Ensuring that arrays and strings are uniquely referenced is key to writing fast code in Lean. The primitive `dbgTraceIfShared` can be used to check whether a data structure is aliased. When called, it returns its argument unchanged, printing the provided trace message if the argument's reference count is greater than one.

Display the given message if `a` is shared, that is, RC(a) \> 1

Due to the specifics of how `#eval` is implemented, using `dbgTraceIfShared` with `#eval` can be misleading. Instead, it should be used in code that's explicitly compiled and run.

Observing Uniqueness

This program reads a line of input from the user, printing it after replacing its first character with a space. Replacing characters in a string uses an in-place update if the string is not shared and the characters are both contained in the 7-bit ASCII subset of Unicode. The `dbgTraceIfShared` call does nothing, indicating that the string will indeed be updated in place rather than copied.

```lean
def process (str : String) (h : str.startPos ≠ str.endPos) : IO Unit := do
  IO.println ((dbgTraceIfShared "String update" str).startPos.set ' ' h)

def main : IO Unit := do
  let line := (← (← IO.getStdin).getLine).trimAscii.copy
  if h : line.startPos ≠ line.endPos then
    process line h
```

When run with this input:

```lean
Here is input.
```

the program emits:

```lean
ere is input.
```

with an empty standard error output:

```lean

```

This version of the program retains a reference to the original string, which necessitates copying the string in the call to `String.set`. This fact is visible in its standard error output.

```lean
def process (str : String) (h : str.startPos ≠ str.endPos) : IO Unit := do
  IO.println ((dbgTraceIfShared "String update" str).startPos.set ' ' h)

def main : IO Unit := do
  let line := (← (← IO.getStdin).getLine).trimAscii.copy
  if h : line.startPos ≠ line.endPos then
    process line h
  IO.println "Original input:"
  IO.println line
```

When run with this input:

```lean
Here is input.
```

the program emits:

```lean
ere is input.
Original input:
Here is input.
```

In its standard error, the message passed to `dbgTraceIfShared` is visible.

```lean
shared RC String update
```

== Compiler IR

The compiler option `trace.compiler.ir.result` can be used to inspect the compiler's intermediate representation (IR) for a function. In this intermediate representation, reference counting, allocation, and reuse are explicit:

- The `isShared` operator checks whether a reference count is `1`.
- `ctor_`$n$ allocates the $n$th constructor of a type.
- `proj_`$n$ retrieves the $n$th field from a constructor value.
- `set `$x$﻿`[`$n$﻿`]` mutates the $n$th field of the constructor in $x$.
- `ret `$x$ returns the value in $x$.

The specifics of reference count manipulations can depend on the results of optimization passes such as inlining. While the vast majority of Lean code doesn't require this kind of attention to achieve good performance, knowing how to diagnose unique reference issues can be very important when writing performance-critical code.

```lean
false
```

Reference Counts in IR

Compiler IR can be used to observe when reference counts are incremented, which can help diagnose situations when a value is expected to have a unique incoming reference, but is in fact shared. Here, `process` and `process'` each take a string as a parameter and modify it with `String.set`, returning a pair of strings. While `process` returns a constant string as the second element of the pair, `process'` returns the original string.

```lean
set_option trace.compiler.ir.result true
```

```lean
def process (str : String) : String × String :=
  (str.set 0 ' ', "")
```

```lean
def process' (str : String) : String × String:=
  (str.set 0 ' ', str)
```

The IR for `process` includes no `inc` or `dec` instructions. If the incoming string `x_1` is a unique reference, then it is still a unique reference when passed to `String.set`, which can then use in-place modification:

#lean-output("info")[
```text
[Compiler.IR] [result]
    def process._closed_0 : obj :=
      let x_1 : obj := "";
      ret x_1
    def process (x_1 : obj) : obj :=
      let x_2 : tagged := 0;
      let x_3 : u32 := 32;
      let x_4 : obj := String.set x_1 x_2 x_3;
      let x_5 : obj := process._closed_0;
      inc x_5;
      let x_6 : obj := ctor_0[Prod.mk] x_4 x_5;
      ret x_6
```
]

The IR for `process'`, on the other hand, increments the reference count of the string just before calling `String.set`. Thus, the modified string `x_4` is a copy, regardless of whether the original reference to `x_1` is unique:

#lean-output("info")[
```text
[Compiler.IR] [result]
    def process' (x_1 : obj) : obj :=
      let x_2 : tagged := 0;
      let x_3 : u32 := 32;
      inc x_1;
      let x_4 : obj := String.set x_1 x_2 x_3;
      let x_5 : obj := ctor_0[Prod.mk] x_4 x_1;
      ret x_5
```
]

Memory Reuse in IR

The function `discardElems` is a simplified version of `List.map` that replaces every element in a list with `()`. Inspecting its intermediate representation demonstrates that it will reuse the list's memory when its reference is unique.

```lean
set_option trace.compiler.ir.result true

def discardElems : List α → List Unit
  | [] => []
  | x :: xs => () :: discardElems xs
```

This emits the following IR:

#lean-output("info")[
```text
[Compiler.IR] [result]
    def discardElems._redArg (x_1 : tobj) : tobj :=
      case x_1 : tobj of
      List.nil →
        let x_2 : tagged := ctor_0[List.nil];
        ret x_2
      List.cons →
        let x_3 : tobj := proj[1] x_1;
        block_1 (x_4 : tobj) (x_5 : u8) :=
          let x_6 : tagged := ctor_0[PUnit.unit];
          let x_7 : tobj := discardElems._redArg x_3;
          block_2 (x_8 : obj) :=
            ret x_8;
          case x_5 : u8 of
          Bool.false →
            set x_4[1] := x_7;
            set x_4[0] := x_6;
            jmp block_2 x_4
          Bool.true →
            let x_9 : obj := ctor_1[List.cons] x_6 x_7;
            jmp block_2 x_9;
        let x_10 : u8 := isShared x_1;
        case x_10 : u8 of
        Bool.false →
          let x_11 : tobj := proj[0] x_1;
          dec x_11;
          jmp block_1 x_1 x_10
        Bool.true →
          inc x_3;
          dec x_1;
          jmp block_1 ◾ x_10
[Compiler.IR] [result]
    def discardElems (x_1 : ◾) (x_2 : tobj) : tobj :=
      let x_3 : tobj := discardElems._redArg x_2;
      ret x_3
```
]

In the IR, the `List.cons` case explicitly checks whether the argument value is shared (i.e. whether its reference count is greater than one). If the reference is unique, the reference count of the discarded list element `x_11` is decremented and the constructor value is reused. If it is shared, a new `List.cons` is allocated in `x_9` for the result.
