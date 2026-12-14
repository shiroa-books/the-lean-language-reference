#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "22.12. Asynchronous Programming")

The `Async` monad provides tools and abstractions for constructing asynchronous programs that can safely multiplex different sources of data. Typical use cases include network servers and other interactive applications that perform IO and must react to a variety of events, such as incoming data, timeouts, and disconnections. Generally speaking, sequential programs that interact with the operating system can use `IO` alone. Parallel programs should use `Task`s. `Async` is most appropriate when a program may spend a significant amount of time waiting on external events or I/O.

The most important feature of `Async` is _event selection_. Given a set of potential inputs, and a computation to be carried out in response to each, event selection ensures that computations are triggered as events occur. Each computation is triggered exactly once, as its associated event occurs, and data can never be lost. These properties are very difficult to ensure without appropriate library support.

Behind the scenes, asynchronous tasks are represented using tasks and promises. An asynchronous computation runs on the current thread until it must wait for a result that is not yet available, such as a timer or incoming network data. The missing data is represented by a `Promise`. At that point, the asynchronous computation suspends. Rather than blocking the thread, it yields control and arranges to resume once the awaited promise is resolved. A single thread can therefore make progress on many waiting computations at once. The standard library resolves these promises in response to operating system events—timers, sockets, signals, and name resolution—using the `libuv` event loop as its I/O backend. The asynchronous model itself depends only on tasks and promises, however: any source that resolves a promise, such as a channel, can be used to reinvoke an asynchronous computation just as well.

== Asynchronous Computations

There are three monads for writing asynchronous programs, each corresponding to one of the variants of `IO`:

- `Async` describes asynchronous computations that may throw an `IO.Error`, and corresponds to `IO`.
- `EAsync` describes asynchronous computations that may throw a specified type of error, and corresponds to `EIO`.
- `BaseAsync` describes asynchronous computations that cannot throw an error, and corresponds to `BaseIO`.

An asynchronous computation that may produce an error of type `IO.Error`..

An asynchronous computation that may produce an error of type `ε`.

An asynchronous computation that never fails.

Infinite loops in `EAsync` and `Async` use a special instance of `ForIn` that ensures that they don't consume stack frames when used in `repeat` and `while` loops. They can therefore be used in long-running asynchronous applications such as servers without the stack overflowing.

Each of these monads has a corresponding type of asynchronous tasks that it can coordinate. These tasks can be thought of as handles to an in-flight computation. Calling `async` on a monadic action creates a task that runs in a thread from the thread pool, and calling `await` on a task results in a monadic action that waits for the task to complete. Passing `Task.Priority.dedicated` as the `prio` parameter to `async` causes the task to run on a dedicated thread instead.

A `Task` that may resolve to either a value of type `α` or an error value of type `ε`.

A `Task` that may resolve to a value or an error value of type `IO.Error`. Alias for `ETask IO.Error`.

A `MaybeTask α` represents a computation that either:

- Is immediately available as an `α` value, or
- Is an asynchronous computation that will eventually produce an `α` value.

```lean
Std.Async.MaybeTask.pure {α : Type} : α → MaybeTask α
```

```lean
Std.Async.MaybeTask.ofTask {α : Type} : Task α → MaybeTask α
```

Crucially, calling `await` on a task never blocks an OS-level thread. Threads are only blocked at the #link(<async-run>)[boundary] between the `IO` and the `Async` monads. When an asynchronous task `await`s a value, the code that will handle the value is attached to the task. When the task is resolved, this code is scheduled in the thread pool like any other task.

Asynchronous tasks use the same system of priorities as #cross-link("/chapters/22-io/11-concurrency.typ")[other Lean tasks], and are run by the same scheduler.

=== Running Asynchronous Computations <async-run>

Asynchronous computations can be run from `IO` by either waiting or blocking. When a thread waits on an asynchronous computation, the asynchronous computation is run on the thread that is waiting until its first suspension. After suspension, it may be scheduled in any thread in the thread pool, and the waiting thread blocks until the result is available. When a thread blocks on an asynchronous computation, the computation is run on a worker thread in an ordinary task with the specified priority, and the calling thread calls `Task.get` to block on the result. Because `Async` is a defined alias for `EAsync`, generalized field notation can be used to call `EAsync.wait` on a term with type `Async`.

Waits for the result of the `EAsync` computation, blocking if necessary.

Waits for the result of the `BaseAsync` computation, blocking if necessary.

Block until the `Async` finishes and returns its value. Propagates any error encountered during execution.

Block until the `EAsync` finishes and returns its value. Propagates any error encountered during execution.

Block until the `ETask` in `x` finishes and returns its value. Propagates any error encountered
during execution.

Block until the `AsyncTask` in `x` finishes.

Asynchronous computations can also be run as ordinary `Task`s in `IO`.

Converts a `Async` to a `AsyncTask`.

Converts a `BaseAsync` to a `EIO ETask`.

Converts a `BaseAsync` to a `BaseIO Task`.

Lifts an `EAsync` computation into an `ETask` that can be awaited and joined.

Lifts a `BaseAsync` computation into a `Task` that can be awaited and joined.

Compared to `IO.asTask`, `EAsync.asTask` schedules an _asynchronous task_. While tasks from `IO.asTask` are synchronous, occupying their worker thread until completed, tasks from `EAsync.asTask` release their worker threads at suspension points and resume as tasks when the awaited value becomes available.

Running an Asynchronous Computation

`Async.block` runs an asynchronous computation and returns its result in `IO`. The following program prints a message, waits ten milliseconds, and then prints another:

```lean
module
import Std.Async
open Std.Async

def greet : Async Unit := do
  IO.println "before sleeping"
  sleep 10
  IO.println "after sleeping"

public def main : IO Unit := greet.block
```

It prints both messages, with a brief pause between them:

```lean
before sleeping
after sleeping
```

=== Managing Tasks

The typical interface to asynchronous tasks is via the `MonadAsync` and `MonadAwait` instances for a monad. Their respective methods `MonadAsync.async` and `MonadAwait.await` are #cross-link("/chapters/06-namespaces-sections/01-namespaces.typ")[exported] from `Std.Async`. Typically, the main thread of execution will create some number of asynchronous tasks, then await their results when needed to make progress. The `async` and `await` functions are not built in to the Lean compiler, and they don't trigger a whole-program transformation. They just create or consume tasks that are associated with underlying promises in the correct manner for the framework.

Typeclass for monads that can "await" a computation of type `t α` in a monad `m` until the result is
available.

```lean
Std.Async.MonadAwait.mk
```

Awaits the result of `t α` and returns it inside the `m` monad.

Represents monads that can launch computations asynchronously of type `t` in a monad `m`.

```lean
Std.Async.MonadAsync.mk
```

Starts an asynchronous computation in another monad.

To launch an asynchronous task whose value will never be needed, use `background`.

This function transforms the operation inside the monad `m` into a task and let it run in the background.

In addition to instances for the `Async` monads and tasks, the library includes instances that allow reader and state monad transformers to be used with `async` and `await`, and exception monad transformers to be used with `await`.

Spawning and Awaiting Tasks

`async` starts a computation as a task that runs concurrently, and `await` waits for a task's result. Here, a color and a flavor are fetched concurrently, and the two results are combined into a pair:

```lean
def fetchColor : Async String := do
  sleep 20
  return "green"

def fetchFlavor : Async String := do
  sleep 20
  return "sweet"

def fetchBoth : Async (String × String) := do
  let color ← async fetchColor
  let flavor ← async fetchFlavor
  return (← await color, ← await flavor)

#eval fetchBoth.block
```

#lean-output("info")[
```text
("green", "sweet")
```
]

Background Tasks

`background` starts a computation whose result is never awaited. Here, a logger runs in the background and prints each message sent to a channel:

```lean
module
import Std.Async
import Std.Sync.Channel
open Std.Async
open Std (Channel)

def logger (ch : Channel String) : Async Unit := do
  while true do
    IO.println (← await (← ch.recv))

public def main : IO Unit := do
  let ch ← Channel.new (α := String)
  Async.block do
    background (logger ch)
    discard <| ch.send "hello from the background"
    sleep 20
```

The background logger prints the message it receives before the program exits:

```lean
hello from the background
```

=== Transforming and Inspecting Tasks

The eventual result of an asynchronous task can be transformed without first awaiting it. `AsyncTask.map` applies a function to a task's result, while `AsyncTask.bindIO` and `AsyncTask.mapTaskIO` sequence further `IO` work onto it. In each case, an error in the original task propagates to the transformed task.

Create a new `AsyncTask` that will run after `x` has finished.
If `x`:

- errors, return an `AsyncTask` that resolves to the error.
- succeeds, return an `AsyncTask` that resolves to `f x`.

Similar to `bind`, however `f` has access to the `IO` monad. If `f` throws an error, the returned
`AsyncTask` resolves to that error.

Similar to `map`, however `f` has access to the `IO` monad. If `f` throws an error, the returned
`AsyncTask` resolves to that error.

A task's progress can be inspected without blocking by retrieving its `IO.TaskState`.

Obtain the `IO.TaskState` of `x`.

Obtain the `IO.TaskState` of `x`.

A `MaybeTask` is either an immediately-available value or a task that will produce one. It can be converted to an ordinary `Task`, have its value read by blocking, be mapped over, and have a `Task` of a `MaybeTask` collapsed into a single `Task`.

Constructs an `Task` from a `MaybeTask`.

Gets the value of the `MaybeTask` by blocking.

Maps a function over a `MaybeTask`.

Join the `MaybeTask` to an `Task`.

=== Conversions

An existing `Task`, `IO.Promise`, or `Except` value can be converted into an `Async` computation. These conversions make it possible to call code that produces a `Task` or `IO.Promise`, such as a wrapper around a callback-based API or a hand-written asynchronous primitive, directly from within an `Async` program. The corresponding conversions from `Task` and `Except` are also available for `EAsync` and `BaseAsync`; the conversions from `IO.Promise` are specific to `Async` because a dropped promise is reported as an `IO.Error`.

An `IO.Promise` can be dropped before it is ever resolved, for example if the code that was expected to resolve it is canceled or abandoned and the last reference to the promise goes away. After that, the promise can never be resolved. Because reference counts are deterministic, the runtime detects this the moment it happens, rather than at some unpredictable later time. `Async.ofPromise` and `Async.ofPurePromise` detect a dropped promise and produce an `Async` error rather than panicking; the message can be supplied via their `error` parameter, and defaults to `the promise linked to the Async was dropped`.

Converts `Task` to `Async`.

Creates a new `EAsync` out of a `RTask`.

Creates a new `EAsync` out of a `ETask`.

Creates a new `BaseAsync` out of a `Task`.

Converts `IO (Task α)` into `Async`.

Converts `AsyncTask` into `Async`.

Converts `Promise` into `Async`.

Converts `IO (IO.Promise α)` to `Async`.

`ETask.ofPromise!` converts a promise to a task directly, panicking if the promise is dropped rather than producing an error.

Create an `ETask` that resolves to the value of the promise `x`. If the promise gets dropped then it
panics.

Converts `Except` to `Async`.

Converts `Except` to `EAsync`.

Converts `Except` to `BaseAsync`.

== Concurrent Composition

Concurrent composition runs several asynchronous computations at the same time and combines their results. These operators are defined in terms of `async` and `await`, but they provide a higher-level, more structured approach to concurrent asynchronous programming. Each operator launches tasks on the shared scheduler at the priority given by the optional `prio` parameter, and then awaits them. There are two families of concurrent operators: those that wait for every subcomputation and return all results, and those that return the result of the first subcomputation that finishes.

