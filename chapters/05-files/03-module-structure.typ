#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "5.3. Structure")

#metadata(none) <module-structure>

Modules

A source file consists of a _file header_ followed by a sequence of _commands_.

If a source file's header begins with `module`, then it is referred to as a _module_. Modules provide greater control over what information is exposed to clients.

== Headers <module-headers>

Module headers list the modules that should be elaborated prior to the current module. Their declarations are visible in the current module.

Module Headers

The module header consists of an optional `module` keyword followed by a sequence of `import` statements:

The optional `prelude` keyword should only be used in Lean's source code:

If present, the `prelude` keyword indicates that the file is part of the implementation of the Lean _prelude_, which is the code that is available without any explicit imports—it should not be used outside of Lean's implementation.

Prelude Modules

Imports

All source files may use plain imports:

In source files that are not modules, this imports the specified Lean file. Importing a file makes its contents available in the current source file, as well as those from source files transitively imported by its imports.

Source file names do not necessarily correspond to namespaces. Source files may add names to any namespace, and importing a source file has no effect on the set of currently open namespaces.

The import name is translated to a filename by replacing dots (`'.'`) in its name with directory separators and appending `.lean` or `.olean`. Lean searches its include path for the corresponding intermediate build product or importable module file.

Modules may use the following import syntax:

All imports to a module must themselves be modules. Without modifiers, the imported module's public scope is added to the current module's private scope. The imported module is not made available to modules that import the current module. The modifiers have the following meanings:

/ `public`: The imported module's public scope is added to the current module's public scope and made available to the current module's importers.
/ `meta`: The contents of the imported module are made available at the meta phase in the current module.
/ `all`: The imported module's private scope is added to the current module's private scope.

== Commands <commands>

Commands are top-level statements in Lean. Some examples are inductive type declarations, theorems, function definitions, namespace modifiers like `open` or `variable`, and interactive queries such as `#check`. The syntax of commands is user-extensible, and commands may even #cross-link("/chapters/25-language-extension.typ")[add new syntax that is used to parse subsequent commands]. Specific Lean commands are documented in the corresponding chapters of this manual, rather than being listed here.
