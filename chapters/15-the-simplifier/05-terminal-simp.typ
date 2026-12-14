#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "15.5. Terminal vs Non-Terminal Positions")

#metadata(none) <terminal-simp>

To write maintainable proofs, avoid using `simp` without `only` unless it closes the goal. Such uses of `simp` that do not close a goal are referred to as _non-terminal simps_. This is because additions to the default simp set may make `simp` more powerful or just cause it to select a different sequence of rewrites and arrive at a different simp normal form. When `only` is specified, additional lemmas will not affect that invocation of the tactic. In practice, terminal uses of `simp` are not nearly as likely to be broken by the addition of new simp lemmas, and when they are, it's easier to understand the issue and fix it.

When working in non-terminal positions, `simp?` (or one of the other simplification tactics with `?` in their names) can be used to generate an appropriate invocation with `only`. Just as `apply?` or `rw?` suggest the use of relevant lemmas, `simp?` suggests an invocation of `simp` with a minimal simp set that was used to reach the normal form.

Using `simp?`

The non-terminal `simp?` in this proof suggests a smaller `simp` with `only`:

```lean
example (xs : Array Unit) : xs.size = 2 → xs = #[(), ()] := by
  intros
  ext
  simp?
  assumption
```

The suggested rewrite is:

#lean-output("info")[
```text
Try this:
  [apply] simp only [List.size_toArray, List.length_cons, List.length_nil, Nat.zero_add, Nat.reduceAdd]
```
]

which results in the more maintainable proof:

```lean
example (xs : Array Unit) : xs.size = 2 → xs = #[(), ()] := by
  intros
  ext
  simp only [
    List.size_toArray, List.length_cons, List.length_nil,
    Nat.zero_add, Nat.reduceAdd
  ]
  assumption
```
