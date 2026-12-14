#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "19.3. Syntax")

Lean supports programming with functors, applicative functors, and monads via special syntax:

- Infix operators are provided for the most common operations.
- An embedded language called `do`-notation allows the use of imperative syntax when writing programs in a monad.

== Infix Operators

Infix operators are primarily useful in smaller expressions, or when there is no `Monad` instance.

=== Functors

There are two infix operators for `Functor.map`.

Functor Operators

`g <$> x` is short for `Functor.map g x`.

`x <&> g` is short for `Functor.map g x`.

=== Applicative Functors

Applicative Operators

`g <*> x` is short for `Seq.seq g (fun () => x)`. The function is inserted to delay evaluation because control might not reach the argument.

`e1 *> e2` is short for `SeqRight.seqRight e1 (fun () => e2)`.

`e1 <* e2` is short for `SeqLeft.seqLeft e1 (fun () => e2)`.

Many applicative functors also support failure and recovery via the `Alternative` type class. This class also has an infix operator.

Alternative Operators

`e <|> e'` is short for `OrElse.orElse e (fun () => e')`. The function is inserted to delay evaluation because control might not reach the argument.

```lean
structure User where
  name : String
  favoriteNat : Nat
def main : IO Unit := pure ()
```

Infix `Functor` and `Applicative` Operators

A common functional programming idiom is to use a pure function in some context with effects by applying it via `Functor.map` and `Seq.seq`. The function is applied to its sequence of arguments using `<$>`, and the arguments are separated by `<*>`.

In this example, the constructor `User.mk` is applied via this idiom in the body of `main`.

```lean
def getName : IO String := do
  IO.println "What is your name?"
  return (← (← IO.getStdin).getLine).trimAsciiEnd.copy

partial def getFavoriteNat : IO Nat := do
  IO.println "What is your favorite natural number?"
  let line ← (← IO.getStdin).getLine
  if let some n := line.trimAscii.copy.toNat? then
    return n
  else
    IO.println "Let's try again."
    getFavoriteNat

structure User where
  name : String
  favoriteNat : Nat
deriving Repr

def main : IO Unit := do
  let user ← User.mk <$> getName <*> getFavoriteNat
  IO.println (repr user)
```

When run with this input:

```lean
A. Lean User
None
42
```

it produces this output:

```lean
What is your name?
What is your favorite natural number?
Let's try again.
What is your favorite natural number?
{ name := "A. Lean User", favoriteNat := 42 }
```

=== Monads

Monads are primarily used via `do`-notation. However, it can sometimes be convenient to describe monadic computations via operators.

Monad Operators

`act >>= f` is syntax for `Bind.bind act f`.

Similarly, the reversed operator `f =<< act` is syntax for `Bind.bind act f`.

The Kleisli composition operators `Bind.kleisliRight` and `Bind.kleisliLeft` also have infix operators.

== `do`-Notation <do-notation>

Monads are primarily used via `do`-notation, which is an embedded language for programming in an imperative style. It provides familiar syntax for sequencing effectful operations, early return, local mutable variables, loops, and exception handling. All of these features are translated to the operations of the `Monad` type class, with a few of them requiring addition instances of classes such as `ForIn` that specify iteration over containers. For more details about the design of `do`-notation, please consult .

A `do` term consists of the keyword `do` followed by a sequence of _`do` elements_.

`do`-Notation

The elements in a `do` may be separated by semicolons; otherwise, each should be on its own line and they should have equal indentation.

=== Sequential Computations

One form of `do`-element is a term.

Terms in `do`-Notation

A term followed by a sequence of elements is translated to a use of `bind`; in particular, `do e1; es` is translated to `e1 >>= fun () => do es`.

#table(
  columns: 2,
  table.header([`do` Element], [Desugaring]),
  [```lean
do
e1
es
```],
  [```lean
e1 >>= fun () => do es
```],
)

The result of the term's computation may also be named, allowing it to be used in subsequent steps. This is done using `let`.

Data Dependence in `do`-Notation

There are two forms of monadic `let`-binding in a `do` block. The first binds an identifier to the result, with an optional type annotation:

The second binds a pattern to the result. The fallback clause, beginning with `|`, specifies the behavior when the pattern does not match the result.

This syntax is also translated to a use of `bind`. `do let x ← e1; es` is translated to `e1 >>= fun x => do es`, and fallback clauses are translated to default pattern matches. `let` may also be used with the standard definition syntax `:=` instead of `←`. This indicates a pure, rather than monadic, definition:

Local Definitions in `do`-Notation

