#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.18. Ranges")

#metadata(none) <ranges>

A _range_ represents a series of consecutive elements of some type, from a lower bound to an upper bound. The bounds may be open, in which case the bound value is not part of the range, or closed, in which case the bound value is part of the range. Either bound may be omitted, in which case the range extends infinitely in the corresponding direction.

Ranges have dedicated syntax that consists of a starting point, `...`, and an ending point. The starting point may be either `*`, which denotes a range that continues infinitely downwards, or a term, which denotes a range with a specific starting value. By default, ranges are left-closed: they contain their starting points. A trailing `<` indicates that the range is left-open and does not contain its starting point. The ending point may be `*`, in which case the range continues infinitely upwards, or a term, which denotes a range with a specific ending value. By default, ranges are right-open: they do not contain their ending points. The ending point may be prefixed with `<` to indicate that it is right-open; this is the default and does not change the meaning, but may be easier to read. It may also be prefixed with `=` to indicate that the range is right-closed and contains its ending point.

Ranges of Natural Numbers

The range that contains the numbers `3` through `6` can be written in a variety of ways:

```lean
#eval (3...7).toList
```

#lean-output("info")[
```text
[3, 4, 5, 6]
```
]

```lean
#eval (3...=6).toList
```

#lean-output("info")[
```text
[3, 4, 5, 6]
```
]

```lean
#eval (2<...=6).toList
```

#lean-output("info")[
```text
[3, 4, 5, 6]
```
]

Finite and Infinite Ranges

This range cannot be converted to a list, because it is infinite:

```lean
#eval (3...*).toList
```

Finiteness of a left-closed, right-unbounded range is indicated by the presence of an instance of `Std.Rxi.IsAlwaysFinite`, which does not exist for `Nat`. `Std.Rco` is the type of these ranges, and the name `Std.Rxi.IsAlwaysFinite` indicates that it determines finiteness for all right-unbounded ranges.

#lean-output("error")[
```text
failed to synthesize instance of type class
  Std.Rxi.IsAlwaysFinite Nat

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Attempting to enumerate the negative integers leads to a similar error, this time because there is no way to determine the least element:

```lean
#eval (*...(0 : Int)).toList
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  Std.PRange.Least? Int

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Unbounded ranges in finite types indicate that the range extends to the greatest element of the type. Because `UInt8` has 256 elements, this range contains 253 elements:

```lean
#eval ((3 : UInt8)...*).toArray.size
```

#lean-output("info")[
```text
253
```
]

Range Syntax

This range is left-closed, right-open, and indicates `Std.Rco`:

This range is left-closed, right-open, and indicates `Std.Rco`:

This range is left-closed, right-closed, and indicates `Std.Rcc`:

This range is left-closed, right-infinite, and indicates `Std.Rci`:

This range is left-open, right-open, and indicates `Std.Roo`:

This range is left-open, right-open, and indicates `Std.Roo`:

This range is left-open, right-closed, and indicates `Std.Roc`:

This range is left-open, right-infinite, and indicates `Std.Roi`:

This range is left-infinite, right-open, and indicates `Std.Rio`:

This range is left-infinite, right-open, and indicates `Std.Ric`:

This range is left-infinite, right-closed, and indicates `Std.Ric`:

This range is infinite on both sides, and indicates `Std.Rii`:

== Range Types

A range of elements of `α` with a closed lower bound and an open upper bound.

`a...b` or `a...<b` is the range of all values greater than or equal to `a : α` and
less than `b : α`. This is notation for `Rco.mk a b`.

```lean
Std.Rco.mk.{u}
```

The lower bound of the range. `lower` is included in the range.

The upper bound of the range. `upper` is not included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given left-closed right-open range as an array in ascending order.

Returns the elements of the given left-closed right-open range as a list in ascending order.

Returns the number of elements contained in the given left-closed right-open range.

Checks whether the range contains any value.

This function returns a meaningful value given `LawfulUpwardEnumerable` and
`LawfulUpwardEnumerableLT` instances.

