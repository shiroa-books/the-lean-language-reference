#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "19.5. Varieties of Monads")

#metadata(none) <monad-varieties>

The `IO` monad has many, many effects, and is used for writing programs that need to interact with the world. It is described in #cross-link("/chapters/22-io.typ")[its own section]. Programs that use `IO` are essentially black boxes: they are typically not particularly amenable to verification.

Many algorithms are easiest to express with a much smaller set of effects. These effects can often be simulated; for example, mutable state can be simulated by passing around a tuple that contains both the program's value and the state. These simulated effects are easier to reason formally about, because they are defined using ordinary code rather than new language primitives.

The standard library provides abstractions for working with commonly-used effects. Many frequently-used effects fall into a small number of categories:

/ State monads have mutable state: Computations that have access to some data that may be modified by other parts of the computation use _mutable state_. State can be implemented in a variety of ways, described in the section on #link(<state-monads>)[state monads] and captured in the `MonadState` type class.
/ Reader monads are parameterized computations: Computations that can read the value of some parameter provided by a context exist in most programming languages, but many languages that feature state and exceptions as first-class features do not have built-in facilities for defining new parameterized computations. Typically, these computations are provided with a parameter value when invoked, and sometimes they can locally override it. Parameter values have _dynamic extent_: the value provided most recently in the call stack is the one that is used. They can be simulated by passing a value unchanged through a sequence of function calls; however, this technique can make code harder to read and introduces a risk that the values may be passed incorrectly to further calls by mistake. They can also be simulated using mutable state with a careful discipline surrounding the modification of the state. Monads that maintain a parameter, potentially allowing it to be overridden in a section of the call stack, are called _reader monads_. Reader monads are captured in the `MonadReader` type class. Additionally, reader monads that allow the parameter value to be locally overridden are captured in the `MonadWithReader` type class.
/ Exception monads have exceptions: Computations that may terminate early with an exceptional value use _exceptions_. They are typically modeled with a sum type that has a constructor for ordinary termination and a constructor for early termination with errors. Exception monads are described in the section on #link(<exception-monads>)[exception monads], and captured in the `MonadExcept` type class.

== Monad Type Classes

Using type classes like `MonadState` and `MonadExcept` allow client code to be polymorphic with respect to monads. Together with automatic lifting, this allows programs to be reusable in many different monads and makes them more robust to refactoring.

It's important to be aware that effects in a monad may not interact in only one way. For example, a monad with state and exceptions may or may not roll back state changes when an exception is thrown. If this matters for the correctness of a function, then it should use a more specific signature.

Effect Ordering

The function `sumNonFives` adds the contents of a list using a state monad, terminating early if it encounters a `5`.

```lean
def sumNonFives {m}
    [Monad m] [MonadState Nat m] [MonadExcept String m]
    (xs : List Nat) :
    m Unit := do
  for x in xs do
    if x == 5 then
      throw "Five was encountered"
    else
      modify (· + x)
```

Running it in one monad returns the state at the time that `5` was encountered:

```lean
#eval
  sumNonFives (m := ExceptT String (StateM Nat))
    [1, 2, 3, 4, 5, 6] |>.run |>.run 0
```

#lean-output("info")[
```text
(Except.error "Five was encountered", 10)
```
]

In another, the state is discarded:

```lean
#eval
  sumNonFives (m := StateT Nat (Except String))
    [1, 2, 3, 4, 5, 6] |>.run 0
```

#lean-output("info")[
```text
Except.error "Five was encountered"
```
]

In the second case, an exception handler would roll back the state to its value at the start of the `try`. The following function is thus incorrect:

```lean
/-- Computes the sum of the non-5 prefix of a list. -/
def sumUntilFive {m}
    [Monad m] [MonadState Nat m] [MonadExcept String m]
    (xs : List Nat) :
    m Nat := do
  MonadState.set 0
  try
    sumNonFives xs
  catch _ =>
    pure ()
  get
```

In one monad, the answer is correct:

```lean
#eval
  sumUntilFive (m := ExceptT String (StateM Nat))
    [1, 2, 3, 4, 5, 6] |>.run |>.run' 0
```

#lean-output("info")[
```text
Except.ok 10
```
]

In the other, it is not:

```lean
#eval
  sumUntilFive (m := StateT Nat (Except String))
    [1, 2, 3, 4, 5, 6] |>.run' 0
```

#lean-output("info")[
```text
Except.ok 0
```
]

