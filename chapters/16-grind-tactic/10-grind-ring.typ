#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.10. Algebraic Solver (Commutative Rings, Fields)")

#metadata(none) <grind-ring>

The `ring` solver in `grind` is inspired by Gröbner basis computation procedures and term rewriting completion. It views multivariate polynomials as rewriting rules. For example, the polynomial equality `x * y + x - 2 = 0` is treated as a rewriting rule `x * y ↦ -x + 2`. It uses superposition to ensure the rewriting system is confluent.

The following examples demonstrate goals that can be decided by the `ring` solver. In these examples, the `Lean` and `Lean.Grind` namespaces are open:

```lean
open Lean Grind
```

Commutative Rings

```lean
example [CommRing α] (x : α) : (x + 1) * (x - 1) = x ^ 2 - 1 := by
  grind
```

Ring Characteristics

The solver “knows” that `16*16 = 0` because the #link("https://en.wikipedia.org/wiki/Characteristic_%28algebra%29")[ring characteristic] (that is, the minimum number of copies of the multiplicative identity that sum to the additive identity) is `256`, which is provided by the `IsCharP` instance.

```lean
example [CommRing α] [IsCharP α 256] (x : α) :
    (x + 16)*(x - 16) = x^2 := by
  grind
```

Standard Library Types

Types in the standard library are supported by the solver out of the box. `UInt8` is a commutative ring with characteristic `256`, and thus has instances of `CommRing UInt8` and `IsCharP UInt8 256`.

```lean
example (x : UInt8) : (x + 16) * (x - 16) = x ^ 2 := by
  grind
```

More Commutative Ring Proofs

The axioms of a commutative ring are sufficient to prove these statements.

```lean
example [CommRing α] (a b c : α) :
    a + b + c = 3 →
    a ^ 2 + b ^ 2 + c ^ 2 = 5 →
    a ^ 3 + b ^ 3 + c ^ 3 = 7 →
    a ^ 4 + b ^ 4 = 9 - c ^ 4 := by
  grind
```

```lean
example [CommRing α] (x y : α) :
    x ^ 2 * y = 1 →
    x * y ^ 2 = y →
    y * x = 1 := by
  grind
```

Characteristic Zero

`ring` proves that `a + 1 = 2 + a` is unsatisfiable because the characteristic is known to be 0.

```lean
example [CommRing α] [IsCharP α 0] (a : α) :
    a + 1 = 2 + a → False := by
  grind
```

Inferred Characteristic

Even when the characteristic is not initially known, when `grind` discovers that `n = 0` for some numeral `n`, it makes inferences about the characteristic:

```lean
example [CommRing α] (a b c : α)
    (h₁ : a + 6 = a) (h₂ : c = c + 9) (h : b + 3*c = 0) :
    27*a + b = 0 := by
  grind
```

== Solver Type Classes <grind-ring-classes>

Users can enable the `ring` solver for their own types by providing instances of the following type classes, all in the `Lean.Grind` namespace:

- `Semiring`
- `Ring`
- `CommSemiring`
- `CommRing`
- `IsCharP`
- `AddRightCancel`
- `NoNatZeroDivisors`
- `Field`

The algebraic solvers will self-configure depending on the availability of these instances, so not all need to be provided. The capabilities of the algebraic solvers will, of course, degrade when some are not available.

The Lean standard library contains the applicable instances for the types defined in the standard library. By providing these instances, other libraries can also enable `grind`'s `ring` solver. For example, the Mathlib `CommRing` type class implements `Lean.Grind.CommRing` to ensure the `ring` solver works out-of-the-box.

=== Algebraic Structures

To enable the algebraic solver, a type should have an instance of the most specific possible algebraic structure that the solver supports. In order of increasing specificity, that is `Semiring`, `Ring`, `CommSemiring`, `CommRing`, and `Field`.

A semiring, i.e. a type equipped with addition, multiplication, and a map from the natural numbers,
satisfying appropriate compatibilities.

Use `Ring` instead if the type also has negation,
`CommSemiring` if the multiplication is commutative,
or `CommRing` if the type has negation and multiplication is commutative.

```lean
Lean.Grind.Semiring.mk.{u}
```

In every semiring there is a canonical map from the natural numbers to the semiring,
providing the values of `0` and `1`. Note that this function need not be injective.

Natural number numerals in the semiring.
The field `ofNat_eq_natCast` ensures that these are (propositionally) equal to the values of `natCast`.

Scalar multiplication by natural numbers.

Exponentiation by a natural number.

Zero is the right identity for addition.

Addition is commutative.

Addition is associative.

Multiplication is associative.

One is the right identity for multiplication.

