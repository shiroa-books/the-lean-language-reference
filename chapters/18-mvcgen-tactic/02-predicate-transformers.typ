#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "18.2. Predicate Transformers")

A _predicate transformer semantics_ is an interpretation of programs as functions from predicates to predicates, rather than values to values. A _postcondition_ is an assertion that holds after running a program, while a _precondition_ is an assertion that must hold prior to running the program in order for the postcondition to be guaranteed to hold.

The predicate transformer semantics used by `mvcgen` transforms postconditions into the _weakest preconditions_ under which the program will ensure the postcondition. An assertion $P$ is weaker than $P'$ if, in all states, $P'$ suffices to prove $P$, but $P$ does not suffice to prove $P'$. Logically equivalent assertions are considered to be equal.

The predicates in question are stateful: they can mention the program's current state. Furthermore, postconditions can relate the return value and any exceptions thrown by the program to the final state. `SPred` is a type of predicates that is parameterized over a monadic state, expressed as a list of the types of the fields that make up the state. The usual logical connectives and quantifiers are defined for `SPred`. Each monad that can be used with `mvcgen` is assigned a state type by an instance of `WP`, and `Assertion` is the corresponding type of assertions for that monad, which is used for preconditions. `Assertion` is a wrapper around `SPred`: while `SPred` is parameterized by a list of states types, `Assertion` is parameterized by a more informative type that it translates to a list of state types for `SPred`. A `PostCond` pairs an `Assertion` about a return value with assertions about potential exceptions; the available exceptions are also specified by the monad's `WP` instance.

== Stateful Predicates

The predicate transformer semantics of monadic programs is based on a logic in which propositions may mention the program's state. Here, “state” refers not only to mutable state, but also to read-only values such as those that are provided via `ReaderT`. Different monads have different state types available, but each individual state always has a type. Given a list of state types, `SPred` is a type of predicates over these states.

`SPred` is not inherently tied to the monadic verification framework. The related `Assertion` computes a suitable `SPred` for a monad's state as expressed via its `WP` instance's `PostShape` output parameter.

A predicate over states, where each state is defined by a list of component state types.

Example:

```lean
SPred [Nat, Bool] = (Nat → Bool → ULift Prop)
```

Ordinary propositions that do not mention the state can be used as stateful predicates by adding a trivial universal quantification. This is written with the syntax `⌜P⌝`, which is syntactic sugar for `SPred.pure`.

Notation for `SPred`

Embedding of pure Lean values into `SVal`. An alias for `SPred.pure`.

A pure proposition `P : Prop` embedded into `SPred`.
Prefer to use notation `⌜P⌝`.

Stateful Predicates

The predicate `ItIsSecret` expresses that a state of type `String` is `"secret"`:

```lean
def ItIsSecret : SPred [String] := fun s => ⌜s = "secret"⌝
```

=== Entailment

Stateful predicates are related by _entailment_. Entailment of stateful predicates is defined as universally-quantified implication: if $P$ and $Q$ are predicates over a state $sigma$, then $P$ entails $Q$ (written $P tack.r_s Q$) when $∀ s : sigma, P(s) → Q(s)$.

Entailment in `SPred`.

One predicate `P` entails another predicate `Q` if `Q` is true in every state in which `P` is true.
Unlike implication (`SPred.imp`), entailment is not itself an `SPred`, but is instead an ordinary
proposition.

Logical equivalence of `SPred`.

Logically equivalent predicates are equal. Use `SPred.bientails.to_eq` to convert bi-entailment to
equality.

Notation for `SPred`

Entailment in `SPred`; sugar for `SPred.entails`.

Tautology in `SPred`; sugar for `SPred.entails ⌜True⌝`.

Bi-entailment in `SPred`; sugar for `SPred.bientails`.

The logic of stateful predicates includes an implication connective. The difference between entailment and implication is that entailment is a statement in Lean's logic, while implication is internal to the stateful logic. Given stateful predicates `P` and `Q` for state `σ`, `P ⊢ₛ Q` is a `Prop` while `spred(P → Q)` is an `SPred σ`.

=== Notation

The syntax of stateful predicates overlaps with that of ordinary Lean terms. In particular, stateful predicates use the usual syntax for logical connectives and quantifiers. The syntax associated with stateful predicates is automatically enabled in contexts such as pre- and postconditions where they are clearly intended; other contexts must explicitly opt in to the syntax using `spred`. The usual meanings of these operators can be recovered by using the `term` operator.

