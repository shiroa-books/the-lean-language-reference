#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "About:  unknownIdentifier")

This error means that Lean was unable to find a variable or constant matching the given name. More precisely, this means that the name could not be *resolved*, as described in the manual section on #cross-link("/chapters/13-terms/01-identifiers-and-resolution.typ")[Identifiers]: no interpretation of the input as the name of a local or section variable (if applicable), a previously declared global constant, or a projection of either of the preceding was valid. (“If applicable” refers to the fact that in some cases—e.g., the `#print` command's argument—names are resolved only to global constants.)

Note that this error message will display only one possible resolution of the identifier, but the presence of this error indicates failures for *all* possible names to which it might refer. For example, if the identifier `x` is entered with the namespaces `A` and `B` are open, the error message “Unknown identifier \`x\`” indicates that none of `x`, `A.x`, or `B.x` could be found (or that `A.x` or `B.x`, if either exists, is a protected declaration).

Common causes of this error include forgetting to import the module in which a constant is defined, omitting a constant's namespace when that namespace is not open, or attempting to refer to a local variable that is not in scope.

To help resolve some of these common issues, this error message is accompanied by a code action that suggests constant names similar to the one provided. These include constants in the environment as well as those that can be imported from other modules. Note that these suggestions are available only through supported code editors' built-in code action mechanisms and not as a hint in the error message itself.

== Examples

Variable Not in Scope

```lean
example (s : IO.FS.Stream) := do
  IO.withStdout s do
    let text := "Hello"
    IO.println text
  IO.println s!"Wrote '{text}' to stream"
```

#lean-output("error")[
```text
Unknown identifier `text`
```
]

```lean
example (s : IO.FS.Stream) := do
  let text := "Hello"
  IO.withStdout s do
    IO.println text
  IO.println s!"Wrote '{text}' to stream"
```

An unknown identifier error occurs on the last line of this example because the variable `text` is not in scope. The `let`-binding on the third line is scoped to the inner `do` block and cannot be accessed in the outer `do` block. Moving this binding to the outer `do` block—from which it remains in scope in the inner block as well—resolves the issue.

Missing Namespace

```lean
inductive Color where
  | rgb (r g b : Nat)
  | grayscale (k : Nat)

def red : Color :=
  rgb 255 0 0
```

#lean-output("error")[
```text
Unknown identifier `rgb`
```
]

```lean
inductive Color where
  | rgb (r g b : Nat)
  | grayscale (k : Nat)

def red : Color :=
  Color.rgb 255 0 0
```

```lean
inductive Color where
  | rgb (r g b : Nat)
  | grayscale (k : Nat)

open Color in
def red : Color :=
  rgb 255 0 0
```

In this example, the identifier `rgb` on the last line does not resolve to the `Color` constructor of that name. This is because the constructor's name is actually `Color.rgb`: all constructors of an inductive type have names in that type's namespace. Because the `Color` namespace is not open, the identifier `rgb` cannot be used without its namespace prefix.

One way to resolve this error is to provide the fully qualified constructor name `Color.rgb`; the dotted-identifier notation `.rgb` can also be used, since the expected type of `.rgb 255 0 0` is `Color`. Alternatively, one can open the `Color` namespace and continue to omit the `Color` prefix from the identifier.

Protected Constant Name Without Namespace Prefix

```lean
protected def A.x := ()

open A

example := x
```

#lean-output("error")[
```text
Unknown identifier `x`
```
]

```lean
protected def A.x := ()

open A

example := A.x
```

```lean
protected def A.x := ()

open A (x)

example := x
```

In this example, because the constant `A.x` is `protected`, it cannot be referred to by the suffix `x` even with the namespace `A` open. Therefore, the identifier `x` fails to resolve. Instead, to refer to a `protected` constant, it is necessary to include at least its innermost namespace—in this case, `A`. Alternatively, the *restricted opening* syntax—demonstrated in the second corrected example—allows a `protected` constant to be referred to by its unqualified name, without opening the remainder of the namespace in which it occurs (see the manual section on #cross-link("/chapters/06-namespaces-sections.typ")[Namespaces and Sections] for details).

Unresolvable Name Inferred by Dotted-Identifier Notation

```lean
def disjoinToNat (b₁ b₂ : Bool) : Nat :=
  .toNat (b₁ || b₂)
```

#lean-output("error")[
```text
Unknown constant `Nat.toNat`

Note: Inferred this name from the expected resulting type of `.toNat`:
  Nat
```
]

```lean
def disjoinToNat (b₁ b₂ : Bool) : Nat :=
  (b₁ || b₂).toNat
```

```lean
def disjoinToNat (b₁ b₂ : Bool) : Nat :=
  Bool.toNat (b₁ || b₂)
```

In this example, the dotted-identifier notation `.toNat` causes Lean to infer an unresolvable name (`Nat.toNat`). The namespace used by dotted-identifier notation is always inferred from the expected type of the expression in which it occurs, which—due to the type annotation on `disjoinToNat`—is `Nat` in this example. To use the namespace of an argument's type—as the author of this code seemingly intended—use *generalized field notation* as shown in the first corrected example. Alternatively, the correct namespace can be explicitly specified by writing the fully qualified function name.

Auto-bound variables

```lean
set_option relaxedAutoImplicit false in
def thisBreaks (x : α₁) (y : size₁) := ()

set_option autoImplicit false in
def thisAlsoBreaks (x : α₂) (y : size₂) := ()
```

#lean-output("error")[
```text
Unknown identifier `size₁`

Note: It is not possible to treat `size₁` as an implicitly bound variable here because it has multiple characters while the `relaxedAutoImplicit` option is set to `false`.
```
]

```lean
set_option relaxedAutoImplicit true in
def thisWorks (x : α₁) (y : size₁) := ()

set_option autoImplicit true in
def thisAlsoWorks (x : α₂) (y : size₂) := ()
```

```lean
set_option relaxedAutoImplicit false in
def thisWorks {size₁} (x : α₁) (y : size₁) := ()

set_option autoImplicit false in
def thisAlsoWorks {α₂ size₂} (x : α₂) (y : size₂) := ()
```

Lean's default behavior, when it encounters an identifier it can't identify in the type of a definition, is to add #cross-link("/chapters/07-definitions/02-signature-syntax.typ")[automatic implicit parameters] for those unknown identifiers. However, many files or projects disable this feature by setting the `autoImplicit` or `relaxedAutoImplicit` options to `false`.

Without re-enabling the `autoImplicit` or `relaxedAutoImplicit` options, the easiest way to fix this error is to add the unknown identifiers as #cross-link("/chapters/13-terms/03-function-terms.typ")[ordinary implicit parameters] as shown in the example above.
