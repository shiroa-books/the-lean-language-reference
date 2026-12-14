#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.9. Linear Integer Arithmetic")

#metadata(none) <cutsat>

The linear integer arithmetic solver implements a model-based decision procedure for linear integer arithmetic. The solver can process four categories of linear polynomial constraints (where `p` is a #link("https://en.wikipedia.org/wiki/Degree_of_a_polynomial")[linear polynomial]):

/ Equality: `p = 0`
/ Divisibility: `d ∣ p`
/ Inequality: `p ≤ 0`
/ Disequality: `p ≠ 0`

It is complete for linear integer arithmetic, and it additionally supports `Nat`, `Fin`, `BitVec`, `UInt8`–`UInt64`, `USize`, `Int8`–`Int64`, and `ISize` by rewriting them to integers. While this mechanism is not directly extensible, #cross-link("/chapters/16-grind-tactic/15-grind-hom.typ")[homomorphism rules] can be used to map additional types to a supported domain.

Nonlinear terms (e.g. `x * x`) are allowed, and are represented as variables. The solver is additionally capable of propagating information back to the metaphorical `grind` whiteboard, which can trigger further progress from the other subsystems. By default, it is enabled; it can be disabled using the flag `-lia`

Examples of Linear Integer Arithmetic

All of these statements can be proved using the linear integer arithmetic solver. In the first example, the left-hand side must be a multiple of 2, and thus cannot be 5:

```lean
example {x y : Int} : 2 * x + 4 * y ≠ 5 := by
  grind
```

The solver supports mixing equalities and inequalities:

```lean
example {x y : Int} :
    2 * x + 3 * y = 0 →
    1 ≤ x →
    y < 1 := by
  grind
```

It also supports linear divisibility constraints:

```lean
example (a b : Int) :
    2 ∣ a + 1 →
    2 ∣ b + a →
    ¬ 2 ∣ b + 2 * a := by
  grind
```

Without `lia`, `grind` cannot prove the statement:

```lean
example (a b : Int) :
    2 ∣ a + 1 →
    2 ∣ b + a →
    ¬ 2 ∣ b + 2 * a := by
  grind +verbose -lia
```

#lean-output("error")[
```text
`grind` failed
case grind
a b : Int
h : 2 ∣ a + 1
h_1 : 2 ∣ a + b
h_2 : 2 ∣ 2 * a + b
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [ematch] E-matching patterns
  [linarith] Linarith assignment for `Int`
```
]

== Rational Solutions <cutsat-qlia>

The solver is complete for linear integer arithmetic. However, the search can become vast with very few constraints, but the solver was not designed to perform massive case-analysis. The `qlia` option to `grind` reduces the search space by instructing the solver to accept rational solutions. With this option, the solver is likely to be faster, but it is incomplete.

Rational Solutions

The following example has a rational solution, but does not have integer solutions:

```lean
example {x y : Int} :
    27 ≤ 13 * x + 11 * y →
    13 * x + 11 * y ≤ 30 →
    -10 ≤ 9 * x - 7 * y →
    9 * x - 7 * y > 4 := by
  grind
```

Because it uses the rational solution, `grind` fails to refute the negation of the goal when `+qlia` is specified:

```lean
example {x y : Int} :
    27 ≤ 13 * x + 11 * y →
    13 * x + 11 * y ≤ 30 →
    -10 ≤ 9 * x - 7 * y →
    9 * x - 7 * y > 4 := by
  grind +verbose +qlia
```

#lean-output("error")[
```text
`grind` failed
case grind
x y : Int
h : -13 * x + -11 * y + 27 ≤ 0
h_1 : 13 * x + 11 * y + -30 ≤ 0
h_2 : -9 * x + 7 * y + -10 ≤ 0
h_3 : 9 * x + -7 * y + -4 ≤ 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [cutsat] Assignment satisfying linear constraints
    [assign] x := 62/117
    [assign] y := 2
```
]

The rational model constructed by the solver is in the section `Assignment satisfying linear constraints` in the goal diagnostics.

== Nonlinear Constraints

The solver currently does support nonlinear constraints, and treats nonlinear terms such as `x * x` as variables.

Nonlinear Terms

The linear integer arithmetic solver fails to prove this theorem:

```lean
example (x : Int) : x * x ≥ 0 := by
  grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
x : Int
h : x * x + 1 ≤ 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [ematch] E-matching patterns
  [cutsat] Assignment satisfying linear constraints
```
]

From the perspective of the linear integer arithmetic solver, it is equivalent to:

```lean
example {y : Int} (x : Int) : y ≥ 0 := by
  grind
```

#lean-output("error")[
```text
`grind` failed
case grind
x : Int
h : x * x + 1 ≤ 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [ematch] E-matching patterns
  [cutsat] Assignment satisfying linear constraints
```
]

This can be seen by setting the option `trace.grind.lia.assert` to `true`, which traces all constraints processed by the solver.

