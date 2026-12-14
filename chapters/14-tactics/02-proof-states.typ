#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "14.2. Reading Proof States")

#metadata(none) <proof-states>

The goals in a proof state are displayed in order, with the main goal on top. Goals may be either named or anonymous. Named goals are indicated with `case` at the top (called a _case label_), while anonymous goals have no such indicator. Tactics assign goal names, typically on the basis of constructor names, parameter names, structure field names, or the nature of the reasoning step implemented by the tactic.

Named goals

This proof state contains four goals, all of which are named. This is part of a proof that the `Monad Option` instance is lawful (that is, to provide the `LawfulMonad Option` instance), and the case names (highlighted below) come from the names of the fields of `LawfulMonad`.

```
case bind_pure_comp
α β : Type ?u.9
f : α → β
x : Option α
⊢ (do
      let a ← x
      pure (f a)) =
    f <$> x

case bind_map
α β : Type ?u.9
f : Option (α → β)
x : Option α
⊢ (do
      let x_1 ← f
      x_1 <$> x) =
    f <*> x

case pure_bind
α β : Type ?u.9
x : α
f : α → Option β
⊢ pure x >>= f = f x

case bind_assoc
α β γ : Type ?u.9
x : Option α
f : α → Option β
g : β → Option γ
⊢ x >>= f >>= g = x >>= fun x => f x >>= g
```

Anonymous Goals

This proof state contains a single anonymous goal.

```
n k : Nat
⊢ n + k = k + n
```

The `case` and `case'` tactics can be used to select a new main goal using the desired goal's name. When names are assigned in the context of a goal which itself has a name, the new goals' names are appended to the main goal's name with a dot (`'.', Unicode FULL STOP (0x2e)`) between them.

Hierarchical Goal Names

In the course of an attempt to prove `∀ (n k : Nat), n + k = k + n`, this proof state can occur:

```
case zero
k : Nat
⊢ 0 + k = k + 0

case succ
k n✝ : Nat
a✝ : n✝ + k = k + n✝
⊢ n✝ + 1 + k = k + (n✝ + 1)
```

After `induction k`, the two new cases' names have `zero` as a prefix, because they were created in a goal named `zero`:

```
case zero.zero
⊢ 0 + 0 = 0 + 0

case zero.succ
n✝ : Nat
a✝ : 0 + n✝ = n✝ + 0
⊢ 0 + (n✝ + 1) = n✝ + 1 + 0

case succ
k n✝ : Nat
a✝ : n✝ + k = k + n✝
⊢ n✝ + 1 + k = k + (n✝ + 1)
```

Each goal consists of a sequence of assumptions and a desired conclusion. Each assumption has a name and a type; the conclusion is a type. Assumptions are either arbitrary elements of some type or statements that are presumed true.

Assumption Names and Conclusion

This goal has four assumptions:

```
case cons
α : Type ?u.3
x : α
xs : List α
ih : xs ++ [] = xs
⊢ x :: xs ++ [] = x :: xs
```

They are:

- `α`, an arbitrary type
- `x`, an arbitrary `α`
- `xs`, an arbitrary `List α`
- `ih`, an induction hypothesis that asserts that appending the empty list to `xs` is equal to `xs`.

The conclusion is the statement that prepending `x` to both sides of the equality in the induction hypothesis results in equal lists.

Some assumptions are _inaccessible_,   which means that they cannot be referred to explicitly by name. Inaccessible assumptions occur when an assumption is created without a specified name or when the assumption's name is shadowed by a later assumption. Inaccessible assumptions should be regarded as anonymous; they are presented as if they had names because they may be referred to in later assumptions or in the conclusion, and displaying a name allows these references to be distinguished from one another. In particular, inaccessible assumptions are presented with daggers (`†`) after their names.

Accessible Assumption Names

In this proof state, all assumptions are accessible.

```
case bind_pure_comp
α β : Type ?u.3
f : α → β
x : Option α
⊢ (do
      let a ← x
      pure (f a)) =
    f <$> x
```

Inaccessible Assumption Names

In this proof state, only the first and third assumptions are accessible. The second and fourth are inaccessible, and their names include a dagger to indicate that they cannot be referenced.

```
case bind_pure_comp
α β✝ : Type ?u.3
f : α → β✝
x✝ : Option α
⊢ (do
      let a ← x✝
      pure (f a)) =
    f <$> x✝
```

Inaccessible assumptions can still be used. Tactics such as `assumption` or `simp` can scan the entire list of assumptions, finding one that is useful, and `contradiction` can eliminate the current goal by finding an impossible assumption without naming it. Other tactics, such as `rename_i` and `next`, can be used to name inaccessible assumptions, making them accessible. Additionally, assumptions can be referred to by their type, by writing the type in single guillemets.

Assumptions by Type

