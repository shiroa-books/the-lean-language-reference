#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "18. The  mvcgen  tactic", is-chapter: true)

#metadata(none) <mvcgen-tactic>

The `mvcgen` tactic and its supporting libraries have been superseded by `vcgen`, which supports a wider variety of proofs and performs better. New code should use `vcgen`, and existing code should migrate. Please refer to the #cross-link("/chapters/17-vcgen-tactic.typ")[documentation] for `vcgen` for details.

Tutorials

- Verifying Imperative Programs Using `mvcgen`

The `mvcgen` tactic implements a _monadic verification condition generator_: It breaks down a goal involving a program written using Lean's imperative `do` notation into a number of smaller _verification conditions_ (VCs) that are sufficient to prove the goal. In addition to a reference that describes the use of `mvcgen`, this chapter includes a tutorial that can be read independently of the reference.

In order to use the `mvcgen` tactic, `Std.Tactic.Do` must be imported and the namespace `Std.Do` must be opened.
