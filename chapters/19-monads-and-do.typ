#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "19. Functors, Monads and  do -Notation", is-chapter: true)

#metadata(none) <monads-and-do>

The type classes `Functor`, `Applicative`, and `Monad` provide fundamental tools for functional programming.#footnote[An introduction to programming with these abstractions is available in #link("https://lean-lang.org/functional_programming_in_lean/functor-applicative-monad.html")[_Functional Programming in Lean_].] While they are inspired by the concepts of functors and monads in category theory, the versions used for programming are more limited. The type classes in Lean's standard library represent the concepts as used for programming, rather than the general mathematical definition.

Instances of `Functor` allow an operation to be applied consistently throughout some polymorphic context. Examples include transforming each element of a list by applying a function and creating new `IO` actions by arranging for a pure function to be applied to the result of an existing `IO` action. Instances of `Monad` allow side effects with data dependencies to be encoded; examples include using a tuple to simulate mutable state, a sum type to simulate exceptions, and representing actual side effects with `IO`. `Applicative` functors occupy a middle ground: like monads, they allow functions computed with effects to be applied to arguments that are computed with effects, but they do not allow sequential data dependencies where the output of an effect forms an input into another effectful operation.

The additional type classes `Pure`, `Bind`, `SeqLeft`, `SeqRight`, and `Seq` capture individual operations from `Applicative` and `Monad`, allowing them to be overloaded and used with types that are not necessarily `Applicative` functors or `Monad`s. The `Alternative` type class describes applicative functors that additionally have some notion of failure and recovery.

A functor in the sense used in functional programming, which means a function `f : Type u → Type v`
has a way of mapping a function over its contents. This `map` operator is written `<$>`, and
overloaded via `Functor` instances.

This `map` function should respect identity and function composition. In other words, for all terms
`v : f α`, it should be the case that:

- `id <$> v = v`
- For all functions `h : β → γ` and `g : α → β`, `(h ∘ g) <$> v = h <$> g <$> v`

While all `Functor` instances should live up to these requirements, they are not required to _prove_
that they do. Proofs may be required or provided via the `LawfulFunctor` class.

Assuming that instances are lawful, this definition corresponds to the category-theoretic notion of
#link("https://en.wikipedia.org/wiki/Functor")[functor] in the special case where the category is the
category of types and functions between them.

```lean
Functor.mk.{u, v}
```

Applies a function inside a functor. This is used to overload the `<$>` operator.

When mapping a constant function, use `Functor.mapConst` instead, because it may be more
efficient.

Conventions for notations in identifiers:

- The recommended spelling of `<$>` in identifiers is `map`.

Mapping a constant function.

Given `a : α` and `v : f β`, `mapConst a v` is equivalent to `(fun _ => a) <$> v`. For some
functors, this can be implemented more efficiently; for all other functors, the default
implementation may be used.

The `pure` function is overloaded via `Pure` instances.

`Pure` is typically accessed via `Monad` or `Applicative` instances.

```lean
Pure.mk.{u, v}
```

Given `a : α`, then `pure a : f α` represents an action that does nothing and returns `a`.

Examples:

- `(pure "hello" : Option String) = some "hello"`
- `(pure "hello" : Except (Array String) String) = Except.ok "hello"`
- `(pure "hello" : StateM Nat String).run 105 = ("hello", 105)`

The `<*>` operator is overloaded using the function `Seq.seq`.

While `<$>` from the class `Functor` allows an ordinary function to be mapped over its contents,
`<*>` allows a function that's “inside” the functor to be applied. When thinking about `f` as
possible side effects, this captures evaluation order: `seq` arranges for the effects that produce
the function to occur prior to those that produce the argument value.

For most applications, `Applicative` or `Monad` should be used rather than `Seq` itself.

```lean
Seq.mk.{u, v}
```

The implementation of the `<*>` operator.

In a monad, `mf <*> mx` is the same as `do let f ← mf; x ← mx; pure (f x)`: it evaluates the
function first, then the argument, and applies one to the other.

To avoid surprising evaluation semantics, `mx` is taken "lazily", using a `Unit → f α` function.

Conventions for notations in identifiers:

- The recommended spelling of `<*>` in identifiers is `seq`.

The `<*` operator is overloaded using `seqLeft`.

When thinking about `f` as potential side effects, `<*` evaluates first the left and then the right
argument for their side effects, discarding the value of the right argument and returning the value
of the left argument.

For most applications, `Applicative` or `Monad` should be used rather than `SeqLeft` itself.

```lean
SeqLeft.mk.{u, v}
```

Sequences the effects of two terms, discarding the value of the second. This function is usually
invoked via the `<*` operator.

Given `x : f α` and `y : f β`, `x <* y` runs `x`, then runs `y`, and finally returns the result of
`x`.

The evaluation of the second argument is delayed by wrapping it in a function, enabling
“short-circuiting” behavior from `f`.

Conventions for notations in identifiers:

- The recommended spelling of `<*` in identifiers is `seqLeft`.

The `*>` operator is overloaded using `seqRight`.

When thinking about `f` as potential side effects, `*>` evaluates first the left and then the right
argument for their side effects, discarding the value of the left argument and returning the value
of the right argument.

