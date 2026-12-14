#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "5.5. Elaborated Modules")

#metadata(none) <module-contents>

When Lean elaborates a source file, the result is an environment. The environment includes the constants, inductive types, theorems, type classes, instances, and everything else declared in the file, along with side tables that track data as diverse as simp sets, namespace aliases, and documentation comments. If the file contains a module, then the environment additionally tracks which information is public and private, and the phase at which definitions are available.

As the source file is processed by Lean, commands add content to the environment. After elaboration, the environment is serialized to a `.olean` file, which contains both the environment and a compacted heap region with the run-time objects needed by the environment. This means that an imported source file can be loaded without re-executing all of its commands. Environments that result from elaborating modules are serialized into three `.olean` files, containing the private, public, and server information in the environment. The server information consists of data such as API documentation and source positions of definitions that is only needed when using the Lean language server and does not need to be loaded along with the public information in other contexts.
