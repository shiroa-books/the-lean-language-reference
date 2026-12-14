#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.13. Interactive Mode")

#metadata(none) <grind-interactive>

Because `grind` relies on the current set of #cross-link("/chapters/16-grind-tactic/07-e-matching.typ")[annotated lemmas], proofs may stop working or take longer to process when library annotations change. Additionally, as it searches for a proof, `grind` may attempt many steps that don't contribute to the final result, which can take time. A script can replace `grind`'s search, leading it directly down the successful proof path and instantiating precisely those lemmas that actually contribute to the proof. Rechecking such a proof is both faster and more resilient to library changes. This script feature is called `grind`'s _interactive mode_, and scripts are written in a special-purpose tactic language.

A script for `grind`'s interactive mode consists of `grind =>` followed by an indented block of `grind` tactics. Each of these tactics runs one of `grind`'s engines, instantiates a theorem, performs a case split, inspects the shared state, or manages the remaining goals. The steps operate on the same “whiteboard” that the automatic search uses: the equalities, inequalities, and Boolean facts that all prior steps have discovered, together with the equivalence classes derived from them.

Interactive mode can also be used to understand why `grind` is unable to complete a proof. The #link(<grind-interactive-inspect>)[inspection tactics] reveal the current state of the whiteboard, which may make it possible to notice a missing theorem instantiation or case split that a few explicit steps or an additional annotation in a library can supply. An explicit script can also make it easier for readers to understand _why_ `grind` succeeds.

Reading a `grind?` Proof

The structure `Two` can be thought of as a two-element array, indexed by `Bool` instead of `Nat`.

```lean
structure Two α where
  fst : α
  snd : α

namespace Two

def get (xs : Two α) (i : Bool) : α :=
  if i then xs.fst else xs.snd
```

The API for `Two` includes a number of lemmas, annotated for use with `grind`:

```lean
def both (x : α) : Two α := ⟨x, x⟩

def map (f : α → β) (xs : Two α) : Two β := ⟨f xs.fst, f xs.snd⟩

@[ext, grind ext]
theorem ext_get {xs ys : Two α}
    (h : ∀ i, xs.get i = ys.get i) : xs = ys := by
  cases xs; cases ys
  simp_all [get]

@[grind =]
theorem get_def {xs : Two α} {i} :
    xs.get i = if i then xs.fst else xs.snd := rfl

@[grind =]
theorem map_fst {f : α → β} {xs} :
    (map f xs).fst = f xs.fst := rfl

@[grind =]
theorem map_snd {f : α → β} {xs} :
    (map f xs).snd = f xs.snd := rfl

@[grind =]
theorem both_fst {x : α} : (both x).fst = x := rfl

@[grind =]
theorem both_snd {x : α} : (both x).snd = x := rfl

@[grind =]
theorem both_fst_eq_snd {x : α} :
    (both x).fst = (both x).snd := rfl
```

Using these lemmas, `grind` can prove that `Two.map` distributes over `Two.both`. Calling `grind?` results in multiple suggestions for more specific calls to `grind`, one of which is an interactive script:

```lean
theorem map_both {x : α} {f : α → β} :
    (both x).map f = both (f x) := by
  grind?
```

#lean-output("info")[
```text
Try these:
  [apply] grind only [= get_def, = both_fst, = map_fst, = both_snd, = map_snd, #3f5e, #a186]
  [apply] grind only [= get_def, = both_fst, = map_fst, = both_snd, = map_snd]
  [apply] grind =>
    cases #3f5e
    instantiate only [= get_def]
    cases #a186
    · instantiate only [= both_fst, = map_fst]
      instantiate only [= both_fst]
    · instantiate only [= both_snd, = map_snd]
      instantiate only [= both_snd]
```
]

The script makes the proof's two internal #link(<grind-interactive-cases>)[case splits] explicit.

During its search, `grind` also instantiates `Two.both_fst_eq_snd`, even though that equation contributes nothing to the proof. Because it does not end up contributing to the result, none of the suggested `grind` calls mention it; when rechecking these suggested versions, the overhead of this needless instantiation is avoided. Setting the `diagnostics` option reports how many times each theorem was instantiated:

