#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "About:  ctorResultingTypeMismatch")

In an inductive declaration, the resulting type of each constructor must match the type being declared; if it does not, this error is raised. That is, every constructor of an inductive type must return a value of that type. See the #cross-link("/chapters/04-type-system/04-inductive-types.typ")[Inductive Types] manual section for additional details. Note that it is possible to omit the resulting type for a constructor if the inductive type being defined has no indices.

== Examples

Typo in Resulting Type

```lean
inductive Tree (α : Type) where
  | leaf : Tree α
  | node : α → Tree α → Treee α
```

#lean-output("error")[
```text
Unexpected resulting type for constructor `Tree.node`: Expected an application of
  Tree
but found
  ?m.2
```
]

```lean
inductive Tree (α : Type) where
  | leaf : Tree α
  | node : α → Tree α → Tree α
```

Missing Resulting Type After Constructor Parameter

```lean
inductive Credential where
  | pin      : Nat
  | password : String
```

#lean-output("error")[
```text
Unexpected resulting type for constructor `Credential.pin`: Expected
  Credential
but found
  Nat
```
]

```lean
inductive Credential where
  | pin      : Nat → Credential
  | password : String → Credential
```

```lean
inductive Credential where
  | pin (num : Nat)
  | password (str : String)
```

If the type of a constructor is annotated, the full type—including the resulting type—must be provided. Alternatively, constructor parameters can be written using named binders; this allows the omission of the constructor's resulting type because it contains no indices.
