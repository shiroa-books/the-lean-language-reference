#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "8.1. Axiom Declarations")

#metadata(none) <axiom-declarations>

Axioms declarations include a name and a type:

Axiom Declarations

Axioms declarations may be modified with all possible #cross-link("/chapters/07-definitions/01-declaration-modifiers.typ")[declaration modifiers]. Documentation comments, attributes, `private`, and `protected` have the same meaning as for other declarations. The modifiers `partial`, `nonrec`, `noncomputable` and `unsafe` have no effect.
