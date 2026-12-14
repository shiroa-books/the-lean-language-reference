#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.3. Finite Natural Numbers")

#metadata(none) <fin>

For any natural number `n`, the `Fin n` is a type that contains all the natural numbers that are strictly less than `n`. In other words, `Fin n` has exactly `n` elements. It can be used to represent the valid indices into a list or array, or it can serve as a canonical `n`-element type.

Natural numbers less than some upper bound.

In particular, a `Fin n` is a natural number `i` with the constraint that `i < n`. It is the
canonical type with `n` elements.

```lean
Fin.mk
```

The number that is strictly less than `n`.

`Fin.val` is a coercion, so any `Fin n` can be used in a position where a `Nat` is expected.

The number `val` is strictly less than the bound `n`.

`Fin` is closely related to `UInt8`, `UInt16`, `UInt32`, `UInt64`, and `USize`, which also represent finite non-negative integral types. However, these types are backed by bitvectors rather than by natural numbers, and they have fixed bounds. `Fin` is comparatively more flexible, but also less convenient for low-level reasoning. In particular, using bitvectors rather than proofs that a number is less than some power of two avoids needing to take care to avoid evaluating the concrete bound.

== Run-Time Characteristics

Because `Fin n` is a structure in which only a single field is not a proof, it is a #cross-link("/chapters/04-type-system/04-inductive-types.typ")[trivial wrapper]. This means that it is represented identically to the underlying natural number in compiled code.

== Coercions and Literals

There is a coercion from `Fin n` to `Nat` that discards the proof that the number is less than the bound. In particular, this coercion is precisely the projection `Fin.val`. One consequence of this is that uses of `Fin.val` are displayed as coercions rather than explicit projections in proof states.

Coercing from `Fin` to `Nat`

A `Fin n` can be used where a `Nat` is expected:

```lean
#eval let one : Fin 3 := ⟨1, by omega⟩; (one : Nat)
```

#lean-output("info")[
```text
1
```
]

Uses of `Fin.val` show up as coercions in proof states:

```
n : Nat
i : Fin n
⊢ ↑i < n
```

Natural number literals may be used for `Fin` types, implemented as usual via an `OfNat` instance. The `OfNat` instance for `Fin n` requires that the upper bound `n` is not zero, but does not check that the literal is less than `n`. If the literal is larger than the type can represent, the remainder when dividing it by `n` is used.

Numeric Literals for `Fin`

If `n > 0`, then natural number literals can be used for `Fin n`:

```lean
example : Fin 5 := 3
example : Fin 20 := 19
```

When the literal is greater than or equal to `n`, the remainder when dividing by `n` is used:

```lean
#eval (5 : Fin 3)
```

#lean-output("info")[
```text
2
```
]

```lean
#eval ([0, 1, 2, 3, 4, 5, 6] : List (Fin 3))
```

#lean-output("info")[
```text
[0, 1, 2, 0, 1, 2, 0]
```
]

If Lean can't synthesize an instance of `NeZero n`, then there is no `OfNat (Fin n)` instance:

```lean
example : Fin 0 := 0
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  OfNat (Fin 0) 0
numerals are polymorphic in Lean, but the numeral `0` cannot be used in a context where the expected type is
  Fin 0
due to the absence of the instance above

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

```lean
example (k : Nat) : Fin k := 0
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  OfNat (Fin k) 0
numerals are polymorphic in Lean, but the numeral `0` cannot be used in a context where the expected type is
  Fin k
due to the absence of the instance above

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

== API Reference

=== Construction

The greatest value of `Fin (n+1)`, namely `n`.

Examples:

- `Fin.last 4 = (4 : Fin 5)`
- `(Fin.last 0).val = (0 : Nat)`

The successor, with an increased bound.

This differs from adding `1`, which instead wraps around.

Examples:

- `(2 : Fin 3).succ = (3 : Fin 4)`
- `(2 : Fin 3) + 1 = (0 : Fin 3)`

The predecessor of a non-zero element of `Fin (n+1)`, with the bound decreased.

Examples:

- `(4 : Fin 8).pred (by decide) = (3 : Fin 7)`
- `(1 : Fin 2).pred (by decide) = (0 : Fin 1)`

=== Arithmetic