Predicate Terms

`spred` indicates that logical connectives and quantifiers should be understood as those pertaining to stateful predicates, while `term` indicates that they should have the usual meaning.

=== Connectives and Quantifiers

Predicate Connectives

Syntactic sugar for `SPred.and`.

Syntactic sugar for `SPred.or`.

Syntactic sugar for `SPred.not`.

Syntactic sugar for `SPred.imp`.

Syntactic sugar for `SPred.iff`.

Conjunction in `SPred`: states that satisfy `P` and satisfy `Q` satisfy `spred(P ∧ Q)`.

Conjunction of a list of stateful predicates. A state satisfies `conjunction env` if it satisfies
all predicates in `env`.

Disjunction in `SPred`: states that either satisfy `P` or satisfy `Q` satisfy `spred(P ∨ Q)`.

Negation in `SPred`: states that do not satisfy `P` satisfy `spred(¬ P)`.

Implication in `SPred`: states that satisfy `Q` whenever they satisfy `P` satisfy `spred(P → Q)`.

Biimplication in `SPred`: states that either satisfy both `P` and `Q` or satisfy neither satisfy
`spred(P ↔ Q)`.

Predicate Quantifiers

Each form of universal quantification is syntactic sugar for an invocation of `SPred.forall` on a function that takes the quantified variable as a parameter.

Each form of existential quantification is syntactic sugar for an invocation of `SPred.exists` on a function that takes the quantified variable as a parameter.

Universal quantifier in `SPred`.

Existential quantifier in `SPred`.

=== Stateful Values

Just as `SPred` represents predicate over states, `SVal` represents a value that is derived from a state.

A value indexed by a curried tuple of states.

Example:

```
example : SVal [Nat, Bool] String = (Nat → Bool → String) := rfl
```

Gets the top-most state of type `σ` from an `SVal`.

A tuple capturing the whole state of an `SVal`.

Curries a function taking a `StateTuple` into an `SVal`.

Uncurries an `SVal` into a function taking a `StateTuple`.

== Assertions

The language of assertions about monadic programs is parameterized by a _postcondition shape_, which describes the inputs to and outputs from a computation in a given monad. Preconditions may mention the initial values of the monad's state, while postconditions may mention the returned value, the final values of the monad's state, and must furthermore account for any exceptions that could have been thrown. The postcondition shape of a given monad determines the states and exceptions in the monad. `PostShape.pure` describes a monad in which assertions may not mention any states, `PostShape.arg` describes a state value, and `PostShape.except` describes a possible exception. Because these constructors can be continually added, the postcondition shape of a monad transformer can be defined in terms of the postcondition shape of the underlying transformed monad. Behind the scenes, an `Assertion` is translated into an appropriate `SPred` by translating the postcondition shape into a list of state types, discarding exceptions.

The “shape” of the postconditions that are used to reason about a monad.

A postcondition shape is an abstraction of many possible monadic effects, based on the structure of pure functions that can simulate them. The postcondition shape of a monad is given by its `WP` instance. This shape is used to determine both its `Assertion`s and its `PostCond`s.

```lean
Std.Do.PostShape.pure.{u} : PostShape
```

```lean
Std.Do.PostShape.arg.{u} (σ : Type u) :
  PostShape → PostShape
```

```lean
Std.Do.PostShape.except.{u} (ε : Type u) :
  PostShape → PostShape
```

Extracts the list of state types under `PostShape.arg` constructors, discarding exception types.

The state types determine the shape of assertions in the monad.

An assertion about the state fields for a monad whose postcondition shape is `ps`.

Concretely, this is an abbreviation for `SPred` applied to the `.arg`s in the given predicate shape, so all theorems about `SPred` apply.

Examples:

```
example : Assertion (.arg ρ .pure) = (ρ → ULift Prop) := rfl
example : Assertion (.except ε .pure) = ULift Prop := rfl
example : Assertion (.arg σ (.except ε .pure)) = (σ → ULift Prop) := rfl
example : Assertion (.except ε (.arg σ .pure)) = (σ → ULift Prop) := rfl
```

A postcondition for the given predicate shape, with one `Assertion` for the terminating case and
one `Assertion` for each `.except` layer in the predicate shape.