A range of elements of `α` with closed lower and upper bounds.

`a...=b` is the range of all values greater than or equal to `a : α` and less than or
equal to `b : α`. This is notation for `Rcc.mk a b`.

```lean
Std.Rcc.mk.{u}
```

The lower bound of the range. `lower` is included in the range.

The upper bound of the range. `upper` is included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given closed range as an array in ascending order.

Returns the elements of the given closed range as a list in ascending order.

Returns the number of elements contained in the given closed range.

Checks whether the range contains any value.

This function returns a meaningful value given `LawfulUpwardEnumerable` and
`LawfulUpwardEnumerableLE` instances.

An upward-unbounded range of elements of `α` with a closed lower bound.

`a...*` is the range of all values greater than or equal to `a : α`.
This is notation for `Rci.mk a`.

```lean
Std.Rci.mk.{u}
```

The lower bound of the range. `lower` is included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given left-closed right-unbounded range as an array in ascending order.

Returns the elements of the given left-closed right-unbounded range as a list in ascending order.

Returns the number of elements contained in the given left-closed right-unbounded range.

Checks whether the range contains any value.
This function exists for completeness and always returns false:
The closed lower bound is contained in the range, so
left-closed right-unbounded ranges are never empty.

A range of elements of `α` with an open lower and upper bounds.

`a<...b` or `a<...<b` is the range of all values greater than `a : α` and less than
`b : α`. This is notation for `Roo.mk a b`.

```lean
Std.Roo.mk.{u}
```

The lower bound of the range. `lower` is not included in the range.

The upper bound of the range. `upper` is not included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given open range as an array in ascending order.

Returns the elements of the given open range as a list in ascending order.

Returns the number of elements contained in the given open range.

Checks whether the range contains any value.

This function returns a meaningful value given `LawfulUpwardEnumerable` and
`LawfulUpwardEnumerableLT` instances.

A range of elements of `α` with an open lower bound and a closed upper bound.

`a<...=b` is the range of all values greater than `a : α` and less than or equal to
`b : α`. This is notation for `Roc.mk a b`.

```lean
Std.Roc.mk.{u}
```

The lower bound of the range. `lower` is not included in the range.

The upper bound of the range. `upper` is included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given left-open right-closed range as an array in ascending order.

Returns the elements of the given left-open right-closed range as a list in ascending order.

Returns the number of elements contained in the given left-open right-closed range.

Checks whether the range contains any value.

This function returns a meaningful value given `LawfulUpwardEnumerable` and
`LawfulUpwardEnumerableLT` instances.

An upward-unbounded range of elements of `α` with an open lower bound.

`a<...*` is the range of all values greater than `a : α`.
This is notation for `Roi.mk a`.

```lean
Std.Roi.mk.{u}
```

The lower bound of the range. `lower` is not included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given left-open right-unbounded range as an array in ascending order.

Returns the elements of the given left-open right-unbounded range as a list in ascending order.

Returns the number of elements contained in the given left-open right-unbounded range.

Checks whether the range contains any value.

This function returns a meaningful value given a `LawfulUpwardEnumerable` instance.

A downward-unbounded range of elements of `α` with an open upper bound.

`*...b` or `*...<b` is the range of all values less than `b : α`.
This is notation for `Rio.mk b`.

```lean
Std.Rio.mk.{u}
```

The upper bound of the range. `upper` is not included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given closed range as an array in ascending order.

Returns the elements of the given closed range as a list in ascending order.

Returns the number of elements contained in the given closed range.

Checks whether the range contains any value.

This function returns a meaningful value given `LawfulUpwardEnumerable`,
`LawfulUpwardEnumerableLT` and `LawfulUpwardEnumerableLeast?` instances.

A downward-unbounded range of elements of `α` with a closed upper bound.

`*...=b` is the range of all values less than or equal to `b : α`.
This is notation for `Ric.mk b`.

```lean
Std.Ric.mk.{u}
```