A single monad may support multiple version of the same effect. For example, there might be a mutable `Nat` and a mutable `String` or two separate reader parameters. As long as they have different types, it should be convenient to access both. In typical use, some monadic operations that are overloaded in type classes have type information available for instance synthesis, while others do not. For example, the argument passed to `set` determines the type of the state to be used, while `get` takes no such argument. The type information present in applications of `set` can be used to pick the correct instance when multiple states are available, which suggests that the type of the mutable state should be an input parameter or semi-output parameter so that it can be used to select instances. The lack of type information present in uses of `get`, on the other hand, suggests that the type of the mutable state should be an output parameter in `MonadState`, so type class synthesis determines the state's type from the monad itself.

This dichotomy is solved by having two versions of many of the effect type classes. The version with a semi-output parameter has the suffix `-Of`, and its operations take types explicitly as needed. Examples include `MonadStateOf`, `MonadReaderOf`, and `MonadExceptOf`. The operations with explicit type parameters have names ending in `-The`, such as `getThe`, `readThe`, and `tryCatchThe`. The name of the version with an output parameter is undecorated. The standard library exports a mix of operations from the `-Of` and undecorated versions of each type class, based on what has good inference behavior in typical use cases.

#table(
  columns: 3,
  table.header([Operation], [From Class], [Notes]),
  [`get`],
  [`MonadState`],
  [Output parameter improves type inference],
  [`set`],
  [`MonadStateOf`],
  [Semi-output parameter uses type information from `set`'s argument],
  [`modify`],
  [`MonadState`],
  [Output parameter is needed to allow functions without annotations],
  [`modifyGet`],
  [`MonadState`],
  [Output parameter is needed to allow functions without annotations],
  [`read`],
  [`MonadReader`],
  [Output parameter is needed due to lack of type information from arguments],
  [`readThe`],
  [`MonadReaderOf`],
  [Semi-output parameter uses the provided type to guide synthesis],
  [`withReader`],
  [`MonadWithReader`],
  [Output parameter avoids the need for type annotations on the function],
  [`withTheReader`],
  [`MonadWithReaderOf`],
  [Semi-output parameter uses provided type to guide synthesis],
  [`throw`],
  [`MonadExcept`],
  [Output parameter enables the use of constructor dot notation for the exception],
  [`throwThe`],
  [`MonadExceptOf`],
  [Semi-output parameter uses provided type to guide synthesis],
  [`tryCatch`],
  [`MonadExcept`],
  [Output parameter enables the use of constructor dot notation for the exception],
  [`tryCatchThe`],
  [`MonadExceptOf`],
  [Semi-output parameter uses provided type to guide synthesis],
)

State Types

The state monad `M` has two separate states: a `Nat` and a `String`.

```lean
abbrev M := StateT Nat (StateM String)
```

Because `get` is an alias for `MonadState.get`, the state type is an output parameter. This means that Lean selects a state type automatically, in this case the one from the outermost monad transformer:

```lean
#check (get : M _)
```

#lean-output("info")[
```text
get : M Nat
```
]

Only the outermost may be used, because the type of the state is an output parameter.

```lean
#check (get : M String)
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  MonadState String M

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Providing the state type explicitly using `getThe` from `MonadStateOf` allows both states to be read.

```lean
#check ((getThe String, getThe Nat) : M String × M Nat)
```

#lean-output("info")[
```text
(getThe String, getThe Nat) : M String × M Nat
```
]

Setting a state works for either type, because the state type is a semi-output parameter on `MonadStateOf`.

```lean
#check (set 4 : M Unit)
```

#lean-output("info")[
```text
set 4 : M PUnit
```
]

```lean
#check (set "Four" : M Unit)
```

#lean-output("info")[
```text
set "Four" : M PUnit
```
]

== Monad Transformers <monad-transformers>

A _monad transformer_ is a function that, when provided with a monad, gives back a new monad. Typically, this new monad has all the effects of the original monad along with some additional ones.

A monad transformer consists of the following:

- A function `T` that constructs the new monad's type from an existing monad
- A `run` function that adapts a `T m α` into some variant of `m`, often requiring additional parameters and returning a more specific type under `m`
- An instance of `[Monad m] → Monad (T m)` that allows the transformed monad to be used as a monad
- An instance of `MonadLift` that allows the original monad's code to be used in the transformed monad
- If possible, an instance of `MonadControl m (T m)` that allows actions from the transformed monad to be used in the original monad

Typically, a monad transformer also provides instances of one or more type classes that describe the effects that it introduces. The transformer's `Monad` and `MonadLift` instances make it practical to write code in the transformed monad, while the type class instances allow the transformed monad to be used with polymorphic functions.

The Identity Monad Transformer

The identity monad transformer neither adds nor removes capabilities to the transformed monad. Its definition is the identity function, suitably specialized:

```lean
def IdT (m : Type u → Type v) : Type u → Type v := m
```

Similarly, the `run` function requires no additional arguments and just returns an `m α`:

```lean
def IdT.run (act : IdT m α) : m α := act
```

The monad instance relies on the monad instance for the transformed monad, selecting it via type ascriptions:

```lean
instance [Monad m] : Monad (IdT m) where
  pure x := (pure x : m _)
  bind x f := (x >>= f : m _)