```
variable (α σ ε : Type)
example : PostCond α (.arg σ .pure) = ((α → σ → ULift Prop) × PUnit) := rfl
example : PostCond α (.except ε .pure) = ((α → ULift Prop) × (ε → ULift Prop) × PUnit) := rfl
example : PostCond α (.arg σ (.except ε .pure)) = ((α → σ → ULift Prop) × (ε → ULift Prop) × PUnit) := rfl
example : PostCond α (.except ε (.arg σ .pure)) = ((α → σ → ULift Prop) × (ε → σ → ULift Prop) × PUnit) := rfl
```

Postconditions

Syntactic sugar for a nested sequence of product constructors, terminating in `()`, in which the first element is an assertion about non-exceptional return values and the remaining elements are assertions about the exceptional cases for a postcondition.

An assertion about each potential exception that's declared in a postcondition shape.

Examples:

```
example : ExceptConds (.pure) = Unit := rfl
example : ExceptConds (.except ε .pure) = ((ε → ULift Prop) × Unit) := rfl
example : ExceptConds (.arg σ (.except ε .pure)) = ((ε → ULift Prop) × Unit) := rfl
example : ExceptConds (.except ε (.arg σ .pure)) = ((ε → σ → ULift Prop) × Unit) := rfl
```

Postconditions for programs that might throw exceptions come in two varieties. The _total correctness interpretation_ `⦃P⦄ prog ⦃⇓ r => Q' r⦄` asserts that, given `P` holds, then `prog` terminates _and_ `Q'` holds for the result. The _partial correctness interpretation_ `⦃P⦄ prog ⦃⇓? r => Q' r⦄` asserts that, given `P` holds, and _if_ `prog` terminates _then_ `Q'` holds for the result.

Exception-Free Postconditions

A postcondition expressing total correctness.
That is, it expresses that the asserted computation finishes without throwing an exception
_and_ the result satisfies the given predicate `p`.

A postcondition expressing total correctness.
That is, it expresses that the asserted computation finishes without throwing an exception
_and_ the result satisfies the given predicate `p`.

Partial Postconditions

A postcondition expressing partial correctness.
That is, it expresses that _if_ the asserted computation finishes without throwing an exception
_then_ the result satisfies the given predicate `p`.
Nothing is asserted when the computation throws an exception.

A postcondition expressing partial correctness.
That is, it expresses that _if_ the asserted computation finishes without throwing an exception
_then_ the result satisfies the given predicate `p`.
Nothing is asserted when the computation throws an exception.

Postcondition Entailment

Syntactic sugar for `PostCond.entails`

Entailment of postconditions.

This consists of:

- Entailment of the assertion about the return value, for all possible return values.
- Entailment of the exception conditions.

While implication of postconditions (`PostCond.imp`) results in a new postcondition, entailment is
an ordinary proposition.

Postcondition Conjunction

Syntactic sugar for `PostCond.and`

Conjunction of postconditions.

This is defined pointwise, as the conjunction of the assertions about the return value and the
conjunctions of the assertions about each potential exception.

Postcondition Implication

Syntactic sugar for `PostCond.imp`

Implication of postconditions.

This is defined pointwise, as the implication of the assertions about the return value and the
implications of each of the assertions about each potential exception.

While entailment of postconditions (`PostCond.entails`) is an ordinary proposition, implication of
postconditions is itself a postcondition.

== Predicate Transformers

A predicate transformer is a function from postconditions for some postcondition state into assertions for that state. The function must be _conjunctive_, which means it must distribute over `PostCond.and`.

The type of predicate transformers for a given `ps : PostShape` and return type `α : Type`. A
predicate transformer `x : PredTrans ps α` is a function that takes a postcondition `Q : PostCond α ps` and returns a precondition `x.apply Q : Assertion ps`.

```lean
Std.Do.PredTrans.mk.{u}
```

The function implementing the predicate transformer.

The predicate transformer is conjunctive: `t (Q₁ ∧ₚ Q₂) ⊣⊢ₛ t Q₁ ∧ t Q₂`.
So the stronger the postcondition, the stronger the resulting precondition.

Transforming a conjunction of postconditions is the same as the conjunction of transformed
postconditions.

The stronger the postcondition, the stronger the transformed precondition.

The `LE (PredTrans ps α)` instance is defined in terms of logical strength; one transformer is stronger than another if the result of applying it always entails the result of applying the other. In other words, `∀ Q, y.apply Q ⊢ₛ x.apply Q`, then `x ≤ y`. This means that stronger predicate transformers are considered greater than weaker ones.

Predicate transformers form a monad. The `pure` operator is the identity transformer; it simply instantiates the postcondition with the its argument. The `bind` operator composes predicate transformers.

