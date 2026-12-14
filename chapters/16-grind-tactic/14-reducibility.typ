#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.14. Reducibility")

Reducible definitions in terms are eagerly unfolded by `grind`. This enables more efficient definitional equality comparisons and indexing.

Reducibility and Congruence Closure

The definition of `one` is not reducible:

```lean
def one := 1
```

This means that `grind` does not unfold it:

```lean
example : one = 1 := by grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
h : ¬one = 1
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
  [cutsat] Assignment satisfying linear constraints
```
]

`two`, on the other hand, is an abbreviation and thus reducible:

```lean
abbrev two := 2
```

`grind` unfolds `two` before adding it to the “whiteboard”, allowing the proof to be completed immediately:

```lean
example : two = 2 := by grind
```

E-matching patterns also unfold reducible definitions. The patterns generated for theorems about abbreviations are expressed in terms of the unfolded abbreviations. Abbreviations should not generally be recursive; in particular, when using `grind`, recursive abbreviations can result in poor indexing performance and unpredictable patterns.

E-matching and Unfolding Abbreviations

When adding `grind` annotations to theorems, E-matching patterns are generated based on the theorem statement. These patterns determine when the theorem is instantiated. The theorem `one_eq_1` mentions the semireducible definition `one`, and the resulting pattern is also `one`:

```lean
def one := 1

@[grind? =]
theorem one_eq_1 : one = 1 := by rfl
```

#lean-output("info")[
```text
one_eq_1: [one]
```
]

Applying the same annotation to a theorem about the `reducible` abbreviation `two` results in a pattern in which `two` is unfolded:

```lean
abbrev two := 2

@[grind? =]
theorem two_eq_2: two = 2 := by grind
```

#lean-output("info")[
```text
two_eq_2: [@OfNat.ofNat `[Nat] `[2] `[instOfNatNat 2]]
```
]

Recursive Abbreviations and `grind`

Using the `grind` attribute to add E-matching patterns for a recursive abbreviation's equational lemmas does not result in useful patterns for recursive abbreviations. The `@[grind?]` attribute on this definition of the Fibonacci function results in three patterns, each corresponding to one of the three possibilities:

```lean
@[grind?]
def fib : Nat → Nat
  | 0 => 0
  | 1 => 1
  | n + 2 => fib n + fib (n + 1)
```

#lean-output("info")[
```text
fib.eq_1: [fib `[0]]
```
]

#lean-output("info")[
```text
fib.eq_2: [fib `[1]]
```
]

#lean-output("info")[
```text
fib.eq_3: [fib (#0 + 2)]
```
]

Replacing the definition with an abbreviation results in patterns in which occurrences of the function are unfolded. These patterns are not particularly useful:

```lean
@[grind?]
abbrev fib : Nat → Nat
  | 0 => 0
  | 1 => 1
  | n + 2 => fib n + fib (n + 1)
```

#lean-output("info")[
```text
fib.eq_1: [@OfNat.ofNat `[Nat] `[0] `[instOfNatNat 0]]
```
]

#lean-output("info")[
```text
fib.eq_2: [@OfNat.ofNat `[Nat] `[1] `[instOfNatNat 1]]
```
]

#lean-output("info")[
```text
fib.eq_3: [@HAdd.hAdd `[Nat] `[Nat] `[Nat] `[instHAdd] (fib #0) (fib (#0 + 1))]
```
]
