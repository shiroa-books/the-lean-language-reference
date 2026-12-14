#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "8.3. Reduction")

#metadata(none) <axiom-reduction>

Even consistent axioms can cause difficulties. Definitional equality identifies terms modulo reduction rules. The ι-reduction rule specifies the interaction of recursors and constructors; because axioms are not constructors, it does not apply to them. Ordinarily, terms without free variables reduce to applications of constructors, but axioms can cause them to get “stuck,” resulting in large terms.

Axioms and Stuck Reduction

Adding an additional `0` to `Nat` with an axiom results in some definitional reductions getting stuck. In this example, two `Nat.succ` constructors are successfully moved to the outside of the term by reduction, but `Nat.rec` is unable to make further progress after encountering `Nat.otherZero`.

```lean
axiom Nat.otherZero : Nat

#reduce 4 + (Nat.otherZero + 2)
```

#lean-output("info")[
```text
((Nat.rec ⟨fun x => x, PUnit.unit⟩ (fun n n_ih => ⟨fun x => (n_ih.1 x).succ, n_ih⟩) Nat.otherZero).1 4).succ.succ
```
]

Furthermore, the Lean compiler is not able to generate code for axioms. At runtime, Lean values must be represented by concrete data in memory, but axioms do not have a concrete representation. Definitions that contain non-proof code that relies on axioms must be marked `noncomputable` and can't be compiled.

Axioms and Compilation

Adding an additional `0` to `Nat` with an axiom makes it so functions that use it can't be compiled. In particular, `List.length'` returns the axiom `Nat.otherZero` instead of `Nat.zero` as the length of the empty list.

```lean
axiom Nat.otherZero : Nat

def List.length' : List α → Nat
  | [] => Nat.otherZero
  | _ :: _ => xs.length
```

#lean-output("error")[
```text
`Nat.otherZero` not supported by code generator; consider marking definition as `noncomputable`
```
]

Axioms used in proofs rather than programs do not prevent a function from being compiled. The compiler does not generate code for proofs, so axioms in proofs are no problem. `nextOdd` computes the next odd number from a `Nat`, which may be the number itself or one greater:

```lean
def nextOdd (k : Nat) :
    { n : Nat // n % 2 = 1 ∧ (n = k ∨ n = k + 1) } where
  val := if k % 2 = 1 then k else k + 1
  property := by
    by_cases k % 2 = 1 <;>
    simp [*] <;> omega
```

The tactic proof generates a term that transitively relies on three axioms:

```lean
#print axioms nextOdd
```

#lean-output("info")[
```text
'nextOdd' depends on axioms: [propext, Classical.choice, Quot.sound]
```
]

Because they occur only in a proof, the compiler has no problem generating code:

```lean
#eval (nextOdd 4, nextOdd 5)
```

#lean-output("info")[
```text
(5, 5)
```
]
