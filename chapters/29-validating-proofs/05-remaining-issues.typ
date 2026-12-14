#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Remaining Issues")

When following the gold standard of checking proofs using `comparator`, some assumptions remain:

- The soundness of Lean’s logic.
- The plumbing provided by the `comparator` tool is correct.
- The sandbox used by `comparator` is secure.
- There is no implementation bug affecting all of the used checkers simultaneously.
- No human error or misleading presentation of the theorem statement in the trusted challenge file.
- All #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[requirements] for using `comparator` have been met.

  If there are doubts that the theorem means what it appears to mean, its statement and all referenced definitions must be investigated carefully, in particular with regard to custom notation and type classes. Some external checkers offer raw pretty-printing capabilities that are not affected by changes to parser or notation in the source file.