```lean
set_option diagnostics true in
set_option diagnostics.threshold 1 in
example {x : α} {f : α → β} : (both x).map f = both (f x) := by
  grind
```

#lean-output("info")[
```text
[grind] Diagnostics
  [ematch] E-matching Diagnostics
    [thm] Theorem Instance Count
      [thm] both_snd ↦ 3
      [thm] both_fst ↦ 2
      [thm] both_fst_eq_snd ↦ 2
      [thm] get_def ↦ 2
      [thm] map_fst ↦ 1
      [thm] map_snd ↦ 1
  [split] Case splits
  [app] Applications
  [grind] Simplifier
    [simp] tried theorems (max: 15, num: 1):
    [simp] tried congruence theorems (max: 2, num: 1):
    use `set_option diagnostics.threshold <num>` to control threshold for reporting counters
```
]

The suggested interactive-mode `grind` does not instantiate `Two.both_fst_eq_snd`:

```lean
set_option diagnostics true in
set_option diagnostics.threshold 1 in
example {x : α} {f : α → β} : (both x).map f = both (f x) := by
  grind =>
    cases #3f5e
    instantiate only [= get_def]
    cases #a186
    · instantiate only [= both_fst, = map_fst]
      instantiate only [= both_fst]
    · instantiate only [= both_snd, = map_snd]
      instantiate only [= both_snd]
```

#lean-output("info")[
```text
[grind] Diagnostics
  [ematch] E-matching Diagnostics
    [thm] Theorem Instance Count
      [thm] both_fst ↦ 2
      [thm] both_snd ↦ 2
      [thm] get_def ↦ 2
      [thm] map_fst ↦ 1
      [thm] map_snd ↦ 1
  [split] Case splits
  [app] Applications
  [grind] Simplifier
    [simp] tried theorems (max: 13, num: 1):
    [simp] tried congruence theorems (max: 2, num: 1):
    use `set_option diagnostics.threshold <num>` to control threshold for reporting counters
```
]

== Entry Points <grind-interactive-entry>

There are two versions of `grind`'s interactive mode. The first, introduced with `grind =>`, is designed for controlling `grind` and automatically takes certain steps that are needed for most proofs. The other, introduced with `sym`, allows a higher degree of manual control and is intended for use in symbolic simulation workflows.

When used with a script, `grind` initializes the proof by introducing all hypotheses and then invoking proof by contradiction so the initial goal is always `False`. It then runs the script.

Interactive `grind`

Unlike `grind`, the `sym` tactic does not begin by introducing hypotheses or invoking proof by contradiction. The author of the script has full control over the context and goal.

Symbolic Simulation

Both tactics accept the same configuration options, the `only` modifier, and the bracketed list of theorems and parameters that ordinary `grind` accepts. Certain features that are invoked automatically by `grind` and manually in `sym` have dedicated tactics that are described in the #link(<grind-sym>)[symbolic simulation mode section].

The `grind?` tactic takes the same arguments as `grind` but does not support entering interactive mode. It #cross-link("/chapters/16-grind-tactic/02-grind-minimizing.typ")[suggests] an equivalent `grind only` call, as well as an equivalent script. Within an interactive `grind` script, the `finish?` and `cases?` tactics similarly suggest scripts.

== The `grind` Tactic Language <grind-interactive-steps>

The sequence of steps that follow `grind =>` is written in an indented block, with one step on each line; multiple steps may also be separated by `;`. As an alternative to indentation, they may be enclosed in braces. Such a sequence is represented by the syntax category `grindSeq`.

Just as in an ordinary Lean tactic script, `grind` tactics manipulate a proof state that consists of a sequence of goals, each of which consists of a sequence of assumptions and a conclusion. When there are no further goals, the proof is complete. Most tactics operate on the main goal, and #link(<grind-interactive-goals>)[goal-management tactics] redistribute goals across steps exactly as their ordinary tactic counterparts do. Additionally, `grind` tactics have access to the “whiteboard”.

=== Anchors

