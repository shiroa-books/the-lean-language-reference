#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "17.5. Discharging Verification Conditions")

#metadata(none) <vcgen-discharging>

The verification conditions that `vcgen` produces are ordinary Lean goals, so any tactic can discharge them. However, because `vcgen` uses `grind`'s internal representations, it is often fastest to discharge them using #cross-link("/chapters/16-grind-tactic/13-grind-interactive.typ")[`grind` tactics]. The `with` clause runs a single `grind`-mode step, typically `finish`, on every remaining verification condition. The step runs inside the goal context that `vcgen` internalized into `grind`'s “whiteboard” during generation, so the context is not re-internalized for every verification condition. Internalizing the context of a single verification condition takes time linear in the size of that context, so internalizing the context prefix that all verification conditions share only once is cheaper than internalizing each context on its own. If `finish` succeeds at closing only some of the goals, wrapping it in `try` suppresses the errors.

When working with concrete monads, the verification conditions speak directly about result values and states. Monad-polymorphic theorems instead lead to goals over an #cross-link("/chapters/17-vcgen-tactic/02-predicate-transformers.typ")[abstract assertion lattice]. `grind` discharges such goals when they reduce to entailments between pure assertions, as in the following example. Other goals over an abstract lattice can require a manual proof.

Monad-Polymorphic Proofs

The function `bump` increments its state by the indicated amount and returns the resulting value. The underlying monad `m` and its assertion types stay abstract. Because the assertion type `Pred` is abstract, the specification below embeds its propositions with corner brackets.

```lean
variable {m : Type → Type v} [Monad m]
variable {Pred EPred : Type}
variable [Assertion Pred] [Assertion EPred]
variable [WPMonad m Pred EPred]

def bump (n : Nat) : StateT Nat m Nat := do
  modifyThe Nat (· + n)
  getThe Nat
```

The specification lemma for `bump` quantifies over the abstract assertion lattice, and its verification conditions are entailments in that lattice. The `finish` step discharges them:

```lean
theorem bump_correct :
    ⦃ fun n => ⌜n = k⌝ ⦄
    bump (m := m) i
    ⦃ fun r n => ⌜r = n ∧ n = k + i⌝ ⦄ := by
  vcgen [bump] with finish
```
