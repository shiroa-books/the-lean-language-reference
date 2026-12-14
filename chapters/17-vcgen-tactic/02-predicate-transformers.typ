#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "17.2. Predicate Transformers")

A _predicate transformer semantics_ is an interpretation of programs as functions from predicates to predicates, rather than values to values. A _postcondition_ is an assertion that holds after running a program, while a _precondition_ is an assertion that must hold prior to running the program in order for the postcondition to be guaranteed to hold.

The predicate transformer semantics used by `vcgen` transforms postconditions into the _weakest preconditions_ under which the program will ensure the postcondition. An assertion $P$ is weaker than $P'$ if, in all states, $P'$ suffices to prove $P$, but $P$ does not suffice to prove $P'$. Logically equivalent assertions are considered to be equal.

The predicates in question can be stateful: they can mention the program's current state. Furthermore, postconditions can relate the return value and any exceptions thrown by the program to the final state. Each program type that can be used with `vcgen` is assigned an assertion type and an exception postcondition type by an instance of `WP`. For a state monad such as `StateM Nat`, an assertion is a predicate on the state, of type `Nat → Prop`. A postcondition additionally takes the return value as its first argument, and the exception postcondition includes an assertion for each exception that the program can throw.

== Assertion Lattices <vcgen-assertion-lattices>

The predicate transformer semantics of programs is based on a logic in which propositions may mention the program's state. Here, “state” refers not only to mutable state, but also to read-only values such as those that are provided via `ReaderT`. Different program types have different assertion types, which can be any complete lattice. More specifically, assertion types instantiate `Assertion`, which is a `class abbrev` over `CompleteLattice` that is recognized by `vcgen`.

An assertion type is equipped with a `CompleteLattice` structure,
used as the carrier for pre- and postconditions.

```lean
Std.WP.Assertion.mk.{w}
```

The lattice structure provides the logical vocabulary of assertions:

- The order relation `⊑` is entailment.
- The meet `⊓` is conjunction and the join `⊔` is disjunction.
- The top element `⊤` is the trivial assertion and the bottom element `⊥` is the absurd assertion.
- The indexed supremum `⨆` is existential quantification and the indexed infimum `⨅` is universal quantification. Their notation resembles that of ordinary quantifiers; for example, `⨆ x : α, P x` asserts the existence of something that satisfies `P`.
- The Heyting implication `⇨` is implication internal to the assertion language.

The difference between entailment and implication is that entailment is a statement in Lean's logic, while implication is internal to the assertion language: for assertions `P` and `Q`, `P ⊑ Q` is a `Prop` while `P ⇨ Q` is again an assertion.

`Std.WP` comes with `Assertion` instances for `Prop`, `Unit`, function types, and pairs. The lattice operations on `Prop` coincide with the ordinary logical connectives, with entailment being implication. The lattice operations on a function type such as `Nat → Prop` operate pointwise, so entailment of state predicates is universally-quantified implication. The lattice operations on a pair such as `(Nat → Prop) × (Bool → Prop)` operate component-wise, so entailment of paired predicates is the conjunction of entailments of the component predicates.

Entailment at Different Assertion Types

At `Prop`, entailment is implication:

```lean
example (P Q : Prop) : (P ⊑ Q) = (P → Q) := rfl
```

At a state predicate type, entailment is implication at every state:

```lean
example (f g : Nat → Prop) :
    (f ⊑ g) = ∀ n, f n → g n := rfl
```

Entailment of pairs is conjunction of entailments:

```lean
example (f₁ f₂ : Nat → Prop) (g₁ g₂ : Bool → Prop) :
    ((f₁, g₁) ⊑ (f₂, g₂)) = ((f₁ ⊑ f₂) ∧ (g₁ ⊑ g₂)) := rfl
```

A concrete entailment between state predicates can be proved by unfolding the entailment order and reasoning about each state:

```lean
def Positive : Nat → Prop := fun n => 0 < n
def AtLeastTwo : Nat → Prop := fun n => 2 ≤ n

example : AtLeastTwo ⊑ Positive := by
  simp [PartialOrder.rel, AtLeastTwo, Positive]
  intro x h
  grind
```

Ordinary propositions that do not mention the state can be embedded into any assertion lattice with corner brackets. This is written with the syntax `⌜P⌝`, which is notation for `Lean.Order.CompleteLattice.ofProp`.

Embedding Propositions

Embedding of propositions into an CompleteLattice type. `⌜p⌝` embeds `p : Prop` as `⊤` if `p` holds
and `⊥` otherwise.

