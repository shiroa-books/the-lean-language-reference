#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "2.3. The Kernel")

Lean's trusted _kernel_ is a small, robust implementation of a type checker for the core type theory. It does not include a syntactic termination checker, nor does it perform unification; termination is guaranteed by elaborating all recursive functions into uses of primitive recursors, and unification is expected to have already been carried out by the elaborator. Before new inductive types or definitions are added to the environment by the command or term elaborators, they must be checked by the kernel to guard against potential bugs in elaboration.

Lean's kernel is written in C++. There are independent re-implementations in #link("https://github.com/ammkrn/nanoda_lib")[Rust] and #link("https://github.com/digama0/lean4lean")[Lean], and the Lean project is interested in having as many implementations as possible so that they can be cross-checked against each other.

The language implemented by the kernel is a version of the Calculus of Constructions, a dependent type theory with the following features:

- Full dependent types
- Inductively-defined types that may be mutually inductive or include recursion nested under other inductive types
- An impredicative, definitionally proof-irrelevant, extensional universe of propositions
- A predicative, non-cumulative hierarchy of universes of data
- #cross-link("/chapters/04-type-system/05-quotients.typ")[Quotient types] with a definitional computation rule
- Propositional function extensionality#footnote[Function extensionality is a theorem that can be proved using quotient types, but it is such an important consequence that it's worth listing separately.]
- Definitional η-equality for functions and products
- Universe-polymorphic definitions
- Consistency: there is no axiom-free closed term of type `False`

This theory is rich enough to express leading-edge research mathematics, and yet simple enough to admit a small, efficient implementation. The presence of explicit proof terms makes it feasible to implement independent proof checkers, increasing our confidence. It is described in detail by  and .

Lean's type theory does not feature subject reduction, the definitional equality is not necessarily transitive, and it is possible to make the type checker fail to terminate. None of these metatheoretic properties cause problems in practice—failures of transitivity are exceedingly rare, and as far as we know, non-termination has not occurred except when crafting code specifically to exercise it. Most importantly, logical soundness is not affected. In practice, apparent non-termination is indistinguishable from sufficiently slow programs; the latter are the causes observed in the wild. These metatheoretic properties are a result of having impredicativity, quotient types that compute, definitional proof irrelevance, and propositional extensionality; these features are immensely valuable both to support ordinary mathematical practice and to enable automation.
