#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "10.5. Basic Classes")

#metadata(none) <basic-classes>

Many Lean type classes exist in order to allow built-in notations such as addition or array indexing to be overloaded.

== Boolean Equality Tests

The Boolean equality operator `==` is overloaded by defining instances of `BEq`. The companion class `Hashable` specifies a hashing procedure for a type. When a type has both `BEq` and `Hashable` instances, then the hashes computed should respect the `BEq` instance: two values equated by `BEq.beq` should always have the same hash.

`BEq α` is a typeclass for supplying a boolean-valued equality relation on
`α`, notated as `a == b`. Unlike `DecidableEq α` (which uses `a = b`), this
is `Bool` valued instead of `Prop` valued, and it also does not have any
axioms like being reflexive or agreeing with `=`. It is mainly intended for
programming applications. See `LawfulBEq` for a version that requires that
`==` and `=` coincide.

Typically we prefer to put the "more variable" term on the left,
and the "more constant" term on the right.

```lean
BEq.mk.{u}
```

Boolean equality, notated as `a == b`.

Conventions for notations in identifiers:

- The recommended spelling of `==` in identifiers is `beq`.

Types that can be hashed into a `UInt64`.

```lean
Hashable.mk.{u}
```

Hashes a value into a `UInt64`.

An opaque hash mixing operation, used to implement hashing for products.

It is the block step of `MurmurHash64A` from MurmurHash2 by Austin Appleby (public domain), except
that the second `k *= m` is replaced with `k ^= m`.

A Boolean equality test coincides with propositional equality.

In other words:

- `a == b` implies `a = b`.
- `a == a` is true.

```lean
LawfulBEq.mk.{u}
```

If `a == b` evaluates to `true`, then `a` and `b` are equal in the logic.

`ReflBEq α` says that the `BEq` implementation is reflexive.

```lean
ReflBEq.mk.{u_1}
```

`==` is reflexive, that is, `(a == a) = true`.

`EquivBEq` says that the `BEq` implementation is an equivalence relation.

```lean
EquivBEq.mk.{u_1}
```

The `BEq α` and `Hashable α` instances on `α` are compatible. This means that `a == b` implies
`hash a = hash b`.

This is automatic if the `BEq` instance is lawful.

```lean
LawfulHashable.mk.{u}
```

If `a == b`, then `hash a = hash b`.

A lawful hash function respects its Boolean equality test.

== Ordering

There are two primary ways to order the values of a type:

- The `Ord` type class provides a three-way comparison operator, `compare`, which can indicate that one value is less than, equal to, or greater than another. It returns an `Ordering`.
- The `LT` and `LE` classes provide canonical `Prop`-valued ordering relations for a type that do not need to be decidable. These relations are used to overload the `<` and `≤` operators.

`Ord α` provides a computable total order on `α`, in terms of the
`compare : α → α → Ordering` function.

Typically instances will be transitive, reflexive, and antisymmetric,
but this is not enforced by the typeclass.

There is a derive handler, so appending `deriving Ord` to an inductive type or structure
will attempt to create an `Ord` instance.

```lean
Ord.mk.{u}
```

Compare two elements in `α` using the comparator contained in an `[Ord α]` instance.

The `compare` method is exported, so no explicit `Ord` namespace is required to use it.

Compares two values by comparing the results of applying a function.

In particular, `x` is compared to `y` by comparing `f x` and `f y`.

Examples:

- `compareOn (·.length) "apple" "banana" = .lt`
- `compareOn (· % 3) 5 6 = .gt`
- `compareOn (·.foldl max 0) [1, 2, 3] [3, 2, 1] = .eq`

Inverts the order of an `Ord` instance.

The result is an `Ord α` instance that returns `Ordering.lt` when `ord` would return `Ordering.gt`
and that returns `Ordering.gt` when `ord` would return `Ordering.lt`.

The result of a comparison according to a total order.

The relationship between the compared items may be:

