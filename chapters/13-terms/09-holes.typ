#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13.9. Holes")

A _hole_ or _placeholder term_ is a term that indicates the absence of instructions to the elaborator. In terms, holes can be automatically filled when the surrounding context would only allow one type-correct term to be written where the hole is. Otherwise, a hole is an error. In patterns, holes represent universal patterns that can match anything.

Holes

Holes are written with underscores.

Filling Holes with Unification

The function `the` can be used similarly to `show` or a type ascription.

```lean
def the (α : Sort u) (x : α) : α := x
```

If the second parameter's type can be inferred, then the first parameter can be a hole. Both of these commands are equivalent:

```lean
#check the String "Hello!"

#check the _ "Hello"
```

When writing proofs, it can be convenient to explicitly introduce unknown values. This is done via _synthetic holes_, which are never solved by unification and may occur in multiple positions. They are primarily useful in tactic proofs, and are described in #cross-link("/chapters/14-tactics/02-proof-states.typ")[the section on metavariables in proofs].

Synthetic Holes