Typically, arithmetic operations on `Fin` should be accessed using Lean's overloaded arithmetic notation, particularly via the instances `Add (Fin n)`, `Sub (Fin n)`, `Mul (Fin n)`, `Div (Fin n)`,  and `Mod (Fin n)`. Heterogeneous operators such as `Fin.natAdd` do not have corresponding heterogeneous instances (e.g. `HAdd`) to avoid confusing type inference behavior.

Addition modulo `n`, usually invoked via the `+` operator.

Examples:

- `(2 : Fin 8) + (2 : Fin 8) = (4 : Fin 8)`
- `(2 : Fin 3) + (2 : Fin 3) = (1 : Fin 3)`

Adds a natural number to a `Fin`, increasing the bound.

This is a generalization of `Fin.succ`.

`Fin.addNat` is a version of this function that takes its `Nat` parameter second.

Examples:

- `Fin.natAdd 3 (5 : Fin 8) = (8 : Fin 11)`
- `Fin.natAdd 1 (0 : Fin 8) = (1 : Fin 9)`
- `Fin.natAdd 1 (2 : Fin 8) = (3 : Fin 9)`

Adds a natural number to a `Fin`, increasing the bound.

This is a generalization of `Fin.succ`.

`Fin.natAdd` is a version of this function that takes its `Nat` parameter first.

Examples:

- `Fin.addNat (5 : Fin 8) 3 = (8 : Fin 11)`
- `Fin.addNat (0 : Fin 8) 1 = (1 : Fin 9)`
- `Fin.addNat (1 : Fin 8) 2 = (3 : Fin 10)`

Multiplication modulo `n`, usually invoked via the `*` operator.

Examples:

- `(2 : Fin 10) * (2 : Fin 10) = (4 : Fin 10)`
- `(2 : Fin 10) * (7 : Fin 10) = (4 : Fin 10)`
- `(3 : Fin 10) * (7 : Fin 10) = (1 : Fin 10)`

Subtraction modulo `n`, usually invoked via the `-` operator.

Examples:

- `(5 : Fin 11) - (3 : Fin 11) = (2 : Fin 11)`
- `(3 : Fin 11) - (5 : Fin 11) = (9 : Fin 11)`

Subtraction of a natural number from a `Fin`, with the bound narrowed.

This is a generalization of `Fin.pred`. It is guaranteed to not underflow or wrap around.

Examples:

- `(5 : Fin 9).subNat 2 (by decide) = (3 : Fin 7)`
- `(5 : Fin 9).subNat 0 (by decide) = (5 : Fin 9)`
- `(3 : Fin 9).subNat 3 (by decide) = (0 : Fin 6)`

Division of bounded numbers, usually invoked via the `/` operator.

The resulting value is that computed by the `/` operator on `Nat`. In particular, the result of
division by `0` is `0`.

Examples:

- `(5 : Fin 10) / (2 : Fin 10) = (2 : Fin 10)`
- `(5 : Fin 10) / (0 : Fin 10) = (0 : Fin 10)`
- `(5 : Fin 10) / (7 : Fin 10) = (0 : Fin 10)`

Modulus of bounded numbers, usually invoked via the `%` operator.

The resulting value is that computed by the `%` operator on `Nat`.

Modulus of bounded numbers with respect to a `Nat`.

The resulting value is that computed by the `%` operator on `Nat`.

Logarithm base 2 for bounded numbers.

The resulting value is the same as that computed by `Nat.log2`. In particular, the result for `0` is
`0`.

Examples:

- `(8 : Fin 10).log2 = (3 : Fin 10)`
- `(7 : Fin 10).log2 = (2 : Fin 10)`
- `(4 : Fin 10).log2 = (2 : Fin 10)`
- `(3 : Fin 10).log2 = (1 : Fin 10)`
- `(1 : Fin 10).log2 = (0 : Fin 10)`
- `(0 : Fin 10).log2 = (0 : Fin 10)`

=== Bitwise Operations

Typically, bitwise operations on `Fin` should be accessed using Lean's overloaded bitwise operators, particularly via the instances `ShiftLeft (Fin n)`, `ShiftRight (Fin n)`, `AndOp (Fin n)`, `OrOp (Fin n)`, `XorOp (Fin n)`

Bitwise left shift of bounded numbers, with wraparound on overflow.

Examples:

- `(1 : Fin 10) <<< (1 : Fin 10) = (2 : Fin 10)`
- `(1 : Fin 10) <<< (3 : Fin 10) = (8 : Fin 10)`
- `(1 : Fin 10) <<< (4 : Fin 10) = (6 : Fin 10)`

Bitwise right shift of bounded numbers.

This operator corresponds to logical rather than arithmetic bit shifting. The new bits are always
`0`.

Examples:

- `(15 : Fin 16) >>> (1 : Fin 16) = (7 : Fin 16)`
- `(15 : Fin 16) >>> (2 : Fin 16) = (3 : Fin 16)`
- `(15 : Fin 17) >>> (2 : Fin 17) = (3 : Fin 17)`

Bitwise and.

Bitwise or.

Bitwise xor (“exclusive or”).

=== Conversions

Extracts the underlying `Nat` value.

This function is a synonym for `Fin.val`, which is the simp normal form. `Fin.val` is also a
coercion, so values of type `Fin n` are automatically converted to `Nat`s as needed.

Returns `a` modulo `n` as a `Fin n`.

The assumption `NeZero n` ensures that `Fin n` is nonempty.

Uses a proof that two bounds are equal to allow a value bounded by one to be used with the other.

In other words, when `eq : n = m`, `Fin.cast eq i` converts `i : Fin n` into a `Fin m`.

Replaces the bound with another that is suitable for the value.

The proof embedded in `i` can be used to cast to a larger bound even if the concrete value is not
known.

Examples:

```lean
example : Fin 12 := (7 : Fin 10).castLT (by decide : 7 < 12)
```

```lean
example (i : Fin 10) : Fin 12 :=
  i.castLT <| by
    cases i; simp; omega
```

Coarsens a bound to one at least as large.

See also `Fin.castAdd` for a version that represents the larger bound with addition rather than an
explicit inequality proof.

Coarsens a bound to one at least as large.

See also `Fin.natAdd` and `Fin.addNat` for addition functions that increase the bound, and
`Fin.castLE` for a version that uses an explicit inequality proof.

Coarsens a bound by one.

Replaces a value with its difference from the largest value in the type.

Considering the values of `Fin n` as a sequence `0`, `1`, …, `n-2`, `n-1`, `Fin.rev` finds the
corresponding element of the reversed sequence. In other words, it maps `0` to `n-1`, `1` to `n-2`,
..., and `n-1` to `0`.

Examples:

- `(5 : Fin 6).rev = (0 : Fin 6)`
- `(0 : Fin 6).rev = (5 : Fin 6)`
- `(2 : Fin 5).rev = (2 : Fin 5)`

The type `Fin 0` is uninhabited, so it can be used to derive any result whatsoever.

This is similar to `Empty.elim`. It can be thought of as a compiler-checked assertion that a code
path is unreachable, or a logical contradiction from which `False` and thus anything else could be
derived.

=== Iteration

Combine all the values that can be represented by `Fin n` with an initial value, starting at `n - 1`
and nesting to the right.

Example:

- `Fin.foldr 3 (·.val + ·) (0 : Nat) = (0 : Fin 3).val + ((1 : Fin 3).val + ((2 : Fin 3).val + 0))`

Folds a monadic function over `Fin n` from right to left, starting with `n-1`.

It is the sequence of steps:

```
Fin.foldrM n f xₙ = do
  let xₙ₋₁ ← f (n-1) xₙ
  let xₙ₋₂ ← f (n-2) xₙ₋₁
  ...
  let x₀ ← f 0 x₁
  pure x₀
```

Combine all the values that can be represented by `Fin n` with an initial value, starting at `0` and
nesting to the left.

Example:

- `Fin.foldl 3 (· + ·.val) (0 : Nat) = ((0 + (0 : Fin 3).val) + (1 : Fin 3).val) + (2 : Fin 3).val`

Folds a monadic function over all the values in `Fin n` from left to right, starting with `0`.

It is the sequence of steps:

```
Fin.foldlM n f x₀ = do
  let x₁ ← f x₀ 0
  let x₂ ← f x₁ 1
  ...
  let xₙ ← f xₙ₋₁ (n-1)
  pure xₙ
```

Applies an index-dependent function to all the values less than the given bound `n`, starting at
`0` with an accumulator.

Concretely, `Fin.hIterate P init f` is equal to