Several tactics refer to entries on the whiteboard by an _anchor_, written `#` followed by a hexadecimal number, as in `#1a`. These anchors take the place of names: they identify a specific fact, equivalence class, or case-split candidate. Anchors appear in the output of the inspection tactics or in filtered states. The `cases?` and `show_cases` tactics report the anchors that `cases` can act on.

An anchor is a stable hash of the term that it refers to. The hash function's input is computed from the term's structure while deliberately ignoring unstable implementation details such as internal names, implicit arguments, proofs, and `Decidable` instances. Local variables from the goal's initial context are hashed by their name and the number of prior variables with that same name, so that shadowing doesn't result in collisions. Variables introduced by `grind`'s case splitting are hashed according to the anchor of the term that was split, the specific branch that the variable is introduced in, and the variable's position in that branch's fields. This means that anchors are insensitive to many unrelated proof changes, but they may change if the structure of the referenced term changes or one of the variables that occurs in it is renamed. An anchor produced by `cases?` can therefore be saved in a script file as long as the referenced candidate remains unchanged.

In some cases, multiple terms may be assigned the same anchor. Instantiating with an anchor instantiates all terms that share the anchor, but case splitting requires more control. When multiple case split candidates share an anchor, they are assigned _ordinal disambiguators_: sequential numbers that track the order in which they were added to the whiteboard. These numbers are written after a `/`, so `#7a83/2` refers to the second term with anchor `#7a83`. Number `1` is assigned to the first term with a given anchor; thus, `#7a83/1` is equivalent to `#7a83`. Because they are assigned in order, ordinals are less stable than anchors; re-ordering hypotheses can change them.

Ordinal Disambiguators

Because anchors ignore implicit arguments, two case split candidates that differ only in an implicit argument are assigned the same anchor. The two hypotheses below differ only in the type at which `lookup` is used. This type is an implicit argument, so `cases?` displays two possibilities that share an anchor, each with an ordinal disambiguator:

```lean
example (lookup : {α : Type} → String → Option α)
    (h₁ : (lookup "host" : Option String) = none ∨
      (lookup "port" : Option String) = none)
    (h₂ : (lookup "host" : Option Nat) = none ∨
      (lookup "port" : Option Nat) = none) :
    False := by
  grind =>
    cases?
```

#lean-output("info")[
```text
Try these:
  [apply] cases #3b86 for
    lookup "host" = none ∨ lookup "port" = none
  [apply] cases #3b86/2 for
    lookup "host" = none ∨ lookup "port" = none
```
]

=== Filters

Any `grind` tactic may be followed by `|` and a _filter_ that selects some subset of the data in the `grind` state. The filtered state is then displayed both before and after the step runs, which is convenient for watching how a step changes the whiteboard. If the filter after `|` is empty, then the entire state matches.

Generation Filters

These filters are satisfied when the generation of the entry satisfies the indicated comparison against the numeral. Lower generations correspond to facts discovered earlier in the search.

Name Filters

This filter is satisfied when the identifier is the name of a local hypothesis or global constant and it occurs in the term.

Filter Expressions

Filters may be grouped with parentheses, negated, and combined with conjunction and disjunction. Both conjunction and disjunction are left-associative and have the same precedence, so use explicit parentheses for grouping.

Filters

```lean
inductive Color where | red | green
inductive Fruit where | cherry | lime

example (peel pulp : Fruit → Color)
    (h1 : peel .cherry = pulp .cherry)
    (h2 : ∀ f, pulp f = .red) :
    peel .cherry = .red := by
  grind =>
    instantiate | pulp
```

Following a step with `|` and a filter shows the matching part of the `grind` state in the editor, both before and after the step runs. Filtering by `| pulp` keeps only the entries that mention `pulp`. Before the round, these are `h2` and the equivalence class `{peel .cherry, pulp .cherry}` from `h1`:

```
[grind] Grind state
  [facts] Asserted facts
  [props] True propositions
    [_] ∀ (f : Fruit), pulp f = Color.red
  [eqc] Equivalence classes
    [eqc] {peel Fruit.cherry, pulp Fruit.cherry}
```

The false proposition `peel .cherry = .red` is omitted because it does not mention `pulp`. Instantiating `h2` at `.cherry` asserts `pulp .cherry = .red` and closes the goal, so `no grind state` is shown after.

