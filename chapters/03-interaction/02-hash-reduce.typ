#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "3.2. Reducing Terms")

#metadata(none) <hash-reduce>

The `#reduce` command repeatedly applies reductions to a term until no further reductions are possible. Reductions are performed under binders, but to avoid unexpected slowdowns, proofs and types are skipped unless the corresponding options to `#reduce` are enabled. Unlike `#eval` command, reduction cannot have side effects and the result is displayed as a term rather than via a `ToString` or `Repr` instance.

Generally speaking, `#reduce` is primarily useful for diagnosing issues with definitional equality and proof terms, while `#eval` is more suitable for computing the value of a term. In particular, functions defined using well-founded recursion or as partial fixpoints are either very slow to compute with the reduction engine, or will not reduce at all.

Reducing Terms

`#reduce <expression>` reduces the expression `<expression>` to its normal form. This
involves applying reduction rules until no further reduction is possible.

By default, proofs and types within the expression are not reduced. Use modifiers
`(proofs := true)`  and `(types := true)` to reduce them.
Recall that propositions are types in Lean.

*Warning:* This can be a computationally expensive operation,
especially for complex expressions.

Consider using `#eval <expression>` for simple evaluation/execution
of expressions.

Reducing Functions

Reducing a term results in its normal form in Lean's logic. Because the underlying term is reduced and then displayed, there is no need for a `ToString` or `Repr` instance. Functions can be displayed just as well as any other term.

In some cases, this normal form is short and resembles a term that a person might write:

```lean
#reduce (fun x => x + 1)
```

#lean-output("info")[
```text
fun x => x.succ
```
]

In other cases, the details of #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[the elaboration of functions] such as addition to Lean's core logic are exposed:

```lean
#reduce (fun x => 1 + x)
```

#lean-output("info")[
```text
fun x => (Nat.rec ⟨fun x => x, PUnit.unit⟩ (fun n n_ih => ⟨fun x => (n_ih.1 x).succ, n_ih⟩) x).1 1
```
]