```

Because `IdT m` is definitionally equal to `m`, the `MonadLift m (IdT m)` instance doesn't need to modify the action being lifted:

```lean
instance : MonadLift m (IdT m) where
  monadLift x := x
```

The `MonadControl` instance is similarly simple.

```lean
instance [Monad m] : MonadControl m (IdT m) where
  stM α := α
  liftWith f := f (fun x => Id.run <| pure x)
  restoreM v := v
```

The Lean standard library provides transformer versions of many different monads, including `ReaderT`, `ExceptT`, and `StateT`, along with variants using other representations such as `StateCpsT`, `StateRefT`, and `ExceptCpsT`. Additionally, the `EStateM` monad is equivalent to combining `ExceptT` and `StateT`, but it can use a more specialized representation to improve performance.

== Identity

The identity monad `Id` has no effects whatsoever. Both `Id` and the corresponding implementation of `pure` are the identity function, and `bind` is reversed function application. The identity monad has two primary use cases:

+ It can be the type of a `do` block that implements a pure function with local effects.
+ It can be placed at the bottom of a stack of monad transformers.

The identity function on types, used primarily for its `Monad` instance.

The identity monad is useful together with monad transformers to construct monads for particular
purposes. Additionally, it can be used with `do`-notation in order to use control structures such as
local mutability, `for`-loops, and early returns in code that does not otherwise use monads.

Examples:

```lean
def containsFive (xs : List Nat) : Bool := Id.run do
  for x in xs do
    if x == 5 then return true
  return false
```

```
#eval containsFive [1, 3, 5, 7]
```

```lean
true
```

Runs a computation in the identity monad.

This function is the identity function. Because its parameter has type `Id α`, it causes
`do`-notation in its arguments to use the `Monad Id` instance.

Local Effects with the Identity Monad

This code block implements a countdown procedure by using simulated local mutability in the identity monad.

```lean
#eval Id.run do
  let mut xs := []
  for x in [0:10] do
    xs := x :: xs
  pure xs
