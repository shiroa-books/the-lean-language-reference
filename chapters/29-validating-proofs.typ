#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Validating a Lean Proof", is-chapter: true)

#metadata(none) <validating-proofs>

This section discusses how to validate a proof expressed in Lean.

Depending on the circumstances, additional steps may be recommended to rule out misleading proofs. In particular, it matters a lot whether one is dealing with an honest proof attempt, and needs protection against only benign mistakes, or a possibly-malicious proof attempt that actively tries to mislead.

In particular, we use _honest_ when the goal is to create a valid proof. This allows for mistakes and bugs in proofs and meta-code (tactics, attributes, commands, etc.), but not for code that clearly only serves to circumvent the system (such as using the `debug.skipKernelTC`). Note that the `unsafe` marker on API functions is unrelated to whether this API can be used in an dishonest way.

In contrast, we use _malicious_ to describe code that goes out of its way to trick or mislead the user, exploit bugs or compromise the system. This includes un-reviewed AI-generated proofs and programs.

Furthermore it is important to distinguish the question “does the theorem have a valid proof” from “what does the theorem statement mean”. Lean can establish that a statement has been proven, but not whether it is the intended statement.

Below, an escalating sequence of checks are presented, with instructions on how to perform them, an explanation of what they entail and the mistakes or attacks they guard against. If there's a chance that a purported proof may be malicious, we recommend always using #cross-link("/chapters/29-validating-proofs/04-validating-comparator.typ")[`comparator`] to check it.
