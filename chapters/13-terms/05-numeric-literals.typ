#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13.5. Numeric Literals")

There are two kinds of numeric literal: natural number literals and scientific literals. Both are overloaded via type classes.

== Natural Numbers <nat-literals>

Natural numbers can be specified in several forms:

- A sequence of digits 0 through 9 is a decimal literal
- `0b` or `0B` followed by a sequence of one or more 0s and 1s is a binary literal
- `0o` or `0O` followed by a sequence of one or more digits 0 through 7 is an octal literal
- `0x` or `0X` followed by a sequence of one or more hex digits (0 through 9 and A through F, case-insensitive) is a hexadecimal literal

All numeric literals can also contain internal underscores, except for between the first two characters in a binary, octal, or hexadecimal literal. These are intended to help groups of digits in natural ways, for instance `1_000_000` or `0x_c0de_cafe`. (While it is possible to write the number 123 as `1_2__3`, this is not recommended.)

When Lean encounters a natural number literal `n`, it interprets it via the overloaded method `OfNat.ofNat n`. A default instance of `OfNat Nat n` ensures that the type `Nat` can be inferred when no other type information is present.

The class `OfNat α n` powers the numeric literal parser. If you write
`37 : α`, Lean will attempt to synthesize `OfNat α 37`, and will generate
the term `(OfNat.ofNat 37 : α)`.

There is a bit of infinite regress here since the desugaring apparently
still contains a literal `37` in it. The type of expressions contains a
primitive constructor for "raw natural number literals", which you can directly
access using the macro `nat_lit 37`. Raw number literals are always of type `Nat`.
So it would be more correct to say that Lean looks for an instance of
`OfNat α (nat_lit 37)`, and it generates the term `(OfNat.ofNat (nat_lit 37) : α)`.

```lean
OfNat.mk.{u}
```

The `OfNat.ofNat` function is automatically inserted by the parser when
the user writes a numeric literal like `1 : α`. Implementations of this
typeclass can therefore customize the behavior of `n : α` based on `n` and
`α`.

Custom Natural Number Literals

The structure `NatInterval` represents an interval of natural numbers.

```lean
structure NatInterval where
  low : Nat
  high : Nat
  low_le_high : low ≤ high

instance : Add NatInterval where
  add
    | ⟨lo1, hi1, le1⟩, ⟨lo2, hi2, le2⟩ =>
      ⟨lo1 + lo2, hi1 + hi2, by grind⟩
```

An `OfNat` instance allows natural number literals to be used to represent intervals:

```lean
instance : OfNat NatInterval n where
  ofNat := ⟨n, n, by omega⟩
```

```lean
#eval (8 : NatInterval)
```

#lean-output("info")[
```text
{ low := 8, high := 8, low_le_high := _ }
```
]

```lean
#eval (0b111 : NatInterval)
```

#lean-output("info")[
```text
{ low := 7, high := 7, low_le_high := _ }
```
]

There are no separate integer literals. Terms such as `-5` consist of a prefix negation (which can be overloaded via the `Neg` type class) applied to a natural number literal.

== Scientific Numbers

Scientific number literals consist of a sequence of decimal digits followed (without intervening whitespace) by an optional decimal part (a period followed by zero or more decimal digits) and an optional exponent part (the letter `e` followed by an optional `+` or `-` and then followed by one or more decimal digits). Scientific numbers are overloaded via the `OfScientific` type class.

For decimal and scientific numbers (e.g., `1.23`, `3.12e10`).
Examples:

- `1.23` is syntax for `OfScientific.ofScientific (nat_lit 123) true (nat_lit 2)`
- `121e100` is syntax for `OfScientific.ofScientific (nat_lit 121) false (nat_lit 100)`

Note the use of `nat_lit`; there is no wrapping `OfNat.ofNat` in the resulting term.

```lean
OfScientific.mk.{u}
```

Produces a value from the given mantissa, exponent sign, and decimal exponent. For the exponent
sign, `true` indicates a negative exponent.

Examples:

- `1.23` is syntax for `OfScientific.ofScientific (nat_lit 123) true (nat_lit 2)`
- `121e100` is syntax for `OfScientific.ofScientific (nat_lit 121) false (nat_lit 100)`

Note the use of `nat_lit`; there is no wrapping `OfNat.ofNat` in the resulting term.

There are an `OfScientific` instances for `Float` and `Float32`, but no separate floating-point literals.

== Strings

String literals are described in the #cross-link("/chapters/21-basic-types/08-string.typ")[chapter on strings.]

== Lists and Arrays

List and array literals contain comma-separated sequences of elements inside of brackets, with arrays prefixed by a hash mark (`#`). Array literals are interpreted as list literals wrapped in a call to a conversion. For performance reasons, very large list and array literals are converted to sequences of local definitions, rather than just iterated applications of the list constructor.

List Literals

Array Literals

Long List Literals

This list contains 32 elements. The generated code is an iterated application of `List.cons`:

```lean
#check
  [1,1,1,1,1,1,1,1,
   1,1,1,1,1,1,1,1,
   1,1,1,1,1,1,1,1,
   1,1,1,1,1,1,1,1]
```

#lean-output("info")[
```text
[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1] : List Nat
```
]

With 33 elements, the list literal becomes a sequence of local definitions:

```lean
#check
  [1,1,1,1,1,1,1,1,
   1,1,1,1,1,1,1,1,
   1,1,1,1,1,1,1,1,
   1,1,1,1,1,1,1,1,
   1]
```

#lean-output("info")[
```text
let x :=
  let x :=
    let x := [1, 1, 1, 1, 1];
    1 :: 1 :: 1 :: 1 :: x;
  let x := 1 :: 1 :: 1 :: 1 :: x;
  1 :: 1 :: 1 :: 1 :: x;
let x :=
  let x := 1 :: 1 :: 1 :: 1 :: x;
  1 :: 1 :: 1 :: 1 :: x;
let x := 1 :: 1 :: 1 :: 1 :: x;
1 :: 1 :: 1 :: 1 :: x : List Nat
```
]
