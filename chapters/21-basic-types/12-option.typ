#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.12. Optional Values")

#metadata(none) <option>

`Option α` is the type of values which are either `some v` for some `v`﻿`:`﻿`α`, or `none`. In functional programming, this type is used similarly to nullable types: `none` represents the absence of a value. Additionally, partial functions from `α` to `β` can be represented by the type `α → Option β`, where `none` results when the function is undefined for some input. Computationally, these partial functions represent the possibility of failure or errors, and they correspond to a program that can terminate early but not throw an informative exception.

`Option` can also be thought of as being similar to a list that contains at most one element. From this perspective, iterating over `Option` consists of carrying out an operation only when a value is present. The `Option` API makes frequent use of this perspective.

Options as Nullability

The function `Std.HashMap.get?` looks up a specified key `a : α` inside a `HashMap α β`:

```lean
Std.HashMap.get?.{u, v} {α : Type u} {β : Type v}
  [BEq α] [Hashable α]
  (m : HashMap α β) (a : α) :
  Option β
```

Because there is no way to know in advance whether the key is actually in the map, the return type is `Option β`, where `none` means the key was not in the map, and `some b` means that the key was found and `b` is the value retrieved.

The `xs[i]` syntax, which is used to index into collections when there is an available proof that `i` is a valid index into `xs`, has a variant `xs[i]?` that returns an optional value depending on whether the given index is valid. If `m`﻿`:`﻿`HashMap α β` and `a`﻿`:`﻿`α`, then `m[a]?` is equivalent to `HashMap.get? m a`.

Options as Safe Nullability

In many programming languages, it is important to remember to check for the null value. When using `Option`, the type system requires these checks in the right places: `Option α` and `α` are not the same type, and converting from one to the other requires handling the case of `none`. This can be done via helpers such as `Option.getD`, or with pattern matching.

```lean
def postalCodes : Std.HashMap Nat String :=
  Std.HashMap.emptyWithCapacity 1 |>.insert 12345 "Schenectady"
```

```lean
#eval postalCodes[12346]?.getD "not found"
```

#lean-output("info")[
```text
"not found"
```
]

```lean
#eval
  match postalCodes[12346]? with
  | none => "not found"
  | some city => city
```

#lean-output("info")[
```text
"not found"
```
]

```lean
#eval
  if let some city := postalCodes[12345]? then
    city
  else
    "not found"
```

#lean-output("info")[
```text
"Schenectady"
```
]

Optional values, which are either `some` around a value from the underlying type or `none`.

`Option` can represent nullable types or computations that might fail. In the codomain of a function
type, it can also represent partiality.

```lean
Option.none.{u} {α : Type u} : Option α
```

```lean
Option.some.{u} {α : Type u} (val : α) : Option α
```

== Coercions

There is a coercion from `α` to `Option α` that wraps a value in `some`. This allows `Option` to be used in a style similar to nullable types in other languages, where values that are missing are indicated by `none` and values that are present are not specially marked.

Coercions and `Option`

In `getAlpha`, a line of input is read. If the line consists only of letters (after removing whitespace from the beginning and end of it), then it is returned; otherwise, the function returns `none`.

```lean
def getAlpha : IO (Option String.Slice) := do
  let line := (← (← IO.getStdin).getLine).trimAscii
  if !line.isEmpty && line.all Char.isAlpha then
    return line
  else
    return none
```

In the successful case, there is no explicit `some` wrapped around `line`. The `some` is automatically inserted by the coercion.

== API Reference

=== Extracting Values

Extracts the value from an option that can be proven to be `some`.

Extracts the value from an `Option`, panicking on `none`.

Gets an optional value, returning a given default on `none`.

This function is `@[macro_inline]`, so `dflt` will not be evaluated unless `opt` turns out to be
`none`.

Examples:

- `(some "hello").getD "goodbye" = "hello"`
- `none.getD "goodbye" = "goodbye"`

Gets the value in an option, monadically computing a default value on `none`.

This is the monadic analogue of `Option.getD`.

Lifts an optional value to any `Alternative`, sending `none` to `failure`.

A case analysis function for `Option`.

Given a value for `none` and a function to apply to the contents of `some`, `Option.elim` checks
which constructor a given `Option` consists of, and uses the appropriate argument.