- `Ordering.lt`: less than
- `Ordering.eq`: equal
- `Ordering.gt`: greater than

```lean
Ordering.lt : Ordering
```

```lean
Ordering.eq : Ordering
```

```lean
Ordering.gt : Ordering
```

Swaps less-than and greater-than ordering results.

Examples:

- `Ordering.lt.swap = Ordering.gt`
- `Ordering.eq.swap = Ordering.eq`
- `Ordering.gt.swap = Ordering.lt`

If `a` and `b` are `Ordering`, then `a.then b` returns `a` unless it is `.eq`, in which case it
returns `b`. Additionally, it has “short-circuiting” behavior similar to boolean `&&`: if `a` is not
`.eq` then the expression for `b` is not evaluated.

This is a useful primitive for constructing lexicographic comparator functions. The `deriving Ord`
syntax on a structure uses the `Ord` instance to compare each field in order, combining the results
equivalently to `Ordering.then`.

Use `compareLex` to lexicographically combine two comparison functions.

Examples:

```lean
structure Person where
  name : String
  age : Nat

-- Sort people first by name (in ascending order), and people with the same name by age (in
-- descending order)
instance : Ord Person where
  compare a b := (compare a.name b.name).then (compare b.age a.age)
```

```
#eval Ord.compare (⟨"Gert", 33⟩ : Person) ⟨"Dana", 50⟩
```

```lean
Ordering.gt
```

```
#eval Ord.compare (⟨"Gert", 33⟩ : Person) ⟨"Gert", 50⟩
```

```lean
Ordering.gt
```

```
#eval Ord.compare (⟨"Gert", 33⟩ : Person) ⟨"Gert", 20⟩
```

```lean
Ordering.lt
```

Checks whether the ordering is `lt`.

Checks whether the ordering is `lt` or `eq`.

Checks whether the ordering is `eq`.

Checks whether the ordering is not `eq`.

Checks whether the ordering is `gt` or `eq`.

Checks whether the ordering is `gt`.

Uses decidable less-than and equality relations to find an `Ordering`.

In particular, if `x < y` then the result is `Ordering.lt`. If `x = y` then the result is
`Ordering.eq`. Otherwise, it is `Ordering.gt`.

`compareOfLessAndBEq` uses `BEq` instead of `DecidableEq`.

Uses a decidable less-than relation and Boolean equality to find an `Ordering`.

In particular, if `x < y` then the result is `Ordering.lt`. If `x == y` then the result is
`Ordering.eq`. Otherwise, it is `Ordering.gt`.

`compareOfLessAndEq` uses `DecidableEq` instead of `BEq`.

Compares `a` and `b` lexicographically by `cmp₁` and `cmp₂`.

`a` and `b` are first compared by `cmp₁`. If this returns `Ordering.eq`, `a` and `b` are compared
by `cmp₂` to break the tie.

To lexicographically combine two `Ordering`s, use `Ordering.then`.

Ordering Operators

The less-than operator is overloaded in the `LT` class:

The less-than-or-equal-to operator is overloaded in the `LE` class:

The greater-than and greater-than-or-equal-to operators are the reverse of the less-than and less-than-or-equal-to operators, and cannot be independently overloaded:

`LT α` is the typeclass which supports the notation `x < y` where `x y : α`.

```lean
LT.mk.{u}
```

The less-than relation: `x < y`

Conventions for notations in identifiers:

- The recommended spelling of `<` in identifiers is `lt`.

`LE α` is the typeclass which supports the notation `x ≤ y` where `x y : α`.

```lean
LE.mk.{u}
```

The less-equal relation: `x ≤ y`

Conventions for notations in identifiers:

- The recommended spelling of `≤` in identifiers is `le`.

An `Ord` can be used to construct `BEq`, `LT`, and `LE` instances with the following helpers. They are not automatically instances because many types are better served by custom relations.

Constructs an `LT` instance from an `Ord` instance that asserts that the result of `compare` is
`Ordering.lt`.