`do let x := e; es` is translated to `let x := e; do es`.

#table(
  columns: 2,
  table.header([`do` Element], [Desugaring]),
  [```lean
do
let x ← e1
es
```],
  [```lean
e1 >>= fun x =>
  do es
```],
  [```lean
do
let some x ← e1?
  | fallback
es
```],
  [```lean
e1? >>= fun
  | some x => do
    es
  | _ => fallback
```],
  [```lean
do
let x := e
es
```],
  [```lean
let x := e
do es
```],
)

Within a `do` block, `←` may be used as a prefix operator. The expression to which it is applied is replaced with a fresh variable, which is bound using `bind` just before the current step. This allows monadic effects to be used in positions that otherwise might expect a pure value, while still maintaining the distinction between _describing_ an effectful computation and actually _executing_ its effects. Multiple occurrences of `←` are processed from left to right, inside to outside.

Example Nested Action Desugarings

#table(
  columns: 2,
  table.header([Example `do` Element], [Desugaring]),
  [```lean
do
f (← e1) (← e2)
es
```],
  [```lean
do
let x ← e1
let y ← e2
f x y
es
```],
  [```lean
do
let x := g (← h (← e1))
es
```],
  [```lean
do
let y ← e1
let z ← h y
let x := g z
es
```],
)

In addition to convenient support for sequential computations with data dependencies, `do`-notation also supports the local addition of a variety of effects, including early return, local mutable state, and loops with early termination. These effects are implemented via transformations of the entire `do` block in a manner akin to monad transformers, rather than via a local desugaring.

=== Early Return <early-return>

Early return terminates a computation immediately with a given value. The value is returned from the closest containing `do` block; however, this may not be the closest `do` keyword. The rules for determining the extent of a `do` block are described #link(<closest-do-block>)[in their own section].

Early Return

Not all monads include early return. Thus, when a `do` block contains `return`, the code needs to be rewritten to simulate the effect. A program that uses early return to compute a value of type `α` in a monad `m` can be thought of as a program in the monad `ExceptT α m α`: early-returned values take the exception pathway, while ordinary returns do not. Then, an outer handler can return the value from either code paths. Internally, the `do` elaborator performs a translation very much like this one.

On its own, `return` is short for `return`​` `​`()`.

=== Local Mutable State <let-mut>

Local mutable state is mutable state that cannot escape the `do` block in which it is defined. The `let mut` binder introduces a locally-mutable binding.

Local Mutability

Mutable bindings may be initialized either with pure computations or with monadic computations:

Similarly, they can be mutated either with pure values or the results of monad computations:

These locally-mutable bindings are less powerful than a state monad because they are not mutable outside their lexical scope; this also makes them easier to reason about. When `do` blocks contain mutable bindings, the `do` elaborator transforms the expression similarly to the way that `StateT` would, constructing a new monad and initializing it with the correct values.

=== Control Structures <do-control-structures>

There are `do` elements that correspond to most of Lean's term-level control structures. When they occur as a step in a `do` block, they are interpreted as `do` elements rather than terms. Each branch of the control structures is a sequence of `do` elements, rather than a term, and some of them are more syntactically flexible than their corresponding terms.

Conditionals

In a `do` block, `if` statements may omit their `else` branch. Omitting an `else` branch is equivalent to using `pure`` ()` as the contents of the branch.

Syntactically, the `then` branch cannot be omitted. For these cases, `unless` only executes its body when the condition is false. The `do` in `unless` is part of its syntax and does not induce a nested `do` block.

Reverse Conditionals

When `match` is used in a `do` block, each branch is considered to be part of the same block. Otherwise, it is equivalent to the `match` term.

Pattern Matching

=== Iteration <monad-iteration-syntax>

Within a `do` block, `for`​`…`​`in` loops allow iteration over a data structure. The body of the loop is part of the containing `do` block, so local effects such as early return and mutable variables may be used.

Iteration over Collections

A `for`​`…`​`in` loop requires at least one clause that specifies the iteration to be performed, which consists of an optional membership proof name followed by a colon (`:`), a pattern to bind, the keyword `in`, and a collection term. The pattern, which may just be an identifier, must match any element of the collection; patterns in this position cannot be used as implicit filters. Further clauses may be provided by separating them with commas. Each collection is iterated over at the same time, and iteration stops when any of the collections runs out of elements.

Iteration Over Multiple Collections

When iterating over multiple collections, iteration stops when any of the collections runs out of elements.

```lean
#eval Id.run do
  let mut v := #[]
  for x in [0:43], y in ['a', 'b'] do
    v := v.push (x, y)
  return v
```