The upper bound of the range. `upper` is included in the range.

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given closed range as an array in ascending order.

Returns the elements of the given closed range as a list in ascending order.

Returns the number of elements contained in the given closed range.

Checks whether the range contains any value.
This function exists for completeness and always returns false:
The closed upper bound is contained in the range, so
left-unbounded right-closed ranges are never empty.

A full range of all elements of `α`. Its only inhabitant is the range `*...*`, which is
notation for `Rii.mk`.

```lean
Std.Rii.mk.{u}
```

Returns an iterator over the given range. This iterator will emit the elements of the range
in increasing order.

Returns the elements of the given full range as an array in ascending order.

Returns the elements of the given full range as a list in ascending order.

Returns the number of elements contained in the full range.

Checks whether the range contains any value.

This function returns a meaningful value given `LawfulUpwardEnumerable` and
`LawfulUpwardEnumerableLeast?` instances.

== Range-Related Type Classes

This typeclass provides the function `succ? : α → Option α` that computes the successor of
elements of `α`, or none if no successor exists.
It also provides the function `succMany?`, which computes `n`-th successors.

`succ?` is expected to be acyclic: No element is its own transitive successor.
If `α` is ordered, then every element larger than `a : α` should be a transitive successor of `a`.
These properties and the compatibility of `succ?` with `succMany?` are encoded in the typeclasses
`LawfulUpwardEnumerable`, `LawfulUpwardEnumerableLE` and `LawfulUpwardEnumerableLT`.

```lean
Std.PRange.UpwardEnumerable.mk.{u}
```

Maps elements of `α` to their successor, or none if no successor exists.

Maps elements of `α` to their `n`-th successor, or none if no successor exists.
This should semantically behave like repeatedly applying `succ?`, but it might be more efficient.

`LawfulUpwardEnumerable` ensures the compatibility with `succ?`.

If no other implementation is provided in `UpwardEnumerable` instance, `succMany?` repeatedly
applies `succ?`.

According to `UpwardEnumerable.LE`, `a` is less than or equal to `b` if `b` is `a` or a transitive
successor of `a`.

According to `UpwardEnumerable.LT`, `a` is less than `b` if `b` is a proper transitive successor of
`a`. 'Proper' means that `b` is the `n`-th successor of `a`, where `n > 0`.

Given `LawfulUpwardEnumerable α`, no element of `α` is less than itself.

This typeclass ensures that an `UpwardEnumerable α` instance is well-behaved.

```lean
Std.PRange.LawfulUpwardEnumerable.mk.{u}
```

There is no cyclic chain of successors.

The `0`-th successor of `a` is `a` itself.

The `n + 1`-th successor of `a` is the successor of the `n`-th successor, given that said
successors actually exist.

The typeclass `Least? α` optionally provides a smallest element of `α`, `least? : Option α`.

The main use case of this typeclass is to use it in combination with `UpwardEnumerable` to
obtain a (possibly infinite) ascending enumeration of all elements of `α`.

```lean
Std.PRange.Least?.mk.{u}
```

Returns the smallest element of `α`, or none if `α` is empty.

Only empty types are allowed to define `least? := none`. If `α` is ordered and nonempty, then
the value of `least?` should be the smallest element according to the order on `α`.

This propositional typeclass ensures that `UpwardEnumerable.succ?` will never return `none`.
In other words, it ensures that there will always be a successor.

```lean
Std.PRange.InfinitelyUpwardEnumerable.mk.{u}
```

Every element of `α` has a successor.

This propositional typeclass ensures that `UpwardEnumerable.succ?` is injective.

```lean
Std.PRange.LinearlyUpwardEnumerable.mk.{u}
```

The implementation of `UpwardEnumerable.succ?` for `α` is injective.

This type class ensures that right-unbounded ranges (i.e., for a bound `a`,
`a...*`, `a<...*` and `*...*`) are always finite.
This is a prerequisite for many functions and instances, such as
`Rci.toList` or `ForIn'`.

