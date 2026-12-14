#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "19.4. API Reference")

In addition to the general functions described here, there are some functions that are conventionally defined as part of the API of in the namespace of each collection type:

- `mapM` maps a monadic function.
- `forM` maps a monadic function, throwing away the result.
- `filterM` filters using a monadic predicate, returning the values that satisfy it.

Monadic Collection Operations

`Array.filterM` can be used to write a filter that depends on a side effect.

```lean
def values := #[1, 2, 3, 5, 8]
def main : IO Unit := do
  let filtered ← values.filterM fun v => do
    repeat
      IO.println s!"Keep {v}? [y/n]"
      let answer := (← (← IO.getStdin).getLine).trimAscii.copy
      if answer == "y" then return true
      if answer == "n" then return false
    return false
  IO.println "These values were kept:"
  for v in filtered do
    IO.println s!" * {v}"
```

```lean
y
n
oops
y
n
y
```

```lean
Keep 1? [y/n]
Keep 2? [y/n]
Keep 3? [y/n]
Keep 3? [y/n]
Keep 5? [y/n]
Keep 8? [y/n]
These values were kept:
 * 1
 * 3
 * 8
```

== Discarding Results

The `discard` function is especially useful when using an action that returns a value only for its side effects.

Discards the value in a functor, retaining the functor's structure.

Discarding values is especially useful when using `Applicative` functors or `Monad`s to implement
effects, and some operation should be carried out only for its effects. In `do`-notation, statements
whose values are discarded must return `Unit`, and `discard` can be used to explicitly discard their
values.

== Control Flow

If the proposition `p` is true, does nothing, else fails (using `failure`).

Returns `some x` if `f` succeeds with value `x`, else returns `none`.

== Lifting Boolean Operations

Converts the result of the monadic action `x` to a `Bool`. If it is `true`, returns `y`; otherwise,
returns the original result of `x`.

This is a monadic counterpart to the short-circuiting `&&` operator, usually accessed via the `<&&>`
operator.

Conventions for notations in identifiers:

- The recommended spelling of `<&&>` in identifiers is `andM`.

Converts the result of the monadic action `x` to a `Bool`. If it is `true`, returns it and ignores
`y`; otherwise, runs `y` and returns its result.

This is a monadic counterpart to the short-circuiting `||` operator, usually accessed via the `<||>`
operator.

Conventions for notations in identifiers:

- The recommended spelling of `<||>` in identifiers is `orM`.

Runs a monadic action and returns the negation of its result.

== Kleisli Composition

_Kleisli composition_ is the composition of monadic functions, analogous to `Function.comp` for ordinary functions.

Left-to-right composition of Kleisli arrows.

Conventions for notations in identifiers:

- The recommended spelling of `>=>` in identifiers is `kleisliRight`.

Right-to-left composition of Kleisli arrows.

Conventions for notations in identifiers:

- The recommended spelling of `<=<` in identifiers is `kleisliLeft`.

== Re-Ordered Operations

Sometimes, it can be convenient to partially apply a function to its second argument. These functions reverse the order of arguments, making it this easier.

Maps a function over a functor, with parameters swapped so that the function comes last.

This function is `Functor.map` with the parameters reversed, typically used via the `<&>` operator.

Conventions for notations in identifiers:

- The recommended spelling of `<&>` in identifiers is `mapRev`.

Same as `Bind.bind` but with arguments swapped.

Conventions for notations in identifiers:

- The recommended spelling of `=<<` in identifiers is `bindLeft`.
