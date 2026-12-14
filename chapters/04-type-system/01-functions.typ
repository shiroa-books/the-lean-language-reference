#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "4.1. Functions")

#metadata(none) <functions>

Function types are a built-in feature of Lean. Functions map the values of one type (the _domain_) into those of another type (the _codomain_), and _function types_ specify the domain and codomain of functions.

There are two kinds of function type:

/ Dependent: Dependent function types explicitly name the parameter, and the function's codomain may refer explicitly to this name. Because types can be computed from values, a dependent function may return values from any number of different types, depending on its argument.#footnote[Dependent functions are sometimes referred to as _dependent products_, because they correspond to an indexed product of sets.]
/ Non-Dependent: Non-dependent function types do not include a name for the parameter, and the codomain does not vary based on the specific argument provided.

Dependent Function Types

The function `two` returns values in different types, depending on which argument it is called with:

```lean
def two : (b : Bool) → if b then Unit × Unit else String :=
  fun b =>
    match b with
    | true => ((), ())
    | false => "two"
```

The body of the function cannot be written with `if...then...else...` because it does not refine types the same way that `match` does.

In Lean's core language, all function types are dependent: non-dependent function types are dependent function types in which the parameter name does not occur in the codomain. Additionally, two dependent function types that have different parameter names may be definitionally equal if renaming the parameter makes them equal. However, the Lean elaborator does not introduce a local binding for non-dependent functions' parameters.

Definitional Equality of Dependent and Non-Dependent Functions

The types `(x : Nat) → String` and `Nat → String` are definitionally equal:

```lean
example : ((x : Nat) → String) = (Nat → String) :=
  rfl
```

Similarly, the types `(n : Nat) → n + 1 = 1 + n` and `(k : Nat) → k + 1 = 1 + k` are definitionally equal:

```lean
example : ((n : Nat) → n + 1 = 1 + n) = ((k : Nat) → k + 1 = 1 + k) :=
  rfl
```

Non-Dependent Functions Don't Bind Variables

A dependent function is required in the following statement that all elements of an array are non-zero:

```lean
def AllNonZero (xs : Array Nat) : Prop :=
  (i : Nat) → (lt : i < xs.size) → xs[i] ≠ 0
```

This is because the elaborator for array access requires a proof that the index is in bounds. The non-dependent version of the statement does not introduce this assumption:

```lean
def AllNonZero (xs : Array Nat) : Prop :=
  (i : Nat) → (i < xs.size) → xs[i] ≠ 0
```

#lean-output("error")[
```text
failed to prove index is valid, possible solutions:
  - Use `have`-expressions to prove the index is valid
  - Use `a[i]!` notation instead, runtime check is performed, and 'Panic' error message is produced if index is not valid
  - Use `a[i]?` notation instead, result is an `Option` type
  - Use `a[i]'h` notation instead, where `h` is a proof that index is valid
xs : Array Nat
i : Nat
⊢ i < xs.size
```
]

While the core type theory does not feature implicit parameters, function types do include an indication of whether the parameter is implicit. This information is used by the Lean elaborator, but it does not affect type checking or definitional equality in the core theory and can be ignored when thinking only about the core type theory.

Definitional Equality of Implicit and Explicit Function Types

The types `{α : Type} → (x : α) → α` and `(α : Type) → (x : α) → α` are definitionally equal, even though the first parameter is implicit in one and explicit in the other.

```lean
example :
    ({α : Type} → (x : α) → α)
    =
    ((α : Type) → (x : α) → α)
  := rfl