```

#lean-output("info")[
```text
[9, 8, 7, 6, 5, 4, 3, 2, 1, 0]
```
]

== State <state-monads>

State monads provide access to a mutable value. The underlying implementation may use a tuple to simulate mutability, or it may use something like `ST.Ref` to ensure mutation. Even those implementations that use a tuple may in fact use mutation at run-time due to Lean's use of mutation when there are unique references to values, but this requires a programming style that prefers `modify` and `modifyGet` over `get` and `set`.

=== General State API

State monads provide a value of a given type (the _state_) that can be retrieved or replaced.
Instances may implement these operations by passing state values around, by using a mutable
reference cell (e.g. `ST.Ref σ`), or in other ways.

In this class, `σ` is an `outParam`, which means that it is inferred from `m`. `MonadStateOf σ`
provides the same operations, but allows `σ` to influence instance synthesis.

The mutable state of a state monad is visible between multiple `do`-blocks or functions, unlike
#link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=do-notation-let-mut")[local mutable state] in `do`-notation.

```lean
MonadState.mk.{u, v}
```

Retrieves the current value of the monad's mutable state.

Replaces the current value of the mutable state with a new one.

Applies a function to the current state that both computes a new state and a value. The new state
replaces the current state, and the value is returned.

It is equivalent to `do let (a, s) := f (← get); set s; pure a`. However, using `modifyGet` may
lead to higher performance because it doesn't add a new reference to the state value. Additional
references can inhibit in-place updates of data.

Retrieves the current value of the monad's mutable state.

Mutates the current state, replacing its value with the result of applying `f` to it.

Use `modifyThe` to explicitly select a state type to modify.

It is equivalent to `do set (f (← get))`. However, using `modify` may lead to higher performance
because it doesn't add a new reference to the state value. Additional references can inhibit
in-place updates of data.

Applies a function to the current state that both computes a new state and a value. The new state
replaces the current state, and the value is returned.

It is equivalent to `do let (a, s) := f (← get); set s; pure a`. However, using `modifyGet` may
lead to higher performance because it doesn't add a new reference to the state value. Additional
references can inhibit in-place updates of data.

Replaces the state with the result of applying `f` to it. Returns the old value of the state.

It is equivalent to `get <* modify f` but may be more efficient.

State monads provide a value of a given type (the _state_) that can be retrieved or replaced.
Instances may implement these operations by passing state values around, by using a mutable
reference cell (e.g. `ST.Ref σ`), or in other ways.

In this class, `σ` is a `semiOutParam`, which means that it can influence the choice of instance.
`MonadState σ` provides the same operations, but requires that `σ` be inferable from `m`.

The mutable state of a state monad is visible between multiple `do`-blocks or functions, unlike
#link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=do-notation-let-mut")[local mutable state] in `do`-notation.

```lean
MonadStateOf.mk.{u, v}
```

Retrieves the current value of the monad's mutable state.

Replaces the current value of the mutable state with a new one.

Applies a function to the current state that both computes a new state and a value. The new state
replaces the current state, and the value is returned.

It is equivalent to `do let (a, s) := f (← get); set s; pure a`. However, using `modifyGet` may
lead to higher performance because it doesn't add a new reference to the state value. Additional
references can inhibit in-place updates of data.

Gets the current state that has the explicitly-provided type `σ`. When the current monad has
multiple state types available, this function selects one of them.

Mutates the current state that has the explicitly-provided type `σ`, replacing its value with the
result of applying `f` to it. When the current monad has multiple state types available, this
function selects one of them.

It is equivalent to `do set (f (← get))`. However, using `modify` may lead to higher performance
because it doesn't add a new reference to the state value. Additional references can inhibit
in-place updates of data.

Applies a function to the current state that has the explicitly-provided type `σ`. The function both
computes a new state and a value. The new state replaces the current state, and the value is
returned.

It is equivalent to `do let (a, s) := f (← getThe σ); set s; pure a`. However, using `modifyGetThe`
may lead to higher performance because it doesn't add a new reference to the state value. Additional
references can inhibit in-place updates of data.

=== Tuple-Based State Monads

The tuple-based state monads represent a computation with states that have type `σ` yielding values of type `α` as functions that take a starting state and yield a value paired with a final state, e.g. `σ → α × σ`. The `Monad` operations thread the state correctly through the computation.

A tuple-based state monad.

Actions in `StateM σ` are functions that take an initial state and return a value paired with a
final state.

Adds a mutable state of type `σ` to a monad.

Actions in the resulting monad are functions that take an initial state and return, in `m`, a tuple
of a value and a state.

Executes an action from a monad with added state in the underlying monad `m`. Given an initial
state, it returns a value paired with the final state.

Retrieves the current value of the monad's mutable state.

This increments the reference count of the state, which may inhibit in-place updates.

Replaces the mutable state with a new value.

Recovers from errors. The state is rolled back on error recovery. Typically used via the `<|>`
operator.

Fails with a recoverable error. The state is rolled back on error recovery.

Executes an action from a monad with added state in the underlying monad `m`. Given an initial
state, it returns a value, discarding the final state.

Sequences two actions. Typically used via the `>>=` operator.

Applies a function to the current state that both computes a new state and a value. The new state
replaces the current state, and the value is returned.

It is equivalent to `do let (a, s) := f (← StateT.get); StateT.set s; pure a`. However, using
`StateT.modifyGet` may lead to better performance because it doesn't add a new reference to the
state value, and additional references can inhibit in-place updates of data.

Runs an action from the underlying monad in the monad with state. The state is not modified.

This function is typically implicitly accessed via a `MonadLiftT` instance as part of #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=monad-lifting")[automatic
lifting].

Modifies the value returned by a computation. Typically used via the `<$>` operator.

Returns the given value without modifying the state. Typically used via `Pure.pure`.

=== State Monads in Continuation Passing Style

Continuation-passing-style state monads represent stateful computations as functions that, for any type whatsoever, take an initial state and a continuation (modeled as a function) that accepts a value and an updated state. An example of such a type is `(δ : Type u) → σ → (α → σ → δ) → δ`, though `StateCpsT` is a transformer that can be applied to any monad. State monads in continuation passing style have different performance characteristics than tuple-based state monads; for some applications, it may be worth benchmarking them.

An alternative implementation of a state monad transformer that internally uses continuation passing
style instead of tuples.

Runs an action from the underlying monad in the monad with state. The state is not modified.

This function is typically implicitly accessed via a `MonadLiftT` instance as part of #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=monad-lifting")[automatic
lifting].

Runs a stateful computation that's represented using continuation passing style by providing it with
an initial state and a continuation.

Executes an action from a monad with added state in the underlying monad `m`. Given an initial
state, it returns a value, discarding the final state.

Executes an action from a monad with added state in the underlying monad `m`. Given an initial
state, it returns a value paired with the final state.

While the state is internally represented in continuation passing style, the resulting value is the
same as for a non-CPS state monad.

=== State Monads from Mutable References

The monad `StateRefT σ m` is a specialized state monad transformer that can be used when `m` is a monad to which `ST` computations can be lifted. It implements the operations of `MonadState` using an `ST.Ref`, rather than pure functions. This ensures that mutation is actually used at run time.

`ST` and `EST` require a phantom type parameter that's used together with `runST`'s polymorphic function argument to encapsulate mutability. Rather than require this as a parameter to the transformer, an auxiliary type class `STWorld` is used to propagate it directly from `m`.

The transformer itself is defined as a #cross-link("/chapters/25-language-extension/04-syntax-ext.typ")[syntax extension] and an #cross-link("/chapters/25-language-extension/06-elaborators.typ")[elaborator], rather than an ordinary function. This is because `STWorld` has no methods: it exists only to propagate information from the inner monad to the transformed monad. Nonetheless, its instances are terms; keeping them around could lead to unnecessarily large types.

An auxiliary class used to infer the “state” of `EST` and `ST` monads.

```lean
STWorld.mk
```

`StateRefT`

The syntax for `StateRefT σ m` accepts two arguments:

Its elaborator synthesizes an instance of `STWorld ω m` to ensure that `m` supports mutable references. Having discovered the value of `ω`, it then produces the term `StateRefT' ω σ m`, discarding the synthesized instance.