== Goal Management and Sequencing <grind-interactive-goals>

These tactics don't invoke a solver or modify the `grind` state. They mirror the corresponding #cross-link("/chapters/14-tactics/03-tactic-language.typ")[control structures and tactics] in the primary tactic language.

`skip` does nothing.

`done` succeeds iff there are no remaining goals.

A sequence may be grouped with parentheses, written `( steps )`, which runs the enclosed steps on the current goals with no added effect. This grouping is used to delimit the scope of a control structure such as `first` or `repeat`.

- `case tag => tac` focuses on the goal with case name `tag` and solves it using `tac`,
  or else fails.
- `case tag x₁ ... xₙ => tac` additionally renames the `n` most recent hypotheses
  with inaccessible names to the given names.
- `case tag₁ | tag₂ => tac` is equivalent to `(case tag₁ => tac); (case tag₂ => tac)`.

`focus tac` focuses on the main goal, suppressing all other goals, and runs `tac` on it.
Usually `· tac`, which enforces that the goal is closed by `tac`, should be preferred.

`next => tac` focuses on the next goal and solves it using `tac`, or else fails.
`next x₁ ... xₙ => tac` additionally renames the `n` most recent hypotheses with
inaccessible names to the given names.

`· grindSeq` focuses on the main `grind` goal and tries to solve it using the given
sequence of `grind` tactics.

The bullet is shorthand for `next`. It focuses on the main goal, suppressing all others. It is an error if the enclosed tactic script does not result in a successful proof of the focused goal.

`all_goals tac` runs `tac` on each goal, concatenating the resulting goals.
If the tactic fails on any goal, the entire `all_goals` tactic fails.

`any_goals tac` applies the tactic `tac` to every goal,
concatenating the resulting goals for successful tactic applications.
If the tactic fails on all of the goals, the entire `any_goals` tactic fails.

This tactic is like `all_goals try tac` except that it fails if none of the applications of `tac` succeeds.

`first (tac) ...` runs each `tac` until one succeeds, or else fails.

`try tac` runs `tac` and succeeds even if `tac` failed.

`repeat tac` repeatedly applies `tac` so long as it succeeds.
The tactic `tac` may be a tactic sequence, and if `tac` fails at any point in its execution,
`repeat` will revert any partial changes that `tac` made to the tactic state.
The tactic `tac` should eventually fail, otherwise `repeat tac` will run indefinitely.

`fail_if_success t` fails if the tactic `t` succeeds.

`fail msg` is a tactic that always fails, and produces an error using the given message.

`tac <;> tac'` runs `tac` on the main goal and `tac'` on each produced goal,
concatenating all goals produced by `tac'`.

If the tactic fails on any of the subgoals, then the whole `<;>` tactic fails.

== Completing Proofs <grind-interactive-finish>

These tactics close goals, either by handing control back to `grind`'s automatic search or by escaping into Lean's ordinary tactic language. Goals may also be closed by one of the #link(<grind-interactive-solvers>)[theory solvers].

`finish` tries to close the current goal using `grind`'s default strategy

`finish?` tries to close the current goal using `grind`'s default strategy and suggests a tactic script.

When `finish?` closes a goal, it offers a code action that replaces the call with the script it discovered, just as `grind?` suggests a `grind only` call. This enables an interactive workflow where parts of the proof can be discovered by `grind` and then manually modified if needed.

Recording a `grind` Proof as an Interactive Script

`WithSucc` is closed under successor:

```lean
@[grind]
inductive WithSucc (pred : Nat → Prop): Nat → Prop where
  | base : pred n → WithSucc pred n
  | step : WithSucc pred n → WithSucc pred (n + 1)
```

`grind` proves `WithSucc pred 2` from a proof of `WithSucc pred 0` by instantiating `WithSucc.step` twice:

```lean
example (h : WithSucc pred 0) : WithSucc pred 2 := by
  grind
```

Following the goal with `=> finish?` instead closes it and reports a script that reproduces the proof:

```lean
example (h : WithSucc pred 0) : WithSucc pred 2 := by
  grind => finish?
```

Applying the suggested script makes each instantiation explicit:

```lean
example (h : WithSucc pred 0) : WithSucc pred 2 := by
  grind =>
    instantiate only [→ WithSucc.step]
    instantiate only [→ WithSucc.step]
```

The `sorry` tactic is a temporary placeholder for an incomplete tactic proof.

`admit` is a synonym for `sorry`.

Executes the given tactic block to close the current goal.

`exact e` closes the main goal if its target type matches that of `e`.

== Theory Solvers <grind-interactive-solvers>

Each of these tactics runs one of `grind`'s decision procedures on the current state.

`lia` linear integer arithmetic.

`linarith` linear arithmetic.

`ring` (commutative) rings and fields.

`ac` associativity and commutativity procedure.

== Theorem Instantiation <grind-interactive-instantiate>

These tactics add new facts to the `grind` state (that is, the “whiteboard”) by instantiating theorems.

Instantiates theorems using E-matching.
The `approx` modifier is just a marker for users to easily identify automatically generated `instantiate` tactics
that may have redundant arguments.

`instantiate` runs a single round of E-matching. By default, this round uses all of `grind`'s currently active theorems; the bracketed list supplies further theorems to instantiate alongside them, and an anchor adds a specific local theorem from the state. Running `show_local_thms` displays the local theorems' anchors. The bracketed list may additionally specify namespaces using the `namespace` keyword, which causes theorems with scoped `grind` attributes from the namespace to be used. The `only` modifier restricts the round to the listed theorems.

The `approx` modifier has no effect on how the step runs. It is a marker that appears in automatically generated scripts, such as those suggested by `grind?` and `finish?`, when `grind` cannot determine a precise list of theorems for the step. It signals that the listed theorems are an approximation that may need to be adjusted by hand.

Instantiating a Local Hypothesis

A hypothesis that is a quantified statement becomes a local theorem in the `grind` state. Because this hypothesis has no global name, it is instantiated by its anchor, which `show_local_thms` reports:

```lean
example (f : Nat → Nat) (h : ∀ n, f n ≤ n * n) :
    f 3 ≤ 9 := by
  grind =>
    show_local_thms
    instantiate [#110a]
```

#lean-output("info")[
```text
[thms] Local theorems
  [thm] #110a := ∀ (n : Nat), f n ≤ n * n
```
]

Instantiating `h` at `3` adds the fact `f 3 ≤ 3 * 3` to the state, from which `grind` concludes that `f 3 ≤ 9`.

Shorthand for `instantiate only`

Namespaces

The predicate `IsEmpty` is a roundabout way of stating that a list is empty. Within namespace `A`, the theorem `A.nil_IsEmpty` is used by `grind` to prove `IsEmpty []`.

```lean
def IsEmpty (xs : List α) : Prop := xs.length = 0

namespace A
@[scoped grind .]
theorem nil_IsEmpty : IsEmpty ([] : List α) := rfl

example : IsEmpty ([] : List String) := by grind
end A
```

Outside of the namespace, the theorem is not used:

```lean
example : IsEmpty ([] : List String) := by grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
h : ¬IsEmpty []
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
```
]

Specifying the `A` namespace in `instantiate` re-enables `A.nil_IsEmpty`:

```lean
example : IsEmpty ([] : List String) := by
  grind =>
    instantiate [namespace A]
```

Adds new case-splits using model-based theory combination.

== Case Analysis <grind-interactive-cases>

These tactics invoke `grind`'s #cross-link("/chapters/16-grind-tactic/06-grind-split.typ")[case splitting].

Performs a case-split on a logical connective, `match`-expression, `if-then-else`-expression,
or inductive predicate. The argument is an anchor referencing one of the case-split candidates
in the `grind` state. You can use `cases?` to select a specific candidate using a code action.
If multiple candidates match the anchor (e.g., they differ only in inaccessible variables),
an ordinal reference such as `#a56e/2` selects the second matching candidate.

A variant of `cases` that provides a code-action for selecting one of the candidate case-splits
available in the `grind` state.

Performs the next case-split. The case-split is selected using the same heuristic used by `finish`.

== State Inspection <grind-interactive-inspect>

