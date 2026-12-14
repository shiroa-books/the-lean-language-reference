#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "17.4. Enabling  vcgen  For Monads")

If a monad is implemented in terms of monad transformers that are provided by the Lean standard library, such as `ExceptT` and `StateT`, then it should not require additional instances to work with `vcgen`. Other monads will require instances of `WP`, `LawfulMonad`, and `WPMonad`.

Once the basic instances are provided, the next step is to prove a #cross-link("/chapters/17-vcgen-tactic/02-predicate-transformers.typ")[soundness lemma]. This lemma should show that the weakest precondition for running the monadic computation and asserting a desired predicate is in fact sufficient to prove the predicate.

In addition to the definition of the monad, typical libraries provide a set of primitive operators. Each of these should be provided with a specification lemma. It may additionally be useful to make the internals of the state private, and export a carefully-designed set of assertion operators.

The specification lemmas for the library's primitive operators should preserve every fact about the state that they do not deliberately hide. While it's often easier to think in terms of how the operator transforms an input state into an output state, verification condition generation works more reliably when the postcondition is universally quantified, so that automation can instantiate it with the precondition of the next statement instead of proving an entailment.

Auto-Framing Specifications

The function `double` doubles a natural number state:

```lean
def double : StateM Nat Unit := do
  modify (2 * ·)
```

Thinking chronologically, a reasonable specification is that the value of the output state is twice that of the input state. This is expressed using a logical variable that stands for the initial state:

```lean
theorem double_spec {n : Nat} :
    ⦃ fun s => s = n ⦄ double ⦃ fun _ s => s = 2 * n ⦄ := by
  simp [double]
  vcgen with finish
```

However, an equivalent auto-framing specification leads to smaller verification conditions when `double` is used in other functions:

```lean
@[spec]
theorem better_double_spec {Q : Unit → Nat → Prop} :
    ⦃ fun s => Q () (2 * s) ⦄ double ⦃ Q ⦄ := by
  simp [double]
  vcgen with finish
```

Now, the precondition merely states that the postcondition should hold for double the initial state. Any property that `Q` states about state that `double` does not change, such as a second state layer in a monad transformer stack, holds after the call. At a call of `double`, `vcgen` instantiates `Q` with the postcondition that the rest of the program requires, so no entailment between postconditions remains as a verification condition.

The precondition of `better_double_spec` is exactly the weakest precondition of `double`, so callers depend on the complete behavior of `double`. An auto-framing specification can also leave details open. For example, the precondition `fun s => ∀ s', s ≤ s' → Q () s'` only promises that `double` does not decrease the state.

A Logging Monad

The monad `LogM` maintains an append-only log during a computation:

```lean
structure LogM (β : Type u) (α : Type v) : Type (max u v) where
  log : Array β
  value : α

instance : Monad (LogM β) where
  pure x := ⟨#[], x⟩
  bind x f :=
    let { log, value } := f x.value
    { log := x.log ++ log, value }
```

It has a `LawfulMonad` instance as well.

The log can be written to using `log`, and a value and the associated log can be computed using `LogM.run`.

```lean
def log (v : β) : LogM β Unit := { log := #[v], value := () }

def LogM.run (x : LogM β α) : α × Array β := (x.value, x.log)
```

Rather than writing it from scratch, the `WP` instance uses `PredTrans.pushArg`. This operator was designed to model state monads, but `LogM` can be seen as a state monad that can only append to the state. This appending is visible in the body of the instance, where the initial state and the log that resulted from the action are appended:

```lean
instance : WP (LogM β α) α (Array β → Prop) EStack⟨⟩ where
  trans
    | { log, value } =>
      PredTrans.pushArg (fun s => pure (value, s ++ log))
```

The `WPMonad` instance also benefits from the conceptual model as a state monad and admits very short proofs:

```lean
instance : WPMonad (LogM β) (Array β → Prop) EStack⟨⟩ where
  toWP _ := inferInstance
  pure_le_wp_pure x post epost := by
    simp [Lean.Order.le_pi_eq_forall, wp, WP.trans, pure]
  bind_le_wp_bind x f post epost := by
    simp [Lean.Order.le_pi_eq_forall, wp, WP.trans, bind]
```

The soundness lemma has one important detail: the weakest precondition is applied to the empty array. This is necessary because the logging computation has been modeled as an append-only state, so there must be some initial state. Semantically, the empty array is the correct choice so as to not place items in a log that don't come from the program; technically, it must also be a value that commutes with the append operator on arrays.

```lean
theorem LogM.of_run_eq_wp {α : Type u} {β : Type v}
    {x : α × Array β} {prog : LogM β α}
    (h : LogM.run prog = x) (P : α × Array β → Prop)
    (hwp : wp prog (fun v l => P (v, l)) () #[]) : P x := by
  rw [← h]
  simp [wp, WP.trans] at hwp
  exact hwp
```

Next, each operator in the library should be provided with a specification lemma. There is only one: `log`. For new monads, these proofs must often break the abstraction boundaries of Hoare triples and weakest preconditions; the specifications that they provide can then be used abstractly by clients of the library.

```lean
theorem log_spec {x : β} {s' : Array β} :
    ⦃ fun s => s = s' ⦄ log x ⦃ fun _ s => s = s'.push x ⦄ := by
  constructor
  simp [log, wp, WP.trans, Lean.Order.le_pi_eq_forall]
```

A better specification for `log` is an auto-framing specification:

```lean
@[spec]
theorem log_spec_better {x : β} {Q : Unit → Array β → Prop} :
    ⦃ fun s => Q () (s.push x) ⦄ log x ⦃ Q ⦄ := by
  constructor
  simp [log, wp, WP.trans, Lean.Order.le_pi_eq_forall]
```

A function `logUntil` that logs all the natural numbers up to some bound will always result in a log whose length is equal to its argument:

```lean
def logUntil (n : Nat) : LogM Nat Unit := do
  for i in 0...n do
    log i

theorem logUntil_length {n : Nat} : (logUntil n).run.2.size = n := by
  generalize h : (logUntil n).run = x
  unfold logUntil at h
  apply LogM.of_run_eq_wp h
  vcgen invariants
  · fun pref suff _ s => pref.length = s.size
  all_goals simp_all [Std.Internal.ForIn.toList_rco]
```