Embedding of propositions into an CompleteLattice type. `⌜p⌝` embeds `p : Prop` as `⊤` if `p` holds
and `⊥` otherwise.

An assertion of the form `⌜p⌝` is _pure_: its truth is independent of the state. At the assertion type `Prop`, `⌜p⌝` is the proposition `p` itself, and at a state predicate type such as `Nat → Prop`, it is the constant predicate `fun _ => p`. Specifications for a concrete monad can therefore state propositions directly, as in `fun s => s = n`. Corner brackets are necessary when the assertion type is abstract, as in a specification that quantifies over a monad and its assertion type `Pred`. In this case, a proposition such as `n = k` is not an assertion, but `⌜n = k⌝` embeds it into `Pred`. The monad-polymorphic example at the end of this chapter uses corner brackets for this reason. `vcgen` moves pure preconditions into the ordinary Lean context, where they become hypotheses of the verification conditions.

Assertions for State Monads

The predicate `ItIsSecret` expresses that a state of type `String` is `"secret"`:

```lean
def ItIsSecret : String → Prop := fun s => s = "secret"
```

Entailment between such assertions is pointwise implication:

```lean
example : ItIsSecret ⊑ (⌜True⌝ : String → Prop) := by
  simp [ItIsSecret, PartialOrder.rel]
```

== Exception Postconditions

A postcondition for successful termination is a function from the return value to an assertion. Programs that can throw exceptions additionally require an _exception postcondition_ that asserts what holds when the program throws an exception. The exception postcondition type of a given monad is determined by its `WP` instance.

For example, the `WP` instance for `ExceptT String (StateM Nat) Bool` determines `Nat → Prop` as the assertion type, hence `Bool → Nat → Prop` as the postcondition type, and `String → Nat → Prop` as the exception postcondition type. A monad without exceptions has the exception postcondition type `Unit`.

For a base monad with assertion type `Pred` and exception postcondition type `EPred`, an exception layer such as `ExceptT ε` contributes one more exception postcondition, which gives the type `(ε → Pred) × EPred`.

Since unit and pair types come with `Assertion` instances, these “stacks” of exception postconditions are automatically assertions as well. The `WP` instances for monad transformers ensure that stacks of monad transformers have corresponding exception postcondition stacks.

Exception Postcondition Stacks

The notation `EStack⟨e₁, e₂, ...⟩` abbreviates the type of exception postcondition stack `e₁ × (e₂ × (... × Unit))`, and the notation `estack⟨v₁, v₂, ...⟩` builds a value `(v₁, v₂, ..., ())` of such a stack.

Specifications for programs that might throw exceptions come in two varieties. The _total correctness interpretation_ `⦃P⦄ prog ⦃Q'⦄` asserts that, given `P` holds, then `prog` terminates normally _and_ `Q'` holds for the result. The _partial correctness interpretation_ `⦃P⦄ prog ⦃Q'; ⊤⦄` asserts that, given `P` holds, and _if_ `prog` terminates normally _then_ `Q'` holds for the result. A triple without an explicit exception postcondition carries the bottom assertion `(⊥ : EPred)` and thus has the total interpretation; between `⊥` and `⊤`, the exception postcondition expresses a spectrum of correctness properties.

== Predicate Transformers

A predicate transformer is a function from postconditions into assertions that describe preconditions.

`PredTrans Pred EPosts α` is the type of monotone predicate transformers with result type `α`,
over an ordered type `Pred` of assertions and an ordered type `EPosts` of exception
postconditions. `PredTrans.apply : PredTrans Pred EPosts α → (α → Pred) → EPosts → Pred` runs the
predicate transformer, and `PredTrans.apply_mono` proves that it is monotone in both ordered
arguments. `PredTrans.mk` constructs predicate transformers. The definition of `PredTrans.apply`
is opaque, for the efficiency of kernel reduction.

The partial order on predicate transformers is inherited pointwise from the assertion lattice: `x ⊑ y` when `x.apply post epost ⊑ y.apply post epost` for all `post` and `epost`. Every predicate transformer is _monotone_: if `post ⊑ post'` and `epost ⊑ epost'`, then `x.apply post epost ⊑ x.apply post' epost'`.

Stronger postconditions give a stronger precondition.

Predicate transformers form a monad. The `pure` operator is the identity transformer; it simply instantiates the postcondition with its argument. The `bind` operator composes predicate transformers.

`pure a` applies the postcondition to `a`.

`bind x f` threads the postcondition through the continuation `f`.

