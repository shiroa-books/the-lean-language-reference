#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "25.8. Extending Lean's Output")

#metadata(none) <unexpand-and-delab>

Extending Lean with new syntax and implementing the new syntax with macros and elaborators allows users to express ideas to Lean more conveniently. However, Lean is an _interactive_ theorem prover: it is also important that the feedback it provides can be readily understood. Syntax extensions should be used in _output_ as well as in _input_.

There are two primary mechanisms for instructing Lean to use a syntax extension in its output:

/ Unexpanders: Unexpanders are the inverse of macros. Macros implement new syntax in terms of the old syntax by translation, _expanding_ the new feature into encodings in pre-existing features. Like macros, _unexpanders_ translate `Syntax` into `Syntax`; unlike macros, they transform the encodings into the new extensions.
/ Delaborators: Delaborators are the inverse of elaborators. While elaborators translate `Syntax` into the core type theory's `Expr`, _delaborators_ translate `Expr`s into `Syntax`.

Before an `Expr` is displayed, it is first delaborated and then unexpanded. The delaborator tracks the position in the original `Expr` that its output originated from; this position is encoded in the resulting syntax's `SourceInfo`. Just as macro expansion automatically annotates the resulting syntax with synthetic source information that correspond to the original syntax's position, the unexpansion mechanism preserves the resulting syntax's association with the underlying `Expr`. This association enables Lean's interactive features that provide information about the resulting syntax when it is shown in proof states and diagnostics.

== Unexpanders <unexpanders>

Just as macros are registered in a table that maps syntax kinds to macro implementations, unexpanders are registered in a table that maps the names of constants to unexpander implementations. Before Lean displays syntax to users, it attempts to rewrite each application of a constant in the syntax according to this table. Occurrences of the context that are not applications are treated as applications with zero arguments.

Unexpansion proceeds from the inside out. The unexpander is passed the syntax of the application, with implicit arguments hidden, after the arguments have been unexpanded. If the option `pp.explicit` is `true` or `pp.notation` is `false`, then unexpanders are not used.

An unexpander has type `Lean.PrettyPrinter.Unexpander`, which is an abbreviation for `Syntax → Lean.PrettyPrinter.UnexpandM Syntax`. In the remainder of this section, the names `Unexpander` and `UnexpandM` are used unqualified. `UnexpandM` is a monad that supports quotation and failure via its `MonadQuotation` and `MonadExcept Unit` instances.

An unexpander should either return unexpanded syntax or fail using `throw ()`. If the unexpander succeeds, then the resulting syntax is unexpanded again; if it fails, then the next unexpander is tried. When no unexpander succeeds for the syntax, its child nodes are unexpanded until all opportunities for unexpansion are exhausted.

Function that tries to reverse macro expansions as a post-processing step of delaboration.
While less general than an arbitrary delaborator, it can be declared without importing `Lean`.
Used by the `[app_unexpander]` attribute.

The unexpander monad, essentially `Syntax → Option α`. The `Syntax` is the `ref`,
and it has the possibility of failure without an error message.

An unexpander for a constant is registered by applying the `app_unexpander` attribute. #cross-link("/chapters/25-language-extension/01-operators.typ")[Custom operators] and #cross-link("/chapters/25-language-extension/03-notations.typ")[notations] automatically create unexpanders for the syntax that they introduce.

Unexpander Registration

Registers an unexpander of type `Unexpander` for applications of a constant.

Custom Unit Type

A type equivalent to `Unit`, but with its own notation, can be defined as a zero-field structure and a macro:

```lean
structure Solo where
  mk ::

syntax "‹" "›" : term

macro_rules
  | `(term|‹›) => ``(Solo.mk)
```

While the new notation can be used to write theorem statements, it does not appear in proof states. For example, when proving that all values of type `Solo` are equal to `‹›`, the initial proof state is:

```
v : Solo
⊢ v = { }
```

This proof state shows the constructor using structure instance syntax. An unexpander can be used to override this choice. Because `Solo.mk` cannot be applied to any arguments, the unexpander is free to ignore the syntax, which will always be #raw("`(Solo.mk)").

```lean
@[app_unexpander Solo.mk]
def unexpandSolo : Lean.PrettyPrinter.Unexpander
  | _ => `(‹›)
```

With this unexpander, the initial state of the proof now renders with the correct syntax:

```
v : Solo
⊢ v = ‹›
```

Unexpansion and Arguments

A `ListCursor` represents a position in a `List`. `ListCursor.before` contains the reversed list of elements prior to the position, and `ListCursor.after` contains the elements after the position.

```lean
structure ListCursor (α) where
  before : List α
  after : List α