`Async.concurrently` runs two computations and returns their results as a pair, while `Async.concurrentlyAll` runs an array of computations and returns their results in the same order. Both wait for every subcomputation to finish, awaiting them positionally rather than chronologically, so an exception is reported in the position of the failing subcomputation rather than in the order in which failures occur (see #link(<errors-and-concurrency>)[errors and concurrency]).

`Async.race` runs two computations and returns the result of whichever finishes first, while `Async.raceAll` does the same for an array of computations. The result of the call to `Async.race` or `Async.raceAll` is that of the first subcomputation to chronologically finish, whether it is a thrown exception or a returned value. A computation that fails quickly takes precedence over one that succeeds slowly.

None of these operators cancel the computations whose results are not used. In `Async.race` and `Async.raceAll`, the computations that do not finish first continue running to completion, and their results are discarded. In `Async.concurrently` and `Async.concurrentlyAll`, a failure in one subcomputation does not stop the others. The corresponding operators on `ContextAsync`, such as `ContextAsync.race`, do cancel the computations that are no longer needed.

To start a computation concurrently without awaiting its result, use `background`.

Each operator is available for `BaseAsync`, `EAsync`, and `Async`.

Runs two computations concurrently and returns both results as a pair.

Runs two computations concurrently and returns both results as a pair.

Runs two computations concurrently and returns both results as a pair.

Runs all computations in an `Array` concurrently and returns all results as an array.

Runs all computations in an `Array` concurrently and returns all results as an array.

Runs all computations in an `Array` concurrently and returns all results as an array.

Runs two computations concurrently and returns the result of the one that finishes first.
The other result is lost and the other task is not cancelled, so the task will continue the execution
until the end.

Runs two computations concurrently and returns the result of the one that finishes first.
The other result is lost and the other task is not cancelled, so the task will continue the execution
until the end.

Runs two computations concurrently and returns the result of the one that finishes first.
The other result is lost and the other task is not cancelled, so the task will continue the execution
until the end.

Runs all computations concurrently and returns the result of the first one to finish.
All other results are lost, and the tasks are not cancelled, so they'll continue their execution
until the end.

Runs all computations concurrently and returns the result of the first one to finish.
All other results are lost, and the tasks are not cancelled, so they'll continue their execution
until the end.

Runs all computations concurrently and returns the result of the first one to finish.
All other results are lost, and the tasks are not cancelled, so they'll continue their execution
until the end.

== Event Selection <async-select>

Event selection involves both _selectors_, which are the source of events, and selectables, which pair selectors with code to be executed when the selector's event occurs. When a selector's event occurs, the selector has _resolved_. A selectable's code is not executed immediately when its selector resolves; instead, it is run when invoked by event selection. When a selectable whose selector has resolved is chosen for execution, it is _selected_.

A `Selector α` provides a value of type `α` when its event occurs, while a `Selectable α` contains an `Async` action to run when its selector has resolved. The type of the selector in a `Selectable` is a field of the _constructor_ `Selectable.case`, rather than a parameter to the type; this means that selectables that are waiting on different types of event data can be used together.

An event source that can be multiplexed using `Selectable.one`, see the documentation of
`Selectable.one` for how the protocol of communicating with a `Selector` works.

```lean
Std.Async.Selector.mk
```

Attempts to retrieve a piece of data from the event source in a non-blocking fashion, returning
`some` if data is available and `none` otherwise.

Registers a `Waiter` with the event source. Once data is available, the event source should
attempt to call `Waiter.race` and resolve the `Waiter`'s promise if it wins. It is crucial that
data is never actually consumed from the event source unless `Waiter.race` wins in order to
prevent data loss.

A cleanup function that is called once any `Selector` has won the `Selectable.one` race.

An event source together with a continuation to call on data obtained from that event source,
usually used together in conjunction with `Selectable.one`.

```lean
Std.Async.Selectable.case
```

The event source.

The continuation that is called on results from the event source.

Event selection is invoked using three operators:

- `Selectable.one` blocks until one selectable's event occurs and returns the resulting value,
- `Selectable.tryOne` checks whether any selectable is resolved and returns the associated value but does not block,
- `Selectable.combine` creates a new `Selector` whose event occurs when any of the underlying `Selectable`s selector's event occurs, yielding the `Selectable`'s data.

Performs fair multiplexing on the `Selectable`s in `selectables`, which loses no data from
selectors that keep the contract of `Selector.registerFn`.

`selectables` is combined into a single `Selector` via `Selectable.combine`:

+ If `Selector.tryFn` immediately yields a value, the corresponding `Selectable.cont` is
  executed and its result is returned immediately.
+ Otherwise, a single `Waiter` is registered with the combined `Selector` using
  `Selector.registerFn`. Once the `Waiter` is resolved, `Selector.unregisterFn` is called
  unconditionally, cleaning up every entry of `selectables`, before the result (or error) is
  returned to the caller. This holds no matter how the race is decided: a winning result, an
  error raised while resolving the `Waiter`, or a `registerFn` that throws mid-registration.

Performs fair and data-loss free non-blocking multiplexing on the `Selectable`s in `selectables`.

This function only tries the non-blocking `tryFn` for each `Selectable` without registering
waiters or blocking. It returns `some result` if any `Selectable` is immediately available,
or `none` if all would block.

The protocol for this is as follows:

+ The `selectables` are shuffled randomly for fairness.
+ Run `Selector.tryFn` for each element in `selectables`. If any succeed, the corresponding
  `Selectable.cont` is executed and its result is returned as `some result`.
+ If none succeed, `none` is returned immediately without blocking.

Creates a `Selector` that performs fair multiplexing on multiple `Selectable`s, which loses no data
from selectors that keep the contract of `Selector.registerFn`.
This allows the multiplexing operation to be composed with other selectors.

The returned `Selector` polls and registers the `selectables` in random order for fairness. If
registering with one of them fails, the error is reported through the `Waiter` unless the race
was already won, in which case the winner's result takes priority.

Polling Without Blocking

`Selectable.tryOne` checks whether any selector has already resolved and returns the corresponding value immediately, or `none` if none has, rather than blocking. Defining selection with `:=` rather than `←` makes `pick` the `Async` computation itself rather than its result, so the same poll can be run more than once.

```lean
#eval show IO (Option String × Option String × Option String) from do
  let colors ← Channel.new (α := String)
  let flavors ← Channel.new (α := String)
  let pick := Selectable.tryOne #[
    .case colors.recvSelector fun color => return color,
    .case flavors.recvSelector fun flavor => return flavor
  ]
  let whenEmpty ← pick.block
  discard <| colors.send "gray"
  let afterColor ← pick.block
  discard <| flavors.send "salty"
  let afterFlavor ← pick.block
  return (whenEmpty, afterColor, afterFlavor)
```

#lean-output("info")[
```text
(none, some "gray", some "salty")
```
]

Selection and Timeouts

A `CloseableChannel` provides a selector via `CloseableChannel.recvSelector` that resolves when the channel receives a value. `Selector.sleep` is a selector that resolves after the specified number of milliseconds have passed. The function `recv` combines these, waiting for up to 100 milliseconds to receive a value, after which it terminates without one:

```lean
def recv (ch : CloseableChannel Nat) : Async (Option Nat) := do
  Selectable.one #[
    .case ch.recvSelector fun n? => return n?,
    .case (← Selector.sleep 100) fun () => return none
  ]
```

If the channel contains a value, then the `recvSelector` wins:

```lean
#eval show IO _ from do
  let ch ← CloseableChannel.new (α := Nat)
  discard <| ch.send 42
  (recv ch).block
```

#lean-output("info")[
```text
some 42
```
]

If not, the timer wins:

```lean
#eval show IO _ from do
  let ch ← CloseableChannel.new (α := Nat)
  -- nothing sent: the timeout wins
  (recv ch).block
```

#lean-output("info")[
```text
none
```
]

Selection

A `CloseableChannel` provides a selector via `CloseableChannel.recvSelector` that resolves when the channel receives a value. The function `recv2` selects the first value returned on either channel:

```lean
def recv2 (ch1 ch2 : CloseableChannel Nat) : Async (Option Nat) := do
  Selectable.one #[
    .case ch1.recvSelector fun n? => return n?,
    .case ch2.recvSelector fun n? => return n?
  ]
```

If only one channel contains a value, then it is returned:

```lean
#eval show IO _ from do
  let ch1 ← CloseableChannel.new (α := Nat)
  let ch2 ← CloseableChannel.new (α := Nat)
  discard <| ch1.send 1
  (recv2 ch1 ch2).block
```

#lean-output("info")[
```text
some 1
```
]

```lean
#eval show IO _ from do
  let ch1 ← CloseableChannel.new (α := Nat)
  let ch2 ← CloseableChannel.new (α := Nat)
  discard <| ch2.send 2
  (recv2 ch1 ch2).block
```

#lean-output("info")[
```text
some 2
```
]

If neither channel contains a value, then `recv2` blocks until one does; the first one to have a value wins:

```lean
#eval show IO _ from do
  let ch1 ← CloseableChannel.new (α := Nat)
  let ch2 ← CloseableChannel.new (α := Nat)
  discard <| IO.asTask (prio := .dedicated) do
    IO.sleep 100
    ch1.send 1
  discard <| IO.asTask (prio := .dedicated) do
    IO.sleep 50
    ch2.send 2
  (recv2 ch1 ch2).block
```

#lean-output("info")[
```text
some 2
```
]

Both `Selectable.one` and `Selectable.tryOne` throw an exception when passed an empty array of selectables, because it's impossible to get a value from nothing.

Event selection is _fair_. This means that there is an equal probability that any of the selectables with currently-resolved selectors win and have their associated code invoked. This is important because a bias in event selection can lead to one of the selectables _never_ being called, which can in turn cause data to accumulate without bound in the source it would have handled. Behind the scenes, fairness is ensured by randomizing the order of selectables each time.

