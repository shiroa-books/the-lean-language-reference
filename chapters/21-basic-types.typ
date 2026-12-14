#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21. Basic Types", is-chapter: true)

#metadata(none) <basic-types>

Lean includes a number of built-in types that are specially supported by the compiler. Some, such as `Nat`, additionally have special support in the kernel. Other types don't have special compiler support _per se_, but rely in important ways on the internal representation of types for performance reasons.