The identity predicate transformer that transforms the postcondition's assertion about the return
value into an assertion about `a`.

Sequences two predicate transformers by composing them.

The helper operators `PredTrans.pushArg`, `PredTrans.pushExcept`, and `PredTrans.pushOption` modify a predicate transformer by adding a standard side effect. They are used to implement the `WP` instances for transformers such as `StateT`, `ExceptT`, and `OptionT`; they can also be used to implement monads that can be thought of in terms of one of these. For example, `PredTrans.pushArg` is typically used for state monads, but can also be used to implement a reader monad's instance, treating the reader's value as read-only state.

Adds the ability to make assertions about a state of type `σ` to a predicate transformer with
postcondition shape `ps`, resulting in postcondition shape `.arg σ ps`. This is done by
interpreting `StateT σ (PredTrans ps) α` into `PredTrans (.arg σ ps) α`.

This can be used to for all kinds of state-like effects, including reader effects or append-only
states, by interpreting them as states.

Adds the ability to make assertions about exceptions of type `ε` to a predicate transformer with
postcondition shape `ps`, resulting in postcondition shape `.except ε ps`. This is done by
interpreting `ExceptT ε (PredTrans ps) α` into `PredTrans (.except ε ps) α`.

This can be used for all kinds of exception-like effects, such as early termination, by interpreting
them as exceptions.

Adds the ability to make assertions about early termination to a predicate transformer with
postcondition shape `ps`, resulting in postcondition shape `.except PUnit ps`. This is done by
interpreting `OptionT (PredTrans ps) α` into `PredTrans (.except PUnit ps) α`, which models the type
`Option` as being equivalent to `Except PUnit`.

=== Weakest Preconditions

The weakest precondition semantics of a monad are provided by the `WP` type class. Instances of `WP` determine the monad's postcondition shape and provide the logical rules for interpreting the monad's operations as a predicate transformer in its postcondition shape.

A weakest precondition interpretation of a monadic program `x : m α` in terms of a predicate
transformer `PredTrans ps α`. The monad `m` determines `ps : PostShape`.

For practical reasoning, an instance of `WPMonad m ps` is typically needed in addition to `WP m ps`.

```lean
Std.Do.WP.mk.{u, v}
```

Interpret a monadic program `x : m α` in terms of a predicate transformer `PredTrans ps α`.

Weakest Preconditions

`wp⟦x⟧ Q` is defined as `(WP.wp x).apply Q`.

=== Weakest Precondition Monad Morphisms

Most of the built-in specification lemmas for `mvcgen` relies on the presence of a `WPMonad` instance, in addition to the `WP` instance. In addition to being lawful, weakest preconditions of the monad's implementations of `pure` and `bind` should correspond to the `pure` and `bind` operators for the predicate transformer monad. Without a `WPMonad` instance, `mvcgen` typically returns the original proof goal unchanged.

A monad with weakest preconditions (`WP`) that is also a monad morphism, preserving `pure` and
`bind`.

In practice, `mvcgen` is not useful for reasoning about programs in a monad that is without a
`WPMonad` instance. The specification lemmas for `Pure.pure` and `Bind.bind`, as well as those for
operators like `Functor.map`, require that their monad have a `WPMonad` instance.

```lean
Std.Do.WPMonad.mk.{u, v}
```

`WP.wp` preserves `pure`.

`WP.wp` preserves `bind`.

Missing `WPMonad` Instance

The single-field structure `Identity` acts like the identity monad `Id`. It has a `WP` instance, but no `WPMonad` instance:

```lean
structure Identity (α : Type u) where
  run : α

variable {α : Type u}

instance : Monad Identity where
  pure x := ⟨x⟩
  bind x f := f x.run

instance : WP Identity .pure where
  wp x := PredTrans.pure x.run

theorem Identity.of_wp_run_eq {x : α} {prog : Identity α}
    (h : Identity.run prog = x) (P : α → Prop) :
    (⊢ₛ wp⟦prog⟧ (⇓ a => ⟨P a⟩)) → P x := by
  simp_all [WP.wp, ← h]
```

The missing instance prevents `mvcgen` from using its specifications for `pure` and `bind`. This tends to show up as a verification condition that's equal to the original goal. This function that reverses a list:

```lean
def rev (xs : List α) : Identity (List α) := do
  let mut out := []
  for x in xs do
    out := x :: out
  return out
```

It is correct if it is equal to `List.reverse`. However, `mvcgen` does not make the goal easier to prove:

```lean
theorem rev_correct :
    (rev xs).run = xs.reverse := by
  generalize h : (rev xs).run = x
  apply Identity.of_wp_run_eq h
  mvcgen [rev]
```

#lean-output("error")[
```text
unsolved goals
case vc1
α✝ : Type u_1
xs x : List α✝
h : (rev xs).run = x
out✝ : List α✝ := []
⊢ (wp⟦do
      let __s ← forIn xs out✝ fun x __s => pure (ForInStep.yield (x :: __s))
      pure __s⟧
    (PostCond.noThrow fun a => { down := a = xs.reverse })).down
```
]

When the verification condition is just the original problem, without even any simplification of `bind`, the problem is usually a missing `WPMonad` instance. The issue can be resolved by adding a suitable instance:

```lean
instance : WPMonad Identity .pure where
  wp_pure _ := rfl
  wp_bind _ _ := rfl
```

With this instance, and a suitable invariant, `mvcgen` and `grind` can prove the theorem.

```lean
theorem rev_correct :
    (rev xs).run = xs.reverse := by
  generalize h : (rev xs).run = x
  apply Identity.of_wp_run_eq h
  simp only [rev]
  mvcgen invariants
  · ⇓⟨xs, out⟩ =>
    ⌜out = xs.prefix.reverse⌝
  with grind
```

=== Adequacy Lemmas <mvcgen-adequacy>

Monads that can be invoked from pure code typically provide a invocation operator that takes any required input state as a parameter and returns either a value paired with an output state or some kind of exceptional value. Examples include `StateT.run`, `ExceptT.run`, and `Id.run`. _Adequacy lemmas_ provide a bridge between statements about invocations of monadic programs and those programs' weakest precondition semantics as given by their `WP` instances. They show that a property about the invocation is true if its weakest precondition is true.

Soundness lemma for `Id.run`. Derived from `WPSound.of_wp_canReturn`: `Id.run prog = x`
is the `MonadAttach.CanReturn prog x` witness.

Soundness lemma for `StateM.run`: `Id`-specialization of `StateT.of_wp_run`.

Soundness lemma for `StateM.run'`: `Id`-specialization of `StateT.of_wp_run`.

Soundness lemma for `ReaderM.run`: `Id`-specialization of `ReaderT.of_wp_run`.

Soundness lemma for `Except`: `Id`-specialization of `ExceptT.of_wp_run`.

Soundness lemma for `EStateM.run`.
Useful if you want to prove a property about an expression `x` defined as `EStateM.run prog s` and
you want to use `mvcgen` to reason about `prog`.

== Hoare Triples

A _Hoare triple_ consists of a precondition, a program, and a postcondition. Running the program in a state for which the precondition is true results in a state where the postcondition is true.

A Hoare triple for reasoning about monadic programs. A Hoare triple `Triple x P Q` is a
_specification_ for `x`: if assertion `P` holds before `x`, then postcondition `Q` holds after
running `x`.

`⦃P⦄ x ⦃Q⦄` is convenient syntax for `Triple x P Q`.

Hoare Triples

`⦃P⦄ x ⦃Q⦄` is syntactic sugar for `Triple x P Q`.

Conjunction for two Hoare triple specifications of a program `x`.
This theorem is useful for decomposing proofs, because unrelated facts about `x` can be proven
separately and then combined with this theorem.

Modus ponens for two Hoare triple specifications of a program `x`.
This theorem is useful for separating proofs. If `h₁ : Triple x P₁ Q₁` proves a basic property about
`x` and `h₂ : Triple x P₂ (Q₁ →ₚ Q₂)` is an advanced proof for `Q₂` that builds on the basic proof
for `Q₁`, then `mp x h₁ h₂` is a proof for `Q₂` about `x`.

== Specification Lemmas

_Specification lemmas_ are designated theorems that associate Hoare triples with functions. When `mvcgen` encounters a function, it checks whether there are any registered specification lemmas and attempts to use them to discharge intermediate verification conditions. If there is no applicable specification lemma, then the connection between the statement's pre- and postconditions will become a verification condition. Specification lemmas allow compositional reasoning about libraries of monadic code.

When applied to a theorem whose statement is a Hoare triple, the `spec` attribute registers the theorem as a specification lemma. These lemmas are used in order of priority.

The `spec` attribute may also be applied to definitions. On definitions, it indicates that the definition should be unfolded during verification condition generation.

Specification Lemmas

Marks a specification for the `vcgen` tactic.