Furthermore, event selection never results in data being lost in the losing selectables. The implementation ensures that data is never removed from a selector without being passed to the selectable's code, and that resolving a selector calls the associated selectable's code at most once. Data loss and double delivery are ruled out via a protocol that distinguishes checking whether a selector is resolved from actually consuming its data along with an atomic means of selecting one of the resolved selectors.

=== Selection Protocol <selector-protocol>

This section is primarily intended for authors of new selectors.

Event selection begins by randomizing the order of the selectables. Each selector's non-blocking poll `Selector.tryFn` is consulted until one of them returns `some`. This is the winning selectable; its code is invoked and no further work is needed. On this fast path, only one selector is ever consumed, so there is no risk of data loss or double delivery. No cleanup is needed because a `tryFn` that returns `none` must leave its data source unchanged.

If no selector was resolved in the first iteration (that is, each `tryFn` returned `none`), then it is necessary to wait until one of the selectors is resolved. The process of waiting has three phases: #link(<selector-protocol-registration>)[registration], #link(<selector-protocol-race>)[racing], and #link(<selector-protocol-cleanup>)[cleanup]. Racing is concurrent with registration: the race begins before all selectors have been registered, and it may even terminate before all selectors have been registered.

The winning selectable's data is passed to the selectable's `Selectable.cont` continuation. This continuation asynchronously computes the result that is returned from `Selectable.one`.

==== Registration <selector-protocol-registration>

Prior to registration, the order of the selectables is randomized again. During registration, a waiter is registered with each selector in turn using `Selector.registerFn`. Selectors must consider registration to be merely an expression of interest in the selector's data, so a `registerFn` should not itself consume data.

Racing begins as soon as the first `registerFn` has been called. The first selector that has data wins the race via the waiters. Selectors may win the race during their `registerFn` calls. If the data becomes available between the initial `tryFn` loop and the registration phase, then there's no reason to wait until later to win the race.

All the waiters involved in a selection share a single atomic flag that indicates whether a winner has already been chosen, while each waiter has its own promise by which the selector can deliver its data if it wins the race. The registration process stops early if the flag is already set, because that indicates that a selector has already won, so further registration is pointless. Likewise, if a `registerFn` throws an exception, then the process stops. If a selector has already won, then its result is returned and the exception is discarded; otherwise, the exception becomes the result of the selection.

==== Racing <selector-protocol-race>

Racing begins as soon as a single selectable is registered, and it continues until a selectable wins the race or registration fails due to an exception. When a selectable's event is ready, it calls `Waiter.race` on its waiter; the waiter determines whether it has won.

A _waiter_ is a means of atomically selecting a single offered value. Internally, it contains an atomic flag that indicates that a winner has been selected. When a client has a value, it calls `Waiter.race` with two callbacks: one is used when the offered value was not accepted (it did not win the race), the other is used when it is accepted. The callback that is invoked upon winning the race should resolve the waiter's promise, which is provided to the winning callback. The callback that is invoked upon losing the race must leave all data in place. This two-phase protocol ensures that there is no data loss, because selectors only consume events once they've already won the race.

The core data structure for racing on winning a `Selectable.one` if multiple event sources are ready
at the same time. A `Task` can try to finish the waiter by calling `Waiter.race`.

Try to atomically finish the `Waiter`. If the race for finishing it is won, `win` is executed
with the internal `IO.Promise` of the `Waiter`. This promise must under all circumstances be
resolved by `win`. If the race is lost some cleanup work can be done in `lose`.

Swap out the `IO.Promise` within the `Waiter`. Note that the part which determines whether the
`Waiter` is finished is not swapped out.

Atomically checks whether the `Waiter` has already finished. Note that right after this function
call ends this might have already changed.

==== Cleanup <selector-protocol-cleanup>

When the #link(<selector-protocol-race>)[race] is completed, selectors are offered the opportunity to clean up. This occurs no matter whether the race has been won or a  `Selector.registerFn` threw an exception, but not when the initial `tryFn` loop returned a value. In this phase, `Selector.unregisterFn` is called on every selector in the array, regardless of whether it was registered in the #link(<selector-protocol-registration>)[registration phase] or whether it threw an exception during registration.

Cleanup always occurs, regardless of whether an error occurred during registration, racing, or in prior selectors' `unregisterFn` implementations. Selectors must therefore be written so that `unregisterFn` is safe to use even when their `registerFn` lost the race, was never called, or threw an exception.

Natural Number Ticker

A `natTicker` is a selector that makes a `Nat` available every 100 milliseconds, incrementing each time. Its state is determined by two values:

+ a counter, which is an `IO.Ref` that contains the next `Nat` to emit
+ the time at which the process was started

The `Selector.tryFn` checks whether at least 100ms have elapsed for each emitted `Nat`. If so, the value is incremented and returned immediately:

```lean
def tickerTryFn (counter : IO.Ref Nat) (startMs : Nat) := do
  let nowMs ← IO.monoMsNow
  let n ← counter.get
  if nowMs ≥ startMs + n * 100 then
    counter.set (n + 1)
    return (some n)
  else
    return none
```

If the race was not immediately run, a waiter is registered. A background task is launched that sleeps until the next `Nat` is ready, and the waiter's `race` is invoked; if the race is won, then the counter is incremented:

```lean
def tickerRegisterFn (counter : IO.Ref Nat) (startMs : Nat)
    (waiter : Waiter Nat) : Async Unit := do
  let n ← counter.get
  let delay := startMs + n * 100 - (← IO.monoMsNow)
  let sleep ← Sleep.mk <| .ofNat delay
  discard <| background do
    sleep.wait
    waiter.race (pure ()) fun promise => do
      counter.set (n + 1)
      promise.resolve (.ok n)
```

These components can be combined into a selector:

```lean
def natTicker : IO (Selector Nat) := do
  let current ← IO.mkRef 0
  let startMs ← IO.monoMsNow
  return {
    tryFn := tickerTryFn current startMs
    registerFn := tickerRegisterFn current startMs
    unregisterFn := pure ()
  }
```

This selector is not thread-safe. Multiple uses in a single `Selectable.one` are safe, because they do not lose data (the `set` is only invoked when the race has been definitively won). However, concurrent invocations of `Selectable.one` on the same `natTicker` can lead to data races. Fixing this requires careful locking.

== Standard Selectors

The standard library includes a number of selectors for events such as timers, receiving values through channels, and #link(<async-network>)[network sockets]. These selectors allow `Async` programs to reliably process inputs from many different sources.

When a selector is built on some data source, it is very important not to use the same data source directly. For example, `recvSelector` and `recv` should not be used on the same channel. This can lead to violations of the #link(<selector-protocol>)[selector protocol] when the selector relies on exclusive control over the real-world state of the data source.

Create a `Selector` that resolves once `s` has finished. `s` only starts when it runs inside of a
Selectable. Every select or `Selectable.tryOne` that checks `s` before it has finished starts it again
from `duration`, so a `Sleep` that is checked more often than `duration` never finishes.

Creates a `Selector` that resolves once `ch` has data available and provides that data.

Creates a `Selector` that resolves once `ch` has data available and provides that data.
In particular if `ch` is closed while waiting on this `Selector` and no data is available already
this will resolve to `none`.

Creates a `Selector` that resolves once the broadcast channel `ch` has data available and provides that data.

Creates a selector that waits for notifications