```lean
Std.Rxi.IsAlwaysFinite.mk.{u}
```

For every elements `init`, there exists a chain of successors that
results in an element that has no successors.

This typeclass provides support for the size function for ranges with closed lower bound
(`Ric.size`,
`Rio.size` and
`Rii.size`).

The returned size should be equal to the number of elements returned by `toList`. This
condition is captured by the typeclass
`LawfulHasSize`.

```lean
Std.Rxi.HasSize.mk.{u}
```

Returns the number of elements starting from `lo` that satisfy the given upper bound.

This type class ensures that right-closed ranges (i.e., for bounds `a` and `b`,
`a...=b`, `a<...=b` and `*...=b`) are always finite.
This is a prerequisite for many functions and instances, such as
`Rcc.toList` or `ForIn'`.

```lean
Std.Rxc.IsAlwaysFinite.mk.{u}
```

For every pair of elements `init` and `hi`, there exists a chain of successors that
results in an element that either has no successors or is greater than `hi`.

This typeclass provides support for the size function for ranges with closed lower bound
(`Rcc.size`,
`Rco.size` and
`Rci.size`).

The returned size should be equal to the number of elements returned by `toList`. This
condition is captured by the typeclass
`LawfulHasSize`.

```lean
Std.Rxc.HasSize.mk.{u}
```

Returns the number of elements starting from `lo` that satisfy the given upper bound.

== Implementing Ranges

The built-in range types may be used with any type, but their usefulness depends on the presence of certain type class instances. Generally speaking, ranges are either checked for membership, enumerated or iterated over. To check whether an value is contained in a range, `DecidableLT` and `DecidableLE` instances are used to compare the value to the range's respective open and closed endpoints. To get an iterator for a range, instances of `Std.PRange.UpwardEnumerable` and `Std.PRange.LawfulUpwardEnumerable` are all that's needed. To iterate directly over it in a `for` loop, `Std.PRange.LawfulUpwardEnumerableLE` and `Std.PRange.LawfulUpwardEnumerableLT` are required as well. To enumerate a range (e.g. by calling `toList`), it must be proven finite. This is done by supplying instances of `Std.Rxi.IsAlwaysFinite`, `Std.Rxc.IsAlwaysFinite`, or `Std.Rxo.IsAlwaysFinite`.

Implementing Ranges

The enumeration type `Day` represents the days of the week:

```lean
inductive Day where
  | mo | tu | we | th | fr | sa | su
deriving Repr
```

While it's already possible to use this type in ranges, they're not particularly useful. There's no membership instance:

```lean
#eval Day.we ∈ (Day.mo...=Day.fr)
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  Membership Day (Std.Rcc Day)

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Ranges can't be iterated over:

```lean
#eval show IO Unit from
  for d in Day.mo...=Day.fr do
    IO.println s!"It's {repr d}"
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  ForIn IO (Std.Rcc Day) ?α

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Nor can they be enumerated, even though the type is finite:

```lean
#eval (Day.sa...*).toList
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  Std.PRange.UpwardEnumerable Day

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Membership tests require `DecidableLT` and `DecidableLE` instances. An easy way to get these is to number each day, and compare the numbers:

```lean
def Day.toNat : Day → Nat
  | mo => 0
  | tu => 1
  | we => 2
  | th => 3
  | fr => 4
  | sa => 5
  | su => 6

instance : LT Day where
  lt d1 d2 := d1.toNat < d2.toNat

instance : LE Day where
  le d1 d2 := d1.toNat ≤ d2.toNat

instance : DecidableLT Day :=
  fun d1 d2 => inferInstanceAs (Decidable (d1.toNat < d2.toNat))

instance : DecidableLE Day :=
  fun d1 d2 => inferInstanceAs (Decidable (d1.toNat ≤ d2.toNat))