Constructs an `LE` instance from an `Ord` instance that asserts that the result of `compare`
satisfies `Ordering.isLE`.

Constructs a `BEq` instance from an `Ord` instance.

Constructs an `LE` instance from an `Ord` instance.

Constructs an `LT` instance from an `Ord` instance.

Using `Ord` Instances for `LT` and `LE` Instances

Lean can automatically derive an `Ord` instance. In this case, the `Ord Vegetable` instance compares vegetables lexicographically:

```lean
structure Vegetable where
  color : String
  size : Fin 5
deriving Ord
```

```lean
def broccoli : Vegetable where
  color := "green"
  size := 2

def sweetPotato : Vegetable where
  color := "orange"
  size := 3
```

Using the helpers `ltOfOrd` and `leOfOrd`, `LT Vegetable` and `LE Vegetable` instances can be defined. These instances compare the vegetables using `compare` and logically assert that the result is as expected.

```lean
instance : LT Vegetable := ltOfOrd
instance : LE Vegetable := leOfOrd
```

The resulting relations are decidable because equality is decidable for `Ordering`:

```lean
#eval broccoli < sweetPotato
```

#lean-output("info")[
```text
true
```
]

```lean
#eval broccoli ≤ sweetPotato
```

#lean-output("info")[
```text
true
```
]

```lean
#eval broccoli < broccoli
```

#lean-output("info")[
```text
false
```
]

```lean
#eval broccoli ≤ broccoli
```

#lean-output("info")[
```text
true
```
]

=== Instance Construction

Constructs the lexicographic order on products `α × β` from orders for `α` and `β`.

Constructs an `Ord` instance from two existing instances by combining them lexicographically.

The resulting instance compares elements first by `ord₁` and then, if this returns `Ordering.eq`, by
`ord₂`.

The function `compareLex` can be used to perform this comparison without constructing an
intermediate `Ord` instance. `Ordering.then` can be used to lexicographically combine the results of
comparisons.

Constructs an `Ord` instance that compares values according to the results of `f`.

In particular, `ord.on f` compares `x` and `y` by comparing `f x` and `f y` according to `ord`.

The function `compareOn` can be used to perform this comparison without constructing an intermediate
`Ord` instance.

== Minimum and Maximum Values

The classes `Max` and `Min` provide overloaded operators for choosing the greater or lesser of two values. These should be in agreement with `Ord`, `LT`, and `LE` instances, if they exist, but there is no mechanism to enforce this.

An overloaded operation to find the lesser of two values of type `α`.

```lean
Min.mk.{u}
```

Returns the lesser of its two arguments.

An overloaded operation to find the greater of two values of type `α`.

```lean
Max.mk.{u}
```

Returns the greater of its two arguments.

Given an `LE α` instance for which `LE.le` is decidable, the helpers `minOfLe` and `maxOfLe` can be used to create suitable `Min α` and `Max α` instances. They can be used as the right-hand side of an `instance` declaration.

Constructs a `Min` instance from a decidable `≤` operation.

Constructs a `Max` instance from a decidable `≤` operation.

== Decidability <decidable-propositions>

A proposition is _decidable_ if it can be checked algorithmically. The Law of the Excluded Middle means that every proposition is true or false, but it provides no way to check which of the two cases holds, which can often be useful. By default, only algorithmic `Decidable` instances for which code can be generated are in scope; opening the `Classical` namespace makes every proposition decidable.

A `Bool` (that is, `decide p`) paired with a proof of `p` if `decide p` is `true` or a proof of `¬p`
if `decide p` is `false`. The easiest way to extract these proofs is to use `of_decide_eq_true` or
`of_decide_eq_false`.

`Decidable` instances are primarily used via `if`-expressions and the tactic `decide`. In
conditional expressions, the `Decidable` instance for the proposition is used to select a branch. At
run time, this case distinction code is identical to that which would be generated for a
`Bool`-based conditional. In proofs, the tactic `decide` synthesizes an instance of `Decidable p`,
attempts to reduce `decide p` to `true`, and then succeeds with the proof `of_decide_eq_true rfl`
if it can.

