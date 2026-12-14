#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "7.3. Definitions")

Definitions add a new constant to the global environment as a name that stands for a term. As part of the kernel's definitional equality, this new constant may be replaced via δ-reduction with the term that it stands for. In the elaborator, this replacement is governed by the constant's reducibility. The new constant may be universe polymorphic, in which case occurrences may instantiate it with different universe level parameters.

Function definitions may be recursive. To preserve the consistency of Lean's type theory as a logic, recursive functions must either be opaque to the kernel (e.g. by #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[declaring them `partial`]) or proven to terminate with one of the strategies described in #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[the section on recursive definitions].

The headers and bodies of definitions are elaborated together. If the header is incompletely specified (e.g. a parameter's type or the codomain is missing), then the body may provide sufficient information for the elaborator to reconstruct the missing parts. However, instance implicit parameters must be specified in the header or as section variables.

Definitions

Definitions that use `:=` associate the term on the right-hand side with the constant's name. The term is wrapped in a `fun` for each parameter, and the type is found by binding the parameters in a function type. Definitions with `def` are semireducible.

Definitions may use pattern matching. These definitions are desugared to uses of `match`.

Values of structure types, or functions that return them, may be defined by providing values for their fields, following `where`:

In modules, the bodies of definitions defined with `def` are not exposed by default.

Abbreviations

Abbreviations are identical to definitions with `def`, except they are reducible.

In modules, the bodies of definitions defined with `abbrev` are exposed by default.

_Opaque constants_ are defined constants that are not subject to δ-reduction in the kernel. They are useful for specifying the existence of some function. Unlike axioms, opaque declarations can only be used for types that are inhabited, so they do not risk introducing inconsistency. Also unlike axioms, the inhabitant of the type is used in compiled code. The `implemented_by` attribute can be used to instruct the compiler to emit a call to some other function as the compilation of an opaque constant.

Opaque Constants

Opaque definitions with right-hand sides are elaborated like other definitions. This demonstrates that the type is inhabited; the inhabitant plays no further role.

Opaque constants may also be specified without right-hand sides. The elaborator fills in the right-hand side by synthesizing an instance of `Inhabited`, or `Nonempty` if that fails.