- On a theorem `foo_spec : ⦃P⦄ foo a b c ⦃Q⦄`, `vcgen` uses `foo_spec` for calls to `foo`.
- On a definition `foo` or an equation that `@[simp]` accepts, `vcgen` rewrites calls with its
  equations.

Universally-quantified variables in specification lemmas can be used to relate input states to output states and return values. These variables are referred to as _schematic variables_.

Schematic Variables

The function `double` doubles the value of a `Nat` state:

```lean
def double : StateM Nat Unit := do
  modify (2 * ·)
```

Its specification should _relate_ the initial and final states, but it cannot know their precise values. The specification uses a schematic variable to stand for the initial state:

```lean
theorem double_spec :
    ⦃ fun s => ⌜s = n⌝ ⦄ double ⦃ ⇓ () s => ⌜s = 2 * n⌝ ⦄ := by
  simp [double]
  mvcgen with grind
```

The assertion in the precondition is a function because the `PostShape` of `StateM Nat` is `.arg Nat .pure`, and `Assertion (.arg Nat .pure)` is `SPred [Nat]`.

== Invariant Specifications

These types are used in invariants. The specification lemmas for `ForIn.forIn` and `ForIn'.forIn'` take parameters of type `Invariant`, and `mvcgen` ensures that invariants are not accidentally generated by other automation.

The type of loop invariants used by the specifications of `for ... in ...` loops.
A loop invariant is a `PostCond` that takes as parameters

- A `List.Cursor xs` representing the iteration state of the loop. It is parameterized by the list
  of elements `xs` that the `for` loop iterates over.
- A state tuple of type `β`, which will be a nesting of `MProd`s representing the elaboration of
  `let mut` variables and early return.

The loop specification lemmas will use this in the following way:
Before entering the loop, the cursor's prefix is empty and the suffix is `xs`.
After leaving the loop, the cursor's prefix is `xs` and the suffix is empty.
During the induction step, the invariant holds for a suffix with head element `x`.
After running the loop body, the invariant then holds after shifting `x` to the prefix.

Helper definition for specifying loop invariants for loops with early return.

`for ... in ...` loops with early return of type `γ` elaborate to a call like this:

```
forIn (β := MProd (Option γ) ...) (b := ⟨none, ...⟩) collection loopBody
```

Note that the first component of the `MProd` state tuple is the optional early return value.
It is `none` as long as there was no early return and `some r` if the loop returned early with `r`.

This function allows to specify different invariants for the loop body depending on whether the loop
terminated early or not. When there was an early return, the loop has effectively finished, which is
encoded by the additional `⌜xs.suffix = []⌝` assertion in the invariant. This assertion is vital for
successfully proving the induction step, as it contradicts with the assumption that
`xs.suffix = x::rest` of the inductive hypothesis at the start of the loop body, meaning that users
won't need to prove anything about the bogus case where the loop has returned early yet takes
another iteration of the loop body.

Invariants use lists to model the sequence of values in a `for` loop. The current position in the loop is tracked with a `List.Cursor` that represents a position in a list as a combination of the elements to the left of the position and the elements to the right. This type is not a traditional zipper, in which the prefix is reversed for efficient movement: it is intended for use in specifications and proofs, not in run-time code, so the prefix is in the original order.

A pointer at a specific location in a list. List cursors are used in loop invariants for the
`mvcgen` tactic.

Moving the cursor to the left or right takes time linear in the current position of the cursor, so
this data structure is not appropriate for run-time code.

```lean
List.Cursor.mk.{u}
```

The elements before to the current position in the list.

The elements starting at the current position. If the position is after the last element of the
list, then the suffix is empty; otherwise, the first element of the suffix is the current element
that the cursor points to.

Appending the prefix to the suffix yields the original list.

Creates a cursor at position `n` in the list `l`.
The prefix contains the first `n` elements, and the suffix contains the remaining elements.
If `n` is larger than the length of the list, the cursor is positioned at the end of the list.

The position of the cursor in the list.
It's a shortcut for the number of elements in the prefix.

Returns the element at the current cursor position.

Requires that is a current element: the suffix must be non-empty, so the cursor is not at the end of
the list.

Advances the cursor by one position, moving the current element from the suffix to the prefix.

Requires that the cursor is not already at the end of the list.

Creates a cursor at the beginning of the list (position 0).
The prefix is empty and the suffix is the entire list.

Creates a cursor at the end of the list.
The prefix is the entire list and the suffix is empty.