```

With these instances available, membership tests work as expected:

```lean
def Day.isWeekday (d : Day) : Bool := d ∈ Day.mo...Day.sa
```

```lean
#eval Day.th.isWeekday
```

#lean-output("info")[
```text
true
```
]

```lean
#eval Day.sa.isWeekday
```

#lean-output("info")[
```text
false
```
]

Iteration and enumeration are both variants on repeatedly applying a successor function until either the upper bound of the range or the largest element of the type is reached. This successor function is `Std.PRange.UpwardEnumerable.succ?`. It's also convenient to have a definition of the function in `Day`'s namespace for use with generalized field notation:

```lean
def Day.succ? : Day → Option Day
  | mo => some tu
  | tu => some we
  | we => some th
  | th => some fr
  | fr => some sa
  | sa => some su
  | su => none

instance : Std.PRange.UpwardEnumerable Day where
  succ? := Day.succ?
```

Iteration also requires a proof that the implementation of `succ?` is sensible. Its properties are expressed in terms of `Std.PRange.UpwardEnumerable.succMany?`, which iterates the application of `succ?` a certain number of times and has a default implementation in terms of `Nat.repeat` and `succ?`. In particular, an instance of `LawfulUpwardEnumerable` requires proofs that `Std.PRange.UpwardEnumerable.succMany?` corresponds to the default implementation along with a proof that repeatedly applying the successor never yields the same element again.

The first step is to write two helper lemmas for the two proofs about `succMany?`. While they could be written inline in the instance declaration, it's convenient for them to have the `@[simp]` attribute.

```lean
@[simp]
theorem Day.succMany?_zero (d : Day) :
  Std.PRange.succMany? 0 d = some d := by
  simp [Std.PRange.succMany?, Nat.repeat]

@[simp]
theorem Day.succMany?_add_one (n : Nat) (d : Day) :
    Std.PRange.succMany? (n + 1) d =
    (Std.PRange.succMany? n d).bind Std.PRange.succ? := by
  simp [Std.PRange.succMany?, Nat.repeat, Std.PRange.succ?]
