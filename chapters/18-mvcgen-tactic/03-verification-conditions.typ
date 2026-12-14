#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "18.3. Verification Conditions")

The `mvcgen` tactic converts a goal that's expressed in terms of `SPred` and weakest preconditions to a set of invariants and verification conditions that, together, suffice to prove the original goal. In particular, Hoare triples are defined in terms of weakest preconditions, so `mvcgen` can be used to prove them.

The verification conditions for a goal are generated as follows:

+ A number of simplifications and rewrites are applied.
+ The goal should now be of the form `P ⊢ₛ wp⟦e⟧ Q` (that is, an entailment from some set of stateful assumptions to the weakest precondition that implies a desired postcondition).
+ Reducible constants and definitions marked `@[spec]` in the expression `e` are unfolded.
+ If the expression is an application of an auxiliary matching function or a conditional (`ite` or `dite`), then it is first simplified. The discriminant of each matcher is simplified, and the entire term is reduced in an attempt to eliminate the matcher or conditional. If this fails, then a new goal is generated for each branch.
+ If the expression is an application of a constant, then the applicable lemmas marked `@[spec]` are attempted in priority order. Lean includes specification lemmas for constants such as `bind`, `pure`, and `ForIn.forIn` that result from desugaring `do`-notation. Instantiating the lemma will sometimes discharge its premises, in particular schematic variables due to definitional equalities with the goal. Assumptions of type `Invariant` are never instantiated this way, however. If the spec lemma's precondition or postcondition do not exactly match those of the goal, then new metavariables are created that prove the necessary entailments. If these cannot be immediately discharged using simple automation that attempts to use local assumptions and decomposes conjunctions in postconditions, then they remain as verification conditions.
+ Each remaining goal created by this process is recursively processed for verification conditions if it has the form `P ⊢ₛ wp⟦e⟧ Q`. If not, it is added to the set of invariants or verification conditions.
+ The resulting subgoals for invariants and verification conditions are assigned suitable names in the proof state.
+ Depending on the tactic's configuration parameters, `mvcgen_trivial` and `mleave` are attempted in each verification condition.

Verification condition generation can be improved by defining appropriate specification lemmas for a library. The presence of good specification lemmas results in fewer generated verification conditions. Additionally, ensuring that the simp normal form of terms is suitable for pattern matching, and that there are sufficient lemmas in the default simp set to reduce every possible term to that normal form, can lead to more conditionals and pattern matches being eliminated.
