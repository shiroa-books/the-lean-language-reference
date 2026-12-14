#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.3. Local Definitions")

`grind` has two flags that control how it treats local definitions with `let`. They are enabled by default, but duplicating the local definition's value can lead to the term exploding in size; consider disabling them when working with terms that contain many nested `let`s.

/ `zeta` (default `true`): This controls whether `grind` performs ζ-reduction. Unless this flag is disabled, terms that contain a `let` are reduced before they are added to the whiteboard, so that `let x := 5; x + x` is reduced to `5 + 5` before further processing. If it is disabled, the term is not reduced.
/ `zetaDelta` (default `true`): This flag controls whether `grind` replaces variables in terms that have local definitions in the context with their definitions.
  
  If a proof goal is `let x := 5; (x + x = 10)`, running
  
  results in a proof state in which the definition of `x` is in the context:
  
  ```
  x : Nat := 5
  ⊢ x + x = 10
  ```
  
  Running `grind` succeeds, because `5` is substituted for `x`. Without the `zetaDelta` flag, it fails.