Creates a selector that waits for cancellation.

Creates a selector that waits for cancellation.

Returns a selector that completes when the current context is cancelled.
This is useful for selecting on cancellation alongside other asynchronous operations.

Creates a `Selector` that resolves once `s` has a connection available. Calling this function
does not start the connection wait, so it must not be called in parallel with `accept`.

Creates a `Selector` that resolves once `s` has data available, up to at most `size` bytes,
and provides that data. Calling this function does not starts the data wait, so it must not be called
in parallel with `recv?`. Fails with an `IO.Error.invalidArgument` if `size` is 0 or at least 4 GiB,
like `recv?`.

Creates a `Selector` that resolves once `s` has data available, up to at most `size` bytes,
and provides that data. If the socket has not been previously bound with `bind`, it is
automatically bound to `0.0.0.0` (all interfaces) with a random port.
Calling this function does starts the data wait, only when it's used with `Selectable.one` or `combine`.
It must not be called in parallel with `recv`.

Fails with an `IO.Error.resourceExhausted` if the datagram is larger than `size`, and with an
`IO.Error.invalidArgument` if `size` is 0 or at least 4 GiB, like `recv`.

Create a `Selector` that resolves once `s` has received the signal. Calling this function does not
start the signal waiter: a select starts it when it checks it, and it may not check it at all if
another selector is already ready.

A select that checks `s` without picking it leaves it listening until `stop` is called or `s` is
dropped, and a signal that arrives afterwards is kept and reported by the next select that checks
`s`. For a repeating `s`, a signal that arrives while another selector wins the same select may be
lost.

Get a combined selector that returns the stream name and value

== Errors

Error handling in `Async` mirrors error handling in `IO`:

- `BaseAsync`, like `BaseIO`, cannot throw an error.
- `EAsync`, like `EIO`, is parameterized by an error type. Behind the scenes, `EAsync ε α` is `BaseAsync (Except ε α)`, and its `Monad` instance is like that of `ExceptT`.
- `Async α` is `EAsync IO.Error α`, just as `IO α` is `EIO IO.Error α`.

The details of error handling in `Async` are consequences of this arrangement. When an asynchronous task (spawned via `async`) throws an exception, this is not observable in the parent. The error surfaces when the task's result is requested via `await`. If the task is never `await`ed, *the error vanishes*. In other words, errors in tasks created via `background` or `ContextAsync.disown` are not propagated at all.

=== Errors and Concurrency <errors-and-concurrency>

The concurrency operators `Async.concurrently` and `Async.concurrentlyAll` await the results of their sub-tasks positionally rather than chronologically. This means that errors that result from these tasks are reported in source-code order, rather than the chronological order in which the errors occurred.

Concurrency and Error Propagation

`failFast` waits 5 milliseconds before throwing an exception, while `failSlow` waits 250 milliseconds:

```lean
def failFast : Async Nat := do
  sleep 5
  throw <| .userError "Fast failure"

def failSlow : Async Nat := do
  sleep 250
  throw <| .userError "Slow failure"
```

When run via `Async.concurrently`, the program fails with the error from `failSlow`. Even though it was chronologically produced after the failure from `failFast`, the result of `failSlow` was awaited first.

```lean
#eval Async.block do
  let val ← Async.concurrently (prio := .dedicated) failSlow failFast
  pure ()
```

#lean-output("error")[
```text
Slow failure
```
]

`Async.race` and `Async.raceAll` return the result of the _first_ completed task, whether it is a success or a failure. This means that a quickly-produced error takes precedence over a slowly-produced success.

=== Errors in Event Selection

During selection, errors might occur at any stage of #link(<async-select>)[the protocol]. Errors thrown by a selector during the initial `tryFn` loop terminate the selection immediately. An error thrown from a `registerFn` becomes the selection's result unless the race is already won; in that case, the winner's result takes priority. Errors thrown in an `unregisterFn` are suppressed and discarded. A selector that wins the race may resolve the promise with either `Except.ok` or `Except.error`; in the latter case, the result of the call to `Selectable.one` is itself an error.

== Timers

There are two varieties of timer: _sleep timers_ allow a computation to wait one time for a given duration, while _interval timers_ provide an event repeatedly, separated by the duration. Creating a timer does not start the countdown. Timers begin running at the first call to `Sleep.wait`, call to `Interval.tick`, or the first selection in which they take part. When a sleep timer loses a #link(<selector-protocol-race>)[race], it restarts in its next selection. Stopping a timer with `Sleep.stop` or `Interval.stop` leaves any task that's awaiting the timer hanging forever.

Return an `Async` computation that completes after `duration`.

`Sleep` can be used to sleep for some duration once.
The underlying timer has millisecond resolution.

Set up a `Sleep` that waits for `duration` milliseconds.
This function only initializes but does not yet start the timer.

If:

- `s` is not yet running start it and return an `Async` computation that will complete once the previously
  configured `duration` has elapsed.
- `s` is already running, or finished after completing, return the same
  `Async` computation as the last call to `wait`. A select that checks `s` before it completes
  restarts it, and the computations from earlier calls then fail.
- `s` was stopped with `stop` before completing, return an `Async` computation that fails.

If:

- `s` is still running the timer restarts counting from now and completes after `duration`
  milliseconds.
- `s` is not yet or not anymore running this is a no-op.

If:

- `s` is still running this stops `s` without completing any remaining `Async` computations that
  were created through `wait`. Those computations fail once the last reference to their promise is
  dropped, rather than producing a value.
- `s` is not yet or not anymore running this is a no-op.

`Interval` can be used to repeatedly wait for some duration like a clock.
The underlying timer has millisecond resolution.

Setup up an `Interval` that waits for `duration` milliseconds.
This function only initializes but does not yet start the timer.

If:

- `i` is not yet running start it and return an `Async` computation that completes right away as the 0th
  multiple of `duration` has elapsed.
- `i` is already running and:

  - the tick from the last call of `i` has not yet finished return the same `Async` computation as the last
    call
  - the tick from the last call of `i` has finished return a new `Async` computation that waits for the
    closest next tick from the time of calling this function.
- `i` is not running anymore, the returned `Async` computation fails, as `stop` dropped the promise
  it would have completed.

If:

- `Interval.tick` was called on `i` before the timer restarts counting from now and the next tick
  happens in `duration`.
- `i` is not yet or not anymore running this is a no-op.

If:

- `i` is still running this stops `i` without completing any remaining `Async` computations that
  were created through `tick`. Those computations fail once the last reference to their promise is
  dropped, rather than producing a value.
- `i` is not yet or not anymore running this is a no-op.

Return a `Selector` that completes after `duration`.

Selectors and Timers

This program runs a loop. At each iteration, it waits up to two seconds for a line of input. If the input is provided, then it echoes it and loops again. If the iteration times out, then the program exits. Checking for the timeout is done by using `Selectable.one` to race the timer against a channel that delivers the lines of input. This channel can be selected against, and it is fed by a dedicated thread that reads `stdin`.