`Option.elim` is an elimination principle for `Option`. In particular, it is a non-dependent version
of `Option.recOn`. It can also be seen as a combination of `Option.map` and `Option.getD`.

Examples:

- `(some "hello").elim 0 String.length = 5`
- `none.elim 0 String.length = 0`

A monadic case analysis function for `Option`.

Given a fallback computation for `none` and a monadic operation to apply to the contents of `some`,
`Option.elimM` checks which constructor a given `Option` consists of, and uses the appropriate
argument.

`Option.elimM` can also be seen as a combination of `Option.mapM` and `Option.getDM`. It is a
monadic analogue of `Option.elim`.

Applies a function to a two optional values if both are present. Otherwise, if one value is present,
it is returned and the function is not used.

The value is `some (fn a b)` if the inputs are `some a` and `some b`. Otherwise, the behavior is
equivalent to `Option.orElse`: if only one input is `some x`, then the value is `some x`, and if
both are `none`, then the value is `none`.

Examples:

- `Option.merge (· + ·) none (some 3) = some 3`
- `Option.merge (· + ·) (some 2) (some 3) = some 5`
- `Option.merge (· + ·) (some 2) none = some 2`
- `Option.merge (· + ·) none none = none`

=== Properties and Comparisons

Returns `true` on `none` and `false` on `some x`.

This function is more flexible than `(· == none)` because it does not require a `BEq α` instance.

Examples:

- `(none : Option Nat).isNone = true`
- `(some Nat.add).isNone = false`

Returns `true` on `some x` and `false` on `none`.

Checks whether an optional value is both present and equal to some other value.

Given `x? : Option α` and `y : α`, `x?.isEqSome y` is equivalent to `x? == some y`. It is more
efficient because it avoids an allocation.

Ordering of optional values typically uses the `DecidableEq (Option α)`, `LT (Option α)`, `Min (Option α)`, and `Max (Option α)` instances.

The minimum of two optional values, with `none` treated as the least element. This function is
usually accessed through the `Min (Option α)` instance, rather than directly.

Prior to `nightly-2025-02-27`, `none` was treated as the greatest element, so
`min none (some x) = min (some x) none = some x`.

Examples:

- `Option.min (some 2) (some 5) = some 2`
- `Option.min (some 5) (some 2) = some 2`
- `Option.min (some 2) none = none`
- `Option.min none (some 5) = none`
- `Option.min none none = none`

The maximum of two optional values.

This function is usually accessed through the `Max (Option α)` instance, rather than directly.

Examples:

- `Option.max (some 2) (some 5) = some 5`
- `Option.max (some 5) (some 2) = some 5`
- `Option.max (some 2) none = some 2`
- `Option.max none (some 5) = some 5`
- `Option.max none none = none`

Lifts an ordering relation to `Option`, such that `none` is the least element.

It can be understood as adding a distinguished least element, represented by `none`, to both `α` and
`β`.

This definition is part of the implementation of the `LT (Option α)` instance. However, because it
can be used with heterogeneous relations, it is sometimes useful on its own.

Examples:

- `Option.lt (fun n k : Nat => n < k) none none = False`
- `Option.lt (fun n k : Nat => n < k) none (some 3) = True`
- `Option.lt (fun n k : Nat => n < k) (some 3) none = False`
- `Option.lt (fun n k : Nat => n < k) (some 4) (some 5) = True`
- `Option.lt (fun n k : Nat => n < k) (some 4) (some 4) = False`

Equality with `none` is decidable even if the wrapped type does not have decidable equality.

=== Conversion

Converts an optional value to an array with zero or one element.

Examples:

- `(some "value").toArray = #["value"]`
- `none.toArray = #[]`

Converts an optional value to a list with zero or one element.

Examples:

- `(some "value").toList = ["value"]`
- `none.toList = []`

Returns a representation of an optional value that should be able to be parsed as an equivalent
optional value.

This function is typically accessed through the `Repr (Option α)` instance.

Formats an optional value, with no expectation that the Lean parser should be able to parse the
result.

This function is usually accessed through the `ToFormat (Option α)` instance.

=== Control

