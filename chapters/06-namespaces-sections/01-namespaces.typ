#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "6.1. Namespaces")

#metadata(none) <namespaces>

Names that contain periods (that aren't inside guillemets) are hierarchical names; the periods separate the _components_ of a name. All but the final component of a name are the namespace, while the final component is the name itself.

Namespaces serve to group related definitions, theorems, types, and other declarations. When a namespace corresponds to a type's name, generalized field notation can be used to access its contents. In addition to organizing names, namespaces also group #cross-link("/chapters/25-language-extension.typ")[syntax extensions], #cross-link("/chapters/09-attributes.typ")[attributes], and #cross-link("/chapters/10-type-classes.typ")[instances].

Namespaces are orthogonal to modules: a module is a unit of code that is elaborated, compiled, and loaded together, but there is no necessary connection between a module's name and the names that it provides. A module may contain names in any namespace, and the nesting structure of hierarchical modules is unrelated to that of hierarchical namespaces.

There is a root namespace, ordinarily denoted by simply omitting a namespace. It can be explicitly indicated by beginning a name with `_root_`. This can be necessary in contexts where a name would otherwise be interpreted relative to an ambient namespace (e.g. from a section scope) or local scope.

Explicit Root Namespace

Names in the current namespace take precedence over names in the root namespace. In this example, `color` in the definition of `Forest.statement` refers to `Forest.color`:

```lean
def color := "yellow"
namespace Forest
def color := "green"
def statement := s!"Lemons are {color}"
end Forest
```

```lean
#eval Forest.statement
```

#lean-output("info")[
```text
"Lemons are green"
```
]

Within the `Forest` namespace, references to `color` in the root namespace must be qualified with `_root_`:

```lean
namespace Forest
def nextStatement :=
  s!"Ripe lemons are {_root_.color}, not {color}"
end Forest
```

```lean
#eval Forest.nextStatement
```

#lean-output("info")[
```text
"Ripe lemons are yellow, not green"
```
]

== Namespaces and Section Scopes

Every section scope has a current namespace, which is determined by the `namespace` command.#footnote[The `namespace` command is described in the #cross-link("/chapters/06-namespaces-sections/02-scopes.typ")[section on commands that introduce section scopes].] Names that are declared within the section scope are added to the current namespace. If the declared name has more than one component, then its namespace is nested within the current namespace; the body of the declaration's current namespace is the nested namespace. Section scopes also include a set of _opened namespaces_, which are namespaces whose contents are in scope without additional qualification. Resolving an identifier to a particular name takes the current namespace and opened namespaces into account. However, protected declarations (that is, those with the `protected` #cross-link("/chapters/07-definitions/01-declaration-modifiers.typ")[modifier]) are not brought into scope when their namespace is opened. The rules for resolving identifiers into names that take the current namespace and opened namespaces into account are described in the #cross-link("/chapters/13-terms/01-identifiers-and-resolution.typ")[section on identifiers as terms].

Current Namespace

Defining an inductive type results in the type's constructors being placed in its namespace, in this case as `HotDrink.coffee`, `HotDrink.tea`, and `HotDrink.cocoa`.

```lean
inductive HotDrink where
  | coffee
  | tea
  | cocoa
```

Outside the namespace, these names must be qualified unless the namespace is opened:

```lean
#check HotDrink.tea
```

#lean-output("info")[
```text
HotDrink.tea : HotDrink
```
]

```lean
#check tea
```

#lean-output("error")[
```text
Unknown identifier `tea`
```
]

```lean
section
open HotDrink
#check tea
end
```

#lean-output("info")[
```text
HotDrink.tea : HotDrink
```
]

If a function is defined directly inside the `HotDrink` namespace, then the body of the function is elaborated with the current namespace set to `HotDrink`. The constructors are in scope:

```lean
def HotDrink.ofString? : String → Option HotDrink
  | "coffee" => some coffee
  | "tea" => some tea
  | "cocoa" => some cocoa
  | _ => none
```

Defining another inductive type creates a new namespace:

```lean
inductive ColdDrink where
  | water
  | juice
```

From within the `HotDrink` namespace, `HotDrink.toString` can be defined without an explicit prefix. Defining a function in the `ColdDrink` namespace requires an explicit `_root_` qualifier to avoid defining `HotDrink.ColdDrink.toString`:

```lean
namespace HotDrink

def toString : HotDrink → String
  | coffee => "coffee"
  | tea => "tea"
  | cocoa => "cocoa"

def _root_.ColdDrink.toString : ColdDrink → String
  | .water => "water"
  | .juice => "juice"

end HotDrink
```

