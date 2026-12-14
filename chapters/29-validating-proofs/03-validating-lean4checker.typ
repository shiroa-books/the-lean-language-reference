#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Re-Checking Proofs with  lean4checker")

#metadata(none) <validating-lean4checker>

There is a small class of bugs and some dishonest ways of presenting proofs that can be caught by re-checking the proofs that are stored in `.olean` files when building the project.

== Instructions

Build your project using `build`, run `lean4checker --fresh` on the module that contains the theorem of interest, and check that no error is reported.

== Significance

The `lean4checker` tool reads the declarations and proofs as they are stored by `lean` during building (the `.olean` files), and replays them through the kernel. It trusts that the `.olean` files are structurally correct.

== Trust

This check is meaningful if one believes the formal theorem statement corresponds to its intended informal meanings and believes the authors of the imported libraries to not be very cunningly malicious, and to neither compromise the user’s system nor use Lean’s extensibility to change the interpretation of the theorem statement.

== Protection

(In addition to the list above)

- Bugs in Lean’s core handling of the kernel’s state (e.g. due to parallel proof processing, or import handling)
- Meta-programs or tactics intentionally bypassing that state (e.g. using low-level functionality to add unchecked theorems)

== Comments

Since `lean4checker` reads the `.olean` files without validating their format, this check is  prone to an attacker crafting invalid `.olean` files (e.g. invalid pointers, invalid data in strings).

Lean tactics and other meta-code can perform arbitrary actions when run. Importing libraries created by a determined malicious attacker and building them without further protection can compromise the user's system, after which no further meaningful checks are possible.

We recommend running `lean4checker` as part of CI for the additional protection against bugs in Lean's handling of declaration and as a deterrent against simple attacks. The #link("https://github.com/leanprover/lean-action")[lean-action] GitHub Action provides this functionality by setting `lean4checker: true`.

Without the `--fresh` flag the tool can be instructed to only check some modules, and assume others to be correct (e.g. trusted libraries), for faster processing.