For most applications, `Applicative` or `Monad` should be used rather than `SeqRight` itself.

```lean
SeqRight.mk.{u, v}
```

Sequences the effects of two terms, discarding the value of the first. This function is usually
invoked via the `*>` operator.

Given `x : f α` and `y : f β`, `x *> y` runs `x`, then runs `y`, and finally returns the result of
`y`.

The evaluation of the second argument is delayed by wrapping it in a function, enabling
“short-circuiting” behavior from `f`.

Conventions for notations in identifiers:

- The recommended spelling of `*>` in identifiers is `seqRight`.

An #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=monads-and-do")[applicative functor] is more powerful than a `Functor`, but
less powerful than a `Monad`.

Applicative functors capture sequencing of effects with the `<*>` operator, overloaded as `seq`, but
not data-dependent effects. The results of earlier computations cannot be used to control later
effects.

Applicative functors should satisfy four laws. Instances of `Applicative` are not required to prove
that they satisfy these laws, which are part of the `LawfulApplicative` class.

```lean
Applicative.mk.{u, v}
```

Lists with Lengths as Applicative Functors

The structure `LenList` pairs a list with a proof that it has the desired length. As a consequence, its `zipWith` operator doesn't require a fallback in case the lengths of its inputs differ.

```lean
structure LenList (length : Nat) (α : Type u) where
  list : List α
  lengthOk : list.length = length

def LenList.head (xs : LenList (n + 1) α) : α :=
  xs.list.head <| by
    intro h
    cases xs
    simp_all
    subst_eqs

def LenList.tail (xs : LenList (n + 1) α) : LenList n α :=
  match xs with
  | ⟨_ :: xs', _⟩ => ⟨xs', by simp_all⟩

def LenList.map (f : α → β) (xs : LenList n α) : LenList n β where
  list := xs.list.map f
  lengthOk := by
    cases xs
    simp [List.length_map, *]

def LenList.zipWith (f : α → β → γ)
    (xs : LenList n α) (ys : LenList n β) :
    LenList n γ where
  list := xs.list.zipWith f ys.list
  lengthOk := by
    cases xs; cases ys
    simp [List.length_zipWith, *]
```

The well-behaved `Applicative` instance applies functions to arguments element-wise. Because `Applicative` extends `Functor`, a separate `Functor` instance is not necessary, and `map` can be defined as part of the `Applicative` instance.

```lean
instance : Applicative (LenList n) where
  map := LenList.map
  pure x := {
    list := List.replicate n x
    lengthOk := List.length_replicate
  }
  seq {α β} fs xs := fs.zipWith (· ·) (xs ())
```

The well-behaved `Monad` instance takes the diagonal of the results of applying the function:

```lean
@[simp]
theorem LenList.list_length_eq (xs : LenList n α) :
    xs.list.length = n := by
  cases xs
  simp [*]

def LenList.diagonal (square : LenList n (LenList n α)) : LenList n α :=
  match n with
  | 0 => ⟨[], rfl⟩
  | n' + 1 => {
    list :=
      square.head.head :: (square.tail.map (·.tail)).diagonal.list
    lengthOk := by simp
  }
```

An `Alternative` functor is an `Applicative` functor that can "fail" or be "empty"
and a binary operation `<|>` that “collects values” or finds the “left-most success”.

Important instances include

- `Option`, where `failure := none` and `<|>` returns the left-most `some`.
- Parser combinators typically provide an `Applicative` instance for error-handling and
  backtracking.

Error recovery and state can interact subtly. For example, the implementation of `Alternative` for `OptionT (StateT σ Id)` keeps modifications made to the state while recovering from failure, while `StateT σ (OptionT Id)` discards them.

```lean
Alternative.mk.{u, v}
```

Produces an empty collection or recoverable failure.  The `<|>` operator collects values or recovers
from failures. See `Alternative` for more details.

Depending on the `Alternative` instance, collects values or recovers from `failure`s by
returning the leftmost success. Can be written using the `<|>` operator syntax.

The `>>=` operator is overloaded via instances of `bind`.

`Bind` is typically used via `Monad`, which extends it.

```lean
Bind.mk.{u, v}
```

Sequences two computations, allowing the second to depend on the value computed by the first.

If `x : m α` and `f : α → m β`, then `x >>= f : m β` represents the result of executing `x` to get
a value of type `α` and then passing it to `f`.

Conventions for notations in identifiers:

- The recommended spelling of `>>=` in identifiers is `bind`.

#link("https://en.wikipedia.org/wiki/Monad_(functional_programming)")[Monads] are an abstraction of
sequential control flow and side effects used in functional programming. Monads allow both
sequencing of effects and data-dependent effects: the values that result from an early step may
influence the effects carried out in a later step.

The `Monad` API may be used directly. However, it is most commonly accessed through
#link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=do-notation")[`do`-notation].

Most `Monad` instances provide implementations of `pure` and `bind`, and use default implementations
for the other methods inherited from `Applicative`. Monads should satisfy certain laws, but
instances are not required to prove this. An instance of `LawfulMonad` expresses that a given
monad's operations are lawful.

```lean
Monad.mk.{u, v}
```