Because `Decidable` carries data, when writing `@[simp]` lemmas which include a `Decidable` instance
on the LHS, it is best to use `{_ : Decidable p}` rather than `[Decidable p]` so that non-canonical
instances can be found via unification rather than instance synthesis.

```lean
Decidable.intro
```

Converts a decidable proposition into a `Bool`.

If `p : Prop` is decidable, then `decide p : Bool` is the Boolean value
that is `true` if `p` is true and `false` if `p` is false.

`decide p` reflects `p`, i.e. `decide p` is equivalent to `p`. Reduces to a proof of `p` or `¬p`
depending on the value of `decide p`.

A decidable predicate.

A predicate is decidable if the corresponding proposition is `Decidable` for each possible argument.

A decidable relation.

A relation is decidable if the corresponding proposition is `Decidable` for all possible arguments.

Propositional equality is `Decidable` for all elements of a type.

In other words, an instance of `DecidableEq α` is a means of deciding the proposition `a = b` is
for all `a b : α`.

Abbreviation for `DecidableRel (· < · : α → α → Prop)`.

Abbreviation for `DecidableRel (· ≤ · : α → α → Prop)`.

Converts a decidable proposition into a `Bool`.

If `p : Prop` is decidable, then `decide p : Bool` is the Boolean value
that is `true` if `p` is true and `false` if `p` is false.

Construct a `q` if some proposition `p` is decidable, and both the truth and falsity of `p` are
sufficient to construct a `q`.

This is a synonym for `dite`, the dependent if-then-else operator.

Excluded Middle and `Decidable`

The equality of functions from `Nat` to `Nat` is not decidable:

```lean
example (f g : Nat → Nat) : Decidable (f = g) := inferInstance
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  Decidable (f = g)

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Opening `Classical` makes every proposition decidable; however, declarations and examples that use this fact must be marked `noncomputable` to indicate that code should not be generated for them.

```lean
open Classical
noncomputable example (f g : Nat → Nat) : Decidable (f = g) :=
  inferInstance