deriving Repr
```

List cursors can be moved to the left or to the right:

```lean
def ListCursor.left : ListCursor α → Option (ListCursor α)
  | ⟨[], _⟩ => none
  | ⟨l :: ls, rs⟩ => some ⟨ls, l :: rs⟩

def ListCursor.right : ListCursor α → Option (ListCursor α)
  | ⟨_, []⟩ => none
  | ⟨ls, r :: rs⟩ => some ⟨r :: ls, rs⟩
```

They can also be moved all the way to the left or all the way to the right:

```lean
def ListCursor.rewind : ListCursor α → ListCursor α
  | xs@⟨[], _⟩ => xs
  | ⟨l :: ls, rs⟩ => rewind ⟨ls, l :: rs⟩
termination_by xs => xs.before

def ListCursor.fastForward : ListCursor α → ListCursor α
  | xs@⟨_, []⟩ => xs
  | ⟨ls, r :: rs⟩ => fastForward ⟨r :: ls, rs⟩
termination_by xs => xs.after
```

However, the need to reverse the list of previous elements can make list cursors difficult to understand. A cursor can be given a notation in which a flag (`🚩`) marks the cursor's location in a list:

```lean
syntax "[" term,* " 🚩 " term,* "]": term
macro_rules
  | `([$ls,* 🚩 $rs,*]) =>
    ``(ListCursor.mk [$[$((ls : Array Lean.Term).reverse)],*] [$rs,*])
```

In the macro, the sequences of elements have type #raw("Syntax.TSepArray `term \",\""). The type annotation as `Array Lean.Term` causes a coercion to fire so that `Array.reverse` can be applied, and a similar coercion reinserts the separating commas. These coercions are described in the section on #cross-link("/chapters/25-language-extension/04-syntax-ext.typ")[typed syntax].

While the syntax works, it is not used in Lean's output:

```lean
#check [1, 2, 3 🚩 4, 5]
```

#lean-output("info")[
```text
{ before := [3, 2, 1], after := [4, 5] } : ListCursor Nat
```
]

An unexpander solves this problem. The unexpander relies on the built-in unexpanders for list literals already having rewritten the two lists:

```lean
@[app_unexpander ListCursor.mk]
def unexpandListCursor : Lean.PrettyPrinter.Unexpander
  | `($_ [$ls,*] [$rs,*]) =>
    `([$((ls : Array Lean.Term).reverse),* 🚩 $(rs),*])
  | _ => throw ()
```

```lean
#check [1, 2, 3 🚩 4, 5]
```

#lean-output("info")[
```text
[1, 2, 3 🚩 4, 5] : ListCursor Nat
```
]

```lean
#reduce [1, 2, 3 🚩 4, 5].right
```

#lean-output("info")[
```text
some [1, 2, 3, 4 🚩 5]
```
]

```lean
#reduce [1, 2, 3 🚩 4, 5].left >>= (·.left)
```

#lean-output("info")[
```text
some [1 🚩 2, 3, 4, 5]
```
]

== Delaborators <delaborators>

A delaborator is function of type `Lean.PrettyPrinter.Delaborator.Delab`, which is an abbreviation for `Lean.PrettyPrinter.Delaborator.DelabM Term`. Unlike unexpanders, delaborators are not implemented as functions. This is to make it easier to implement them correctly: the monad `DelabM` tracks the current position in the expression that's being delaborated so the delaboration mechanism can annotate the resulting syntax.

Delaborators are registered with the `delab` attribute. An internal table maps the names of the constructors of `Expr` (without namespaces) to delaborators. Additionally, the name `app.`﻿$c$ is consulted to find delaborators for applications of the constant $c$, and the name `mdata.`﻿$k$ is consulted to find delaborators for `Expr.mdata` constructors with a single key $k$ in their metadata.

Delaborator Registration

The `delab` attribute registers a delaborator for the indicated constructor or metadata key of `Expr`.

The `app_delab ` attribute registers a delaborator for applications of the indicated constant after resolving it in the current scope.

The monad `DelabM` is a reader monad that includes access to the current position in the `Expr`. Recursive delaboration is performed by adjusting the reader monad's tracked position, rather than by explicitly passing a subexpression to another function. The most important functions for working with subexpressions in delaborators are in the namespace `Lean.PrettyPrinter.Delaborator.SubExp`:

- `getExpr` retrieves the current expression for analysis.
- `withAppFn` adjusts the current position to be that of the function in an application.
- `withAppArg` adjusts the current position to be that of the argument in an application
- `withAppFnArgs` decomposes the current expression into a non-application function and its arguments, focusing on each.
- `withBindingBody` descends into the body of a function or function type.

Further functions to descend into the remaining constructors of `Expr` are available.
