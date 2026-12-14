#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "8.4. Standard Axioms")

#metadata(none) <standard-axioms>

There are four standard axioms in Lean. The first three axioms are important parts of how mathematics is done in Lean:

- ```lean
  Classical.choice.{u} {α : Sort u} : Nonempty α → α
  ```
- ```lean
  propext {a b : Prop} : (a ↔ b) → a = b
  ```
- ```lean
  Quot.sound.{u} {α : Sort u}
    {r : α → α → Prop} {a b : α} :
    r a b → Quot.mk r a = Quot.mk r b
  ```

All three of these axioms are discussed in the book #link("https://lean-lang.org/theorem_proving_in_lean4/find/?domain=Verso.Genre.Manual.section&name=axioms-and-computation")[Theorem Proving in Lean].

The axiom `sorryAx` is used as part of the implementation of the `sorry` tactic and `sorry` term. Uses of this axiom are not intended to occur in finished proofs, as it can be used to prove anything:

- ```lean
  sorryAx {α : Sort u} (synthetic := true) : α
  ```

In addition to the standard axioms, proofs by native evaluation introduce a dedicated axiom for each computation that is asserted by the compiled code. These axioms track proofs that depend on the correctness of the entire compiler, and not just on the much smaller `kernel`.

Axioms and the `native_decide` Tactic

The `native_decide` tactic creates a bespoke axiom for each invocation. This allows each axiom to be audited for the precise statement that it proves.

```lean
def bigSum : (List.range 1_001).sum = 500_500 := by native_decide
#print axioms bigSum
```

#lean-output("info")[
```text
'bigSum' depends on axioms: [bigSum._native.native_decide.ax_1]
```
]

The axiom's type can be checked directly:

```lean
#check bigSum._native.native_decide.ax_1
```

#lean-output("info")[
```text
bigSum._native.native_decide.ax_1 : decide ((List.range 1001).sum = 500500) = true
```
]
