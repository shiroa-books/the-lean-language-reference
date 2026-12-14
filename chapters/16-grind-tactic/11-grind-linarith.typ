#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.11. Linear Arithmetic Solver")

#metadata(none) <grind-linarith>

The `grind` tactic includes a linear arithmetic solver for arbitrary types, called `linarith`, that is used for types not supported by #cross-link("/chapters/16-grind-tactic/09-cutsat.typ")[`cutsat`]. Like the #cross-link("/chapters/16-grind-tactic/10-grind-ring.typ")[`ring`] solver, it can be used with any type that has instances of certain type classes. It self-configures depending on the availability of these type classes, so it is not necessary to provide all of them to use the solver; however, its capabilities are increased by the availability of more instances. This solver is useful for reasoning about the real numbers, ordered vector spaces, and other types that can't be embedded into `Int`.

The core functionality of `linarith` is a model-based solver for linear inequalities with integer coefficients. It can be disabled using the option `grind -linarith`.

Goals Decided by `linarith`

All of these examples rely on instances of the following ordering notation and `linarith` classes:

```lean
variable [LE α] [LT α] [Std.LawfulOrderLT α]  [Std.IsLinearOrder α]
variable [IntModule α] [OrderedAdd α]
```

Integer modules (`IntModule`) are types with zero, addition, negation, subtraction, and scalar multiplication by integers that satisfy the expected properties of these operations. Linear orders (`Std.IsLinearOrder`) are orders in which any pair of elements is ordered, and `OrderedAdd` states that adding a constant to both sides preserves orderings.

```lean
example {a b : α} : 2 • a + b ≥ b + a + a := by grind

example {a b : α} (h : a ≤ b) : 3 • a + b ≤ 4 • b := by grind

example {a b c : α} :
    a = b + c →
    2 • b ≤ c →
    2 • a ≤ 3 • c := by
  grind

example {a b c d e : α} :
    2 • a + b ≥ 0 →
    b ≥ 0 → c ≥ 0 → d ≥ 0 → e ≥ 0 →
    a ≥ 3 • c → c ≥ 6 • e → d - 5 • e ≥ 0 →
    a + b + 3 • c + d + 2 • e < 0 →
    False := by
  grind
```

Commutative Ring Goals Decided by `linarith`

For types that are commutative rings (that is, types in which the multiplication operator is commutative) with `CommRing` instances, `linarith` has more capabilities.

```lean
variable [LE R] [LT R] [Std.IsLinearOrder R] [Std.LawfulOrderLT R]
variable [CommRing R] [OrderedRing R]
```

The `CommRing R` instance allows `linarith` to perform basic normalization, such as identifying linear atoms `a * b` and `b * a`, and to account for scalar multiplication on both sides. The `OrderedRing R` instance allows the solver to support constants, because it has access to the fact that `(0 : R) < 1`.

```lean
example (a b : R) (h : a * b ≤ 1) : b * 3 • a + 1 ≤ 4 := by grind

example (a b c d e f : R) :
    2 • a + b ≥ 1 →
    b ≥ 0 → c ≥ 0 → d ≥ 0 → e • f ≥ 0 →
    a ≥ 3 • c →
    c ≥ 6 • e • f → d - f * e * 5 ≥ 0 →
    a + b + 3 • c + d + 2 • e • f < 0 →
    False := by
  grind
```

== Supporting `linarith` <grind-linarith-classes>

To add support for a new type to `linarith`, the first step is to implement `IntModule` if possible, or `NatModule` otherwise. Every `Ring` is already an `IntModule`, and every `Semiring` is already a `NatModule`, so implementing one of those instances is also sufficient. Next, one of the order classes (`Std.IsPreorder`, `Std.IsPartialOrder`, or `Std.IsLinearOrder`) should be implemented. Typically an `IsPreorder` instance is enough when the context already includes a contradiction, but an `IsLinearOrder` instance is required in order to prove linear inequality goals. Additional features are enabled by implementing `OrderedAdd`, which expresses that the additive structure in a module is compatible with the order, and `OrderedRing`, which improves support for constants.

A module over the natural numbers, i.e. a type with zero, addition, and scalar multiplication by natural numbers,
satisfying appropriate compatibilities.

Equivalently, an additive commutative monoid.

Use `IntModule` if the type has negation.

```lean
Lean.Grind.NatModule.mk.{u}
```

Scalar multiplication by natural numbers.

Scalar multiplication by zero is zero.

Scalar multiplication by a successor.

A module over the integers, i.e. a type with zero, addition, negation, subtraction, and scalar multiplication by integers,
satisfying appropriate compatibilities.

Equivalently, an additive commutative group.

```lean
Lean.Grind.IntModule.mk.{u}
```

Scalar multiplication by natural numbers.

Scalar multiplication by integers.

Scalar multiplication by zero is zero.

Scalar multiplication by one is the identity.

Scalar multiplication is distributive over addition in the integers.

Scalar multiplication by natural numbers is consistent with scalar multiplication by integers.

Addition is compatible with a preorder if `a ≤ b ↔ a + c ≤ b + c`.

```lean
Lean.Grind.OrderedAdd.mk.{u}
```

`a + c ≤ b + c` iff `a ≤ b`.

A ring which is also equipped with a preorder is considered a strict ordered ring if addition, negation,
and multiplication are compatible with the preorder, and `0 < 1`.

```lean
Lean.Grind.OrderedRing.mk.{u}
```

In a strict ordered semiring, we have `0 < 1`.

In a strict ordered semiring, we can multiply an inequality `a < b` on the left
by a positive element `0 < c` to obtain `c * a < c * b`.

In a strict ordered semiring, we can multiply an inequality `a < b` on the right
by a positive element `0 < c` to obtain `a * c < b * c`.
