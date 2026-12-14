#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.2. Minimizing  grind  calls")

#metadata(none) <grind-minimizing>

The `grind only [...]` tactic invokes `grind` with a limited set of theorems, which can improve performance. Calls to `grind only` can be conveniently constructed using `grind?`, which automatically records the theorems used by `grind` and suggests a suitable `grind only` or #cross-link("/chapters/16-grind-tactic/13-grind-interactive.typ")[script].

These theorems will typically include a symbol prefix such as `=`, `←`, or `→`, indicating the pattern that triggered the instantiation. See the #cross-link("/chapters/16-grind-tactic/07-e-matching.typ")[section on E-matching] for details. Some theorems may be labelled with a `usr` prefix, which indicates that a custom pattern was used.
