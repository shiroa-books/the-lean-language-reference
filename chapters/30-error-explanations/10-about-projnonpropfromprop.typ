#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "About:  projNonPropFromProp")

This error occurs when attempting to project a piece of data from a proof of a proposition using an index projection. For example, if `h` is a proof of an existential proposition, attempting to extract the witness `h.1` is an example of this error. Such projections are disallowed because they may violate Lean's prohibition of large elimination from `Prop` (refer to the #cross-link("/chapters/04-type-system/02-propositions.typ")[Propositions] manual section for further details).

Instead of an index projection, consider using a pattern-matching `let`, `match` expression, or a destructuring tactic like `cases` to eliminate from one propositional type to another. Note that such elimination is only valid if the resulting value is also in `Prop`; if it is not, the error `lean.propRecLargeElim` will be raised.

== Examples

Attempting to Use Index Projection on Existential Proof

```lean
example (a : Nat) (h : ∃ x : Nat, x > a + 1) : ∃ x : Nat, x > 0 :=
  ⟨h.1, Nat.lt_of_succ_lt h.2⟩
```

#lean-output("error")[
```text
Invalid projection: Cannot project a value of non-propositional type
  Nat
from the expression
  h
which has propositional type
  ∃ x, x > a + 1
```
]

```lean
example (a : Nat) (h : ∃ x : Nat, x > a + 1) : ∃ x : Nat, x > a :=
  let ⟨w, hw⟩ := h
  ⟨w, Nat.lt_of_succ_lt hw⟩
```

```lean
example (a : Nat) (h : ∃ x : Nat, x > a + 1) : ∃ x : Nat, x > a := by
  cases h with
  | intro w hw =>
    exists w
    omega
```

The witness associated with a proof of an existential proposition cannot be extracted using an index projection. Instead, it is necessary to use a pattern match: either a term like a `let` binding or a tactic like `cases`.
