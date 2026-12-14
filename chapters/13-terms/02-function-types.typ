#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13.2. Function Types")

#metadata(none) <function-types>

Lean's function types describe more than just the function's domain and codomain. They also provide instructions for elaborating application sites by indicating that some parameters are to be discovered automatically via unification or #cross-link("/chapters/10-type-classes/03-instance-synth.typ")[type class synthesis], that others are optional with default values, and that yet others should be synthesized using a custom tactic script. Furthermore, their syntax contains support for abbreviating curried functions.

Function types

Dependent function types include an explicit name:

Non-dependent function types do not:

Curried Function Types

Dependent function types may include multiple parameters that have the same type in a single set of parentheses:

This is equivalent to repeating the type annotation for each parameter name in a nested function type.

Implicit, Optional, and Auto Parameters

Function types can describe functions that take implicit, instance implicit, optional, and automatic parameters. All but instance implicit parameters require one or more names.

Multiple Parameters, Same Type

The type of `Nat.add` can be written in the following ways:

- `Nat → Nat → Nat`
- `(a : Nat) → (b : Nat) → Nat`
- `(a b : Nat) → Nat`

The last two types allow the function to be used with named arguments; aside from this, all three are equivalent.
