#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "8.5. Displaying Axiom Dependencies")

#metadata(none) <print-axioms>

The command `#print axioms`, followed by a defined identifier, displays all the axioms that a definition transitively relies on. In other words, if a proof uses another proof, which itself uses an axiom, then the axiom is reported by `#print axioms` for both.

This can be used to audit the assumptions made by a proof, for instance detecting that a proof transitively depends on the `sorry` tactic.

```lean
def lazy : 4 == 2 + 1 + 1 := by sorry
```

```lean
#print axioms lazy
```

#lean-output("info")[
```text
'lazy' depends on axioms: [sorryAx]
```
]

Printing Axioms of Simple Definitions

Consider the following three constants:

```lean
def addThree (n : Nat) : Nat := 1 + n + 2
theorem excluded_middle (P : Prop) : P ∨ ¬ P := Classical.em P
theorem simple_equality (P : Prop) : (P ∨ False) = P := or_false P
```

Regular functions like `addThree` that we might want to actually evaluation typically do not depend on any axioms:

```lean
#print axioms addThree
```

#lean-output("info")[
```text
'addThree' does not depend on any axioms
```
]

The excluded middle theorem is only true if we use classical reasoning, so the foundation for classical reasoning shows up alongside other axioms:

```lean
#print axioms excluded_middle
```

#lean-output("info")[
```text
'excluded_middle' depends on axioms: [propext, Classical.choice, Quot.sound]
```
]

Finally, the idea that two equivalent propositions are equal directly relies on propositional extensionality.

```lean
#print axioms simple_equality
```

#lean-output("info")[
```text
'simple_equality' depends on axioms: [propext]
```
]

Using `#print axioms` with `#guard_msgs`

You can use `#print axioms` together with `#guard_msgs` to ensure that updates to libraries from other projects cannot silently introduce unwanted dependencies on axioms.

For example, if the proof of `double_neg_elim` below changed in such a way that it used more axioms than those listed, then the `#guard_msgs` command would report an error.

```lean
theorem double_neg_elim (P : Prop) : (¬ ¬ P) = P :=
  propext Classical.not_not

/--
info: 'double_neg_elim' depends on axioms:
  [propext, Classical.choice, Quot.sound]
-/
#guard_msgs (whitespace := lax) in
#print axioms double_neg_elim
```