#lean-output("info")[
```text
#[(0, 'a'), (1, 'b')]
```
]

Iteration over Array Indices with `for`

When iterating over the valid indices for an array with `for`, naming the membership proof allows the tactic that searches for proofs that array indices are in bounds to succeed.

```lean
def satisfyingIndices
    (p : α → Prop) [DecidablePred p]
    (xs : Array α) : Array Nat := Id.run do
  let mut out := #[]
  for h : i in [0:xs.size] do
    if p xs[i] then out := out.push i
  return out
```

Omitting the hypothesis name causes the array lookup to fail, because no proof is available in the context that the iteration variable is within the specified range.

Iteration with `for`-loops is translated into uses of `ForIn.forIn`, which is an analogue of `ForM.forM` with added support for local mutations and early termination. `ForIn.forIn` receives an initial value for the local mutable state and a monadic action as parameters, along with the collection being iterated over. The monadic action passed to `ForIn.forIn` takes a current state as a parameter and, after carrying out actions in the monad `m`, returns either `ForInStep.yield` to indicate that iteration should continue with an updated set of local mutable values, or `ForInStep.done` to indicate that `break` or `return` was executed. When iteration is complete, `ForIn.forIn` returns the final values of the local mutable values.

The specific desugaring of a loop depends on how state and early termination are used in its body. Here are some examples:

#table(
  columns: 2,
  table.header([`do` Element], [Desugaring]),
  [```lean
do
let mut b := …
for x in xs do
  b ← f x b
es
```],
  [```lean
do
let b := …
let b ← ForIn.forIn xs b fun x b => do
  let b ← f x b
  return ForInStep.yield b
es
```],
  [```lean
do
let mut b := …
for x in xs do
  b ← f x b
  break
es
```],
  [```lean
do
let b := …
let b ← ForIn.forIn xs b fun x b => do
  let b ← f x b
  return ForInStep.done b
es
```],
  [```lean
do
let mut b := …
for h : x in xs do
  b ← f' x h b
es
```],
  [```lean
do
let b := …
let b ← ForIn'.forIn' xs b fun x h b => do
  let b ← f' x h b
  return ForInStep.yield b
es
```],
  [```lean
do
let mut b := …
for h : x in xs do
  b ← f' x h b
  break
es
```],
  [```lean
do
let b := …
let b ← ForIn'.forIn' xs b fun x h b => do
  let b ← f' x h b
  return ForInStep.done b
es
```],
)

The body of a `while` loop is repeated while the condition remains true. It is possible to write infinite loops using them in functions that are not marked `partial`. This is because the `partial` modifier only applies to non-termination or infinite regress induced by the function being defined, and not by those that it calls. The translation of `while` loops relies on a separate helper.

Conditional Loops

The body of a `repeat`-`until` loop is always executed at least once. After each iteration, the condition is checked, and the loop is repeated when the condition is *false*. When the condition becomes true, iteration stops.

Post-Tested Loops

The body of a `repeat` loop is repeated until a `break` statement is executed. Just like `while` loops, these loops can be used in functions that are not marked `partial`.

Unconditional Loops

The `continue` statement skips the rest of the body of the closest enclosing `repeat`, `while`, or `for` loop, moving on to the next iteration. The `break` statement terminates the closest enclosing `repeat`, `while`, or `for` loop, stopping iteration.

Loop Control Statements

In addition to `break`, loops can always be terminated by effects in the current monad. Throwing an exception from a loop terminates the loop.

Terminating Loops in the `Option` Monad

The `failure` method from the `Alternative` class can be used to terminate an otherwise-infinite loop in the `Option` monad.

```lean
#eval show Option Nat from do
  let mut i := 0
  repeat
    if i > 1000 then failure
    else i := 2 * (i + 1)
  return i
```

#lean-output("info")[
```text
none
```
]

=== Identifying `do` Blocks <closest-do-block>

Many features of `do`-notation have an effect on the current `do` block. In particular, early return aborts the current block, causing it to evaluate to the returned value, and mutable bindings can only be mutated in the block in which they are defined. Understanding these features requires a precise definition of what it means to be in the “same” block.

Empirically, this can be checked using the Lean language server. When the cursor is on a `return` statement, the corresponding `do` keyword is highlighted. Attempting to mutate a mutable binding outside of the same `do` block results in an error message.

Highlighting `do`

#image("/assets/screenshots/do-return-hl-1.png", alt: "Highlighting do from return")

#image("/assets/screenshots/do-return-hl-2.png", alt: "Highlighting do from return with errors")

