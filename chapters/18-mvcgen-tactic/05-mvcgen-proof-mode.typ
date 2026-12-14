#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "18.5. Proof Mode")

#metadata(none) <mvcgen-proof-mode>

Stateful goals can be proven using a special _proof mode_ in which goals are rendered with two contexts of hypotheses: the ordinary Lean context, which contains Lean variables, and a special stateful context, which contains assumptions about the monadic state. In the proof mode, the goal is an `SPred`, rather than a `Prop`, and the entire goal is equivalent to an entailment relation (`SPred.entails`) from the conjunction of the hypotheses to the conclusion.

Proof Mode Goals

Proof mode goals are rendered as a series of named hypotheses, one per line, followed by `⊢ₛ` and a goal.

In the proof mode, special tactics manipulate the stateful context. These tactics are described in #cross-link("/chapters/14-tactics/05-tactic-ref.typ")[their own section in the tactic reference].

When working with concrete monads, `mvcgen` typically does not result in stateful proof goals—they are simplified away. However, monad-polymorphic theorems can lead to stateful goals remaining.

Stateful Proofs

The function `bump` increments its state by the indicated amount and returns the resulting value.

```lean
variable [Monad m] [WPMonad m ps]
def bump (n : Nat) : StateT Nat m Nat := do
  modifyThe Nat (· + n)
  getThe Nat
```

This specification lemma for `bump` is proved in an intentionally low-level manner to demonstrate the intermediate proof states:

```lean
theorem bump_correct :
      ⦃ fun n => ⌜n = k⌝ ⦄
      bump (m := m) i
      ⦃ ⇓ r n => ⌜r = n ∧ n = k + i⌝ ⦄ := by
  mintro n_eq_k
  unfold bump
  unfold modifyThe
  mspec
  mspec
  mpure_intro
  constructor
  . trivial
  . simp_all
```

The lemma can also be proved using only the simplifier:

```lean
theorem bump_correct' :
    ⦃ fun n => ⌜n = k⌝ ⦄
    bump (m := m) i
    ⦃ ⇓ r n => ⌜r = n ∧ n = k + i⌝ ⦄ := by
  mintro _
  simp_all [bump]
```
