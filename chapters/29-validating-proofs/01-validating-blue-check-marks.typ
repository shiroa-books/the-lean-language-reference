#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "The Blue Double Check Marks")

#metadata(none) <validating-blue-check-marks>

In regular everyday use of Lean, it suffices to check the blue double check marks next to the theorem statement for assurance that the theorem is proved.

== Instructions

While working interactively with Lean, once the theorem is proved, blue double check marks appear in the gutter to the left of the code.

A double blue check mark

#image("/assets/screenshots/doublecheckmarks.png", alt: "A theorem with double blue check marks appearing in the editor gutter")

== Significance

The blue ticks indicate that the theorem statement has been successfully elaborated, according to the syntax and type class instances defined in the current file and its imports, and that the Lean kernel has accepted a proof of that theorem statement that follows from the definitions, theorems and axioms declared in the current file and its imports.

== Trust

This check is meaningful if one believes the formal theorem statement corresponds to its intended informal meanings and trusts the authors of the imported libraries to be honest, that they checked that the theorems in their libraries express their intended informal meanings, and that no unsound axioms have been declared and used.

== Protection

This check protects against

- Incomplete proof (missing goals, tactic error) *of the current theorem*
- Explicit use of `sorry` *in the current theorem*
- Honest bugs in meta-programs and tactics
- Proofs still being checked in the background

== Comments

In the Visual Studio Code extension settings, the symbol can be changed. Editors other than VS Code may have a different indication.

Running `build`` +Module`, where `Module` refers to the file containing the theorem, and observing success without error messages or warnings provides the same guarantees.