A state monad that uses an actual mutable reference cell (i.e. an `ST.Ref ω σ`).

The macro `StateRefT σ m α` infers `ω` from `m`. It should normally be used instead.

Retrieves the current value of the monad's mutable state.

This increments the reference count of the state, which may inhibit in-place updates.

Replaces the mutable state with a new value.

Applies a function to the current state that both computes a new state and a value. The new state
replaces the current state, and the value is returned.

It is equivalent to a `get` followed by a `set`. However, using `modifyGet` may lead to higher
performance because it doesn't add a new reference to the state value. Additional references can
inhibit in-place updates of data.

Executes an action from a monad with added state in the underlying monad `m`. Given an initial
state, it returns a value paired with the final state.

The monad `m` must support `ST` effects in order to create and mutate reference cells.

Executes an action from a monad with added state in the underlying monad `m`. Given an initial
state, it returns a value, discarding the final state.

The monad `m` must support `ST` effects in order to create and mutate reference cells.

Runs an action from the underlying monad in the monad with state. The state is not modified.

This function is typically implicitly accessed via a `MonadLiftT` instance as part of #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=monad-lifting")[automatic
lifting].

== Reader <reader-monad>

Reader monads provide the ability to implicitly thread a value through a computation. The value can
be read, but not written. A `MonadWithReader ρ` instance additionally allows the value to be locally
overridden for a sub-computation.

In this class, `ρ` is an `outParam`, which means that it is inferred from `m`. `MonadReaderOf ρ`
provides the same operations, but allows `ρ` to influence instance synthesis.

```lean
MonadReader.mk.{u, v}
```

Retrieves the local value.

Use `readThe` to explicitly specify a type when more than one value is available.

Reader monads provide the ability to implicitly thread a value through a computation. The value can
be read, but not written. A `MonadWithReader ρ` instance additionally allows the value to be locally
overridden for a sub-computation.

In this class, `ρ` is a `semiOutParam`, which means that it can influence the choice of instance.
`MonadReader ρ` provides the same operations, but requires that `ρ` be inferable from `m`.

```lean
MonadReaderOf.mk.{u, v}
```

Retrieves the local value.

Retrieves the local value whose type is `ρ`.  This is useful when a monad supports reading more than
one type of value.

Use `read` for a version that expects the type `ρ` to be inferred from `m`.

A reader monad that additionally allows the value to be locally overridden.

In this class, `ρ` is an `outParam`, which means that it is inferred from `m`. `MonadWithReaderOf ρ`
provides the same operations, but allows `ρ` to influence instance synthesis.

```lean
MonadWithReader.mk.{u, v}
```

Locally modifies the reader monad's value while running an action.

During the inner action `x`, reading the value returns `f` applied to the original value. After
control returns from `x`, the reader monad's value is restored.

A reader monad that additionally allows the value to be locally overridden.

In this class, `ρ` is a `semiOutParam`, which means that it can influence the choice of instance.
`MonadWithReader ρ` provides the same operations, but requires that `ρ` be inferable from `m`.

```lean
MonadWithReaderOf.mk.{u, v}
```

Locally modifies the reader monad's value while running an action.

During the inner action `x`, reading the value returns `f` applied to the original value. After
control returns from `x`, the reader monad's value is restored.

Locally modifies the reader monad's value while running an action, with the reader monad's local
value type specified explicitly. This is useful when a monad supports reading more than one type of
value.

During the inner action `x`, reading the value returns `f` applied to the original value. After
control returns from `x`, the reader monad's value is restored.

Use `withReader` for a version that expects the local value's type to be inferred from `m`.

