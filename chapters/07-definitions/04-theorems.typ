#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "7.4. Theorems")

Because propositions are types whose inhabitants count as proofs, theorems and definitions are technically very similar. However, because their use cases are quite different, they differ in many details:

- The theorem statement must be a proposition. The types of definitions may inhabit any universe.
- A theorem's header (that is, the theorem statement) is completely elaborated before the body is elaborated. Section variables only become parameters to the theorem if they (or their dependents) are mentioned in the header. This prevents changes to a proof from unintentionally changing the theorem statement.
- Theorems are irreducible by default. Because all proofs of the same proposition are definitionally equal, there are few reasons to unfold a theorem.

Theorems may be recursive, subject to the same conditions as #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[recursive function definitions]. However, it is more common to use tactics such as `induction` or `fun_induction` instead.

Theorems

The syntax of theorems is like that of definitions, except the codomain (that is, the theorem statement) in the signature is mandatory.

In modules, proofs of theorems are not exposed by default.
