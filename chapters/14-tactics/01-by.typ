#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "14.1. Running Tactics")

#metadata(none) <by>

Tactic Proofs with `by`

Tactics are included in terms using `by`, which is followed by a sequence of tactics in which each has the same indentation:

Alternatively, explicit braces and semicolons may be used:

Tactics are invoked using the `by` term. When the elaborator encounters `by`, it invokes the tactic interpreter to construct the resulting term. Tactic proofs may be embedded via `by` in any context in which a term can occur.