```

Proving that there are no cycles in successor uses a convenient helper lemma that calculates the number of successor steps between any two days. It is marked `@[grind →]` because when assumptions that match its premises are present, it adds a great deal of new information:

```lean
@[grind →]
theorem Day.succMany?_steps {d d' : Day} {steps} :
    Std.PRange.succMany? steps d = some d' →
    if d ≤ d' then steps = d'.toNat - d.toNat
    else False := by
  intro h
  match steps with
  | 0 | 1 | 2 | 3 | 4 | 5 | 6 =>
    cases d <;> cases d' <;>
    simp_all +decide [Std.PRange.succMany?, Nat.repeat, Day.succ?]
  | n + 7 =>
    simp at h
    cases h' : (Std.PRange.succMany? n d) with
    | none =>
      simp_all
    | some d'' =>
      rw [h'] at h
      cases d'' <;> contradiction
```

With that helper, the proof is quite short:

```lean
instance : Std.PRange.LawfulUpwardEnumerable Day where
  ne_of_lt d1 d2 h := by grind [Std.PRange.UpwardEnumerable.LT]
  succMany?_zero := Day.succMany?_zero
  succMany?_add_one := Day.succMany?_add_one
```

Proving the three kinds of enumerable ranges to be finite makes it possible to enumerate ranges of days:

```lean
instance : Std.Rxo.IsAlwaysFinite Day where
  finite init hi :=
    ⟨7, by cases init <;> simp [Std.PRange.succ?, Day.succ?]⟩

instance : Std.Rxc.IsAlwaysFinite Day where
  finite init hi :=
    ⟨7, by cases init <;> simp [Std.PRange.succ?, Day.succ?]⟩

instance : Std.Rxi.IsAlwaysFinite Day where
  finite init := ⟨7, by cases init <;> rfl⟩
```

```lean
def allWeekdays : List Day := (Day.mo...Day.sa).toList
#eval allWeekdays
```

#lean-output("info")[
```text
[Day.mo, Day.tu, Day.we, Day.th, Day.fr]
```
]

Adding a `Std.PRange.Least?` instance allows enumeration of left-unbounded ranges:

```lean
instance : Std.PRange.Least? Day where
  least? := some .mo

def allWeekdays' : List Day := (*...Day.sa).toList
#eval allWeekdays'
```

#lean-output("info")[
```text
[Day.mo, Day.tu, Day.we, Day.th, Day.fr]
```
]

It's also possible to create an iterator that can be enumerated, but it can't yet be used with `for`:

```lean
#eval (Day.we...Day.fr).iter.toList
```

#lean-output("info")[
```text
[Day.we, Day.th]
```
]

```lean
#eval show IO Unit from do
  for d in (Day.mo...Day.th).iter do
    IO.println s!"It's {repr d}."
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  ForIn IO (Std.Iter Day) ?α

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

The last step to enable iteration, thus making ranges of days fully-featured, is to prove that the less-than and less-than-or-equal-to relations on `Day` correspond to the notions of inequality that are derived from iterating the successor function. This is captured in the classes `Std.PRange.LawfulUpwardEnumerableLT` and `Std.PRange.LawfulUpwardEnumerableLE`, which require that the two notions are logically equivalent:

```lean
instance : Std.PRange.LawfulUpwardEnumerableLT Day where
  lt_iff d1 d2 := by
    constructor
    . intro lt
      simp only [Std.PRange.UpwardEnumerable.LT, Day.succMany?_add_one]
      exists d2.toNat - d1.toNat.succ
      cases d1 <;> cases d2 <;>
      simp_all [Day.toNat, Std.PRange.succ?, Day.succ?] <;>
      contradiction
    . intro ⟨steps, eq⟩
      have := Day.succMany?_steps eq
      cases d1 <;> cases d2 <;>
      simp only [if_false_right] at this <;>
      cases this <;> first | decide | contradiction

instance : Std.PRange.LawfulUpwardEnumerableLE Day where
  le_iff d1 d2 := by
    constructor
    . intro le
      simp only [Std.PRange.UpwardEnumerable.LE]
      exists d2.toNat - d1.toNat
      cases d1 <;> cases d2 <;>
      simp_all [Day.toNat, Std.PRange.succ?, Day.succ?] <;>
      contradiction
    . intro ⟨steps, eq⟩
      have := Day.succMany?_steps eq
      cases d1 <;> cases d2 <;>
      simp only [if_false_right] at this <;>
      cases this <;> grind
```

It is now possible to iterate over ranges of days:

```lean
#eval show IO Unit from do
  for x in (Day.mo...Day.th).iter do
    IO.println s!"It's {repr x}"
```

#lean-output("info")[
```text
It's Day.mo
It's Day.tu
It's Day.we
```
]

== Ranges and Slices

Range syntax can be used with data structures that support slicing to select a slice of the structure.

Slicing Lists

Lists may be sliced with any of the interval types:

```lean
def groceries :=
  ["apples", "bananas", "coffee", "dates", "endive", "fennel"]
```

```lean
#eval groceries[1...4] |>.toList
```

#lean-output("info")[
```text
["bananas", "coffee", "dates"]
```
]

```lean
#eval groceries[1...=4] |>.toList
```

#lean-output("info")[
```text
["bananas", "coffee", "dates", "endive"]
```
]

```lean
#eval groceries[1...*] |>.toList
```

#lean-output("info")[
```text
["bananas", "coffee", "dates", "endive", "fennel"]
```
]

```lean
#eval groceries[1<...4] |>.toList
```

#lean-output("info")[
```text
["coffee", "dates"]
```
]

```lean
#eval groceries[1<...=4] |>.toList
```

#lean-output("info")[
```text
["coffee", "dates", "endive"]
```
]

```lean
#eval groceries[*...=4] |>.toList
```

#lean-output("info")[
```text
["apples", "bananas", "coffee", "dates", "endive"]
```
]

```lean
#eval groceries[*...4] |>.toList
```

#lean-output("info")[
```text
["apples", "bananas", "coffee", "dates"]
```
]