```

== Inhabited Types

`Inhabited α` is a typeclass that says that `α` has a designated element,
called `(default : α)`. This is sometimes referred to as a "pointed type".

This class is used by functions that need to return a value of the type
when called "out of domain". For example, `Array.get! arr i : α` returns
a value of type `α` when `arr : Array α`, but if `i` is not in range of
the array, it reports a panic message, but this does not halt the program,
so it must still return a value of type `α` (and in fact this is required
for logical consistency), so in this case it returns `default`.

```lean
Inhabited.mk.{u}
```

`default` is a function that produces a "default" element of any
`Inhabited` type. This element does not have any particular specified
properties, but it is often an all-zeroes value.

`Nonempty α` is a typeclass that says that `α` is not an empty type,
that is, there exists an element in the type. It differs from `Inhabited α`
in that `Nonempty α` is a `Prop`, which means that it does not actually carry
an element of `α`, only a proof that _there exists_ such an element.
Given `Nonempty α`, you can construct an element of `α` _nonconstructively_
using `Classical.choice`.

```lean
Nonempty.intro.{u} {α : Sort u} (val : α) : Nonempty α
```

== Subsingleton Types

A _subsingleton_ is a type with at most one element. It is either empty or has a unique element.

All propositions are subsingletons because of proof irrelevance: false propositions are empty, and
all proofs of a true proposition are equal to one another. Some non-propositional types are also
subsingletons.

```lean
Subsingleton.intro.{u}
```

Any two elements of a subsingleton are equal.

If a type is a subsingleton, then all of its elements are equal.

If two types are equal and one of them is a subsingleton, then all of their elements are
#link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=HEq")[heterogeneously equal].

== Arithmetic and Bitwise Operators

A type with a zero element.

```lean
Zero.mk.{u}
```

The zero element of the type.

A type-class version of `n ≠ 0`.

```lean
NeZero.mk.{u_1}
```

The proposition that `n` is not zero.

The notation typeclass for heterogeneous addition.
This enables the notation `a + b : γ` where `a : α`, `b : β`.

```lean
HAdd.mk.{u, v, w}
```

`a + b` computes the sum of `a` and `b`.
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `+` in identifiers is `add`.

The homogeneous version of `HAdd`: `a + b : α` where `a b : α`.

```lean
Add.mk.{u}
```

`a + b` computes the sum of `a` and `b`. See `HAdd`.

The notation typeclass for heterogeneous subtraction.
This enables the notation `a - b : γ` where `a : α`, `b : β`.

```lean
HSub.mk.{u, v, w}
```

`a - b` computes the difference of `a` and `b`.
The meaning of this notation is type-dependent.

- For natural numbers, this operator saturates at 0: `a - b = 0` when `a ≤ b`.

Conventions for notations in identifiers:

- The recommended spelling of `-` in identifiers is `sub` (when used as a binary operator).

The homogeneous version of `HSub`: `a - b : α` where `a b : α`.

```lean
Sub.mk.{u}
```

`a - b` computes the difference of `a` and `b`. See `HSub`.

The notation typeclass for heterogeneous multiplication.
This enables the notation `a * b : γ` where `a : α`, `b : β`.

```lean
HMul.mk.{u, v, w}
```

`a * b` computes the product of `a` and `b`.
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `*` in identifiers is `mul`.

Typeclass for types with a scalar multiplication operation, denoted `•` (`\bu`)

```lean
SMul.mk.{u, v}
```

`m • a : α` denotes the product of `m : M` and `a : α`. The meaning of this notation is type-dependent,
but it is intended to be used for left actions.

The homogeneous version of `HMul`: `a * b : α` where `a b : α`.

```lean
Mul.mk.{u}
```

`a * b` computes the product of `a` and `b`. See `HMul`.

The notation typeclass for heterogeneous division.
This enables the notation `a / b : γ` where `a : α`, `b : β`.

```lean
HDiv.mk.{u, v, w}
```

`a / b` computes the result of dividing `a` by `b`.
The meaning of this notation is type-dependent.

- For most types like `Nat`, `Int`, `Rat`, `Real`, `a / 0` is defined to be `0`.
- For `Nat`, `a / b` rounds downwards.
- For `Int`, `a / b` rounds downwards if `b` is positive or upwards if `b` is negative.
  It is implemented as `Int.ediv`, the unique function satisfying
  `a % b + b * (a / b) = a` and `0 ≤ a % b < natAbs b` for `b ≠ 0`.
  Other rounding conventions are available using the functions
  `Int.fdiv` (floor rounding) and `Int.tdiv` (truncation rounding).
- For `Float`, `a / 0` follows the IEEE 754 semantics for division,
  usually resulting in `inf` or `nan`.

Conventions for notations in identifiers:

- The recommended spelling of `/` in identifiers is `div`.

The homogeneous version of `HDiv`: `a / b : α` where `a b : α`.

```lean
Div.mk.{u}
```

`a / b` computes the result of dividing `a` by `b`. See `HDiv`.

Notation typeclass for the `∣` operation (typed as `\|`), which represents divisibility.

```lean
Dvd.mk.{u_1}
```

Divisibility. `a ∣ b` (typed as `\|`) means that there is some `c` such that `b = a * c`.

Conventions for notations in identifiers:

- The recommended spelling of `∣` in identifiers is `dvd`.

The notation typeclass for heterogeneous modulo / remainder.
This enables the notation `a % b : γ` where `a : α`, `b : β`.

```lean
HMod.mk.{u, v, w}
```

`a % b` computes the remainder upon dividing `a` by `b`.
The meaning of this notation is type-dependent.

- For `Nat` and `Int` it satisfies `a % b + b * (a / b) = a`,
  and `a % 0` is defined to be `a`.

Conventions for notations in identifiers:

- The recommended spelling of `%` in identifiers is `mod`.

The homogeneous version of `HMod`: `a % b : α` where `a b : α`.

```lean
Mod.mk.{u}
```

`a % b` computes the remainder upon dividing `a` by `b`. See `HMod`.

The notation typeclass for heterogeneous exponentiation.
This enables the notation `a ^ b : γ` where `a : α`, `b : β`.

```lean
HPow.mk.{u, v, w}
```

`a ^ b` computes `a` to the power of `b`.
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `^` in identifiers is `pow`.

The homogeneous version of `HPow`: `a ^ b : α` where `a : α`, `b : β`.
(The right argument is not the same as the left since we often want this even
in the homogeneous case.)

Types can choose to subscribe to particular defaulting behavior by providing
an instance to either `NatPow` or `HomogeneousPow`:

- `NatPow` is for types whose exponents is preferentially a `Nat`.
- `HomogeneousPow` is for types whose base and exponent are preferentially the same.

```lean
Pow.mk.{u, v}
```

`a ^ b` computes `a` to the power of `b`. See `HPow`.

The homogeneous version of `Pow` where the exponent is a `Nat`.
The purpose of this class is that it provides a default `Pow` instance,
which can be used to specialize the exponent to `Nat` during elaboration.

For example, if `x ^ 2` should preferentially elaborate with `2 : Nat` then `x`'s type should
provide an instance for this class.

```lean
NatPow.mk.{u}
```

`a ^ n` computes `a` to the power of `n` where `n : Nat`. See `Pow`.

The completely homogeneous version of `Pow` where the exponent has the same type as the base.
The purpose of this class is that it provides a default `Pow` instance,
which can be used to specialize the exponent to have the same type as the base's type during elaboration.
This is to say, a type should provide an instance for this class in case `x ^ y` should be elaborated
with both `x` and `y` having the same type.

For example, the `Float` type provides an instance of this class, which causes expressions
such as `(2.2 ^ 2.2 : Float)` to elaborate.

```lean
HomogeneousPow.mk.{u}
```

`a ^ b` computes `a` to the power of `b` where `a` and `b` both have the same type.

The typeclass behind the notation `a <<< b : γ` where `a : α`, `b : β`.

```lean
HShiftLeft.mk.{u, v, w}
```

`a <<< b` computes `a` shifted to the left by `b` places.
The meaning of this notation is type-dependent.

- On `Nat`, this is equivalent to `a * 2 ^ b`.
- On `UInt8` and other fixed width unsigned types, this is the same but
  truncated to the bit width.

Conventions for notations in identifiers:

- The recommended spelling of `<<<` in identifiers is `shiftLeft`.

The homogeneous version of `HShiftLeft`: `a <<< b : α` where `a b : α`.

```lean
ShiftLeft.mk.{u}
```

The implementation of `a <<< b : α`. See `HShiftLeft`.

The typeclass behind the notation `a >>> b : γ` where `a : α`, `b : β`.

```lean
HShiftRight.mk.{u, v, w}
```

`a >>> b` computes `a` shifted to the right by `b` places.
The meaning of this notation is type-dependent.

- On `Nat` and fixed width unsigned types like `UInt8`,
  this is equivalent to `a / 2 ^ b`.

Conventions for notations in identifiers:

- The recommended spelling of `>>>` in identifiers is `shiftRight`.

The homogeneous version of `HShiftRight`: `a >>> b : α` where `a b : α`.

```lean
ShiftRight.mk.{u}
```

The implementation of `a >>> b : α`. See `HShiftRight`.

The notation typeclass for negation.
This enables the notation `-a : α` where `a : α`.

```lean
Neg.mk.{u}
```

`-a` computes the negative or opposite of `a`.
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `-` in identifiers is `neg` (when used as a unary operator).

The typeclass behind the notation `a &&& b : γ` where `a : α`, `b : β`.

```lean
HAnd.mk.{u, v, w}
```

`a &&& b` computes the bitwise AND of `a` and `b`.
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `&&&` in identifiers is `and`.

The homogeneous version of `HAnd`: `a &&& b : α` where `a b : α`.
(It is called `AndOp` because `And` is taken for the propositional connective.)

```lean
AndOp.mk.{u}
```

The implementation of `a &&& b : α`. See `HAnd`.

The typeclass behind the notation `a ||| b : γ` where `a : α`, `b : β`.

```lean
HOr.mk.{u, v, w}
```

`a ||| b` computes the bitwise OR of `a` and `b`.
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `|||` in identifiers is `or`.

The homogeneous version of `HOr`: `a ||| b : α` where `a b : α`.
(It is called `OrOp` because `Or` is taken for the propositional connective.)

```lean
OrOp.mk.{u}
```

The implementation of `a ||| b : α`. See `HOr`.

The typeclass behind the notation `a ^^^ b : γ` where `a : α`, `b : β`.

```lean
HXor.mk.{u, v, w}
```

`a ^^^ b` computes the bitwise XOR of `a` and `b`.
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `^^^` in identifiers is `xor`.

The homogeneous version of `HXor`: `a ^^^ b : α` where `a b : α`.

```lean
XorOp.mk.{u}
```

The implementation of `a ^^^ b : α`. See `HXor`.

== Append

The notation typeclass for heterogeneous append.
This enables the notation `a ++ b : γ` where `a : α`, `b : β`.

```lean
HAppend.mk.{u, v, w}
```

`a ++ b` is the result of concatenation of `a` and `b`, usually read "append".
The meaning of this notation is type-dependent.

Conventions for notations in identifiers:

- The recommended spelling of `++` in identifiers is `append`.

The homogeneous version of `HAppend`: `a ++ b : α` where `a b : α`.

```lean
Append.mk.{u}
```

`a ++ b` is the result of concatenation of `a` and `b`. See `HAppend`.

== Data Lookups

The classes `GetElem` and `GetElem?` implement lookup notation,
specifically `xs[i]`, `xs[i]?`, `xs[i]!`, and `xs[i]'p`.