The helper operators `PredTrans.pushArg`, `PredTrans.pushExceptT`, and `PredTrans.pushOptionT` modify a predicate transformer by adding a standard side effect. They are used to implement the `WP` instances for transformers such as `StateT`, `ExceptT`, and `OptionT`; they can also be used to implement monads that can be thought of in terms of one of these. For example, `PredTrans.pushArg` is typically used for state monads, but can also be used to implement a reader monad's instance, treating the reader's value as read-only state.

Adds a state argument to a predicate transformer.

Given a state-dependent transformer `σ → PredTrans Pred EPosts (α × σ)`, produces a transformer
over `σ → Pred` that threads the state through postconditions.

Adds an exception postcondition layer to a predicate transformer, mirroring `ExceptT`.

Given a transformer over `Except ε α`, produces one over `α` with an additional exception
postcondition for `ε`. The normal and error postconditions are combined via `pushExcept`.

Adds an early-termination layer to a predicate transformer, mirroring `OptionT`.

Given a transformer over `Option α`, produces one over `α` with an additional exception
postcondition for the `none` case.

=== Weakest Preconditions

The weakest precondition semantics of a program type is provided by the `WP` type class. An instance `WP Prog Value Pred EPred` interprets programs of type `Prog` with results of type `Value` as monotone predicate transformers over the assertion type `Pred` and the exception postcondition type `EPred`. The type `Prog` determines `Value`, `Pred` and `EPred` as `outParam`s. The function `wp` applies the interpretation: `wp prog post epost` is the weakest precondition under which the program `prog` establishes the postcondition `post` and the exception postcondition `epost`.

Weakest precondition interpretation of a program type `Prog` whose results have type `Value`,
as a monotone predicate transformer over assertion language `Pred` with exception postconditions
`EPosts`.

```lean
Std.WP.WP.mk.{u, v, w, w'}
```

The weakest precondition transformer for a program.

Deprecated alias for `trans`; provide either field when defining an instance.

Deprecated: every transformer is monotone by `PredTrans.apply_mono`.

Deprecated alias for `trans_monotone`.

Weakest precondition of `x` for normal postcondition `post` and exception postcondition `eposts`.
The `WP` interpretation can be supplied explicitly via dot notation (`inst.wp x post eposts`).

A program `prog` that is _conjunctive_ distributes a weakest precondition of a meet of two postconditions into a meet of the weakest preconditions of the postconditions. The type class `WPConjunctive` captures this property, which allows two specifications for `prog` to be combined into a single strongest one. This is analogous to `Triple.and`, which combines Hoare triples.

`wp x` is sub-conjunctive: the meet of the weakest preconditions of two postconditions lies
below the weakest precondition of the componentwise meet of the postconditions. A healthiness
condition of the `WP` interpretation for the individual program `x`; it holds for the base
interpretations and lifts through the transformers.

```lean
Std.WP.WPConjunctive.mk.{u, v, w, z}
```

The meet of the weakest preconditions `wp x Q₁ E₁` and `wp x Q₂ E₂` lies below the weakest
precondition `wp x (Q₁ ⊓ Q₂) (E₁ ⊓ E₂)` of the componentwise meet of the postconditions.

=== Monads That Preserve Weakest Preconditions

Most of the built-in specification lemmas for `vcgen` rely on the presence of a `WPMonad` instance. A `WP` instance is provided for a particular type, but a monad is a polymorphic type. `StateM Nat Unit` and `StateM Nat String` are different types, but their weakest preconditions should be related. Instances of `WPMonad` assign a `WP` interpretation to each for every type that the monad can be applied to. It additionally contains evidence that this interpretation is sound for the monad's implementations of `pure` and `bind`. This means that to prove something about a `do` block, it suffices to prove it about the chain of elements of the block. In other words, a `WPMonad` instance enables compositional reasoning about `do` blocks.

Weakest precondition monad: a monad `m` whose weakest precondition interpretation is sound for
`pure` and `bind`. The interpretation for every result type is carried as the `toWP` field; an
instance exposes it as a `WP (m α) …` interpretation.

```lean
Std.WP.WPMonad.mk.{u, v, w, w'}
```

The weakest precondition interpretation of `m` at every result type.

Soundness of `pure`: the postcondition applied to `x` implies the weakest precondition of
`pure x`.

Soundness of `bind`: composing weakest preconditions is at least as strong as the weakest
precondition of `>>=`.

Missing `WPMonad` Instance

The single-field structure `Identity` acts like the identity monad `Id`. It has a `WP` instance, but no `WPMonad` instance:

```lean
structure Identity (α : Type u) where
  run : α

variable {α : Type u}

instance : Monad Identity where
  pure x := ⟨x⟩
  bind x f := f x.run

instance : WP (Identity α) α Prop EStack⟨⟩ where
  trans x := PredTrans.mk
    (apply := fun post _ => post x.run)
    (apply_mono := fun hpost _ => hpost x.run)

theorem Identity.of_run_eq_wp {x : α} {prog : Identity α}
    (h : Identity.run prog = x) (P : α → Prop)
    (hwp : wp prog P ()) : P x := by
  simp_all [wp, WP.trans, ← h]
```

The missing instance prevents `vcgen` from using its specifications for `pure` and `bind`. For example, the following function reverses a list with a `for` loop in `Identity`:

```lean
def rev (xs : List α) : Identity (List α) := do
  let mut out := []
  for x in xs do
    out := x :: out
  return out
```

The theorem `rev_correct` states that `rev` agrees with `List.reverse`. Without a `WPMonad` instance, `vcgen` cannot decompose `rev` into a sequence of steps in `Id` and reports that no specification applies to the program:

```lean
theorem rev_correct {xs : List α} :
    (rev xs).run = xs.reverse := by
  generalize h : (rev xs).run = x
  apply Identity.of_run_eq_wp h
  vcgen [rev]
```

#lean-output("error")[
```text
No spec applicable to program do
  let __s ←
    forIn xs out fun x __s =>
        have out := __s;
        have out := x :: out;
        pure (ForInStep.yield out)
  have out : List α := __s
  pure out in monad Identity. Candidates were [SpecProof.global Std.WP.Spec.bind].
```
]

When no specification is applicable to `bind`, the problem is usually a missing `WPMonad` instance. The issue can be resolved by adding a suitable instance:

```lean
instance : WPMonad Identity Prop EStack⟨⟩ where
  toWP _ := inferInstance
  pure_le_wp_pure _ _ _ := by simp [wp, WP.trans, pure]
  bind_le_wp_bind _ _ _ _ := by simp [wp, WP.trans, bind]
```

With this instance, and a suitable invariant, `vcgen` and the `grind`-mode #cross-link("/chapters/16-grind-tactic/13-grind-interactive.typ")[tactic] `finish` can prove the theorem.

```lean
theorem rev_correct {xs : List α} :
    (rev xs).run = xs.reverse := by
  generalize h : (rev xs).run = x
  apply Identity.of_run_eq_wp h
  simp only [rev]
  vcgen invariants
  · fun pref suff out => out = pref.reverse
  with finish
```

=== Soundness Lemmas <vcgen-soundness>

Monads that can be invoked from pure code typically provide an invocation operator that takes any required input state as a parameter and returns either a value paired with an output state or some kind of exceptional value. Examples include `StateT.run`, `ExceptT.run`, and `Id.run`. _Soundness lemmas_ provide a bridge between statements about invocations of monadic programs and those programs' weakest precondition semantics as given by their `WP` instances. They show that a property about the invocation is true if its weakest precondition is true.

Soundness for `Id`: if `wp prog P` holds, then `P` holds of `Id.run prog`.

Soundness for `StateM`: if `wp prog P s` holds, then `P` holds of the value and final state of
`StateT.run prog s`.

Soundness for `StateM`, at the value alone: if `wp prog P s` holds, then `P` holds of
`StateT.run' prog s`.

Soundness for `ReaderM`: if `wp prog P r` holds, then `P` holds of `ReaderT.run prog r`.

Soundness for `Except`: the postcondition takes an `ok` case and an `error` case, and
`wp prog` holds of `prog` itself.

Soundness for `Option`: the postcondition takes a `some` case and a `none` case, and `wp prog`
holds of `prog` itself.

Soundness for `EStateM`: if `wp prog P s` holds, then `P` holds of `(prog.run s)`.

== Hoare Triples

A _Hoare triple_ consists of a precondition, a program, and a postcondition. Running the program in a state for which the precondition is true results in a state where the postcondition is true.

A Hoare triple for reasoning about programs. A Hoare triple `Triple x pre post eposts`
is a _specification_ for `x`: if assertion `pre` holds before `x`, then postcondition `post` holds
after running `x` (and `eposts` handles any errors).

```lean
Std.WP.Triple.intro.{u, v, w, w'}
```

The weakest precondition entailment witnessing the triple.

Hoare Triples

`⦃ P ⦄ x ⦃ Q; E ⦄` is syntactic sugar for `Triple x P Q E`. When the exception postcondition is omitted, as in `⦃ P ⦄ x ⦃ Q ⦄`, it defaults to the bottom assertion `⊥`, asserting that the program does not throw an exception.