`Option` can be thought of as describing a computation that may fail to return a value. The `Monad Option` instance, along with `Alternative Option`, is based on this understanding. Returning `none` can also be thought of as throwing an exception that contains no interesting information, which is captured in the `MonadExcept Unit Option` instance.

Returns `none` if a value doesn't satisfy a Boolean predicate, or the value itself otherwise.

From the perspective of `Option` as computations that might fail, this function is a run-time
assertion operator in the `Option` monad.

Examples:

- `Option.guard (· > 2) 1 = none`
- `Option.guard (· > 2) 5 = some 5`

Sequencing of `Option` computations.

From the perspective of `Option` as computations that might fail, this function sequences
potentially-failing computations, failing if either fails. From the perspective of `Option` as a
collection with at most one element, the function is applied to the element if present, and the
final result is empty if either the initial or the resulting collections are empty.

This function is often accessed via the `>>=` operator from the `Bind (Option α)` instance, or
implicitly via `do`-notation, but it is also idiomatic to call it using #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=generalized-field-notation")[generalized field
notation].

Examples:

- `none.bind (fun x => some x) = none`
- `(some 4).bind (fun x => some x) = some 4`
- `none.bind (Option.guard (· > 2)) = none`
- `(some 2).bind (Option.guard (· > 2)) = none`
- `(some 4).bind (Option.guard (· > 2)) = some 4`

Runs the monadic action `f` on `o`'s value, if any, and returns the result, or  `none` if there is
no value.

From the perspective of `Option` as a collection with at most one element, the monadic the function
is applied to the element if present, and the final result is empty if either the initial or the
resulting collections are empty.

Flattens nested optional values, preserving any value found.

This is analogous to `List.flatten`.

Examples:

- `none.join = none`
- `(some none).join = none`
- `(some (some v)).join = some v`

Converts an optional monadic computation into a monadic computation of an optional value.

This function only requires `m` to be an applicative functor.

Example:

```lean
#eval show IO (Option String) from
  Option.sequence <| some do
    IO.println "hello"
    return "world"
```

```
hello
```

```lean
some "world"
```

Recover from failing `Option` computations with a handler function.

This function is usually accessed through the `MonadExceptOf Unit Option` instance.

Examples:

- `Option.tryCatch none (fun () => some "handled") = some "handled"`
- `Option.tryCatch (some "succeeded") (fun () => some "handled") = some "succeeded"`

Returns the first of its arguments that is `some`, or `none` if neither is `some`.

This is similar to the `<|>` operator, also known as `OrElse.orElse`, but both arguments are always
evaluated without short-circuiting.

Implementation of `OrElse`'s `<|>` syntax for `Option`. If the first argument is `some a`, returns
`some a`, otherwise evaluates and returns the second argument.

See also `or` for a version that is strict in the second argument.

=== Iteration

`Option` can be thought of as a collection that contains at most one value. From this perspective, iteration operators can be understood as performing some operation on the contained value, if present, or doing nothing if not.

Checks whether an optional value either satisfies a Boolean predicate or is `none`.

Examples:

- \`(some 33).all (· % 2 == 0) = false
- \`(some 22).all (· % 2 == 0) = true
- \`none.all (fun x : Nat =\> x % 2 == 0) = true

Checks whether an optional value is not `none` and satisfies a Boolean predicate.

Examples:

- \`(some 33).any (· % 2 == 0) = false
- \`(some 22).any (· % 2 == 0) = true
- \`none.any (fun x : Nat =\> true) = false

Keeps an optional value only if it satisfies a Boolean predicate.

If `Option` is thought of as a collection that contains at most one element, then `Option.filter` is
analogous to `List.filter` or `Array.filter`.

Examples:

- `(some 5).filter (· % 2 == 0) = none`
- `(some 4).filter (· % 2 == 0) = some 4`
- `none.filter (fun x : Nat => x % 2 == 0) = none`
- `none.filter (fun x : Nat => true) = none`

Keeps an optional value only if it satisfies a monadic Boolean predicate.

If `Option` is thought of as a collection that contains at most one element, then `Option.filterM`
is analogous to `List.filterM`.

Executes a monadic action on an optional value if it is present, or does nothing if there is no
value.

Examples:

```lean
#eval ((some 5).forM set : StateM Nat Unit).run 0
```

```lean
((), 5)
```

```lean
#eval (none.forM (fun x : Nat => set x) : StateM Nat Unit).run 0
```

```lean
((), 0)
```

Apply a function to an optional value, if present.

From the perspective of `Option` as a container with at most one value, this is analogous to
`List.map`. It can also be accessed via the `Functor Option` instance.

Examples:

- `(none : Option Nat).map (· + 1) = none`
- `(some 3).map (· + 1) = some 4`

Applies a function in some applicative functor to an optional value, returning `none` with no
effects if the value is missing.

This is an alias for `Option.mapM`, which already works for applicative functors.

Applies a function in some applicative functor to an optional value, returning `none` with no
effects if the value is missing.

Runs a monadic function `f` on an optional value, returning the result. If the optional value is
`none`, the function is not called and the result is also `none`.

From the perspective of `Option` as a container with at most one element, this is analogous to
`List.mapM`, returning the result of running the monadic function on all elements of the container.

This function only requires `m` to be an applicative functor. An alias `Option.mapA` is provided.

=== Recursion Helpers

“Attaches” a proof that an optional value, if present, is indeed this value, returning a subtype
that expresses this fact.

This function is primarily used to allow definitions by well-founded recursion that use iteration
operators (such as `Option.map`) to prove that an optional value drawn from a parameter is smaller
than the parameter. This allows the well-founded recursion mechanism to prove that the function
terminates.

“Attaches” a proof that some predicate holds for an optional value, if present, returning a subtype
that expresses this fact.

This function is primarily used to implement `Option.attach`, which allows definitions by
well-founded recursion that use iteration operators (such as `Option.map`) to prove that an optional
value drawn from a parameter is smaller than the parameter. This allows the well-founded recursion
mechanism to prove that the function terminates.

Remove an attached proof that the value in an `Option` is indeed that value.

This function is usually inserted automatically by Lean, rather than explicitly in code. It is
introduced as an intermediate step during the elaboration of definitions by well-founded recursion.

If this function is encountered in a proof state, the right approach is usually the tactic
`simp [Option.unattach, -Option.map_subtype]`.

It is a synonym for `Option.map Subtype.val`.

=== Reasoning

An optional arbitrary element of a given type.

If `α` is non-empty, then there exists some `v : α` and this arbitrary element is `some v`.
Otherwise, it is `none`.

Given an optional value and a function that can be applied when the value is `some`, returns the
result of applying the function if this is possible.

The function `f` is _partial_ because it is only defined for the values `a : α` such that
`o = some a`. This restriction allows the function to use the fact that it can only be called when
`o` is not `none`: it can relate its argument to the optional value `o`. Its runtime behavior is
equivalent to that of `Option.bind`.

Examples:

```lean
def attach (v : Option α) : Option { y : α // v = some y } :=
  v.pbind fun x h => some ⟨x, h⟩
```

```
#reduce attach (some 3)
```

```lean
some ⟨3, ⋯⟩
```

```
#reduce attach none
```

```lean
none
```

Given an optional value and a function that can be applied when the value is `some`, returns the
result of applying the function if this is possible, or a fallback value otherwise.

The function `f` is _partial_ because it is only defined for the values `a : α` such that
`o = some a`. This restriction allows the function to use the fact that it can only be called when
`o` is not `none`: it can relate its argument to the optional value `o`. Its runtime behavior is
equivalent to that of `Option.elim`.

Examples:

```lean
def attach (v : Option α) : Option { y : α // v = some y } :=
  v.pelim none fun x h => some ⟨x, h⟩
```

```
#reduce attach (some 3)
```

```lean
some ⟨3, ⋯⟩
```

```
#reduce attach none
```

```lean
none
```

Given a function from the elements of `α` that satisfy `p` to `β` and a proof that an optional value
satisfies `p` if it's present, applies the function to the value.

Examples:

```lean
def attach (v : Option α) : Option { y : α // v = some y } :=
  v.pmap (fun a (h : a ∈ v) => ⟨_, h⟩) (fun _ h => h)
```

```
#reduce attach (some 3)
```

```lean
some ⟨3, ⋯⟩
```

```
#reduce attach none
```

```lean
none
```