Single guillemets around a term represent a reference to some term in scope with that type.

This can be used to refer to local lemmas by their theorem statement rather than by name, or to refer to assumptions regardless of whether they have explicit names.

Assumptions by Type

In the following proof, `cases` is repeatedly used to analyze a number. At the beginning of the proof, the number is named `x`, but `cases` generates an inaccessible name for subsequent numbers. Rather than providing names, the proof takes advantage of the fact that there is a single assumption of type `Nat` at any given time and uses `‹Nat›` to refer to it. After the iteration, there is an assumption that `n + 3 < 3`, which `contradiction` can use to remove the goal from consideration.

```lean
example : x < 3 → x ∈ [0, 1, 2] := by
  intros
  iterate 3
    cases ‹Nat›
    . decide
  contradiction
```

Assumptions by Type, Outside Proofs

Single-guillemet syntax also works outside of proofs:

```lean
#eval
  let x := 1
  let y := 2
  ‹Nat›
```

#lean-output("info")[
```text
2
```
]

This is generally not a good idea for non-propositions, however—when it matters _which_ element of a type is selected, it's better to select it explicitly.

== Hiding Proofs and Large Terms <hiding-terms-in-proof-states>

Terms in proof states can be quite big, and there may be many assumptions. Because of definitional proof irrelevance, proof terms typically give little useful information. By default, they are not shown in goals in proof states unless they are _atomic_, meaning that they contain no subterms. Hiding proofs is controlled by two options: `pp.proofs` turns the feature on and off, while `pp.proofs.threshold` determines a size threshold for proof hiding.

Hiding Proof Terms

In this proof state, the proof that `0 < n` is hidden.

```
n : Nat
i : Fin n
gt : ↑i > 5
⊢ ⟨0, ⋯⟩ < i
```

```lean
false
```

```lean
0
```

Additionally, non-proof terms may be hidden when they are too large. In particular, Lean will hide terms that are below a configurable depth threshold, and it will hide the remainder of a term once a certain amount in total has been printed. Showing deep terms can be enabled or disabled with the option `pp.deepTerms`, and the depth threshold can be configured with the option `pp.deepTerms.threshold`. The maximum number of pretty printer steps can be configured with the option `pp.maxSteps`. Printing very large terms can lead to slowdowns or even stack overflows in tooling; please be conservative when adjusting these options' values.

```lean
false
```

```lean
50
```

```lean
5000
```

== Metavariables <metavariables-in-proofs>

Terms that begin with a question mark are _metavariables_ that correspond to an unknown value. They may stand for either universe levels or for terms. Some metavariables arise as part of Lean's elaboration process, when not enough information is yet available to determine a value. These metavariables' names have a numeric component at the end, such as `?m.392` or `?u.498`. Other metavariables come into existence as a result of tactics or synthetic holes. These metavariables' names do not have a numeric component. Metavariables that result from tactics frequently appear as goals whose case labels match the name of the metavariable.

Universe Level Metavariables

In this proof state, the universe level of `α` is unknown:

```
α : Type ?u.4
x : α
xs : List α
elem : x ∈ xs
⊢ xs.length > 0
```

Type Metavariables

In this proof state, the type of list elements is unknown. The metavariable is repeated because the unknown type must be the same in both positions.

```
x : ?m.8
xs : List ?m.8
elem : x ∈ xs
⊢ xs.length > 0
```

Metavariables in Proofs

In this proof state,

```
i j k : Nat
h1 : i < j
h2 : j < k
⊢ i < k
```

applying the tactic `apply Nat.lt_trans` results in the following proof state, in which the middle value of the transitivity step `?m` is unknown:

```
case h₁
i j k : Nat
h1 : i < j
h2 : j < k
⊢ i < ?m

case a
i j k : Nat
h1 : i < j
h2 : j < k
⊢ ?m < k

case m
i j k : Nat
h1 : i < j
h2 : j < k
⊢ Nat
```

Explicitly-Created Metavariables

Explicit named holes are represented by metavariables, and additionally give rise to proof goals. In this proof state,

```
i j k : Nat
h1 : i < j
h2 : j < k
⊢ i < k
```

applying the tactic `apply @Nat.lt_trans i ?middle k ?p1 ?p2` results in the following proof state, in which the middle value of the transitivity step `?middle` is unknown and goals have been created for each of the named holes in the term:

```
case middle
i j k : Nat
h1 : i < j
h2 : j < k
⊢ Nat

case p1
i j k : Nat
h1 : i < j
h2 : j < k
⊢ i < ?middle

case p2
i j k : Nat
h1 : i < j
h2 : j < k
⊢ ?middle < k
```

The display of metavariable numbers can be disabled using the `pp.mvars`. This can be useful when using features such as `#guard_msgs` that match Lean's output against a desired string, which is very useful when writing tests for custom tactics.

```lean
true
```