Adds the ability to access a read-only value of type `ρ` to a monad. The value can be locally
overridden by `withReader`, but it cannot be mutated.

Actions in the resulting monad are functions that take the local value as a parameter, returning
ordinary actions in `m`.

A monad with access to a read-only value of type `ρ`. The value can be locally overridden by
`withReader`, but it cannot be mutated.

Executes an action from a monad with a read-only value in the underlying monad `m`.

Retrieves the reader monad's local value. Typically accessed via `read`, or via `readThe` when more
than one local value is available.

Modifies a reader monad's local value with `f`. The resulting computation applies `f` to the
incoming local value and passes the result to the inner computation.

Returns the provided value `a`, ignoring the reader monad's local value. Typically used via
`Pure.pure`.

Sequences two reader monad computations. Both are provided with the local value, and the second is
passed the value of the first. Typically used via the `>>=` operator.

Recovers from errors. The same local value is provided to both branches. Typically used via the
`<|>` operator.

Fails with a recoverable error.

== Option <option-monad>

Ordinarily, `Option` is thought of as data, similarly to a nullable type. It can also be considered as a monad, and thus a way of performing computations. The `Option` monad and its transformer `OptionT` can be understood as describing computations that may terminate early, discarding the results. Callers can check for early termination and invoke a fallback if desired using `OrElse.orElse` or by treating it as a `MonadExcept Unit`.

Adds the ability to fail to a monad. Unlike ordinary exceptions, there is no way to signal why a
failure occurred.

Executes an action that might fail in the underlying monad `m`, returning `none` in case of failure.

Converts a computation from the underlying monad into one that could fail, even though it does not.

This function is typically implicitly accessed via a `MonadLiftT` instance as part of #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=monad-lifting")[automatic
lifting].

Converts an action that returns an `Option` into one that might fail, with `none` indicating
failure.

Succeeds with the provided value.

Sequences two potentially-failing actions. The second action is run only if the first succeeds.

A recoverable failure.

Recovers from failures. Typically used via the `<|>` operator.

Handles failures by treating them as exceptions of type `Unit`.

== Exceptions <exception-monads>

Exception monads describe computations that terminate early (fail). Failing computations provide their caller with an _exception_ value that describes _why_ they failed. In other words, computations either return a value or an exception. The inductive type `Except` captures this pattern, and is itself a monad.

=== Exceptions

`Except ε α` is a type which represents either an error of type `ε` or a successful result with a
value of type `α`.

`Except ε : Type u → Type v` is a `Monad` that represents computations that may throw exceptions:
the `pure` operation is `Except.ok` and the `bind` operation returns the first encountered
`Except.error`.

```lean
Except.error.{u, v} {ε : Type u} {α : Type v} :
  ε → Except ε α
```

```lean
Except.ok.{u, v} {ε : Type u} {α : Type v} : α → Except ε α
```

A successful computation in the `Except ε` monad: `a` is returned, and no exception is thrown.

Sequences two operations that may throw exceptions, allowing the second to depend on the value
returned by the first.

If the first operation throws an exception, then it is the result of the computation. If the first
succeeds but the second throws an exception, then that exception is the result. If both succeed,
then the result is the result of the second computation.

This is the implementation of the `>>=` operator for `Except ε`.

Transforms a successful result with a function, doing nothing when an exception is thrown.

Examples:

- `(pure 2 : Except String Nat).map toString = pure "2"`
- `(throw "Error" : Except String Nat).map toString = throw "Error"`

Transforms exceptions with a function, doing nothing on successful results.

Examples:

- `(pure 2 : Except String Nat).mapError (·.length) = pure 2`
- `(throw "Error" : Except String Nat).mapError (·.length) = throw 5`

Handles exceptions thrown in the `Except ε` monad.

If `ma` is successful, its result is returned. If it throws an exception, then `handle` is invoked
on the exception's value.

Examples:

- `(pure 2 : Except String Nat).tryCatch (pure ·.length) = pure 2`
- `(throw "Error" : Except String Nat).tryCatch (pure ·.length) = pure 5`
- `(throw "Error" : Except String Nat).tryCatch (fun x => throw ("E: " ++ x)) = throw "E: Error"`

Recovers from exceptions thrown in the `Except ε` monad. Typically used via the `<|>` operator.

`Except.tryCatch` is a related operator that allows the recovery procedure to depend on _which_
exception was thrown.

Returns `true` if the value is `Except.ok`, `false` otherwise.

Returns `none` if an exception was thrown, or `some` around the value on success.

Examples:

- `(pure 10 : Except String Nat).toOption = some 10`
- `(throw "Failure" : Except String Nat).toOption = none`

Returns `true` if the value is `Except.ok`, `false` otherwise.

=== Type Class