```lean
module
import Std.Async
import Std.Sync.Channel
open Std.Async
open Std (CloseableChannel)

-- Blocking reader on a dedicated thread: forward each line, close on EOF.
partial def reader (stdin : IO.FS.Stream) (ch : CloseableChannel String) : IO Unit := do
  let line ← stdin.getLine
  if line.isEmpty then
    discard <| (ch.close).toBaseIO
  else
    discard <| ch.send line
    reader stdin ch

-- Echo each line; stop on EOF (channel closed) or 2s of silence.
partial def echo (ch : CloseableChannel String) : Async Unit := do
  let more ← Selectable.one #[
    .case ch.recvSelector fun
      | some line => do IO.print (s!"got: {line}"); return true
      | none => do IO.println "done"; return false,
    .case (← Selector.sleep 2000) fun _ => do
      IO.println "done"
      return false
  ]
  if more then echo ch

public def main : IO Unit := do
  let ch ← CloseableChannel.new (α := String)
  discard <| IO.asTask (prio := .dedicated) (reader (← IO.getStdin) ch)
  (echo ch).block
```

When run with this input:

```lean
One line
Another
```

it produces this output:

```lean
got: One line
got: Another
done
```

== Asynchronous I/O

The type classes `AsyncRead`, `AsyncWrite`, and `AsyncStream` provide buffered asynchronous I/O. The main `AsyncRead` instances are `AsyncRead (Channel α) α`, `AsyncRead (CloseableChannel α) (Option α)`, and `AsyncRead (Broadcast.Receiver α) (Option α)`. Similarly, the main `AsyncWrite` instances are for `AsyncWrite (Channel α) α`, `AsyncWrite (CloseableChannel α) α`, and `AsyncWrite (Broadcast α) α`. `AsyncStream` has instances for the same types as `AsyncRead`, but provides selector-based iteration of elements so they can be combined with other data sources.

Interface for asynchronous reading operations.

```lean
Std.Async.IO.AsyncRead.mk
```

Interface for asynchronous writing operations.

```lean
Std.Async.IO.AsyncWrite.mk
```

Interface for asynchronous streaming with selector-based iteration.

```lean
Std.Async.IO.AsyncStream.mk
```

=== Network <async-network>

The standard library provides asynchronous TCP and UDP sockets along with DNS name resolution. Operations that wait for the network, such as accepting a connection, receiving data, or resolving a name, are `Async` actions. TCP and UDP sockets additionally provide selectors, namely `TCP.Socket.Server.acceptSelector`, `TCP.Socket.Client.recvSelector`, and `UDP.Socket.recvSelector`, so that network events can be multiplexed with other I/O using #link(<async-select>)[event selection]. Socket addresses are represented by the types `Std.Net.SocketAddress` and `Std.Net.IPAddr`. As with other selectors, a socket's selector and its corresponding blocking operation each expect exclusive control of the socket. They must not be used at the same time on the same socket.

==== TCP

TCP is connection-oriented: a client establishes a connection to a server, after which the two exchange a reliable, ordered stream of bytes. The protocol includes measures for ensuring that the data that is sent actually arrives, including re-transmission of missing parts; these features rely on having an established connection with its associated state. A TCP server socket accepts incoming connections, while a TCP client socket connects to a server and exchanges data. A server is set up by creating it, binding it to an address, listening, and then accepting connections. A client is created, connected to an address, and then used to send and receive data.

Represents a TCP server socket, managing incoming client connections.

Creates a new TCP server socket.

Binds the server socket to the specified address. Address reuse is enabled to allow rebinding the
same address.

Listens for incoming connections with the given backlog.

Accepts an incoming connection.

Tries to accept an incoming connection.

Gets the local address of the server socket.

Enables the Nagle algorithm for all client sockets accepted by this server socket.

Enables TCP keep-alive for all client sockets accepted by this server socket.

Represents a TCP client socket, used to connect to a server.

Creates a new TCP client socket.

Binds the server socket to the specified address. Address reuse is enabled to allow rebinding the
same address.

Connects the client socket to the given address.

Sends data through the client socket. Throws an `IO.Error.invalidArgument` if `data` is 4 GiB or
larger.

Sends multiple data buffers through the client socket. Throws an `IO.Error.invalidArgument` if a
buffer is 4 GiB or larger.

Receives data from the client socket. If data is received, it’s wrapped in .some. If EOF is reached,
the result is .none, indicating no more data is available. Receiving data in parallel on the same
socket is not supported. Instead, we recommend binding multiple sockets to the same address.
Furthermore calling this function in parallel with `recvSelector` is not supported.

Throws an `IO.Error.invalidArgument` if `size` is 0 or at least 4 GiB.

Shuts down the write side of the client socket.

Gets the remote address of the client socket.

Gets the local address of the client socket.

Enables the Nagle algorithm for the client socket.

Enables TCP keep-alive with a specified delay for the client socket.

==== UDP

Unlike TCP, UDP is connectionless: rather than first establishing a connection, a single socket sends and receives independent messages, called _datagrams_, to and from any address. There is no provision for ensuring that the datagrams actually arrive; with UDP, this is an application-level concern. A datagram can also be delivered to many recipients at once using broadcast or multicast.

Creates a new UDP socket.

Binds the UDP socket to the given address. Address reuse is enabled to allow rebinding the
same address.

Associates the UDP socket with the given address and port, so every message sent by this socket is
automatically sent to that destination.

Sends data through an UDP socket. The `addr` parameter specifies the destination address. If `addr`
is `none`, the data is sent to the default peer address set by `connect`. Throws an
`IO.Error.invalidArgument` if `data` is 4 GiB or larger.

Sends multiple data buffers through an UDP socket. The `addr` parameter specifies the destination
address. If `addr` is `none`, the data is sent to the default peer address set by `connect`.
Throws an `IO.Error.invalidArgument` if a buffer is 4 GiB or larger.

Receives data from an UDP socket. `size` is for the maximum bytes to receive.
The promise resolves when some data is available or an error occurs. If the socket
has not been previously bound with `bind`, it is automatically bound to `0.0.0.0`
(all interfaces) with a random port.
Furthermore calling this function in parallel with `recvSelector` is not supported.

A datagram larger than `size` is discarded in its entirety, and this throws an
`IO.Error.resourceExhausted` instead of returning a truncated prefix. The socket stays usable, so a
receive loop should catch the error per datagram.

Throws an `IO.Error.invalidArgument` if `size` is 0 or at least 4 GiB.

Gets the local address of the UDP socket.

Gets the remote address of the UDP socket. On unconnected handles, it throws the `.invalidArgument`.
error.

Enables or disables broadcasting for the UDP socket.

Sets the TTL for outgoing packets.

Enables or disables multicast loopback for the UDP socket.

Sets the time-to-live (TTL) for multicast packets.

Sets the multicast interface for sending packets.

Sets the membership for joining or leaving a multicast group.

Membership type for multicast operations.

```lean
Std.Async.UDP.Membership.leaveGroup : UDP.Membership
```

```lean
Std.Async.UDP.Membership.enterGroup : UDP.Membership
```

==== DNS

DNS resolution converts between names and socket addresses. `DNS.getAddrInfo` performs forward resolution from a host and service to a list of addresses, while `DNS.getNameInfo` performs reverse resolution from an address to a host and service.

Asynchronously resolves a hostname and service to an array of socket addresses.

Performs a reverse DNS lookup on a `SocketAddress`.

Represents a resolved hostname and service name from a socket address.

```lean
Std.Async.DNS.NameInfo.mk
```