```
init |> f 0 |> f 1 |> ... |> f (n-1)
```

Theorems about `Fin.hIterate` can be proven using the general theorem `Fin.hIterate_elim` or other more
specialized theorems.

`Fin.hIterateFrom` is a variant that takes a custom starting value instead of `0`.

Applies an index-dependent function `f` to all of the values in `[i:n]`, starting at `i` with an
initial accumulator `a`.

Concretely, `Fin.hIterateFrom P f i a` is equal to

```
a |> f i |> f (i + 1) |> ... |> f (n - 1)
```

Theorems about `Fin.hIterateFrom` can be proven using the general theorem `Fin.hIterateFrom_elim` or
other more specialized theorems.

`Fin.hIterate` is a variant that always starts at `0`.

=== Reasoning

Proves a statement by induction on the underlying `Nat` value in a `Fin (n + 1)`.

For the induction:

- `zero` is the base case, demonstrating `motive 0`.
- `succ` is the inductive step, assuming the motive for `i : Fin n` (lifted to `Fin (n + 1)` with
  `Fin.castSucc`) and demonstrating it for `i.succ`.

`Fin.inductionOn` is a version of this induction principle that takes the `Fin` as its first
parameter, `Fin.cases` is the corresponding case analysis operator, and `Fin.reverseInduction` is a
version that starts at the greatest value instead of `0`.

Proves a statement by induction on the underlying `Nat` value in a `Fin (n + 1)`.

For the induction:

- `zero` is the base case, demonstrating `motive 0`.
- `succ` is the inductive step, assuming the motive for `i : Fin n` (lifted to `Fin (n + 1)` with
  `Fin.castSucc`) and demonstrating it for `i.succ`.

`Fin.induction` is a version of this induction principle that takes the `Fin` as its last
parameter.

Proves a statement by reverse induction on the underlying `Nat` value in a `Fin (n + 1)`.

For the induction:

- `last` is the base case, demonstrating `motive (Fin.last n)`.
- `cast` is the inductive step, assuming the motive for `(j : Fin n).succ` and demonstrating it for
  the predecessor `j.castSucc`.

`Fin.induction` is the non-reverse induction principle.

Proves a statement by cases on the underlying `Nat` value in a `Fin (n + 1)`.

The two cases are:

- `zero`, used when the value is of the form `(0 : Fin (n + 1))`
- `succ`, used when the value is of the form `(j : Fin n).succ`

The corresponding induction principle is `Fin.induction`.

Proves a statement by cases on the underlying `Nat` value in a `Fin (n + 1)`, checking whether the
value is the greatest representable or a predecessor of some other.

The two cases are:

- `last`, used when the value is `Fin.last n`
- `cast`, used when the value is of the form `(j : Fin n).succ`

The corresponding induction principle is `Fin.reverseInduction`.

A case analysis operator for `i : Fin (m + n)` that separately handles the cases where `i < m` and
where `m ≤ i < m + n`.

The first case, where `i < m`, is handled by `left`. In this case, `i` can be represented as
`Fin.castAdd n (j : Fin m)`.

The second case, where `m ≤ i < m + n`, is handled by `right`. In this case, `i` can be represented
as `Fin.natAdd m (j : Fin n)`.

An induction principle for `Fin` that considers a given `i : Fin n` as given by a sequence of `i`
applications of `Fin.succ`.

The cases in the induction are:

- `zero` demonstrates the motive for `(0 : Fin (n + 1))` for all bounds `n`
- `succ` demonstrates the motive for `Fin.succ` applied to an arbitrary `Fin` for an arbitrary
  bound `n`

Unlike `Fin.induction`, the motive quantifies over the bound, and the bound varies at each inductive
step. `Fin.succRecOn` is a version of this induction principle that takes the `Fin` argument first.

An induction principle for `Fin` that considers a given `i : Fin n` as given by a sequence of `i`
applications of `Fin.succ`.

The cases in the induction are:

- `zero` demonstrates the motive for `(0 : Fin (n + 1))` for all bounds `n`
- `succ` demonstrates the motive for `Fin.succ` applied to an arbitrary `Fin` for an arbitrary
  bound `n`

Unlike `Fin.induction`, the motive quantifies over the bound, and the bound varies at each inductive
step. `Fin.succRec` is a version of this induction principle that takes the `Fin` argument last.
