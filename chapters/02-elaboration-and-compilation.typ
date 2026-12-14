#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "2. Elaboration and Compilation", is-chapter: true)

Roughly speaking, Lean's processing of a source file can be divided into the following stages:

/ Parsing: The parser transforms sequences of characters into syntax trees of type `Syntax`. Lean's parser is extensible, so the `Syntax` type is very general.
/ Macro Expansion: Macros are transformations that replace syntactic sugar with more basic syntax. Both the input and output of macro expansion have type `Syntax`.
/ Elaboration: Elaboration is the process of transforming Lean's user-facing syntax into its core type theory. This core theory is much simpler, enabling the trusted kernel to be very small. Elaboration additionally produces metadata, such as proof states or the types of expressions, used for Lean's interactive features, storing them in a side table.
/ Kernel Checking: Lean's trusted kernel checks the output of the elaborator to ensure that it follows the rules of the type theory.
/ Compilation: The compiler transforms elaborated Lean code into executables that can be run.

The Lean Pipeline

```
pipelineDiagram
```

In reality, the stages described above do not strictly occur one after the other. Lean parses a single command (top-level declaration), elaborates it, and performs any necessary kernel checks. Macro expansion is part of elaboration; before translating a piece of syntax, the elaborator first expands any macros present at the outermost layer. Macro syntax may remain at deeper layers, but it will be expanded when the elaborator reaches those layers. There are multiple kinds of elaboration: command elaboration implements the effects of each top-level command (e.g. declaring inductive types, saving definitions, evaluating expressions), while term elaboration is responsible for constructing the terms that occur in many commands (e.g. types in signatures, the right-hand sides of definitions, or expressions to be evaluated). Tactic execution is a specialization of term elaboration.

When a command is elaborated, the state of Lean changes. New definitions or types may have been saved for future use, the syntax may be extended, or the set of names that can be referred to without explicit qualification may have changed. The next command is parsed and elaborated in this updated state, and itself updates the state for subsequent commands.
