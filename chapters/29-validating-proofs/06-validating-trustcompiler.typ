#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "On  Lean.trustCompiler  (up to Lean 4.28.0)")

#metadata(none) <validating-trustcompiler>

Lean supports proofs by native evaluation. This is used by the `decide`` +native` tactic or internally by specific tactics (`bv_decide` in particular) and produces proof terms that call compiled Lean code to do a calculation that is then trusted by the kernel.

Specific uses wrapped in honest tactics (e.g. `bv_decide`) are generally trustworthy. The trusted code base is larger (it includes Lean's compilation toolchain and library annotations in the standard library), but still fixed and vetted.

In general, native computation (`decide`` +native` or direct use of `Lean.ofReduceBool`) can be used to create invalid proofs whenever the native evaluation of a term disagrees with the kernel's evaluation. In particular, for every `implemented_by`/`extern` attribute in libraries it becomes part of the trusted code base that the replacement is semantically equivalent.

All these uses show up as an axiom `Lean.trustCompiler` in `#print axioms`. External checkers (`lean4checker`, `comparator`) cannot check such proofs, as they do not have access to the Lean compiler. When that level of checking is needed, proofs have to avoid using native evaluation.

Since Lean 4.29.0, the `decide`` +native` and `bv_decide` tactics introduce one dedicated axiom for each computation that is asserted by native computation. The `Lean.trustCompiler` machinery was removed from Lean in version 4.35.0.
