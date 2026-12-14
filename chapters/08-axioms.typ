#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "8. Axioms", is-chapter: true)

#metadata(none) <axioms>

_Axioms_ are postulated constants. While the axiom's type must itself be a type (that is, it must have type `Sort u`), there are no further requirements. Axioms do not reduce to other terms.

Axioms can be used to experiment with the consequences of an idea before investing the time required to construct a model or prove a theorem. They can also be used to adopt reasoning principles that can't otherwise be accessed in Lean's type theory; Lean itself provides #cross-link("/chapters/08-axioms/04-standard-axioms.typ")[three such axioms] that are known to be consistent. However, axioms should be used with caution: axioms that are inconsistent with one another, or just false, undermine the very foundations of proofs. Lean automatically tracks the axioms that each proof depends on so that they can be audited.