Many of the tactics in this section take an optional filter as a parameter. This filter should be provided _without_ the `|` character, because that invokes the general state display mechanism instead of customizing the tactic's display.

Inspecting the Whiteboard

`show_state` prints the asserted facts, the true and false propositions, and the equivalence classes found so far:

```lean
inductive Color where | red | green
inductive Fruit where | cherry | lime

example (peel pulp : Fruit → Color)
    (h1 : peel .cherry = pulp .cherry)
    (h2 : ∀ f, pulp f = .red) :
    peel .cherry = .red := by
  grind =>
    show_state
    finish
```

#lean-output("info")[
```text
[grind] Grind state
  [facts] Asserted facts
  [props] True propositions
    [_] ∀ (f : Fruit), pulp f = Color.red
  [props] False propositions
    [_] peel Fruit.cherry = Color.red
  [eqc] Equivalence classes
    [eqc] {peel Fruit.cherry, pulp Fruit.cherry}
```
]

The class `{peel .cherry, pulp .cherry}` comes from `h1`. The universally quantified statement `h2` is not yet instantiated, so the proof is not complete until `finish` hands control back to `grind`'s search. The companion tactics `show_asserted`, `show_true`, `show_false`, and `show_eqcs` display individual sections of this state.

Show `grind` state.

Shows asserted facts.

Shows propositions known to be `True`.

Shows propositions known to be `False`.

Shows equivalence classes of terms.

Show case-split candidates.

Show active local theorems and their anchors for heuristic instantiation.

Shows the pending goals.

`show_term tac` runs `tac`, then displays the generated proof in the InfoView.

== Local Context and Naming <grind-interactive-context>

These tactics add hypotheses to the local context and make inaccessible names available to later steps.

The `have` tactic is for adding opaque definitions and hypotheses to the local context of the main goal.
The definitions forget their associated value and cannot be unfolded.

- `have h : t := e` adds the hypothesis `h : t` if `e` is a term of type `t`.
- `have h := e` uses the type of `e` for `t`.
- `have : t := e` and `have := e` use `this` for the name of the hypothesis.

A second form of `have`, written `have h : t` with no value, proves `t` from the current `grind` state using the default search strategy and adds it as a hypothesis.

Proves `<term>` using the current `grind` state and default search strategy.

`rename_i x_1 ... x_n` renames the last `n` inaccessible names using the given names.

`expose_names` renames all inaccessible variables with accessible names, making them available
for reference in generated tactics. However, this renaming introduces machine-generated names
that are not fully under user control. `expose_names` is primarily intended as a preamble for
generated `grind` tactic scripts.

== Configuration <grind-interactive-config>

These tactics run a sequence of `grind` tactics with modified options or configuration.

`set_option opt val in tacs` (the tactic) acts like `set_option opt val` at the command level,
but it sets the option only within the tactics `tacs`.

`set_config configItem+ in tacs` executes `tacs` with the updated configuration options `configItem+`

== Symbolic Simulation Mode <grind-sym>

The `sym` tactic is a lower-level version of `grind =>` that provides a higher degree of manual control over the state. When run, `sym` enters interactive mode without the eager introduction of hypotheses and use of proof by contradiction that `grind` performs.

When using `sym`, assumptions must be manually introduced, just as in the standard proof tactic language. Introducing an assumption moves it from the goal's conclusion into a new hypothesis. It is often also useful to add the assumption to the “whiteboard”, so that it participates in congruence closure and `grind`'s other processes. Adding a hypothesis or term to the whiteboard is called _internalization_. Once internalized, a hypothesis participates in congruence reasoning, constraint propagation, and the theory solvers; until then, `grind` does not reason about it.

The following tactics are available only after `sym`; they are not available in plain interactive `grind` because it carries out their operations automatically when needed.

`intro x₁ ... xₙ` introduces binders and internalizes them into the E-graph.
Only available in `sym =>` mode.
`intro` with no arguments introduces one binder with an inaccessible name.
Use `intro (internalize := false)` or `intro~` to skip internalization.

Introduction and Internalization

Introducing a hypothesis changes the goal and, by default, adds the hypothesis to the whiteboard:

`∀ (a b : Nat), a = b → b = a`

```
intro a b
```