One is the left identity for multiplication.

Left distributivity of multiplication over addition.

Right distributivity of multiplication over addition.

Zero is right absorbing for multiplication.

Zero is left absorbing for multiplication.

The zeroth power of any element is one.

The successor power law for exponentiation.

Numerals are consistently defined with respect to addition.

Numerals are consistently defined with respect to the canonical map from natural numbers.

Multiplying by a numeral is consistently defined with respect to the canonical map from natural
numbers.

A commutative semiring, i.e. a semiring with commutative multiplication.

Use `CommRing` if the type has negation.

```lean
Lean.Grind.CommSemiring.mk.{u}
```

Multiplication is commutative.

A ring, i.e. a type equipped with addition, negation, multiplication, and a map from the integers,
satisfying appropriate compatibilities.

Use `CommRing` if the multiplication is commutative.

```lean
Lean.Grind.Ring.mk.{u}
```

In every ring there is a canonical map from the integers to the ring.

Scalar multiplication by integers.

Negation is the left inverse of addition.

Subtraction is addition of the negative.

Scalar multiplication by the negation of an integer is the negation of scalar multiplication by that integer.

Scalar multiplication by natural numbers is consistent with scalar multiplication by integers.

The canonical map from the integers is consistent with the canonical map from the natural numbers.

The canonical map from the integers is consistent with negation.

A commutative ring, i.e. a ring with commutative multiplication.

```lean
Lean.Grind.CommRing.mk.{u}
```

Multiplication is commutative.

==== Fields <grind-ring-field>

The `ring` solver also has support for `Field`s. If a `Field` instance is available, the solver preprocesses the term `a / b` into `a * b⁻¹`. It also rewrites every disequality `p ≠ 0` as the equality `p * p⁻¹ = 1`.

Fields and `grind`

This example requires its `Field` instance:

```lean
example [Field α] (a : α) :
    a ^ 2 = 0 →
    a = 0 := by
  grind
```

A field is a commutative ring with inverses for all non-zero elements.

```lean
Lean.Grind.Field.mk.{u}
```

An exponentiation operator.

Division is multiplication by the inverse.

Zero is not equal to one: fields are non trivial.

The inverse of zero is zero. This is a "junk value" convention.

The inverse of a non-zero element is a right inverse.

The zeroth power of any element is one.

The (n+1)-st power of any element is the element multiplied by the n-th power.

Raising to a negative power is the inverse of raising to the positive power.

=== Ring Characteristics

A ring `α` has characteristic `p` if `OfNat.ofNat x = 0` iff `x % p = 0`.

Note that for `p = 0`, we have `x % p = x`, so this says that `OfNat.ofNat` is injective from `Nat` to `α`.

In the case of a semiring, we take the stronger condition that
`OfNat.ofNat x = OfNat.ofNat y` iff `x % p = y % p`.

```lean
Lean.Grind.IsCharP.mk.{u}
```

Two numerals in a semiring are equal iff they are congruent module `p` in the natural numbers.

=== Natural Number Zero Divisors <nonatzerodivisors>

The class `NoNatZeroDivisors` is used to control coefficient growth. For example, the polynomial `2 * x * y + 4 * z = 0` is simplified to `x * y + 2 * z = 0`. It also used when processing disequalities.

Using `NoNatZeroDivisors`

In this example, `grind` relies on the `NoNatZeroDivisors` instance to simplify the goal:

```lean
example [CommRing α] [NoNatZeroDivisors α] (a b : α) :
    2 * a + 2 * b = 0 →
    b ≠ -a → False := by
  grind
```

Without it, the proof fails:

```lean
example [CommRing α] (a b : α) :
    2 * a + 2 * b = 0 →
    b ≠ -a → False := by
  grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
α : Type u_1
inst : CommRing α
a b : α
h : 2 * a + 2 * b = 0
h_1 : ¬b = -a
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
  [eqc] Equivalence classes
  [ring] Ring `α`
```
]

We say a module has no natural number zero divisors if
`k ≠ 0` and `k * a = k * b` implies `a = b` (here `k` is a natural number and `a` and `b` are element of the module).

For a module over the integers this is equivalent to
`k ≠ 0` and `k * a = 0` implies `a = 0`.
(See the alternative constructor `NoNatZeroDivisors.mk'`,
and the theorem `eq_zero_of_mul_eq_zero`.)

```lean
Lean.Grind.NoNatZeroDivisors.mk.{u}
```

If `k * a ≠ k * b` then `k ≠ 0` or `a ≠ b`.

Alternative constructor for `NoNatZeroDivisors` when we have an `IntModule`.

