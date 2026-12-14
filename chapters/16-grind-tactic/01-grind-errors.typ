#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.1. Error Messages")

#metadata(none) <grind-errors>

When `grind` fails, its error message reports any search thresholds that were reached on the way. This is typically not enough information to diagnose why `grind` failed, however. Enabling the `verbose` flag causes the error message to show the subgoal that could not be solved, along with all the information returned by `grind`'s subsystems—the contents of the “shared whiteboard.” In particular, it presents equivalence classes of terms that it has determined to be equal. The two largest classes are shown as `True propositions` and `False propositions`, listing every literal currently known to be provable or refutable. Inspect these lists to spot missing facts or contradictory assumptions.

Verbose Failure Messages

This example uses `grind` in a situation where there is not sufficient information for it to prove the theorem.

```lean
example (f : Nat → Nat) (h : f 0 = 1) : f 1 = 1 := by
  grind
```

The resulting error message includes almost no information:

#lean-output("error")[
```text
`grind` has failed, use `+verbose` to obtain diagnostic information
```
]

Enabling the `verbose` flag makes the error message much more informative:

```lean
example (f : Nat → Nat) (h : f 0 = 1) : f 1 = 1 := by
  grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
f : Nat → Nat
h : f 0 = 1
h_1 : ¬f 1 = 1
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
    [prop] f 1 = 1
  [eqc] Equivalence classes
    [eqc] {f 0, 1}
  [cutsat] Assignment satisfying linear constraints
    [assign] f 0 := 1
    [assign] f 1 := 2
```
]

Threshold Messages

This attempted proof leads to an infinite chain of instantiates of the hypothesis:

```lean
example (f : Nat → Nat) (h : ∀ n, f n = f (n + 1)) : f 0 = 1 := by
  grind
```

`grind` fails after too much #cross-link("/chapters/16-grind-tactic/07-e-matching.typ")[E-matching]:

#lean-output("error")[
```text
`grind` has failed after reaching the threshold `(ematch := 5)`, use `+verbose` to obtain diagnostic information
```
]

To see which hypothesis reached the limit, add the `verbose` flag:

```lean
example (f : Nat → Nat) (h : ∀ n, f n = f (n + 1)) : f 0 = 1 := by
  grind +verbose
```

The resulting message demonstrates that `h` is instantiated five times:

#lean-output("error")[
```text
`grind` failed
case grind
f : Nat → Nat
h : ∀ (n : Nat), f n = f (n + 1)
h_1 : ¬f 0 = 1
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
  [eqc] Equivalence classes
  [ematch] E-matching patterns
    [thm] h: [f #0]
    [thm] h: [f (@HAdd.hAdd `[Nat] `[Nat] `[Nat] `[instHAdd] #0 `[1])]
  [cutsat] Assignment satisfying linear constraints
  [limits] Thresholds reached
    [limit] maximum number of E-matching rounds has been reached, threshold: `(ematch := 5)`

[grind] Diagnostics
  [ematch] E-matching Diagnostics
    [thm] Theorem Instance Count
      [thm] h ↦ 5
```
]