Exception monads provide the ability to throw errors and handle errors.

In this class, `ε` is an `outParam`, which means that it is inferred from `m`. `MonadExceptOf ε`
provides the same operations, but allows `ε` to influence instance synthesis.

`MonadExcept.tryCatch` is used to desugar `try ... catch ...` steps inside `do`-blocks when the
handlers do not have exception type annotations.

```lean
MonadExcept.mk.{u, v, w}
```

Throws an exception of type `ε` to the nearest enclosing handler.

Catches errors thrown in `body`, passing them to `handler`. Errors in `handler` are not caught.

Re-interprets an `Except ε` action in an exception monad `m`, succeeding if it succeeds and throwing
an exception if it throws an exception.

Unconditional error recovery that ignores which exception was thrown. Usually used via the `<|>`
operator.

If both computations throw exceptions, then the result is the second exception.

An alternative unconditional error recovery operator that allows callers to specify which exception
to throw in cases where both operations throw exceptions.

By default, the first is thrown, because the `<|>` operator throws the second.

Exception monads provide the ability to throw errors and handle errors.

In this class, `ε` is a `semiOutParam`, which means that it can influence the choice of instance.
`MonadExcept ε` provides the same operations, but requires that `ε` be inferable from `m`.

`tryCatchThe`, which takes an explicit exception type, is used to desugar `try ... catch ...` steps
inside `do`-blocks when the handlers have type annotations.

```lean
MonadExceptOf.mk.{u, v, w}
```

Throws an exception of type `ε` to the nearest enclosing `catch`.

Catches errors thrown in `body`, passing them to `handler`. Errors in `handler` are not caught.

Throws an exception, with the exception type specified explicitly. This is useful when a monad
supports throwing more than one type of exception.

Use `throw` for a version that expects the exception type to be inferred from `m`.

Catches errors, recovering using `handle`. The exception type is specified explicitly. This is useful when a monad
supports throwing or handling more than one type of exception.

Use `tryCatch`, for a version that expects the exception type to be inferred from `m`.

=== “Finally” Computations

Monads that provide the ability to ensure an action happens, regardless of exceptions or other
failures.

`MonadFinally.tryFinally'` is used to desugar `try ... finally ...` syntax.

```lean
MonadFinally.mk.{u, v}
```

Runs an action, ensuring that some other action always happens afterward.

More specifically, `tryFinally' x f` runs `x` and then the “finally” computation `f`. If `x`
succeeds with some value `a : α`, `f (some a)` is returned. If `x` fails for `m`'s definition of
failure, `f none` is returned.

`tryFinally'` can be thought of as performing the same role as a `finally` block in an imperative
programming language.

=== Transformer

Adds exceptions of type `ε` to a monad `m`.

Runs a computation from an underlying monad in the transformed monad with exceptions.

Use a monadic action that may throw an exception as an action that may return an exception's value.

This is the inverse of `ExceptT.mk`.

Returns the value `a` without throwing exceptions or having any other effect.

Sequences two actions that may throw exceptions. Typically used via `do`-notation or the `>>=`
operator.

Handles exceptions thrown by an action that can have no effects _other_ than throwing exceptions.

Handles exceptions produced in the `ExceptT ε` transformer.

Use a monadic action that may return an exception's value as an action in the transformed monad that
may throw the corresponding exception.

This is the inverse of `ExceptT.run`.

Transforms a successful computation's value using `f`. Typically used via the `<$>` operator.

Transforms exceptions using the function `f`.

This is the `ExceptT` version of `Except.mapError`.

=== Exception Monads in Continuation Passing Style

Continuation-passing-style exception monads represent potentially-failing computations as functions that take success and failure continuations, both of which return the same type, returning that type. They must work for _any_ return type. An example of such a type is `(β : Type u) → (α → β) → (ε → β) → β`. `ExceptCpsT` is a transformer that can be applied to any monad, so `ExceptCpsT ε m α` is actually defined as `(β : Type u) → (α → m β) → (ε → m β) → m β`. Exception monads in continuation passing style have different performance characteristics than `Except`-based state monads; for some applications, it may be worth benchmarking them.

Adds exceptions of type `ε` to a monad `m`.

Instead of using `Except ε` to model exceptions, this implementation uses continuation passing
style. This has different performance characteristics from `ExceptT ε`.

Returns the value of a computation, forgetting whether it was an exception or a success.

This corresponds to early return.

Use a monadic action that may throw an exception by providing explicit success and failure
continuations.

Use a monadic action that may throw an exception as an action that may return an exception's value.

Run an action from the transformed monad in the exception monad.

== Combined Error and State Monads

