#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "28. External Kernels", is-chapter: true)

#metadata(none) <external-kernels>

Lean is both a proof assistant with powerful automation and an extensible, full-featured programming language. However, all theorems that can be proved in Lean are translated by the elaborator to a much smaller #cross-link("/chapters/04-type-system.typ")[core type theory]. The Lean kernel is a small, robust checker for this core theory.

As described in #cross-link("/chapters/29-validating-proofs.typ")[the chapter on validating Lean proofs], Lean is designed so that its core theory can also be checked by independently implemented kernels. This provides an extra layer of assurance.

Lean distributions include the following independently implemented kernels:

/ Nanoda (`nanoda_bin`): An implementation of the Lean kernel in Rust by Chris Bailey (#link("https://github.com/ammkrn/nanoda_lib")[source]).
/ `lean4lean`: A port of the official kernel to Lean by Mario Carneiro (#link("https://github.com/digama0/lean4lean")[source]). Significant parts of it are formally verified against a specification of Lean's type theory.
/ `con-leche`: An implementation of the Lean kernel in Lean by the Lean FRO (#link("https://github.com/leanprover/con-leche")[source]). It includes a machine-checked proof that every environment it accepts has a model in set theory, so it never accepts a proof of `False`.
/ `con-ron`: A port of `con-leche` to Rust by the Lean FRO (#link("https://github.com/leanprover/con-ron")[source]).

Kernels do not need to be able to call any particular external API or use any particular data structures. They are provided with a newline-delimited JSON file that contains all the terms and definitions to be checked.