Both classes are indexed by types `coll`, `idx`, and `elem` which are
the collection, the index, and the element types.
A single collection may support lookups with multiple index
types. The relation `valid` determines when the index is guaranteed to be
valid; lookups of valid indices are guaranteed not to fail.

For example, an instance for arrays looks like
`GetElem (Array α) Nat α (fun xs i => i < xs.size)`. In other words, given an
array `xs` and a natural number `i`, `xs[i]` will return an `α` when `valid xs i`
holds, which is true when `i` is less than the size of the array. `Array`
additionally supports indexing with `USize` instead of `Nat`.
In either case, because the bounds are checked at compile time,
no runtime check is required.

Given `xs[i]` with `xs : coll` and `i : idx`, Lean looks for an instance of
`GetElem coll idx elem valid` and uses this to infer the type of the return
value `elem` and side condition `valid` required to ensure `xs[i]` yields
a valid value of type `elem`. The tactic `get_elem_tactic` is
invoked to prove validity automatically. The `xs[i]'p` notation uses the
proof `p` to satisfy the validity condition.
If the proof `p` is long, it is often easier to place the
proof in the context using `have`, because `get_elem_tactic` tries
`assumption`.

The proof side-condition `valid xs i` is automatically dispatched by the
`get_elem_tactic` tactic; this tactic can be extended by adding more clauses to
`get_elem_tactic_extensible` using `macro_rules`.

