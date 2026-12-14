#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Gold Standard:  comparator  and external checkers")

#metadata(none) <validating-comparator>

To protect against a seriously malicious proof compromising how Lean interprets a theorem statement or the user's system, additional steps are necessary. This should only be necessary for high risk scenarios (proof marketplaces, high-reward proof competitions, unaligned AI).

== Instructions

The first step in using `comparator` is to specify the task that the proof is to be judged against. This task is called a _challenge_, and it should be written in a trusted environment. A challenge is a Lean file that contains the theorem statements for the proofs to be checked. The challenge file does not contain proofs; instead, each proof to be checked is a `sorry`. Definitions that must be written as part of the problem should also be `sorry`. The contents of this file and everything it (transitively) imports must either be trusted or manually validated to have the intended meaning.

Another, potentially malicious, party can then submit a _solution_ file which contains the same theorems with proofs. These proofs may rely on other imported results. The solution can be judged against the challenge using `comparator`. In a malicious situation it should always be invoked with the `--paranoid` flag, which checks the result using several independently-written kernels, as opposed to just Lean's built-in kernel.

== Significance

If the invocation satisfies the #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[requirements] for using `comparator`, a positive judgment by `comparator` establishes the following facts:

+ The theorem statements of the challenge and solution match exactly, including all transitively used definitions. In particular, attempts at cheating in the solution by changing notation are caught.
+ The proofs in the solution are accepted by all configured kernels. In particular, tricks like injecting theorems without passing them by the kernel are caught.
+ The proofs in the solution do not use any axioms other than the permitted ones.

`comparator` builds the proof in a #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[sandboxed environment] to protect against malicious code in the build step. The proof term is then exported to a serialized format, which is validated outside the sandbox, out of the reach of possibly-malicious code. Thus, attempts to cheat by executing malicious metaprograms are prevented by design.

== Trust

This check is meaningful if the invocation of #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[`lake comparator`] satisfies the #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[requirements]. In particular, the theorem statements in the challenge file and everything they (transitively) import must be correct and trusted, and the sandbox used to build the possibly-malicious code must be safe.

== Protection

(In addition to the list above)

- Actively malicious proofs
- Implementation bugs present in some (but not simultaneously in all) of the used checkers.

== Comments

The Lean toolchain ships with the following kernels:

- The official Lean kernel.
- The verified kernels #link("https://github.com/leanprover/con-leche")[`con-leche`] and #link("https://github.com/leanprover/con-ron")[`con-ron`], implemented in Lean and Rust, respectively.
- The external, partially verified checker #link("https://github.com/digama0/lean4lean")[`lean4lean`], which is developed independently and implemented in Lean.
- The external checker #link("https://github.com/ammkrn/nanoda_lib")[`nanoda`], which is developed independently and implemented in Rust.

The #link("https://arena.lean-lang.org/")[Lean Kernel Arena] features more external checkers that can be used manually for even more confidence.