```lean
example (x : Int) : x*x ≥ 0 := by
  set_option trace.grind.lia.assert true in
  grind
```

#lean-output("info")[
```text
[grind.lia.assert] -1*「x ^ 2 + 1」 + 「x ^ 2」 + 1 = 0
[grind.lia.assert] 「x ^ 2」 + 1 ≤ 0
```
]

The term `x ^ 2` is “quoted” in `「x ^ 2」 + 1 ≤ 0` to indicate that `x ^ 2` is treated as a variable.

== Division and Modulus

The solver supports linear division and modulo operations.

Linear Division and Modulo

```lean
example (x y : Int) :
    x = y / 2 →
    y % 2 = 0 →
    y - 2 * x = 0 := by
  grind
```

== Algebraic Processing

The solver normalizes commutative (semi)ring expressions.

Commutative (Semi)ring Normalization

Commutative ring normalization allows this goal to be solved:

```lean
example (a b : Nat)
    (h₁ : a + 1 ≠ a * b * a)
    (h₂ : a * a * b ≤ a + 1) :
    b * a ^ 2 < a + 1 := by
  grind
```

== Propagating Information <cutsat-mbtc>

The solver also implements _model-based theory combination_, which is a mechanism for propagating equalities back to the metaphorical shared whiteboard. These additional equalities may in turn trigger new congruences. Model-based theory combination increases the size of the search space; it can be disabled using the option `grind -mbtc`.

Propagating Equalities

In the example above, the linear inequalities and disequalities imply `y = 0`:

```lean
example (f : Int → Int) (x y : Int) :
    f x = 0 →
    0 ≤ y → y ≤ 1 → y ≠ 1 →
    f (x + y) = 0 := by
  grind
```

Consequently `x = x + y`, so `f x = f (x + y)` by congruence. Without model-based theory combination, the proof gets stuck:

```lean
example (f : Int → Int) (x y : Int) :
    f x = 0 →
    0 ≤ y → y ≤ 1 → y ≠ 1 →
    f (x + y) = 0 := by
  grind +verbose -mbtc
```

#lean-output("error")[
```text
`grind` failed
case grind
f : Int → Int
x y : Int
h : f x = 0
h_1 : -1 * y ≤ 0
h_2 : y + -1 ≤ 0
h_3 : ¬y = 1
h_4 : ¬f (x + y) = 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
  [eqc] Equivalence classes
  [cutsat] Assignment satisfying linear constraints
  [ring] Ring `Int`
```
]

== Other Types <cutsat-toint>

The LIA solver can also process linear constraints that contain `Nat`, `Fin`, `BitVec`, `UInt8`–`UInt64`, `USize`, `Int8`–`Int64`, and `ISize`. Internally, it converts them into integer constraints using #cross-link("/chapters/16-grind-tactic/15-grind-hom.typ")[homomorphism rewrites].

Natural Numbers as Linear Integer Arithmetic

```lean
example (x y z : Nat) :
    x < y + z →
    y + 1 < z →
    z + x < 3 * z := by
  grind
```

Embedding Fixed-Size Types Into Integer Arithmetic

These examples embed fixed-size types into integer arithmetic.

```lean
example (a b c : Fin 11) : a ≤ 2 → b ≤ 3 → c = a + b → c ≤ 5 := by
  grind

example (a : Fin 2) : a ≠ 0 → a ≠ 1 → False := by
  grind

example (a b c : UInt64) : a ≤ 2 → b ≤ 3 → c - a - b = 0 → c ≤ 5 := by
  grind
```

== Implementation Notes

The implementation of the linear integer arithmetic solver is inspired by Section 4 of . Compared to the paper, it includes several enhancements and modifications such as:

- extended constraint support (equality and disequality),
- an optimized encoding of the `Cooper-Left` rule using a “big”-disjunction instead of fresh variables, and
- decision variable tracking for case splits (disequalities, `Cooper-Left`, `Cooper-Right`).

The solver procedure builds a model (that is, an assignment of the variables in the term) incrementally, resolving conflicts through constraint generation. For example, given a partial model `{x := 1}` and constraint `3 ∣ 3 * y + x + 1`:

- The solver cannot extend the model to `y` because `3 ∣ 3 * y + 2` is unsatisfiable.
- Thus, it resolves the conflict by generating the implied constraint `3 ∣ x + 1`.
- The new constraint forces the solver to find a new assignment for `x`.

When assigning a variable `y`, the solver considers:

- The best upper and lower bounds (inequalities).
- A divisibility constraint.
- All disequality constraints where `y` is the maximal variable.

The `Cooper-Left` and `Cooper-Right` rules handle the combination of inequalities and divisibility. For unsatisfiable disequalities `p ≠ 0`, the solver generates the case split: `p + 1 ≤ 0 ∨ -p + 1 ≤ 0`.