`xs[i]?` and `xs[i]!` do not impose a proof obligation; the former returns
an `Option elem`, with `none` signalling that the value isn't present, and
the latter returns `elem` but panics if the value isn't there, returning
`default : elem` based on the `Inhabited elem` instance.
These are provided by the `GetElem?` class, for which there is a default instance
generated from a `GetElem` class as long as `valid xs i` is always decidable.

Important instances include:

- `arr[i] : α` where `arr : Array α` and `i : Nat` or `i : USize`: does array
  indexing with no runtime bounds check and a proof side goal `i < arr.size`.
- `l[i] : α` where `l : List α` and `i : Nat`: index into a list, with proof
  side goal `i < l.length`.

```lean
GetElem.mk.{u, v, w}
```

The syntax `arr[i]` gets the `i`'th element of the collection `arr`. If there
are proof side conditions to the application, they will be automatically
inferred by the `get_elem_tactic` tactic.

Conventions for notations in identifiers:

- The recommended spelling of `xs[i]` in identifiers is `getElem`.
- The recommended spelling of `xs[i]'h` in identifiers is `getElem`.

The classes `GetElem` and `GetElem?` implement lookup notation,
specifically `xs[i]`, `xs[i]?`, `xs[i]!`, and `xs[i]'p`.

Both classes are indexed by types `coll`, `idx`, and `elem` which are
the collection, the index, and the element types.
A single collection may support lookups with multiple index
types. The relation `valid` determines when the index is guaranteed to be
valid; lookups of valid indices are guaranteed not to fail.