The resolved hostname (e.g., "example.com").

The service name (e.g., "http" for port 80).

=== Signals

Unix-style signals are asynchronous notifications that can be received from the operating system at any time. For example, when a user presses `Ctrl-C`, the `SIGINT` signal is sent to the process. A `Signal.Waiter` is a Lean representation of an underlying signal handler. The signals that can be handled are enumerated in the type `Signal`:

Unix style signals for Unix and Windows.
SIGKILL and SIGSTOP are missing because they cannot be caught.
SIGBUS, SIGFPE, SIGILL, and SIGSEGV are missing because they cannot be caught safely.
SIGPIPE is not present because the runtime ignores the signal.

```lean
Std.Async.Signal.sighup : Signal
```

```lean
Std.Async.Signal.sigint : Signal
```

```lean
Std.Async.Signal.sigquit : Signal
```

```lean
Std.Async.Signal.sigtrap : Signal
```

```lean
Std.Async.Signal.sigabrt : Signal
```

```lean
Std.Async.Signal.sigusr1 : Signal
```

```lean
Std.Async.Signal.sigusr2 : Signal
```

```lean
Std.Async.Signal.sigalrm : Signal
```

```lean
Std.Async.Signal.sigterm : Signal
```

```lean
Std.Async.Signal.sigchld : Signal
```

```lean
Std.Async.Signal.sigcont : Signal
```

```lean
Std.Async.Signal.sigtstp : Signal
```

```lean
Std.Async.Signal.sigttin : Signal
```

```lean
Std.Async.Signal.sigttou : Signal
```

```lean
Std.Async.Signal.sigurg : Signal
```

```lean
Std.Async.Signal.sigxcpu : Signal
```

```lean
Std.Async.Signal.sigxfsz : Signal
```

```lean
Std.Async.Signal.sigvtalrm : Signal
```

```lean
Std.Async.Signal.sigprof : Signal
```

```lean
Std.Async.Signal.sigwinch : Signal
```

```lean
Std.Async.Signal.sigio : Signal
```

```lean
Std.Async.Signal.sigsys : Signal
```

Depending on the platform, some signals cannot be caught. On Unix-like operating systems, `SIGKILL` and `SIGSTOP` can't be caught. `SIGBUS`, `SIGFPE`, `SIGILL`, or `SIGSEGV` can't be handled because Lean uses `libuv` to install signal handlers, and `libuv` cannot safely catch these signals. Finally, the Lean run-time system ignores `SIGPIPE`. On Windows, waiters can be created for `SIGTERM` and `SIGABRT`, but they never fire. `SIGHUP` fires when the console is closed, with approximately ten seconds provided for cleanup. `SIGINT` is not delivered in terminal raw mode, and `SIGWINCH` is emulated and may be untimely.

To install a signal handler, first use `Signal.Waiter.mk` to create a signal waiter. The handler is installed when the waiter is first used. The waiter can be used via `Signal.Waiter.wait`, which allows it to be waited for using `await`, but most use cases probably want to use `Signal.Waiter.selector` together with #link(<async-select>)[event selection] to handle arriving signals by canceling ongoing work and cleaning up. This pattern, and the `Signal.Waiter` API, mirror those of timers; unlike timers, the arrival of a signal is unpredictable.

The `repeating` parameter to `Signal.Waiter.mk` determines whether the waiter awaits a single signal or repeated signals. If it is `false`, then as soon as a matching signal arrives, the waiter moves into a finished state. Subsequent selections or calls to `wait` immediately return the same data. If `repeating` is `true`, then subsequent calls to `wait` or subsequent selections will block until another signal arrives. A repeating waiter keeps listening for signals until `Signal.Waiter.stop` is called.

`Signal.Waiter` can be used to wait for a specific signal.

Set up a `Signal.Waiter` that waits for the specified `signum`.
This function only initializes but does not yet start listening for the signal.

While the waiter listens for the signal, the default action of the signal is replaced. A waiter
that is no longer referenced can keep listening if the last operation that reached it was `wait`: a
one-shot waiter until the signal arrives, a repeating one for the rest of the process. After a
select that checked it, it stops listening once it is dropped. `stop` stops it in every case.

If:

- `s` is not yet running start listening and return an `AsyncTask` that will resolve once the
  previously configured signal is received.
- `s` is running, or is a one-shot `s` that finished after receiving the signal, return an
  `AsyncTask` for the pending signal, which is the one returned by the previous call unless that one
  resolved (for a repeating `s`) or a select that did not find the signal already received dropped
  it. Tasks whose promise was dropped fail.
- `s` was stopped with `stop`, and is repeating or had not received the signal, return an
  `AsyncTask` that fails.

The resolved `AsyncTask` contains the number that `Signal` assigns to the received signal, which is
the same on every platform (the x86 Linux numbering).

If:

- `s` is still running this stops `s` without resolving any remaining `AsyncTask`s that were created
  through `wait`. Those tasks fail once the last reference to their promise is dropped, rather than
  producing a value.
- `s` is not yet or not anymore running this is a no-op.

Create a `Selector` that resolves once `s` has received the signal. Calling this function does not
start the signal waiter: a select starts it when it checks it, and it may not check it at all if
another selector is already ready.

A select that checks `s` without picking it leaves it listening until `stop` is called or `s` is
dropped, and a signal that arrives afterwards is kept and reported by the next select that checks
`s`. For a repeating `s`, a signal that arrives while another selector wins the same select may be
lost.

Selectors and Signals

This program runs a loop. At each iteration, it waits for a line of input or `Ctrl-C`, which sends `SIGINT`. If the input is provided, then it echoes it and loops again. If it receives `SIGINT`, then iteration stops and the program terminates. Checking for the signal is done by using `Selectable.one` to race the signal handler against a channel that delivers the lines of input. This channel can be selected against, and it is fed by a dedicated thread that reads `stdin`.

```lean
module
import Std.Async
import Std.Sync.Channel
open Std.Async
open Std (CloseableChannel)

-- Blocking reader on a dedicated thread: forward each line, close on EOF.
partial def reader (stdin : IO.FS.Stream) (ch : CloseableChannel String) : IO Unit := do
  let line ← stdin.getLine
  if line.isEmpty then
    discard <| (ch.close).toBaseIO
  else
    discard <| ch.send line
    reader stdin ch

-- Echo each line; stop on EOF (channel closed) or SIGINT (Ctrl-C).
partial def echo (sigint : Signal.Waiter) (ch : CloseableChannel String) : Async Unit := do
  let more ← Selectable.one #[
    .case ch.recvSelector fun
      | some line => do IO.print (s!"got: {line}"); return true
      | none => do IO.println "done"; return false,
    .case sigint.selector fun _ => do
      IO.println "interrupted"
      return false
  ]
  if more then echo sigint ch

public def main : IO Unit := do
  let ch ← CloseableChannel.new (α := String)
  let sigint ← Signal.Waiter.mk .sigint (repeating := true)
  discard <| IO.asTask (prio := .dedicated) (reader (← IO.getStdin) ch)
  (echo sigint ch).block
```

== Cancellation

