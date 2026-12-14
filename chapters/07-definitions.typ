#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "7. Definitions", is-chapter: true)

#metadata(none) <definitions>

The following commands in Lean are definition-like:

- `def`
- `abbrev`
- `example`
- `theorem`
- `opaque`

All of these commands cause Lean to elaborate a term based on a signature. With the exception of `example`, which discards the result, the resulting expression in Lean's core language is saved for future use in the environment. The `instance` command is described in the #cross-link("/chapters/10-type-classes/02-instance-declarations.typ")[section on instance declarations].