When the current goal is an implication and the `grind` state is empty, running `intro` both adds the antecedent as an assumption and integrates it into the whiteboard. If the initial goal and grind state are:

```
case grind
a b : Nat
⊢ a = b → b = a
```

#lean-output("info")[
```text
[grind] Grind state
```
]

then running

```lean
intro h
```

results in a new assumption:

```
case grind
a b : Nat
h : a = b
⊢ b = a
```

This new assumption has also modified the `grind` state, which is now:

#lean-output("info")[
```text
[grind] Grind state
  [facts] Asserted facts
  [eqc] Equivalence classes
    [eqc] {a, b}
```
]

`∀ (a b : Nat), a = b → b = a`

```
intro a b
```

With the same goal and empty state:

```
case grind
a b : Nat
⊢ a = b → b = a
```

#lean-output("info")[
```text
[grind] Grind state
```
]

introducing without internalization:

```lean
intro (internalize := false) h
```

results in a modified goal but an empty state:

```
case grind
a b : Nat
h : a = b
⊢ b = a
```

#lean-output("info")[
```text
[grind] Grind state
```
]

The shorthand `intro~` introduces binders without internalizing them, equivalent to `intro (internalize := false)`.

`intros` introduces all remaining binders and internalizes them.
Only available in `sym =>` mode.
Use `intros (internalize := false)` or `intros~` to skip internalization.

The shorthand `intros~` introduces all remaining binders without internalizing them.

`apply t` applies theorem `t` as a backward rule.
Only available in `sym =>` mode.
When used with `repeat`, the backward rule is cached for efficiency.

`internalize` internalizes hypotheses into the grind E-graph.
Only available in `sym =>` mode.

- `internalize` internalizes the next hypothesis.
- `internalize <num>` internalizes the next `<num>` hypotheses.

`internalize_all` internalizes all pending hypotheses into the grind E-graph.
Only available in `sym =>` mode.

`by_contra` applies proof by contradiction, negating the target and making it `False`.
Only available in `sym =>` mode.

`rw [h₁, ..., hₙ]` rewrites the goal target using the given equations or iffs, left to right.
Use `← h` to rewrite right to left. Only available in `sym =>` mode, and it only rewrites the
target: in `sym =>` mode hypotheses are never modified.

Premises of a conditional rewrite rule that cannot be resolved by unification or type class
resolution become new goals.

`rw` is *not* a high-performance tactic: it does not exploit the maximal sharing maintained
by `sym =>` mode, and should be used for surgical changes to the goal, not for bulk
simplification. Use `simp`/`dsimp` variants for that.

`cbv` performs simplification that closely mimics call-by-value evaluation.
It reduces terms by unfolding definitions using their defining equations and
applying matcher equations. The unfolding is propositional, so `cbv` also works
with functions defined via well-founded recursion or partial fixpoints.

`cbv` reduces the goal target using call-by-value evaluation. For equation goals
(`lhs = rhs`), `cbv` automatically attempts `refl` after reduction to close the goal.

Unlike the standalone `cbv` tactic, this variant does not support the `at` location
syntax: in `sym =>` mode it only reduces the goal target.

`cbv` is not a finishing tactic in general: it may leave a new (simpler) goal.

The proofs produced by `cbv` only use the three standard axioms.
In particular, they do not require trust in the correctness of the code
generator.

This is a variant of `cbv` that only works in `sym =>` mode.

The `simp` and `dsimp` tactics in `sym` scripts run `grind`'s own simplifier, a separate implementation built for its internal representation of terms, with its own performance characteristics and feature set. This simplifier operates directly on that representation and avoids testing definitional equality. Instead of simp sets, it uses _named variants_: named bundles of simprocs (to be run before and after simplification) along with configuration overrides. Named variants are described in more detail #link(<grind-sym-simp-variants>)[in the next section].

`simp` applies the structural simplifier to the goal target.
Only available in `sym =>` mode.

- `simp` — uses the default (identity) variant
- `simp myVariant` — uses a named variant registered via `register_sym_simp`
- `simp [thm₁, thm₂, ...]` — default variant with extra rewrite theorems appended to `post`
- `simp myVariant [thm₁, thm₂, ...]` — named variant with extra theorems