```

== Function Abstractions

In Lean's type theory, functions are created using _function abstractions_ that bind a variable. #footnote[In various communities, function abstractions are also known as _lambdas_, due to Alonzo Church's notation for them, or _anonymous functions_ because they don't need to be defined with a name in the global environment.] When the function is applied, the result is found by β-reduction: substituting the argument for the bound variable. In compiled code, this happens strictly: the argument must already be a value. When type checking, there are no such restrictions; the equational theory of definitional equality allows β-reduction with any term.

In Lean's #cross-link("/chapters/13-terms/03-function-terms.typ")[term language], function abstractions may take multiple parameters or use pattern matching. These features are translated to simpler operations in the core language, where all functions abstractions take exactly one parameter. Not all functions originate from abstractions: type constructors, constructors, and recursors may have function types, but they cannot be defined using function abstractions alone.

== Currying <currying>

In Lean's core type theory, every function maps each element of the domain to a single element of the codomain. In other words, every function expects exactly one parameter. Multiple-parameter functions are implemented by defining higher-order functions that, when supplied with the first parameter, return a new function that expects the remaining parameters. This encoding is called _currying_, popularized by and named after Haskell B. Curry. Lean's syntax for defining functions, specifying their types, and applying them creates the illusion of multiple-parameter functions, but the result of elaboration contains only single-parameter functions.

== Extensionality <function-extensionality>

Definitional equality of functions in Lean is _intensional_. This means that definitional equality is defined _syntactically_, modulo renaming of bound variables and reduction. To a first approximation, this means that two functions are definitionally equal if they implement the same algorithm, rather than the usual mathematical notion of equality that states that two functions are equal if they map equal elements of the domain to equal elements of the codomain.

Definitional equality is used by the type checker, so it's important that it be predictable. The syntactic character of intensional equality means that the algorithm to check it can be feasibly specified. Checking extensional equality involves proving essentially arbitrary theorems about equality of functions, and there is no clear specification for an algorithm to check it. This makes extensional equality a poor choice for a type checker. Function extensionality is instead made available as a reasoning principle that can be invoked when proving the proposition that two functions are equal.

In addition to reduction and renaming of bound variables, definitional equality does support one limited form of extensionality, called _η-equivalence_, in which functions are equal to abstractions whose bodies apply them to the argument. Given `f` with type `(x : α) → β x`, `f` is definitionally equal to `fun x => f x`.

When reasoning about functions, the theorem `funext`#footnote[Unlike some intensional type theories, `funext` is a theorem in Lean. It can be proved #cross-link("/chapters/04-type-system/05-quotients.typ")[using quotient types].] or the corresponding tactics `funext` or `ext` can be used to prove that two functions are equal if they map equal inputs to equal outputs.

*Function extensionality.* If two functions return equal results for all possible arguments, then
they are equal.

It is called “extensionality” because it provides a way to prove two objects equal based on the
properties of the underlying mathematical functions, rather than based on the syntax used to denote
them. Function extensionality is a theorem that can be #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=quotient-funext")[proved using quotient
types].

== Totality and Termination <totality>

Functions can be defined recursively using `def`. From the perspective of Lean's logic, all functions are _total_, meaning that they map each element of the domain to an element of the codomain in finite time.#footnote[Some programming language communities use the term _total_ in a different sense, where functions are considered total if they do not crash due to unhandled cases but non-termination is ignored.] The values of total functions are defined for all type-correct arguments, and they cannot fail to terminate or crash due to a missing case in a pattern match.

While the logical model of Lean considers all functions to be total, Lean is also a practical programming language that provides certain “escape hatches”. Functions that have not been proven to terminate can still be used in Lean's logic as long as their codomain is proven nonempty. These functions are treated as uninterpreted functions by Lean's logic, and their computational behavior is ignored. In compiled code, these functions are treated just like any others. Other functions may be marked unsafe; these functions are not available to Lean's logic at all. The section on #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[partial and unsafe function definitions] contains more detail on programming with recursive functions.

Similarly, operations that should fail at runtime in compiled code, such as out-of-bounds access to an array, can only be used when the resulting type is known to be inhabited. These operations result in an arbitrarily chosen inhabitant of the type in Lean's logic (specifically, the one specified in the type's `Inhabited` instance).

Panic

The function `thirdChar` extracts the third element of an array, or panics if the array has two or fewer elements:

```lean
def thirdChar (xs : Array Char) : Char := xs[2]!
```

The (nonexistent) third elements of `#['!']` and `#['-', 'x']` are equal, because they result in the same arbitrarily-chosen character:

```lean
example : thirdChar #['!'] = thirdChar #['-', 'x'] := rfl
```

Indeed, both are equal to `'A'`, which happens to be the default fallback for `Char`:

```lean
example : thirdChar #['!'] = 'A' := rfl
example : thirdChar #['-', 'x'] = 'A' := rfl
```

== API Reference <function-api>

The `Function` namespace contains general-purpose helpers for working with functions.

Function composition, usually written with the infix operator `∘`. A new function is created from
two existing functions, where one function's output is used as input to the other.

Examples:

- `Function.comp List.reverse (List.drop 2) [3, 2, 4, 1] = [1, 4]`
- `(List.reverse ∘ List.drop 2) [3, 2, 4, 1] = [1, 4]`

Conventions for notations in identifiers:

- The recommended spelling of `∘` in identifiers is `comp`.

The constant function that ignores its argument.

If `a : α`, then `Function.const β a : β → α` is the “constant function with value `a`”. For all
arguments `b : β`, `Function.const β a b = a`. It is often written directly as `fun _ => a`.

Examples:

- `Function.const Bool 10 true = 10`
- `Function.const Bool 10 false = 10`
- `Function.const String 10 "any string" = 10`

Transforms a function from pairs into an equivalent two-parameter function.

Examples:

- `Function.curry (fun (x, y) => x + y) 3 5 = 8`
- `Function.curry Prod.swap 3 "five" = ("five", 3)`

Transforms a two-parameter function into an equivalent function from pairs.

Examples:

- `Function.uncurry List.drop (1, ["a", "b", "c"]) = ["b", "c"]`
- `[("orange", 2), ("android", 3) ].map (Function.uncurry String.take) = ["or", "and"]`

=== Properties <function-api-properties>

A function `f : α → β` is called injective if `f x = f y` implies `x = y`.

A function `f : α → β` is called surjective if every `b : β` is equal to `f a`
for some `a : α`.

`LeftInverse g f` means that `g` is a left inverse to `f`. That is, `g ∘ f = id`.

`HasLeftInverse f` means that `f` has an unspecified left inverse.

`RightInverse g f` means that `g` is a right inverse to `f`. That is, `f ∘ g = id`.

`HasRightInverse f` means that `f` has an unspecified right inverse.
