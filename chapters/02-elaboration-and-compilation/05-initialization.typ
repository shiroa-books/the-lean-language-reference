#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "2.5. Initialization")

#metadata(none) <initialization>

Before starting up, the elaborator must be correctly initialized. Lean itself contains initialization code that must be run in order to correctly construct the compiler's initial state; this code is run before loading any modules and before the elaborator is invoked. Furthermore, each dependency may itself contribute initialization code, _e.g._ to set up environment extensions. Internally, each environment extension is assigned a unique index into an array, and this array's size is equal to the number of registered environment extensions, so the number of extensions must be known in order to correctly allocate an environment.

After running Lean's own builtin initializers, the module's header is parsed and the dependencies' `.olean` files are loaded into memory. A “pre-environment” is constructed that contains the union of the dependencies' environments. Next, all initialization code specified by the dependencies is executed in the interpreter. At this point, the number of environment extensions is known, so the pre-environment can be reallocated into an environment structure with a correctly-sized extensions array.

Initialization Blocks

An `initialize` block adds code to the module's initializers. The contents of an `initialize` block are treated as the contents of a `do` block in the `IO` monad.

Sometimes, initialization only needs to extend internal data structures by side effects. In that case the contents are expected to have type `IO Unit`:

Initialization may also be used to construct values that contain references to internal state, such as attributes that are backed by an environment extension. In this form of `initialize`, initialization should return the specified type in the `IO` monad.

Compiler-Internal Initializers

Lean's internals also define code that must run during initialization. However, because Lean is a bootstrapping compiler, special care must be taken with initializers defined as part of Lean itself, and Lean's own initializers must run prior to importing or loading _any_ modules. These initializers are specified using `builtin_initialize`, which should not be used outside the compiler's implementation.