The extra parameters may be theorems, local hypotheses, or definitions. For a definition `f`,
its equational theorems are used, and a non-recursive `f` is unfolded when none of them applies,
so `simp [f]` unfolds `f` applications like the default simplifier does. The side conditions
of conditional extra theorems are discharged by the variant's `discharger`. The default variant
discharges them using `grind`.

`dsimp` applies the definitional simplifier to the goal target.
Only available in `sym =>` mode.

- `dsimp` — uses the default (identity) variant
- `dsimp myVariant` — uses a named variant registered via `register_sym_dsimp`
- `dsimp [id₁, id₂, ...]` — default variant with extra declarations
- `dsimp myVariant [id₁, id₂, ...]` — named variant with extra declarations

The extra declarations may be local definitions to unfold, or `*` to unfold all of them,
`rfl`-theorems, or definitions. A definition `f` is unfolded under the same conditions as in the
default simplifier: a structurally recursive `f` only when its recursion argument reduces, and
any other `f` only when it is fully applied.

Bitvector decision procedures are also available. They are available in both `grind` and `sym` scripts and act on the goal. In `grind` or `sym` scripts, `bv_normalize` fails if it does not close the goal.

Close fixed-width `BitVec` and `Bool` goals by obtaining a proof from an external SAT solver and
verifying it inside Lean. The solvable goals are currently limited to

- the Lean equivalent of #link("https://smt-lib.org/logics-all.shtml#QF_BV")[`QF_BV`]
- automatically splitting up `structure`s that contain information about `BitVec` or `Bool`

```lean
example : ∀ (a b : BitVec 64), (a &&& b) + (a ^^^ b) = a ||| b := by
  intros
  bv_decide
```

If `bv_decide` encounters an unknown definition it will be treated like an unconstrained `BitVec`
variable. Sometimes this enables solving goals despite not understanding the definition because
the precise properties of the definition do not matter in the specific proof.

If `bv_decide` fails to close a goal it provides a counter-example, containing assignments for all
terms that were considered as variables.

In order to avoid calling a SAT solver every time, the proof can be cached with `bv_decide?`.

If solving your problem relies inherently on using associativity or commutativity, consider enabling
the `bv.ac_nf` option.

`bv_decide types [T₁, ..., Tₙ]` restricts the analysis of structures and enum inductives to
`T₁, ..., Tₙ`, treating all other ones as opaque variables.

Note: `bv_decide` trusts the correctness of the code generator and adds a axioms asserting its result.

Note: include `import Std.Tactic.BVDecide`

Suggest a proof script for a `bv_decide` tactic call. Useful for caching LRAT proofs.

Note: include `import Std.Tactic.BVDecide`

Run the normalization procedure of `bv_decide` only. Sometimes this is enough to solve basic
`BitVec` goals already.

Note: include `import Std.Tactic.BVDecide`

This tactic works just like `bv_decide` but skips calling a SAT solver by using a proof that is
already stored on disk. It is called with the name of an LRAT file in the same directory as the
current Lean file:

```lean
bv_check "proof.lrat"
```

=== Registering Simplification Variants <grind-sym-simp-variants>

Named variants, used by the `sym` versions of `simp` and `dsimp`, are declared using the `register_sym_simp` and `register_sym_dsimp` commands. Once registered, a variant is then selected by following `simp` or `dsimp` with that name.

Registering a `Sym.simp` Variant

Register a named `Sym.simp` variant.

```
register_sym_simp myVariant where
  pre  := telescope
  post := ground >> rewrite [thm1, thm2] with self
  discharger := grind
  maxSteps := 50000
```

Registering a `Sym.dsimp` Variant

Register a named `Sym.dsimp` variant.

```lean
register_sym_dsimp myVariant where
  pre  := match
  post := ground >> zeta_delta
  maxSteps := 50000
```

The fields in the `where` block are all optional:

/ `pre` and `post`: The simproc chains applied before and after simplification, respectively.
/ `maxSteps`: Bounds the number of simplification steps.
/ `maxDischargeDepth`: Bounds the depth of recursive side-goal discharge. Available only for `register_sym_simp`.