Typical asynchronous applications need to handle _cancellation_, where work needs to be abandoned. For example, if a user presses `Ctrl-C` or a timeout occurs, then a download may be abandoned and temporary files cleaned up without terminating the entire application. The `ContextAsync` monad provides tools for managing hierarchical trees of tasks, where canceling a task also cancels its children.

Cancellation is _cooperative_: tasks must explicitly check whether they've been canceled and terminate themselves. In other words, cancellation is an event that tasks may opt into observing, rather than a mechanism to forcibly terminate other tasks.

There are two primary ways to cancel a tree of `ContextAsync` computations:

- `ContextAsync.run` executes a cancelable tree of tasks as an ordinary `Async` task. When the root task returns normally, the entire tree is canceled.
- `ContextAsync.cancel` cancels the current task and all of its children.

For cancellation to work as expected, concurrent tasks should be started with the helpers that are specifically designed for `ContextAsync`. When this is not possible, use `ContextAsync.runIn` to associate the current cancellation context with the new computation.

An asynchronous computation with cooperative cancellation support via a `CancellationContext`. `ContextAsync α`
is equivalent to `ReaderT CancellationContext Async α`, providing a `CancellationContext` value to async
computations.

Launches a `ContextAsync` computation as an asynchronous task with a forked child context.
The child context is automatically cancelled when the task completes or fails.

Cancels the current context with the given reason, cascading to all child contexts.
Cancellation is cooperative, operations must explicitly check `isCancelled` or use `awaitCancellation` to respond.

Runs a `ContextAsync` computation with a new context that cancels after the execution of the computation.
See also `ContextAsync.runIn` for running with an existing context.

Runs a `ContextAsync` computation with a given context. See also `ContextAsync.run` for running with a new
context that automatically cancels after execution.

Returns the current context for inspection or to pass to other functions.

Launches a `ContextAsync` computation in the background, discarding its result.

The computation runs independently in the background in its own child context. The parent computation does not wait
for background tasks to complete. This means that if the parent finishes its execution it will cause
the cancellation of the background functions. See also `disown` for launching tasks that continue independently
even after parent cancellation.

Launches a `ContextAsync` computation in the background, discarding its result. It's similar to `background`,
but the child context is not automatically cancelled when the action completes. This allows the disowned
computation to continue running independently, even if the parent context is cancelled. The child context
will remain alive as long as the computation needs it. See also `background` for launching tasks that are
cancelled when the parent finishes.

Runs two computations concurrently and returns both results. Each computation runs in its own child context;
if either fails or is cancelled, both are cancelled immediately and the exception is propagated.

Runs all computations concurrently and collects results in the same order. Each runs in its own child context;
if any computation fails, all others are cancelled and the exception is propagated.

Runs two computations concurrently and returns the result of the first to complete. Each computation
runs in its own child context; once the first completes, both of these contexts are cancelled.

Runs all computations concurrently and returns the result of the first to complete, which is an
exception if that computation failed. Each computation runs in its own child context; once the first
completes, all of these contexts are cancelled.

=== Reacting to Cancellation

Asynchronous computations can react to cancellation via explicit polling with `ContextAsync.isCancelled`. They can also block until the current context is canceled using `ContextAsync.awaitCancellation`; this is useful when there is no more work to be done until cancellation, but still allows for cleanup. Finally, cancellation can be awaited together with other events using event selection with `Selector.cancelled` or `ContextAsync.doneSelector` (they are synonymous).

Checks if the current context is cancelled. Returns `true` if the context (or any ancestor) has been cancelled.
Long-running operations should periodically check this and exit gracefully when cancelled.

Observing Cancellation

`ContextAsync.isCancelled` reports whether the current context has been canceled. Here, the context is canceled explicitly with `ContextAsync.cancel`:

```lean
#eval Async.block <| ContextAsync.run do
  let before ← ContextAsync.isCancelled
  ContextAsync.cancel .cancel
  let after ← ContextAsync.isCancelled
  return (before, after)
```

#lean-output("info")[
```text
(false, true)
```
]

Cooperating with Cancellation

Because cancellation is cooperative, a long-running computation must check `ContextAsync.isCancelled` itself and stop once it has been canceled. This worker records numbers until its context is canceled. The cancellation here comes from the worker itself after three iterations, but in practice it would come from a timeout or a parent task; the worker's reaction is the same:

```lean
def worker : ContextAsync (Array Nat) := do
  let log ← IO.mkRef (#[] : Array Nat)
  for i in [0:100] do
    if ← ContextAsync.isCancelled then break
    log.modify (·.push i)
    if i == 2 then ContextAsync.cancel .cancel
  log.get

#eval Async.block <| ContextAsync.run worker
```

#lean-output("info")[
```text
#[0, 1, 2]
```
]

Waits for the current context to be cancelled.

Returns a selector that completes when the current context is cancelled.
This is useful for selecting on cancellation alongside other asynchronous operations.

Interrupting a Wait

Cancellation can be awaited alongside other events using event selection. Here, a computation waits for either a value on a channel or cancellation, whichever comes first. Because the context is canceled before the selection runs, the cancellation branch wins and the result is `none`:

```lean
def waitOrCancel (ch : CloseableChannel Nat) : ContextAsync (Option Nat) := do
  Selectable.one #[
    .case ch.recvSelector (fun n? => return n?),
    .case (← Selector.cancelled) (fun _ => return none)
  ]

#eval Async.block <| ContextAsync.run do
  let ch ← CloseableChannel.new (α := Nat)
  ContextAsync.cancel .cancel
  waitOrCancel ch
```

#lean-output("info")[
```text
none
```
]

Returns a selector that completes when the current context is cancelled.

Gets the cancellation reason if the context is cancelled. Returns `some reason` if cancelled, `none` otherwise,
allowing you to distinguish between different cancellation types.

=== Cancellation Contexts

`ContextAsync` is a #cross-link("/chapters/19-monads-and-do/05-monad-varieties.typ")[reader] on top of `Async` that provides access to a cancellation context. This context contains an ID and a cancellation token. When child tasks are created, they are assigned new IDs and recorded as children of the current task. When tasks are canceled, the state is used to cancel their children.

A cancellation context that allows multiple consumers to wait until cancellation is requested. Forms
a tree structure where cancelling a parent cancels all children.

Creates a new root cancellation context.

Forks a child context from a parent. If the parent is already cancelled, returns the parent context.
Otherwise, creates a new child that will be cancelled when the parent is cancelled.

Cancels this context and all child contexts with the given reason.

Checks if the context is cancelled.

Returns the cancellation reason if the context is cancelled.

Waits for cancellation. Returns a task that completes when the context is cancelled.

Creates a selector that waits for cancellation.

Reasons for cancellation.

```lean
Std.CancellationReason.deadline : Std.CancellationReason
```

```lean
Std.CancellationReason.shutdown : Std.CancellationReason
```

```lean
Std.CancellationReason.cancel : Std.CancellationReason
```

```lean
Std.CancellationReason.custom (msg : String) :
  Std.CancellationReason
```

=== Cancellation Tokens

A cancellation token tracks whether the cancellation has been requested. When a request arrives, consumers that are waiting for the cancellation are notified. Behind the scenes, `ContextAsync.isCancelled` checks the current context's cancellation token, then checks whether the cancellation reason is `some` or `none`.

A cancellation token is a synchronization primitive that allows multiple consumers to wait
until cancellation is requested.
