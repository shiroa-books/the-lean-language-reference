#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13.1. Identifiers")

#metadata(none) <identifiers-and-resolution>

Identifiers

```
$x:ident
```

An identifier term is a reference to a name.#footnote[The specific lexical syntax of identifiers is described #cross-link("/chapters/05-files/02-module-syntax.typ")[in the section on Lean's concrete syntax].] Identifiers also occur in contexts where they bind names, such as `let` and `fun`; however, these binding occurrences are not complete terms in and of themselves. The mapping from identifiers to names is not trivial: at any point in a module, some number of namespaces will be open, there may be section variables, and there may be local bindings. Furthermore, identifiers may contain multiple dot-separated atomic identifiers; the dot both separates namespaces from their contents and variables from fields or functions that use field notation. This creates ambiguity, because an identifier `A.B.C.D.e.f` could refer to any of the following:

- A name `f` in the namespace `A.B.C.D.e` (for instance, a function defined in `e`'s `where` block).
- An application of `T.f` to `A.B.C.D.e` if `A.B.C.D.e` has type `T`
- A projection of field `f` from a structure named `A.B.C.D.e`
- A series of field projections `B.C.D.e` from structure value `A`, followed by an application of `f` using field notation
- If namespace `Q` is opened, it could be a reference to any of the above with a `Q` prefix, such as a name `f` in the namespace `Q.A.B.C.D.e`

This list is not exhaustive. Given an identifier, the elaborator must discover which name or names an identifier refers to, and whether any of the trailing components are fields or functions applied via field notation. This is called _resolving_ the name.

Some declarations in the global environment are lazily created the first time they are referenced. Resolving an identifier in a way that both creates one of these declarations and results in a reference to it is called _realizing_ the name. The rules for resolving and realizing a name are the same, so even though this section refers only to resolving names, it applies to both.

Name resolution is affected by the following:

- Pre-resolved names attached to the identifier
- The macro scopes attached to the identifier
- The local bindings in scope, including auxiliary definitions created as part of the elaboration of `let rec`.
- Aliases created with `export` in modules transitively imported by the current module
- The current section scope, in particular the current namespace, opened namespaces, and section variables

Any prefix of an identifier can resolve to a set of names. The suffix that was not included in the resolution process is then treated as field projections or field notation. Resolutions of longer prefixes take precedence over resolutions of shorter prefixes; in other words, as few components as of the identifier as possible are treated as field notation. An identifier prefix may refer to any of the following, with earlier items taking precedence over later ones:

+ A locally-bound variable whose name is identical to the identifier prefix, including macro scopes, with closer local bindings taking precedence over outer local bindings.
+ A local auxiliary definition whose name is identical to the identifier prefix
+ A section variable whose name is identical to the identifier prefix
+ A global name that is identical to a prefix of the current namespace appended to the identifier prefix, or for which an alias exists in a prefix of the current namespace, with longer prefixes of the current namespace taking precedence over shorter ones
+ A global name that has been brought into scope via `open` commands that is identical to the identifier prefix

If an identifier resolves to multiple names, then the elaborator attempts to use all of them. If exactly one of them succeeds, then it is used as the meaning of the identifier. It is an error if more than one succeed or if all fail.

Local Names Take Precedence

Local bindings take precedence over global bindings:

```lean
def x := "global"

#eval
  let x := "local"
  x
```

#lean-output("info")[
```text
"local"
```
]

The innermost local binding of a name takes precedence over others:

```lean
#eval
  let x := "outer"
  let x := "inner"
  x
```

#lean-output("info")[
```text
"inner"
```
]

Longer Prefixes of Current Namespace Take Precedence

The  namespaces `A`, `B`, and `C` are nested. Both `A` and `C` contain a definition of `x`.

```lean
namespace A
def x := "A.x"
namespace B
namespace C
def x := "A.B.C.x"
```

When the current namespace is `A.B.C`, `x` resolves to `A.B.C.x`.

```lean
#eval x
```

#lean-output("info")[
```text
"A.B.C.x"
```
]

When the current namespace is `A.B`, `x` resolves to `A.x`.

```lean
end C
#eval x
```

#lean-output("info")[
```text
"A.x"
```
]

Longer Identifier Prefixes Take Precedence

When an identifier could refer to different projections from names, the one with the longest name takes precedence:

```lean
structure A where
  y : String
deriving Repr

structure B where
  y : A
deriving Repr

def y : B := ⟨⟨"shorter"⟩⟩
def y.y : A := ⟨"longer"⟩
```

Given the above declarations, `y.y.y` could in principle refer either to the `y` field of the `y` field of `y`, or to the `y` field of `y.y`. It refers to the `y` field of `y.y`, because the name `y.y` is a longer prefix of `y.y.y` than the name `y`:

```lean
#eval y.y.y
```

#lean-output("info")[
```text
"longer"
```
]

Current Namespace Contents Take Precedence Over Opened Namespaces

When an identifier could refer either to a name defined in a prefix of the current namespace or to an opened namespace, the former takes precedence.

```lean
namespace A
def x := "A.x"
end A

namespace B
def x := "B.x"
namespace C
open A
#eval x
```

Even though `A` was opened more recently than the declaration of `B.x`, the identifier `x` resolves to `B.x` rather than `A.x` because `B` is a prefix of the current namespace `B.C`.

```lean
#eval x
```

#lean-output("info")[
```text
"B.x"
```
]

Ambiguous Identifiers

In this example, `x` could refer either to `A.x` or `B.x`, and neither takes precedence. Because both have the same type, it is an error.

```lean
def A.x := "A.x"
def B.x := "B.x"
open A
open B
#eval x
```

#lean-output("error")[
```text
Ambiguous term
  x
Possible interpretations:
  B.x : String
  
  A.x : String
```
]

Disambiguation via Typing

When otherwise-ambiguous names have different types, the types are used to disambiguate:

```lean
def C.x := "C.x"
def D.x := 3
open C
open D
#eval (x : String)
```

#lean-output("info")[
```text
"C.x"
```
]

== Leading `.`

When an identifier begins with a dot (`.`), the type that the elaborator expects for the expression is used to resolve it, rather than the current namespace and set of open namespaces. Generalized field notation is related: this _leading dot notation_ uses the expected type of the identifier to resolve it to a name, while field notation uses the inferred type of the term immediately prior to the dot.

Identifiers with a leading `.` are to be looked up in the _expected type's namespace_. If the type expected for a term is a constant applied to zero or more arguments, then its namespace is the constant's name. If the type is not an application of a constant (e.g., a function, a metavariable, or a universe) then it doesn't have a namespace.

If the name is not found in the expected type's namespace, but the constant can be unfolded to yield another constant, then its namespace is consulted. This process is repeated until something other than an application of a constant is encountered, or until the constant can't be unfolded.

Leading `.`

The expected type for `.replicate` is `List Unit`. This type's namespace is `List`, so `.replicate` resolves to `List.replicate`.

```lean
#eval show List Unit from .replicate 3 ()
```

#lean-output("info")[
```text
[(), (), ()]
```
]

Leading `.` and Unfolding Definitions

The expected type for `.replicate` is `MyList Unit`. This type's namespace is `MyList`, but there is no definition `MyList.replicate`. Unfolding `MyList Unit` yields `List Unit`, so `.replicate` resolves to `List.replicate`.

```lean
def MyList α := List α
#eval show MyList Unit from .replicate 3 ()
```

#lean-output("info")[
```text
[(), (), ()]
```
]