The `ring` module also performs case-analysis for terms `a⁻¹` on whether `a` is zero or not. In the following example, if `2*a` is zero, then `a` is also zero since we have `NoNatZeroDivisors α`, and all terms are zero and the equality hold. Otherwise, `ring` adds the equalities `a*a⁻¹ = 1` and `2*a*(2*a)⁻¹ = 1`, and closes the goal.

```lean
example [Field α] [NoNatZeroDivisors α] (a : α) :
    1 / a + 1 / (2 * a) = 3 / (2 * a) := by
  grind
```

Without `NoNatZeroDivisors`, `grind` will perform case splits on numerals being zero as needed:

```lean
example [Field α] (a : α) : (2 * a)⁻¹ = a⁻¹ / 2 := by grind
```

In the following example, `ring` does not need to perform any case split because the goal contains the disequalities `y ≠ 0` and `w ≠ 0`.

```lean
example [Field α] {x y z w : α} :
    x / y = z / w →
    y ≠ 0 → w ≠ 0 →
    x * w = z * y := by
  grind (branches := 0)
```

You can disable the `ring` solver using the option `grind -ring`.

```lean
example [CommRing α] (x y : α) :
    x ^ 2 * y = 1 →
    x * y ^ 2 = y →
    y * x = 1 := by
  grind +verbose -ring
```

#lean-output("error")[
```text
`grind` failed
case grind
α : Type u_1
inst : CommRing α
x y : α
h : x ^ 2 * y = 1
h_1 : x * y ^ 2 = y
h_2 : ¬y * x = 1
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
  [eqc] Equivalence classes
  [ematch] E-matching patterns
  [linarith] Linarith assignment for `α`
```
]

==== Right-Cancellative Addition <addrightcancel>

The `ring` solver automatically embeds `CommSemiring`s into a `CommRing` envelope (using the construction `Lean.Grind.Ring.OfSemiring.Q`). However, the embedding is injective only when the `CommSemiring` implements the type class `AddRightCancel`. `Nat` is an example of  a commutative semiring that implements `AddRightCancel`.

```lean
example (x y : Nat) :
    x ^ 2 * y = 1 →
    x * y ^ 2 = y →
    y * x = 1 := by
  grind
```

A type where addition is right-cancellative, i.e. `a + c = b + c` implies `a = b`.

```lean
Lean.Grind.AddRightCancel.mk.{u}
```

Addition is right-cancellative.

== Resource Limits

Gröbner basis computation can be very expensive. You can limit the number of steps performed by the `ring` solver using the option `grind (ringSteps := <num>)`

Limiting `ring` Steps

This example cannot be solved by performing at most 100 steps:

```lean
example [CommRing α] [IsCharP α 0] (d t c : α) (d_inv PSO3_inv : α) :
    d ^ 2 * (d + t - d * t - 2) * (d + t + d * t) = 0 →
    -d ^ 4 * (d + t - d * t - 2) *
      (2 * d + 2 * d * t - 4 * d * t ^ 2 + 2 * d * t^4 +
      2 * d^2 * t^4 - c * (d + t + d * t)) = 0 →
    d * d_inv = 1 →
    (d + t - d * t - 2) * PSO3_inv = 1 →
    t^2 = t + 1 := by
  grind +verbose (ringSteps := 100)
```

#lean-output("error")[
```text
`grind` failed
case grind
α : Type u_1
inst : CommRing α
inst_1 : IsCharP α 0
d t c d_inv PSO3_inv : α
h : d ^ 2 * (d + t - d * t - 2) * (d + t + d * t) = 0
h_1 : -d ^ 4 * (d + t - d * t - 2) *
    (2 * d + 2 * d * t - 4 * d * t ^ 2 + 2 * d * t ^ 4 + 2 * d ^ 2 * t ^ 4 - c * (d + t + d * t)) =
  0
h_2 : d * d_inv = 1
h_3 : (d + t - d * t - 2) * PSO3_inv = 1
h_4 : ¬t ^ 2 = t + 1
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
  [eqc] Equivalence classes
  [ematch] E-matching patterns
  [ring] Ring `α`
  [limits] Thresholds reached
```
]

The `ring` solver propagates equalities back to the `grind` core by normalizing terms using the computed Gröbner basis. In the following example, the equations `x ^ 2 * y = 1` and `x * y ^ 2 = y` imply the equalities `x = 1` and `y = 1`. Thus, the terms `x * y` and `1` are equal, and consequently `some (x * y) = some 1` by congruence.

```lean
example (x y : Int) :
    x ^ 2 * y = 1 →
    x * y ^ 2 = y →
    some (y * x) = some 1 := by
  grind
```