Conjunction of two Hoare triple specifications for a program `x`. This theorem decomposes proofs:
prove unrelated facts about `x` separately, then combine them here.

Modus ponens for two Hoare triple specifications of a program `x`. This theorem separates proofs.
Let `h₁` establish a basic postcondition `post₁` for `x`, and let `h₂` establish the advanced
postcondition `post₂` under the assumption `post₁`. Then `mp h₁ h₂` establishes `post₂` for `x`.

== Specification Lemmas

_Specification lemmas_ are designated theorems that associate a Hoare triple with a program construct, such as `bind`, `pure`, a loop, or an application of a library function. A given program construct may have multiple specification lemmas that are applicable in different situations; they are tried in priority order until one can be instantiated.

The `vcgen` tactic decomposes a goal `P ⊑ wp prog Q E` by applying a specification lemma whose program matches `prog`, as the section on #cross-link("/chapters/17-vcgen-tactic/03-vcgen-verification-conditions.typ")[verification conditions] describes. If no specification lemma applies to `prog`, then `vcgen` reports an error that names `prog` and the candidate lemmas. Specification lemmas make reasoning about programs _modular_: the specification lemma of a function `f` is proved once, and `vcgen` applies it at every call of `f` without unfolding the definition of `f`. In this respect, `pure` and `bind` are ordinary functions: the specification lemmas `Spec.pure` and `Spec.bind` hold in every monad with a `WPMonad` instance.

When applied to a theorem whose statement is a Hoare triple, the `spec` attribute registers the theorem as a specification lemma. These lemmas are used in order of priority.

The `spec` attribute may also be applied to definitions. On definitions, it indicates that the definition should be unfolded during verification condition generation.

Specification Lemmas

Marks a specification for the `vcgen` tactic.

- On a theorem `foo_spec : ⦃P⦄ foo a b c ⦃Q⦄`, `vcgen` uses `foo_spec` for calls to `foo`.
- On a definition `foo` or an equation that `@[simp]` accepts, `vcgen` rewrites calls with its
  equations.

A _logical variable_ is a universally quantified variable of a specification lemma that does not occur in the program. Logical variables are used to relate the initial state to the final state and the return value.

An _auto-framing specification_ is a specification lemma whose postcondition is a universally quantified variable, with a precondition that is stated in terms of that variable. When `vcgen` applies an auto-framing specification, unification instantiates the postcondition with the assertion that the rest of the program requires; this means that there's no need to prove that the postcondition entails the subsequent precondition. Every fact that the postcondition states about parts of the state that the program does not change is preserved without further proof. As an example, the specification lemma `Spec.bind` is auto-framing: its precondition is the weakest precondition of the first action with respect to the weakest precondition of the second.

```lean
Std.WP.Spec.bind.{u, v, w, w'}
  {m : Type u → Type v} [Monad m]
  {Pred : Type w} {EPred : Type w'}
  [Assertion Pred] [Assertion EPred]
  [WPMonad m Pred EPred]
  {α β : Type u} {post : β → Pred} {epost : EPred}
  (x : m α) (f : α → m β) :
  ⦃ wp x
      (fun a =>
        binderNameHint a f
          (wp (f a) post
            epost))
      epost ⦄
  x >>= f
  ⦃ post; epost ⦄
```

Logical Variables

The function `double` doubles the value of a `Nat` state:

```lean
def double : StateM Nat Unit := do
  modify (2 * ·)
```

Its specification should _relate_ the initial and final states, but it cannot know their precise values. The specification uses a logical variable to stand for the initial state:

```lean
theorem double_spec {n : Nat} :
    ⦃ fun s => s = n ⦄ double ⦃ fun _ s => s = 2 * n ⦄ := by
  simp [double]
  vcgen with finish
```

The assertion in the precondition is a function because the assertion type of `StateM Nat` is `Nat → Prop`.

== Invariant Specifications

The specification lemmas for `ForIn.forIn` and `ForIn'.forIn'` take parameters of type `Invariant`, and `vcgen` ensures that invariants are not accidentally generated by other automation.

The type of loop invariants used by the specifications of `for ... in ...` loops.
A loop invariant maps the elements consumed so far, the elements remaining, and the accumulator
state to an assertion.

Invariants use lists to model the sequence of values in a `for` loop. An invariant is a function of the prefix of elements that the loop has already consumed, the suffix of elements that remain, the current accumulator state, and any further state arguments of the monad's assertion language.

An invariant combinator for loops with early return, for the new `do` elaborator which
uses `Prod` for the state tuple: `onContinue` is the invariant while iterating, `onReturn`
holds once the loop returned early with a value.