The rules are as follows:

- Each element immediately nested under the `do` keyword that begins a block belongs to that block.
- Each element immediately nested under the `do` keyword that is an element in a containing `do` block belongs to the outer block.
- Elements in the branches of an `if`, `match`, or `unless` element belong to the same `do` block as the control structure that contains them. The `do` keyword that is part of the syntax of `unless` does not introduce a new `do` block.
- Elements in the body of `repeat`, `while`, and `for` belong to the same `do` block as the loop  that contains them. The `do` keyword that is part of the syntax of `while` and `for` does not introduce a new `do` block.

Nested `do` and Branches

The following example outputs `6` rather than `7`:

```lean
def test : StateM Nat Unit := do
  set 5
  if true then
    set 6
    do return
  set 7
  return

#eval test.run 0
```

#lean-output("info")[
```text
((), 6)
```
]

This is because the `return` statement under the `if` belongs to the same `do` as its immediate parent, which itself belongs to the same `do` as the `if`. If `do` blocks that occurred as elements in other `do` blocks instead created new blocks, then the example would output `7`.

=== Type Classes for Iteration

To be used with `for` loops without membership proofs, collections must implement the `ForIn` type class. Implementing `ForIn'` additionally allows the use of `for` loops with membership proofs.

Monadic iteration in `do`-blocks, using the `for x in xs` notation.

The parameter `m` is the monad of the `do`-block in which iteration is performed, `ρ` is the type of
the collection being iterated over, and `α` is the type of elements.

```lean
ForIn.mk.{u, v, u₁, u₂}
```

Monadically iterates over the contents of a collection `xs`, with a local state `b` and the
possibility of early termination.

Because a `do` block supports local mutable bindings along with `return`, and `break`, the monadic
action passed to `ForIn.forIn` takes a starting state in addition to the current element of the
collection and returns an updated state together with an indication of whether iteration should
continue or terminate. If the action returns `ForInStep.done`, then `ForIn.forIn` should stop
iteration and return the updated state. If the action returns `ForInStep.yield`, then
`ForIn.forIn` should continue iterating if there are further elements, passing the updated state
to the action.

More information about the translation of `for` loops into `ForIn.forIn` is available in #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=monad-iteration-syntax")[the Lean
reference manual].

Monadic iteration in `do`-blocks with a membership proof, using the `for h : x in xs` notation.

The parameter `m` is the monad of the `do`-block in which iteration is performed, `ρ` is the type of
the collection being iterated over, `α` is the type of elements, and `d` is the specific membership
predicate to provide.

```lean
ForIn'.mk.{u, v, u₁, u₂}
```

Monadically iterates over the contents of a collection `xs`, with a local state `b` and the
possibility of early termination. At each iteration, the body of the loop is provided with a proof
that the current element is in the collection.

Because a `do` block supports local mutable bindings along with `return`, and `break`, the monadic
action passed to `ForIn'.forIn'` takes a starting state in addition to the current element of the
collection with its membership proof. The action returns an updated state together with an
indication of whether iteration should continue or terminate. If the action returns
`ForInStep.done`, then `ForIn'.forIn'` should stop iteration and return the updated state. If the
action returns `ForInStep.yield`, then `ForIn'.forIn'` should continue iterating if there are
further elements, passing the updated state to the action.

More information about the translation of `for` loops into `ForIn'.forIn'` is available in #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=monad-iteration-syntax")[the
Lean reference manual].

An indication of whether a loop's body terminated early that's used to compile the `for x in xs`
notation.

A collection's `ForIn` or `ForIn'` instance describes how to iterate over its elements. The monadic
action that represents the body of the loop returns a `ForInStep α`, where `α` is the local state
used to implement features such as `let mut`.

```lean
ForInStep.done.{u} {α : Type u} : α → ForInStep α
```

```lean
ForInStep.yield.{u} {α : Type u} : α → ForInStep α
```

Extracts the value from a `ForInStep`, ignoring whether it is `ForInStep.done` or `ForInStep.yield`.

Overloaded monadic iteration over some container type.

An instance of `ForM m γ α` describes how to iterate a monadic operator over a container of type `γ`
with elements of type `α` in the monad `m`. The element type should be uniquely determined by the
monad and the container.

Use `ForM.forIn` to construct a `ForIn` instance from a `ForM` instance, thus enabling the use of
the `for` operator in `do`-notation.

```lean
ForM.mk.{u, v, w₁, w₂}
```

Runs the monadic action `f` on each element of the collection `coll`.

Creates a suitable implementation of `ForIn.forIn` from a `ForM` instance.