The `open` command opens a namespace, making its contents available in the current section scope. There are many variations on opening namespaces, providing flexibility in managing the local scope.

Opening Namespaces

The `open` command is used to open a namespace:

Opening Entire Namespaces

A sequence of one or more identifiers results in each namespace in the sequence being opened:

Each namespace in the sequence is considered relative to all currently-open namespaces, yielding a set of namespaces. Every namespace in this set is opened before the next namespace in the sequence is processed.

Opening Nested Namespaces

Namespaces to be opened are considered relative to the currently-open namespaces. If the same component occurs in different namespace paths, a single `open` command can be used to open all of them by iteratively bringing each into scope. This example defines names in a variety of namespaces:

```lean
namespace A -- _root_.A
def a1 := 0
namespace B -- _root_.A.B
def a2 := 0
namespace C -- _root_.A.B.C
def a3 := 0
end C
end B
end A
namespace B -- _root_.B
def a4 := 0
namespace C -- _root_.B.C
def a5 := 0
end C
end B
namespace C -- _root_.C
def a6 := 0
end C
```

The names are:

- `A.a1`
- `A.B.a2`
- `A.B.C.a3`
- `B.a4`
- `B.C.a5`
- `C.a6`

All six names can be brought into scope with a single iterated `open` command:

```lean
section
open A B C
example := [a1, a2, a3, a4, a5, a6]
end
```

If the initial namespace in the command is `A.B` instead, then neither `_root_.A`, `_root_.B`, nor `_root_.B.C` is opened:

```lean
section
open A.B C
example := [a1, a2, a3, a4, a5, a6]
end
```

#lean-output("error")[
```text
Unknown identifier `a1`
```
]

#lean-output("error")[
```text
Unknown identifier `a4`
```
]

#lean-output("error")[
```text
Unknown identifier `a5`
```
]

Opening `A.B` makes `A.B.C` visible as `C` along with `_root_.C`, so the subsequent `C` opens both.

Hiding Names

A `hiding` declaration specifies a set of names that should _not_ be brought into scope. In contrast to opening an entire namespace, the provided identifier must uniquely designate a namespace to be opened.

Renaming

A `renaming` declaration allows some names from the opened namespace to be renamed; they are accessible under the new name in the current section scope. The provided identifier must uniquely designate a namespace to be opened.

An ASCII arrow (`->`) may be used instead of the Unicode arrow (`→`).

Restricted Opening

Parentheses indicate that _only_ the  names listed in the parentheses should be brought into scope.

The indicated namespace is added to each currently-opened namespace, and each name is considered in each resulting namespace. All of the listed names must be unambiguous; that is, they must exist in exactly one of the considered namespaces.

Scoped Declarations Only

The `scoped` keyword indicates that all scoped attributes, instances, and syntax from the provided namespaces should be opened, while not making any of the names available.

Opening Scoped Declarations

In this example, a scoped notation and a definition are created in the namespace `NS`:

```lean
namespace NS
scoped notation "{!{" e "}!}" => (e, e)
def three := 3
end NS
```

Outside of the namespace, the notation is not available:

```
def x := {!{ "pear" }!}
```

#lean-output("error")[
```text
<example>:1:21-1:22: unexpected token '!'; expected '}'
```
]

An `open scoped` command makes the notation available:

```lean
open scoped NS
def x := {!{ "pear" }!}
```

However, the name `NS.three` is not in scope:

```lean
def y := three
```

#lean-output("error")[
```text
Unknown identifier `three`
```
]

== Exporting Names <exporting-names>

_Exporting_ a name makes it available in the current namespace. Unlike a definition, this alias is completely transparent: uses are resolved directly to the original name. Exporting a name to the root namespace makes it available without qualification; the Lean standard library does this for names such as the constructors of `Option` and key type class methods such as `get`.

Exporting Names

The `export` command adds names from other namespaces to the current namespace, as if they had been declared in it. When the current namespace is opened, these exported names are also brought into scope.

Internally, exported names are registered as aliases of their targets. From the perspective of the kernel, only the original name exists; the elaborator resolves aliases as part of resolving identifiers to names.

Exported Names

The declaration of the inductive type `Veg.Leafy` establishes the constructors `Veg.Leafy.spinach` and `Veg.Leafy.cabbage`:

```lean
namespace Veg
inductive Leafy where
  | spinach
  | cabbage
export Leafy (spinach)
end Veg
export Veg.Leafy (cabbage)
```

The first `export` command makes `Veg.Leafy.spinach` accessible as `Veg.spinach` because the current namespace is `Veg`. The second makes `Veg.Leafy.cabbage` accessible as `cabbage`, because the current namespace is the root namespace.