```lean
#eval groceries[*...*] |>.toList
```

#lean-output("info")[
```text
["apples", "bananas", "coffee", "dates", "endive", "fennel"]
```
]

Custom Slices

A `Triple` contains three values of the same type:

```lean
structure Triple (α : Type u) where
  fst : α
  snd : α
  thd : α
deriving Repr
```

Positions in a triple may be any of the fields, or just after `thd`:

```lean
inductive TriplePos where
  | fst | snd | thd | done
deriving Repr
```

A slice of a triple consists of a triple, a starting position, and a stopping position. The starting position is inclusive, and the stopping position exclusive:

```lean
structure TripleSlice (α : Type u) where
  triple : Triple α
  start : TriplePos
  stop : TriplePos
deriving Repr
```

Ranges of `TriplePos` can be used to select a slice from a triple by implementing instances of each supported range type's `Sliceable` class. For example, `Std.Rco.Sliceable` allows left-closed, right-open ranges to be used to slice `Triple`s:

```lean
instance : Std.Rco.Sliceable (Triple α) TriplePos (TripleSlice α) where
  mkSlice triple range :=
    { triple, start := range.lower, stop := range.upper }
```

```lean
def abc : Triple Char := ⟨'a', 'b', 'c'⟩

open TriplePos in
#eval abc[snd...thd]
```

#lean-output("info")[
```text
{ triple := { fst := 'a', snd := 'b', thd := 'c' }, start := TriplePos.snd, stop := TriplePos.thd }
```
]

Infinite ranges have only a lower bound:

```lean
instance : Std.Rci.Sliceable (Triple α) TriplePos (TripleSlice α) where
  mkSlice triple range :=
    { triple, start := range.lower, stop := .done }

open TriplePos in
#eval abc[snd...*]
```

#lean-output("info")[
```text
{ triple := { fst := 'a', snd := 'b', thd := 'c' }, start := TriplePos.snd, stop := TriplePos.done }
```
]

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being left-closed right-open.

The type of the resulting slices is `γ`.

```lean
Std.Rco.Sliceable.mk.{u, v, w}
```

Slices `carrier` from `range.lower` (inclusive) to `range.upper` (exclusive).

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being closed.

The type of the resulting slices is `γ`.

```lean
Std.Rcc.Sliceable.mk.{u, v, w}
```

Slices `carrier` from `range.lower` to `range.upper`, both inclusive.

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being left-closed right-unbounded.

The type of the resulting slices is `γ`.

```lean
Std.Rci.Sliceable.mk.{u, v, w}
```

Slices `carrier` from `range.lower` (inclusive).

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being open.

The type of the resulting slices is `γ`.

```lean
Std.Roo.Sliceable.mk.{u, v, w}
```

Slices `carrier` from `range.lower` to `range.upper`, both exclusive.

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being left-open right-closed.

The type of the resulting slices is `γ`.

```lean
Std.Roc.Sliceable.mk.{u, v, w}
```

Slices `carrier` from `range.lower` (exclusive) to `range.upper` (inclusive).

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being left-open right-unbounded.

The type of the resulting slices is `γ`.

```lean
Std.Roi.Sliceable.mk.{u, v, w}
```

Slices `carrier` from `range.lower` (exclusive).

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being left-unbounded right-open.

The type of the resulting slices is `γ`.

```lean
Std.Rio.Sliceable.mk.{u, v, w}
```

Slices `carrier` up to `range.upper` (exclusive).

This typeclass indicates how to obtain slices of elements of `α` over ranges in the index type
`β`, the ranges being left-unbounded right-closed.

The type of the resulting slices is `γ`.

```lean
Std.Ric.Sliceable.mk.{u, v, w}
```

Slices `carrier` up to `range.upper` (inclusive).

This typeclass indicates how to obtain slices of elements of `α` over the full range in the
index type `β`.

The type of the resulting slices is `γ`.

```lean
Std.Rii.Sliceable.mk.{u, v, w}
```

Slices `carrier` with no bounds.
