#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.14. Sum Types")

#metadata(none) <sum-types>

_Sum types_ represent a choice between two types: an element of the sum is an element of one of the other types, paired with an indication of which type it came from. Sums are also known as disjoint unions, discriminated unions, or tagged unions. The constructors of a sum are also called _injections_; mathematically, they can be considered as injective functions from each summand to the sum.

There are two varieties of the sum type:

- `Sum` is polymorphic over all `Type` universes, and is never a proposition.
- `PSum` is allows the summands to be propositions or types. Unlike `Or`, the `PSum` of two propositions is still a type, and non-propositional code can check which injection was used to construct a given value.

Manually-written Lean code almost always uses only `Sum`, while `PSum` is used as part of the implementation of proof automation. This is because it imposes problematic constraints that universe level unification cannot solve. In particular, this type is in the universe `Sort (max 1 u v)`, which can cause problems for universe level unification because the equation `max 1 u v = ?u + 1` has no solution in level arithmetic. `PSum` is usually only used in automation that constructs sums of arbitrary types.

The disjoint union of types `α` and `β`, ordinarily written `α ⊕ β`.

An element of `α ⊕ β` is either an `a : α` wrapped in `Sum.inl` or a `b : β` wrapped in `Sum.inr`.
`α ⊕ β` is not equivalent to the set-theoretic union of `α` and `β` because its values include an
indication of which of the two types was chosen. The union of a singleton set with itself contains
one element, while `Unit ⊕ Unit` contains distinct values `inl ()` and `inr ()`.

```lean
Sum.inl.{u, v} {α : Type u} {β : Type v} (val : α) : α ⊕ β
```

```lean
Sum.inr.{u, v} {α : Type u} {β : Type v} (val : β) : α ⊕ β
```

The disjoint union of arbitrary sorts `α` `β`, or `α ⊕' β`.

It differs from `α ⊕ β` in that it allows `α` and `β` to have arbitrary sorts `Sort u` and `Sort v`,
instead of restricting them to `Type u` and `Type v`. This means that it can be used in situations
where one side is a proposition, like `True ⊕' Nat`. However, the resulting universe level
constraints are often more difficult to solve than those that result from `Sum`.

```lean
PSum.inl.{u, v} {α : Sort u} {β : Sort v} (val : α) : α ⊕' β
```

```lean
PSum.inr.{u, v} {α : Sort u} {β : Sort v} (val : β) : α ⊕' β
```

== Syntax <sum-syntax>

The names `Sum` and `PSum` are rarely written explicitly. Most code uses the corresponding infix operators.

Sum Types

`α ⊕ β` is notation for `Sum α β`.

Potentially-Propositional Sum Types

`α ⊕' β` is notation for `PSum α β`.

== API Reference <sum-api>

Sum types are primarily used with pattern matching rather than explicit function calls from an API. As such, their primary API is the constructors `inl` and `inr`.

=== Case Distinction

Checks whether a sum is the left injection `inl`.

Checks whether a sum is the right injection `inr`.

=== Extracting Values

Case analysis for sums that applies the appropriate function `f` or `g` after checking which
constructor is present.

Retrieves the contents from a sum known to be `inl`.

Checks whether a sum is the left injection `inl` and, if so, retrieves its contents.

Retrieves the contents from a sum known to be `inr`.

Checks whether a sum is the right injection `inr` and, if so, retrieves its contents.

=== Transformations

Transforms a sum according to functions on each type.

This function maps `α ⊕ β` to `α' ⊕ β'`, sending `α` to `α'` and `β` to `β'`.

Swaps the factors of a sum type.

The constructor `Sum.inl` is replaced with `Sum.inr`, and vice versa.

=== Inhabited

The `Inhabited` definitions for `Sum` and `PSum` are not registered as instances. This is because there are two separate ways to construct a default value (via `inl` or `inr`), and instance synthesis might result in either choice. The result could be situations where two identically-written terms elaborate differently and are not definitionally equal.

Both types have `Nonempty` instances, for which proof irrelevance makes the choice of `inl` or `inr` not matter. This is enough to enable `partial` functions. For situations that require an `Inhabited` instance, such as programs that use `panic!`, the instance can be explicitly used by adding it to the local context with `have` or `let`.

Inhabited Sum Types

In Lean's logic, `panic!` is equivalent to the default value specified in its type's `Inhabited` instance. This means that the type must have such an instance—a `Nonempty` instance combined with the axiom of choice would render the program non-computable.

Products have the right instance:

```lean
example : Nat × String := panic! "Can't find it"
```

Sums do not, by default:

```lean
example : Nat ⊕ String := panic! "Can't find it"
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  Inhabited (Nat ⊕ String)

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

The desired instance can be made available to instance synthesis using `have`:

```lean
example : Nat ⊕ String :=
  have : Inhabited (Nat ⊕ String) := Sum.inhabitedLeft
  panic! "Can't find it"
```

If the left type in a sum is inhabited then the sum is inhabited.

This is not an instance to avoid non-canonical instances when both the left and right types are
inhabited.

If the right type in a sum is inhabited then the sum is inhabited.

This is not an instance to avoid non-canonical instances when both the left and right types are
inhabited.

If the left type in a sum is inhabited then the sum is inhabited.

This is not an instance to avoid non-canonical instances when both the left and right types are
inhabited.

If the right type in a sum is inhabited then the sum is inhabited.

This is not an instance to avoid non-canonical instances when both the left and right types are
inhabited.
