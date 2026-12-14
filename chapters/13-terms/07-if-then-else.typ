#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13.7. Conditionals")

#metadata(none) <if-then-else>

The conditional expression is used to check whether a proposition is true or false.#footnote[Despite their syntactic similarity, the `if` used #cross-link("/chapters/14-tactics/03-tactic-language.typ")[in the tactic language] and the `if` used #cross-link("/chapters/14-tactics/03-tactic-language.typ")[in `do`-notation] are separate syntactic forms, documented in their own sections.] This requires that the proposition has a `Decidable` instance, because it's not possible to check whether _arbitrary_ propositions are true or false. There is also a coercion from `Bool` to `Prop` that results in a decidable proposition (namely, that the `Bool` in question is equal to `true`), described in the #cross-link("/chapters/10-type-classes/05-basic-classes.typ")[section on decidability].

There are two versions of the conditional expression: one simply performs a case distinction, while the other additionally adds an assumption about the proposition's truth or falsity to the local context. This allows run-time checks to generate compile-time evidence that can be used to statically rule out errors.

Conditionals

Without a name annotation, the conditional expression expresses only control flow.

With the name annotation, the branches of the `if` have access to a local assumption that the proposition is respectively true or false.

Checking Array Bounds

Array indexing requires evidence that the index in question is within the bounds of the array, so `getThird` does not elaborate.

```lean
def getThird (xs : Array α) : α := xs[2]
```

#lean-output("error")[
```text
failed to prove index is valid, possible solutions:
  - Use `have`-expressions to prove the index is valid
  - Use `a[i]!` notation instead, runtime check is performed, and 'Panic' error message is produced if index is not valid
  - Use `a[i]?` notation instead, result is an `Option` type
  - Use `a[i]'h` notation instead, where `h` is a proof that index is valid
α : Type ?u.3
xs : Array α
⊢ 2 < xs.size
```
]

Relaxing the return type to `Option` and adding a bounds check results in the same error. This is because the proof that the index is in bounds was not added to the local context.

```lean
def getThird (xs : Array α) : Option α :=
  if xs.size ≤ 2 then none
  else xs[2]
```

#lean-output("error")[
```text
failed to prove index is valid, possible solutions:
  - Use `have`-expressions to prove the index is valid
  - Use `a[i]!` notation instead, runtime check is performed, and 'Panic' error message is produced if index is not valid
  - Use `a[i]?` notation instead, result is an `Option` type
  - Use `a[i]'h` notation instead, where `h` is a proof that index is valid
α : Type ?u.3
xs : Array α
⊢ 2 < xs.size
```
]

Naming the proof `h` is sufficient to enable the tactics that perform bounds checking to succeed, even though it does not occur explicitly in the text of the program.

```lean
def getThird (xs : Array α) : Option α :=
  if h : xs.size ≤ 2 then none
  else xs[2]
```

There is also a pattern-matching version of `if`. If the pattern matches, then it takes the first branch, binding the pattern variables. If the pattern does not match, then it takes the second branch.

Pattern-Matching Conditionals

If a `Bool`-only conditional statement is ever needed, the `bif` variant can be used.

Boolean-Only Conditional
