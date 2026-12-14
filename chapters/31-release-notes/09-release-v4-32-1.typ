#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.32.1 (2026-07-22)")

#metadata(none) <release-v4-32-1>

This point release fixes a soundness bug in the kernel.

The issue was discovered by Patrick Hulin with the help of GPT-5.6 Sol.

This bug can be used by a malicious meta program to trick the kernel into accepting a proof of `False`, or any other theorem. It requires the malicious meta program to run in the same process as the kernel. In that situation, malicious meta programs already have other, blunter, ways to let the system accept bad proofs, so this bug does not create a new attack vector.

The #cross-link("/chapters/29-validating-proofs/04-validating-comparator.typ")[recommended way to check possibly dishonest proofs] using comparator is *not* affected by this bug.

See #link("https://github.com/leanprover/lean4/issues/14484")[issue \#14484] for more details on the bug and #link("https://github.com/leanprover/lean4/pull/14498")[PR \#14498] for the fix.
