#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Printing Axioms")

#metadata(none) <validating-printing-axioms>

The blue double check marks appear  even when there are explicit uses of `sorry` or incomplete proofs in the dependencies of the theorem. Because both `sorry` and incomplete proofs are elaborated to axioms, their presence can be detected by listing the axioms that a proof relies on.

== Instructions

Write `#print axioms thmName` after the theorem declaration, with `thmName` replaced by the name of the theorem and check that it reports only the built-in axioms `propext`, `Classical.choice`, and `Quot.sound`.

== Significance

This command prints the set of axioms used by the theorem and the theorems it depends on. The three axioms above are standard axioms of Lean's logic, and benign.

- If `sorryAx` is reported, then this theorem or one of its dependencies uses `sorry` or is otherwise incomplete.
- If axioms with `_native` in their names are reported, then #cross-link("/chapters/29-validating-proofs/06-validating-trustcompiler.typ")[native evaluation] is used.
- Any other axiom means that a custom axiom was declared and used, and the theorem is only valid relative to the soundness of these axioms.

== Trust

This check is meaningful if one believes the formal theorem statement corresponds to its intended informal meanings and one trusts the authors of the imported libraries to be honest.

== Protection

(In addition to the list above)

- Incomplete proofs
- Explicit use of `sorry`
- Custom axioms
