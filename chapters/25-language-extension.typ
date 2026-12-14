#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "25. Notations and Macros", is-chapter: true)

#metadata(none) <language-extension>

Different mathematical fields have their own notational conventions, and many notations are reused with differing meanings in different fields. It is important that formal developments are able to use established notations: formalizing mathematics is already difficult, and the mental overhead of translating between syntaxes can be substantial. At the same time, it's important to be able to control the scope of notational extensions. Many fields use related notations with very different meanings, and it should be possible to combine developments from these separate fields in a way where both readers and the system know which convention is in force in any given region of a file.

Lean addresses the problem of notational extensibility with a variety of mechanisms, each of which solves a different aspect of the problem. They can be combined flexibly to achieve the necessary results:

- The #cross-link("/chapters/02-elaboration-and-compilation/01-parser.typ")[_extensible parser_]  allows a great variety of notational conventions to be implemented declaratively, and combined flexibly.
- #cross-link("/chapters/02-elaboration-and-compilation/02-macro-and-elab.typ")[Macros] allow new syntax to be easily mapped to existing syntax, which is a simple way to provide meaning to new constructs. Due to hygiene and automatic propagation of source positions, this process doesn't interfere with Lean's interactive features.
- #cross-link("/chapters/02-elaboration-and-compilation/02-macro-and-elab.typ")[Elaborators] provide new syntax with the same tools available to Lean's own syntax in cases where a macro is insufficiently expressive.
- #cross-link("/chapters/25-language-extension/03-notations.typ")[Notations] allow the simultaneous definition of a parser extension, a macro, and a pretty printer. When defining infix, prefix, or postfix operators, #cross-link("/chapters/25-language-extension/01-operators.typ")[custom operators] automatically take care of precedence and associativity.
- Low-level parser extensions allow the parser to be extended in ways that modify its rules for tokens and whitespace, or that even completely replace Lean's syntax. This is an advanced topic that requires familiarity with Lean internals; nevertheless, the possibility of doing this without modifying the compiler is important. This reference manual is written using a language extension that replaces Lean's concrete syntax with a Markdown-like language for writing documents, but the source files are still Lean files.
