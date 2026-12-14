#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13.10. Type Ascription")

_Type ascriptions_ explicitly annotate terms with their types. They are a way to provide Lean with the expected type for a term. This type must be definitionally equal to the type that is expected based on the term's context. Type ascriptions are useful for more than just documenting a program:

- There may not be sufficient information in the program text to derive a type for a term. Ascriptions are one way to provide the type.
- An inferred type may not be the one that was desired for a term.
- The expected type of a term is used to drive the insertion of coercions, and ascriptions are one way to control where coercions are inserted.

Postfix Type Ascriptions

Type ascriptions must be surrounded by parentheses. They indicate that the first term's type is the second term.

In cases where the term that requires a type ascription is long, such as a tactic proof or a `do` block, the postfix type ascription with its mandatory parentheses can be difficult to read. Additionally, for both proofs and `do` blocks, the term's type is essential to its interpretation. In these cases, the prefix versions can be easier to read.

Prefix Type Ascriptions

When the term in the body of `show` is a tactic proof, the keyword `from` may be omitted.

Ascribing Statements to Proofs

This example is unable to execute the tactic proof because the desired proposition is not known. As part of running the earlier tactics, the proposition is automatically refined to be one that the tactics could prove. However, their default cases fill it out incorrectly, leading to a proof that fails.

```lean
example (n : Nat) := by
  induction n
  next => rfl
  next n' ih =>
    simp only [HAdd.hAdd, Add.add, Nat.add] at *
    rewrite [ih]
    rfl
```

#lean-output("error")[
```text
Invalid rewrite argument: Expected an equality or iff proof or definition name, but `ih` is a proof of
  0 ≍ n'
```
]

A prefix type ascription with `show` can be used to provide the proposition being proved. This can be useful in syntactic contexts where adding it as a local definition would be inconvenient.

```lean
example (n : Nat) := show 0 + n = n by
  induction n
  next => rfl
  next n' ih =>
    simp only [HAdd.hAdd, Add.add, Nat.add] at *
    rewrite [ih]
    rfl
```

Ascribing Types to `do` Blocks

This example lacks sufficient type information to synthesize the `Pure` instance.

```lean
example := do
  return 5
```

#lean-output("error")[
```text
typeclass instance problem is stuck
  Pure ?m.7

Note: Lean will not try to resolve this typeclass instance problem because the type argument to `Pure` is a metavariable. This argument must be fully determined before Lean will try to resolve the typeclass.

Hint: Adding type annotations and supplying implicit arguments to functions can give Lean more information for typeclass resolution. For example, if you have a variable `x` that you intend to be a `Nat`, but Lean reports it as having an unresolved type like `?m`, replacing `x` with `(x : Nat)` can get typeclass resolution un-stuck.
```
]

A prefix type ascription with `show`, together with a hole, can be used to indicate the monad. The default `OfNat _ 5` instance provides enough type information to fill the hole with `Nat`.

```lean
example := show StateM String _ from do
  return 5
```

There is an important difference between postfix type ascriptions and `show`. Ordinary postfix type ascriptions change the type that is expected for the term, which can change the way that the term elaborates. After elaboration, however, Lean infers the type of the resulting term and uses that inferred type for further elaboration tasks. On the other hand, `show` elaborates to a term whose inferred type is the ascribed type. The difference can be observed when using generalized field notation, where the ascribed type is only guaranteed to be used to resolve fields when using `show`.

Postfix Ascription vs `show`

This definition establishes an alternative name for `List String`:

```lean
def Colors := List String
```

A postfix type ascription provides the type information that's needed to determine the implicit argument `String` to `List.nil`, but the resulting type is still `List String`:

```lean
#check ([] : Colors)
```

#lean-output("info")[
```text
[] : List String
```
]

When using `show`, on the other hand, the elaborated term is constructed in such a way that the inferred type is `Colors`:

```lean
#check (show Colors from [])
```

#lean-output("info")[
```text
have this := [];
this : Colors
```
]

This function is designed to be invoked using generalized field notation:

```lean
def Colors.hasYellow (cs : Colors) : Bool :=
  cs.any (·.toLower == "yellow")
```

Due to the differences in their inferred types, it can be used with `show`, but not with the postfix type ascription:

```lean
#eval ([] : Colors).hasYellow
```

#lean-output("error")[
```text
Invalid field `hasYellow`: The environment does not contain `List.hasYellow`, so it is not possible to project the field `hasYellow` from an expression
  []
of type `List String`
```
]

```lean
#eval (show Colors from []).hasYellow
```

#lean-output("info")[
```text
false
```
]