For example, an instance for arrays looks like
`GetElem (Array α) Nat α (fun xs i => i < xs.size)`. In other words, given an
array `xs` and a natural number `i`, `xs[i]` will return an `α` when `valid xs i`
holds, which is true when `i` is less than the size of the array. `Array`
additionally supports indexing with `USize` instead of `Nat`.
In either case, because the bounds are checked at compile time,
no runtime check is required.

Given `xs[i]` with `xs : coll` and `i : idx`, Lean looks for an instance of
`GetElem coll idx elem valid` and uses this to infer the type of the return
value `elem` and side condition `valid` required to ensure `xs[i]` yields
a valid value of type `elem`. The tactic `get_elem_tactic` is
invoked to prove validity automatically. The `xs[i]'p` notation uses the
proof `p` to satisfy the validity condition.
If the proof `p` is long, it is often easier to place the
proof in the context using `have`, because `get_elem_tactic` tries
`assumption`.

The proof side-condition `valid xs i` is automatically dispatched by the
`get_elem_tactic` tactic; this tactic can be extended by adding more clauses to
`get_elem_tactic_extensible` using `macro_rules`.

`xs[i]?` and `xs[i]!` do not impose a proof obligation; the former returns
an `Option elem`, with `none` signalling that the value isn't present, and
the latter returns `elem` but panics if the value isn't there, returning
`default : elem` based on the `Inhabited elem` instance.
These are provided by the `GetElem?` class, for which there is a default instance
generated from a `GetElem` class as long as `valid xs i` is always decidable.

Important instances include:

- `arr[i] : α` where `arr : Array α` and `i : Nat` or `i : USize`: does array
  indexing with no runtime bounds check and a proof side goal `i < arr.size`.
- `l[i] : α` where `l : List α` and `i : Nat`: index into a list, with proof
  side goal `i < l.length`.

```lean
GetElem?.mk.{u, v, w}
```

The syntax `arr[i]?` gets the `i`'th element of the collection `arr`,
if it is present (and wraps it in `some`), and otherwise returns `none`.

Conventions for notations in identifiers:

- The recommended spelling of `xs[i]?` in identifiers is `getElem?`.

The syntax `arr[i]!` gets the `i`'th element of the collection `arr`,
if it is present, and otherwise panics at runtime and returns the `default` term
from `Inhabited elem`.

Conventions for notations in identifiers:

- The recommended spelling of `xs[i]!` in identifiers is `getElem!`.

Lawful `GetElem?` instances (which extend `GetElem`) are those for which the potentially-failing
`GetElem?.getElem?` and `GetElem?.getElem!` operators succeed when the validity predicate is
satisfied, and fail when it is not.

```lean
LawfulGetElem.mk.{u, v, w}
```

`GetElem?.getElem?` succeeds when the validity predicate is satisfied and fails otherwise.

`GetElem?.getElem!` succeeds and fails when `GetElem.getElem?` succeeds and fails.
