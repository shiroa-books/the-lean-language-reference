#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.6. Case Analysis")

#metadata(none) <grind-split>

In addition to congruence closure and constraint propagation, `grind` performs case analysis. During case analysis, `grind` considers each possible way that a term could have been built, or each possible value of a particular term, in a manner similar to the `cases` and `split` tactics. This case analysis is not exhaustive: `grind` only splits cases up to a configured number of branches, and configuration options and annotations control which terms are candidates for splitting.

== Selection Heuristics

`grind` decides which sub‑term to split on by combining three sources of signal:

/ Structural flags: These configuration flags determine whether `grind` performs certain case splits:
  
  / `splitIte` (default `true`): Every `if`-term should be split, as if by the `split` tactic.
  / `splitMatch` (default `true`): Every `match`-term should be split, as if by the `split` tactic.
  / `splitImp` (default `false`): Hypotheses of the form `A → B` whose antecedent `A` is *propositional* are split by considering all possibilities for `A`. Arithmetic antecedents are special‑cased: if `A` is an arithmetic literal (that is, a proposition formed by operators such as `≤`, `=`, `¬`, `Dvd`, …) then `grind` will split _even when `splitImp := false`_ so the integer solver can propagate facts.
/ Global limits: The `grind` option `branches := n` caps the number of search branches. A case split with `k` cases consumes `k - 1` branches from the overall budget (`k` for a recursive type). When all `n` branches have been taken, `grind` stops splitting, and if the goal stays open it reports that the branch threshold has been reached.
/ Manual annotations: Inductive predicates or structures may be tagged with the `grind cases` attribute. `grind` treats every instance of that predicate as a candidate for splitting.

Case Analysis

The `cases` modifier marks inductively-defined predicates as suitable for case splitting.

Eager Case Analysis

The `cases eager` modifier marks inductively-defined predicates as suitable for case splitting,
and instructs `grind` to perform it eagerly while preprocessing hypotheses.

Splitting Conditional Expressions

In this example, `grind` proves the theorem by considering both cases for the conditional:

```lean
example (c : Bool) (x y : Nat)
    (h : (if c then x else y) = 0) :
    x = 0 ∨ y = 0 := by
  grind
```

Disabling `splitIte` causes the proof to fail:

```lean
example (c : Bool) (x y : Nat)
    (h : (if c then x else y) = 0) :
    x = 0 ∨ y = 0 := by
  grind +verbose -splitIte
```

In particular, it cannot make progress after discovering that the conditional expression is equal to `0`:

#lean-output("error")[
```text
`grind` failed
case grind
c : Bool
x y : Nat
h : (if c = true then x else y) = 0
left : ¬x = 0
right : ¬y = 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
    [prop] x = 0
    [prop] y = 0
  [eqc] Equivalence classes
    [eqc] others
      [eqc] {0, if c = true then x else y}
  [cutsat] Assignment satisfying linear constraints
```
]

Forbidding all case splitting causes the proof to fail for the same reason:

```lean
example (c : Bool) (x y : Nat)
    (h : (if c then x else y) = 0) :
    x = 0 ∨ y = 0 := by
  grind +verbose (branches := 0)
```

#lean-output("error")[
```text
`grind` failed
case grind
c : Bool
x y : Nat
h : (if c = true then x else y) = 0
left : ¬x = 0
right : ¬y = 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
    [prop] x = 0
    [prop] y = 0
  [eqc] Equivalence classes
    [eqc] others
      [eqc] {0, if c = true then x else y}
  [cutsat] Assignment satisfying linear constraints
  [limits] Thresholds reached
```
]

Allowing just one split is sufficient:

```lean
example (c : Bool) (x y : Nat)
    (h : (if c then x else y) = 0) :
    x = 0 ∨ y = 0 := by
  grind (branches := 1)
```

Splitting Pattern Matching

Disabling case splitting on pattern matches causes `grind` to fail in this example:

```lean
example (h : y = match x with | 0 => 1 | _ => 2) :
    y > 0 := by
  grind +verbose -splitMatch
```

#lean-output("error")[
```text
`grind` failed
case grind
y x : Nat
h : y =
  match x with
  | 0 => 1
  | x => 2
h_1 : y = 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
    [prop] (x = 0 → False) →
          (match x with
            | 0 => 1
            | x => 2) =
            2
  [eqc] Equivalence classes
    [eqc] {y, 0}
      [eqc] {match x with
          | 0 => 1
          | x => 2}
    [eqc] {x = 0 → False, (fun x_0 => x_0 = 0 → False) x, x = 0 → False}
  [ematch] E-matching patterns
  [cutsat] Assignment satisfying linear constraints

[grind] Diagnostics
```
]

Enabling the option causes the proof to succeed:

```lean
example (h : y = match x with | 0 => 1 | _ => 2) :
    y > 0 := by
  grind
```

Splitting Predicates

`Not30` is a somewhat verbose way to state that a number is not `30`:

```lean
inductive Not30 : Nat → Prop where
  | gt : x > 30 → Not30 x
  | lt : x < 30 → Not30 x
```

By default, `grind` cannot show that `Not30` implies that a number is, in fact, not `30`:

```lean
example : Not30 n → n ≠ 30 := by grind +verbose
```

This is because `grind` does not consider both cases for `Not30`

#lean-output("error")[
```text
`grind` failed
case grind
n : Nat
h : Not30 n
h_1 : n = 30
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
    [prop] Not30 n
  [eqc] Equivalence classes
    [eqc] {n, 30}
  [cutsat] Assignment satisfying linear constraints
```
]

Adding the `grind cases` attribute to `Not30` allows the proof to succeed:

```lean
attribute [grind cases] Not30

example : Not30 n → n ≠ 30 := by grind
```

Similarly, the `grind cases` attribute on `Even` allows `grind` to perform case splits:

```lean
@[grind cases]
inductive Even : Nat → Prop
  | zero : Even 0
  | step : Even n → Even (n + 2)

attribute [grind cases] Even

example (h : Even 5) : False := by
  grind

set_option trace.grind.split true in
example (h : Even (n + 2)) : Even n := by
  grind
```

== Performance

Case analysis is powerful, but computationally expensive: each new branch results in a new goal that `grind` must prove. It's important to be judicious and not perform unnecessary splits. In particular:

- Increase `branches` *only* when the goal genuinely needs more branching; each branch adds a goal that needs to be proved.
- Disable `splitMatch` when large pattern‑matching definitions explode the tree; this can be observed by setting the `trace.grind.split`.
- Flags can be combined, e.g. `by grind -splitMatch (branches := 10) +splitImp`.
- The `grind cases` attribute is #cross-link("/chapters/09-attributes/03-scoped-attributes.typ")[_scoped_]. The modifiers `local` and `scoped` restrict extra splitting to a section or namespace.

```lean
false
```
