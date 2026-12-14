#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.2.0 (2023-10-31)")

#metadata(none) <release-v4-2-0>

- #link("https://github.com/leanprover/lean4/pull/2644")[isDefEq cache for terms not containing metavariables.].
- Make #link("https://github.com/leanprover/lean4/pull/2604")[`Environment.mk`] and #link("https://github.com/leanprover/lean4/pull/2642")[`Environment.add`] private, and add #link("https://github.com/leanprover/lean4/pull/2617")[`replay`] as a safer alternative.
- `IO.Process.output` no longer inherits the standard input of the caller.
- #link("https://github.com/leanprover/lean4/pull/2612")[Do not inhibit caching] of default-level `match` reduction.
- #link("https://github.com/leanprover/lean4/pull/2629")[List the valid case tags] when the user writes an invalid one.
- The derive handler for `DecidableEq` #link("https://github.com/leanprover/lean4/pull/2591")[now handles] mutual inductive types.
- #link("https://github.com/leanprover/lean4/pull/2616")[Show path of failed import in Lake].
- #link("https://github.com/leanprover/lean4/pull/2598")[Fix linker warnings on macOS].
- *Lake:* Add `postUpdate?` package configuration option. Used by a package to specify some code which should be run after a successful `lake update` of the package or one of its downstream dependencies. (#link("https://github.com/leanprover/lake/issues/185")[lake\#185])
- Improvements to Lake startup time (#link("https://github.com/leanprover/lean4/pull/2572")[\#2572], #link("https://github.com/leanprover/lean4/pull/2573")[\#2573])
- `refine e` now replaces the main goal with metavariables which were created during elaboration of `e` and no longer captures pre-existing metavariables that occur in `e` (#link("https://github.com/leanprover/lean4/pull/2502")[\#2502]).

  - This is accomplished via changes to `withCollectingNewGoalsFrom`, which also affects `elabTermWithHoles`, `refine'`, `calc` (tactic), and `specialize`. Likewise, all of these now only include newly-created metavariables in their output.
  - Previously, both newly-created and pre-existing metavariables occurring in `e` were returned inconsistently in different edge cases, causing duplicated goals in the infoview (issue #link("https://github.com/leanprover/lean4/issues/2495")[\#2495]), erroneously closed goals (issue #link("https://github.com/leanprover/lean4/issues/2434")[\#2434]), and unintuitive behavior due to `refine e` capturing previously-created goals appearing unexpectedly in `e` (no issue; see PR).
