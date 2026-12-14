#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "15.1. Invoking the Simplifier")

#metadata(none) <simp-tactic-naming>

Lean's simplifier can be invoked in a variety of ways. The most common patterns are captured in a set of tactics. The #cross-link("/chapters/14-tactics/05-tactic-ref.typ")[tactic reference] contains a complete list of simplification tactics.

Simplification tactics all contain `simp` in their name. Aside from that, they are named according to a system of prefixes and suffixes that describe their functionality:

/ `-!` suffix: Sets the `autoUnfold` configuration option to `true`, causing the simplifier to unfold all definitions
/ `-?` suffix: Causes the simplifier to keep track of which rules it employed during simplification and suggest a minimal simp set as an edit to the tactic script
/ `-_arith` suffix: Enables the use of linear arithmetic simplification rules
/ `d-` prefix: Causes the simplifier to simplify only with rewrites that hold definitionally
/ `-_all` suffix: Causes the simplifier to repeatedly simplify all assumptions and the conclusion of the goal, taking as many hypotheses into account as possible, until no further simplification is possible

There are two further simplification tactics, `simpa` and `simpa!`, which are used to simultaneously simplify a goal and either a proof term or an assumption before discharging the goal. This simultaneous simplification makes proofs more robust to changes in the simp set.

== Parameters <simp-tactic-params>

The simplification tactics have the following grammar:

Simplification Tactics

In other words, an invocation of a simplification tactic takes the following modifiers, in order, all of which are optional:

- A set of #cross-link("/chapters/14-tactics/03-tactic-language.typ")[configuration options], which should include the fields of `Lean.Meta.Simp.Config` or `Lean.Meta.DSimp.Config`, depending on whether the simplifier being invoked is a version of `simp` or a version of `dsimp`.
- The `only` modifier excludes the default simp set, instead beginning with an empty#footnote[Technically, the simp set always includes `eq_self` and `iff_self` in order to discharge reflexive cases.] simp set.
- The lemma list adds or removes lemmas from the simp set. There are three ways to specify lemmas in the lemma list:

  - `*`, which adds all assumptions in the proof state to the simp set
  - `-` followed by a lemma, which removes the lemma from the simp set
  - A lemma specifier, consisting of the following in sequence:

    - An optional `↓` or `↑`, which respectively cause the lemma to be applied before or after entering a subterm (`↑` is the default). The simplifier typically simplifies subterms before attempting to simplify parent terms, as simplified arguments often make more rules applicable; `↓` causes the parent term to be simplified with the rule prior to the simplification of subterms.
    - An optional `←`, which causes equational lemmas to be used from right to left rather than from left to right.
    - A mandatory lemma, which can be a simp set name, a lemma name, or a term. Terms are treated as if they were named lemmas with fresh names.
- A location specifier, preceded by `at`, which consists of a sequence of locations. Locations may be:

  - The name of an assumption, indicating that its type should be simplified
  - An asterisk `*`, indicating that all assumptions and the conclusion should be simplified
  - A turnstile `⊢`, indicating that the conclusion should be simplified

  By default, only the conclusion is simplified.

Location specifiers for `simp`

In this proof state,

```
p : Nat → Prop
x : Nat
h : p (x + 5 + 2)
h' : p (3 + x + 9)
⊢ p (6 + x + 1)
```

the tactic `simp +arith` simplifies only the goal:

```
p : Nat → Prop
x : Nat
h : p (x + 5 + 2)
h' : p (3 + x + 9)
⊢ p (x + 7)
```

Invoking `simp +arith at h` yields a goal in which the hypothesis `h` has been simplified:

```
p : Nat → Prop
x : Nat
h' : p (3 + x + 9)
h : p (x + 7)
⊢ p (6 + x + 1)
```

The conclusion can be additionally simplified by adding `⊢`, that is, `simp +arith at h ⊢`:

```
p : Nat → Prop
x : Nat
h' : p (3 + x + 9)
h : p (x + 7)
⊢ p (x + 7)
```

Using `simp +arith at *` simplifies all assumptions together with the conclusion:

```
p : Nat → Prop
x : Nat
h : p (x + 7)
h' : p (x + 12)
⊢ p (x + 7)
```