The `EStateM` monad has both exceptions and mutable state. `EStateM ε σ α` is logically equivalent to `ExceptT ε (StateM σ) α`. While `ExceptT ε (StateM σ)` evaluates to the type `σ → Except ε α × σ`, the type `EStateM ε σ α` evaluates to `σ → EStateM.Result ε σ α`. `EStateM.Result` is an inductive type that's very similar to `Except`, except both constructors have an additional field for the state. In compiled code, this representation removes one level of indirection from each monadic bind.

A combined state and exception monad in which exceptions do not automatically roll back the state.

Instances of `EStateM.Backtrackable` provide a way to roll back some part of the state if needed.

`EStateM ε σ` is equivalent to `ExceptT ε (StateM σ)`, but it is more efficient.

The value returned from a combined state and exception monad in which exceptions do not
automatically roll back the state.

`Result ε σ α` is equivalent to `Except ε α × σ`, but using a single combined inductive type yields
a more efficient data representation.

```lean
EStateM.Result.ok.{u} {ε σ α : Type u} :
  α → σ → EStateM.Result ε σ α
```

```lean
EStateM.Result.error.{u} {ε σ α : Type u} :
  ε → σ → EStateM.Result ε σ α
```

Executes an `EStateM` action with the initial state `s`. The returned value includes the final state
and indicates whether an exception was thrown or a value was returned.

Executes an `EStateM` with the initial state `s` for the returned value `α`, discarding the final
state. Returns `none` if an unhandled exception was thrown.

Transforms exceptions with a function, doing nothing on successful results.

Converts a state monad action into a state monad action with exceptions.

The resulting action does not throw an exception.

=== State Rollback

Composing `StateT` and `ExceptT` in different orders causes exceptions to interact differently with state. In one ordering, state changes are rolled back when exceptions are caught; in the other, they persist. The latter option matches the semantics of most imperative programming languages, but the former is very useful for search-based problems. Often, some but not all state should be rolled back; this can be achieved by “sandwiching” `ExceptT` between two separate uses of `StateT`.

To avoid yet another layer of indirection via the use of `StateT σ (EStateM ε σ') α`, `EStateM` offers the `EStateM.Backtrackable` type class. This class specifies some part of the state that can be saved and restored. `EStateM` then arranges for the saving and restoring to take place around error handling.

Exception handlers in `EStateM` save some part of the state, determined by `δ`, and restore it if an
exception is caught. By default, `δ` is `Unit`, and no information is saved.

```lean
EStateM.Backtrackable.mk.{u}
```

Extracts the information in the state that should be rolled back if an exception is handled.

Updates the current state with the saved information that should be rolled back. This updated
state becomes the current state when an exception is handled.

There is a universally-applicable instance of `Backtrackable` that neither saves nor restores anything. Because instance synthesis chooses the most recent instance first, the universal instance is used only if no other instance has been defined.

A fallback `Backtrackable` instance that saves no information from a state. This allows every type
to be used as a state in `EStateM`, with no rollback.

Because this is the first declared instance of `Backtrackable _ σ`, it will be picked only if there
are no other `Backtrackable _ σ` instances registered.

=== Implementations

These functions are typically not called directly, but rather are accessed through their corresponding type classes.

Transforms the value returned from an `EStateM ε σ` action using a function.

Returns a value without modifying the state or throwing an exception.

Sequences two `EStateM ε σ` actions, passing the returned value from the first into the second.

Failure handling that does not depend on specific exception values.

The `Backtrackable δ σ` instance is used to save a snapshot of part of the state prior to running
`x₁`. If an exception is caught, the state is updated with the saved snapshot, rolling back part of
the state. If no instance of `Backtrackable` is provided, a fallback instance in which `δ` is `Unit`
is used, and no information is rolled back.

Alternative orElse operator that allows callers to select which exception should be used when both
operations fail. The default is to use the first exception since the standard `orElse` uses the
second.

Sequences two `EStateM ε σ` actions, running `x` before `y`. The first action's return value is
ignored.

Handles exceptions thrown in the combined error and state monad.

The `Backtrackable δ σ` instance is used to save a snapshot of part of the state prior to running
`x`. If an exception is caught, the state is updated with the saved snapshot, rolling back part of
the state. If no instance of `Backtrackable` is provided, a fallback instance in which `δ` is `Unit`
is used, and no information is rolled back.

Throws an exception of type `ε` to the nearest enclosing handler.

Retrieves the current value of the monad's mutable state.

Replaces the current value of the mutable state with a new one.

Applies a function to the current state that both computes a new state and a value. The new state
replaces the current state, and the value is returned.

It is equivalent to `do let (a, s) := f (← get); set s; pure a`. However, using `modifyGet` may
lead to higher performance because it doesn't add a new reference to the state value. Additional
references can inhibit in-place updates of data.
