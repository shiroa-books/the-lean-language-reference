#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13.3. Functions")

#metadata(none) <function-terms>

Terms with function types can be created via abstractions, introduced with the `fun` keyword.#footnote[In various communities, function abstractions are also known as _lambdas_, due to Alonzo Church's notation for them, or _anonymous functions_ because they don't need to be defined with a name in the global environment.] While abstractions in the core type theory only allow a single variable to be bound, function terms are quite flexible in the high-level Lean syntax.

Function Abstraction

The most basic function abstraction introduces a variable to stand for the function's parameter:

At elaboration time, Lean must be able to determine the function's domain. A type ascription is one way to provide this information:

Function definitions defined with keywords such as `def` desugar to `fun`. Inductive type declarations, on the other hand, introduce new values with function types (constructors and type constructors) that cannot themselves be implemented using just `fun`.

Curried Functions

Multiple parameter names are accepted after `fun`:

Different type annotations for multiple parameters require parentheses:

These are equivalent to writing nested `fun` terms.

The `=>` may be replaced by `↦` in all of the syntax described in this section.

Function abstractions may also use pattern matching syntax as part of their parameter specification, avoiding the need to introduce a local variable that is immediately destructured. This syntax is described in the #cross-link("/chapters/13-terms/08-pattern-matching.typ")[section on pattern matching].

== Implicit Parameters <implicit-functions>

Lean supports implicit parameters to functions. This means that Lean itself can supply arguments to functions, rather than requiring users to supply all needed arguments. Implicit parameters come in three varieties:

/ Ordinary implicit parameters: Ordinary implicit parameters are function parameters that Lean should determine values for via unification. In other words, each call site should have exactly one potential argument value that would cause the function call as a whole to be well-typed. The Lean elaborator attempts to find values for all implicit arguments at each occurrence of a function. Ordinary implicit parameters are written in curly braces (`{` and `}`).
/ Strict implicit parameters: _Strict implicit_ parameters are identical to ordinary implicit parameters, except Lean will only attempt to find argument values when subsequent explicit arguments are provided at a call site. Strict implicit parameters are written in double curly braces (`⦃` and `⦄`, or `{{` and `}}`).
/ Instance implicit parameters: Arguments for _instance implicit_ parameters are found via #cross-link("/chapters/10-type-classes/03-instance-synth.typ")[type class synthesis]. Instance implicit parameters are written in square brackets (`[` and `]`). Unlike the other kinds of implicit parameter, instance implicit parameters that are written without a `:` specify the parameter's type rather than providing a name. Furthermore, only a single name is allowed. Most instance implicit parameters omit the parameter name because instances synthesized as parameters to functions are already available in the functions' bodies, even without being named explicitly.

Ordinary vs Strict Implicit Parameters

The difference between the functions `f` and `g` is that `α` is strictly implicit in `f`:

```lean
def f ⦃α : Type⦄ : α → α := fun x => x
def g {α : Type} : α → α := fun x => x
```

These functions are elaborated identically when applied to concrete arguments:

```lean
example : f 2 = g 2 := rfl
```

However, when the explicit argument is not provided, uses of `f` do not require the implicit `α` to be solved:

```lean
example := f
```

However, uses of `g` do require it to be solved, and fail to elaborate if there is insufficient information available:

```lean
example := g
```

#lean-output("error")[
```text
don't know how to synthesize implicit argument `α`
  @g ?m.3
context:
⊢ Type
```
]

Functions with Varying Binders

The most general syntax for `fun` accepts a sequence of binders:

Function Binders

Function binders may be identifiers:

parenthesized sequences of identifiers:

sequences of identifiers with a type ascription:

implicit parameters, with or without a type ascription:

instance implicits, anonymous or named:

or strict implicit parameters, with or without a type ascription:

As usual, an `_` may be used instead of an identifier to create an anonymous parameter, and `⦃` and `⦄` may alternatively be written using `{{` and `}}`, respectively.

Lean's core language does not distinguish between implicit, instance, and explicit parameters: the various kinds of function and function type are definitionally equal. The differences can be observed only during elaboration.

If the expected type of a function includes implicit parameters, but its binders do not, then the resulting function may end up with more parameters than the binders indicated in the code. This is because the implicit parameters are added automatically.

Implicit Parameters from Types

The identity function can be written with a single explicit parameter. As long as its type is known, the implicit type parameter is added automatically.

```lean
#check (fun x => x : {α : Type} → α → α)
```

#lean-output("info")[
```text
fun {α} x => x : {α : Type} → α → α
```
]

The following are all equivalent:

```lean
#check (fun {α} x => x : {α : Type} → α → α)
```

#lean-output("info")[
```text
fun {α} x => x : {α : Type} → α → α
```
]

```lean
#check (fun {α} (x : α) => x : {α : Type} → α → α)
```

#lean-output("info")[
```text
fun {α} x => x : {α : Type} → α → α
```
]

```lean
#check (fun {α : Type} (x : α) => x : {α : Type} → α → α)
```

#lean-output("info")[
```text
fun {α} x => x : {α : Type} → α → α
```
]
