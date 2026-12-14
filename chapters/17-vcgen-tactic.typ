#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "17. The  vcgen  tactic", is-chapter: true)

#metadata(none) <vcgen-tactic>

Tutorials

- Verifying Imperative Programs Using `vcgen`

The `vcgen` tactic implements a _verification condition generator_: It breaks down a goal involving a program, for example one written using Lean's imperative `do` notation, into a number of smaller _verification conditions_ (VCs) that are sufficient to prove the goal. In addition to a reference that describes the use of `vcgen`, this chapter includes a tutorial that can be read independently of the reference.

In order to use the `vcgen` tactic, `Std.WP` and `Std.Tactic.Do` must be imported and the namespaces `Std.WP` and `Lean.Order` must be opened. The dependency on `Lean.Order` is a temporary measure: this namespace holds the #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[order theory behind `partial_fixpoint`], which is yet to move into `Std`.

Verification Condition Generation

Generates verification conditions for the current goal.

The `until` clause stops verification condition generation at the first goal that matches the provided pattern. The `invariants` clause allows loop invariants to be specified. These invariants are used during verification condition generation and can inform the simplification and automation passes. By default, all the hypotheses that `vcgen` introduces, the program's intermediate states, and the resulting verification conditions are simplified according to the `vcgen_simp` set. The `simp` clause adds further theorems. Simplification can be switched off by setting the `simp` flag to `false`. Because `vcgen` shares much of its implementation with `grind`, the `with` clause allows either an #cross-link("/chapters/16-grind-tactic/13-grind-interactive.typ")[`interactive `]grind` tactic` or an ordinary tactic to be applied in all generated verification conditions.
