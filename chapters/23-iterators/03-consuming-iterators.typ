#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "23.3. Consuming Iterators")

There are three primary ways to consume an iterator:

/ Converting it to a sequential data structure: The functions `Iter.toList`, `Iter.toArray`, and their monadic equivalents `IterM.toList` and `IterM.toArray`, construct a lists or arrays that contain the values from the iterator, in order. Only finite iterators can be converted to sequential data structures.
/ `for` loops: A `for` loop can consume an iterator, making each value available in its body. This requires that the iterator have an instance of `IteratorLoop` for the loop's monad.
/ Stepping through iterators: Iterators can provide their values one-by-one, with client code explicitly requesting each new value in turn. When stepped through, iterators perform only enough computation to yield the requested value.

Converting Iterators to Lists

In `countdown`, an iterator over a range is transformed into an iterator over strings using `Iter.map`. This call to `Iter.map` does not result in any iteration over the range until `Iter.toList` is called, at which point each element of the range is produced and transformed into a string.

```lean
def countdown : String :=
  let steps : Iter String := (0...10).iter.map (s!"{10 - ·}!\n")
  String.join steps.toList

#eval IO.println countdown
```

#lean-output("info")[
```text
10!
9!
8!
7!
6!
5!
4!
3!
2!
1!
```
]

Converting Infinite Iterators to Lists

Attempting to construct a list of all the natural numbers from an iterator will produce an endless loop:

```lean
def allNats : List Nat :=
  let steps : Iter Nat := (0...*).iter
  steps.toList
```

The combinator `Iter.ensureTermination` results in an iterator where non-termination is ruled out. These iterators are guaranteed to terminate after finitely many steps, and thus cannot be used when Lean cannot prove the iterator finite.

```lean
def allNats : List Nat :=
  let steps := (0...*).iter.ensureTermination
  steps.toList
```

The resulting error message states that there is no `Finite` instance:

#lean-output("error")[
```text
failed to synthesize instance of type class
  Finite (Rxi.Iterator Nat) Id

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Consuming Iterators in Loops

This program creates an iterator of strings from a range, and then consumes the strings in a `for` loop:

```lean
def countdown (n : Nat) : IO Unit := do
  let steps : Iter String := (0...n).iter.map (s!"{n - ·}!")
  for i in steps do
    IO.println i
  IO.println "Blastoff!"

#eval countdown 5
```

#lean-output("info")[
```text
5!
4!
3!
2!
1!
Blastoff!
```
]

Consuming Iterators Directly

The function `countdown` calls the range iterator's `step` function directly, handling each of the three possible cases.

```lean
def countdown (n : Nat) : IO Unit := do
  let steps : Iter Nat := (0...n).iter
  go steps
where
  go iter := do
    match iter.step with
    | .done _ => pure ()
    | .skip iter' _ => go iter'
    | .yield iter' i _ => do
      IO.println s!"{i}!"
      if i == 2 then
        IO.println s!"Almost there..."
      go iter'
  termination_by iter.finitelyManySteps
```

== Stepping Iterators

Iterators are manually stepped using `Iter.step` or `IterM.step`.

Makes a single step with the given iterator `it`, potentially emitting a value and providing a
succeeding iterator. If this function is used recursively, termination can sometimes be proved with
the termination measures `it.finitelyManySteps` and `it.finitelyManySkips`.

Makes a single step with the given iterator `it`, potentially emitting a value and providing a
succeeding iterator. If this function is used recursively, termination can sometimes be proved with
the termination measures `it.finitelyManySteps` and `it.finitelyManySkips`.

=== Termination

When manually stepping an finite iterator, the termination measures `finitelyManySteps` and `finitelyManySkips` can be used to express that each step brings iteration closer to the end. The proof automation for #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[well-founded recursion] is pre-configured to prove that recursive calls after steps reduce these measures.

Finitely Many Skips

This function returns the first element of an iterator, if there is one, or `none` otherwise. Because the iterator must be productive, it is guaranteed to return an element after at most a finite number of `skip`s. This function terminates even for infinite iterators.

```lean
def getFirst {α β} [Iterator α Id β] [Productive α Id]
    (it : @Iter α β) : Option β :=
  match it.step with
  | .done .. => none
  | .skip it' .. => getFirst it'
  | .yield _ x .. => pure x
termination_by it.finitelyManySkips
```

Termination measure to be used in well-founded recursive functions recursing over a finite iterator
(see also `Finite`).

Termination measure to be used in well-founded recursive functions recursing over a finite iterator
(see also `Finite`).

This type is a wrapper around `IterM` so that it becomes a useful termination measure for
recursion over finite iterators. See also `IterM.finitelyManySteps` and `Iter.finitelyManySteps`.

```lean
Std.IterM.TerminationMeasures.Finite.mk.{w, w'}
```

The wrapped iterator.

In the wrapper, its finiteness is used as a termination measure.

Termination measure to be used in well-founded recursive functions recursing over a productive
iterator (see also `Productive`).

Termination measure to be used in well-founded recursive functions recursing over a productive
iterator (see also `Productive`).

This type is a wrapper around `IterM` so that it becomes a useful termination measure for
recursion over productive iterators. See also `IterM.finitelyManySkips` and `Iter.finitelyManySkips`.

```lean
Std.IterM.TerminationMeasures.Productive.mk.{w, w'}
```

The wrapped iterator.

In the wrapper, its productivity is used as a termination measure.

== Consuming Pure Iterators

Folds a function over an iterator from the left, accumulating a value starting with `init`.
The accumulated value is combined with the each element of the list in order, using `f`.

It is equivalent to `it.toList.foldl`.

Folds a monadic function over an iterator from the left, accumulating a value starting with `init`.
The accumulated value is combined with the each element of the list in order, using `f`.

It is equivalent to `it.toList.foldlM`.

Steps through the whole iterator, counting the number of outputs emitted.

*Performance*:

This function's runtime is linear in the number of steps taken by the iterator.

Returns `true` if the pure predicate `p` returns `true` for
any element emitted by the iterator `it`.

`O(|xs|)`. Short-circuits upon encountering the first match. The elements in `it` are
examined in order of iteration.

Returns `true` if the monadic predicate `p` returns `true` for
any element emitted by the iterator `it`.

`O(|xs|)`. Short-circuits upon encountering the first match. The elements in `it` are
examined in order of iteration.

Returns `true` if the pure predicate `p` returns `true` for
all element emitted by the iterator `it`.

`O(|xs|)`. Short-circuits upon encountering the first match. The elements in `it` are
examined in order of iteration.

Returns `true` if the monadic predicate `p` returns `true` for
all element emitted by the iterator `it`.

`O(|xs|)`. Short-circuits upon encountering the first match. The elements in `it` are
examined in order of iteration.

Returns the first output of the iterator for which the predicate `p` returns `true`, or `none` if
no such output is found.

`O(|it|)`. Short-circuits upon encountering the first match. The elements in `it` are examined in
order of iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.find?` always terminates after finitely many steps.

Examples:

- `[7, 6, 5, 8, 1, 2, 6].iter.find? (· < 5) = some 1`
- `[7, 6, 5, 8, 1, 2, 6].iter.find? (· < 1) = none`

Returns the first output of the iterator for which the monadic predicate `p` returns `true`, or
`none` if no such element is found.

`O(|it|)`. Short-circuits when `f` returns `true`. The outputs of `it` are examined in order of
iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.findM?` always terminates after finitely many steps.

Example:

```
#eval [7, 6, 5, 8, 1, 2, 6].iter.findM? fun i => do
  if i < 5 then
    return true
  if i ≤ 6 then
    IO.println s!"Almost! {i}"
  return false
```

```lean
Almost! 6
Almost! 5
```

```lean
some 1
```

Returns the first non-`none` result of applying `f` to each output of the iterator, in order.
Returns `none` if `f` returns `none` for all outputs.

`O(|it|)`. Short-circuits when `f` returns `some _`.The outputs of `it` are examined in order of
iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.findSome?` always terminates after finitely many steps.

Examples:

- `[7, 6, 5, 8, 1, 2, 6].iter.findSome? (fun x => if x < 5 then some (10 * x) else none) = some 10`
- `[7, 6, 5, 8, 1, 2, 6].iter.findSome? (fun x => if x < 1 then some (10 * x) else none) = none`

Returns the first non-`none` result of applying the monadic function `f` to each output
of the iterator, in order. Returns `none` if `f` returns `none` for all outputs.

`O(|it|)`. Short-circuits when `f` returns `some _`. The outputs of `it` are
examined in order of iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.findSomeM?` always terminates after finitely many steps.

Example:

```lean
#eval [7, 6, 5, 8, 1, 2, 6].iter.findSomeM? fun i => do
  if i < 5 then
    return some (i * 10)
  if i ≤ 6 then
    IO.println s!"Almost! {i}"
  return none
```

```lean
Almost! 6
Almost! 5
```

```lean
some 10
```

Returns the `n`-th value emitted by `it`, or `none` if `it` terminates earlier.

For monadic iterators, the monadic effects of this operation may differ from manually iterating
to the `n`-th value because `atIdx?` can take shortcuts. By the signature, the return value
is guaranteed to plausible in the sense of `IterM.IsPlausibleNthOutputStep`.

This function is only available for iterators that explicitly support it by implementing
the `IteratorAccess` typeclass.

If possible, takes `n` steps with the iterator `it` and
returns the `n`-th emitted value, or `none` if `it` finished
before emitting `n` values.

If the iterator is not productive, this function might run forever in an endless loop of iterator
steps. The variant `it.ensureTermination.atIdxSlow?` is guaranteed to terminate after finitely many
steps.

== Consuming Monadic Iterators

Iterates over the whole iterator, applying the monadic effects of each step, discarding all
emitted values.

Folds a function over an iterator from the left, accumulating a value starting with `init`.
The accumulated value is combined with the each element of the list in order, using `f`.

It is equivalent to `it.toList.foldl`.

Folds a monadic function over an iterator from the left, accumulating a value starting with `init`.
The accumulated value is combined with the each element of the list in order, using `f`.

The monadic effects of `f` are interleaved with potential effects caused by the iterator's step
function. Therefore, it may _not_ be equivalent to `(← it.toList).foldlM`.

Steps through the whole iterator, counting the number of outputs emitted.

*Performance*:

This function's runtime is linear in the number of steps taken by the iterator.

Returns `ULift.up true` if the pure predicate `p` returns `true` for
any element emitted by the iterator `it`.

`O(|it|)`. Short-circuits upon encountering the first match. The outputs of `it` are
examined in order of iteration.

Returns `ULift.up true` if the monadic predicate `p` returns `ULift.up true` for
any element emitted by the iterator `it`.

`O(|it|)`. Short-circuits upon encountering the first match. The outputs of `it` are
examined in order of iteration.

Returns `ULift.up true` if the pure predicate `p` returns `true` for
all elements emitted by the iterator `it`.

`O(|it|)`. Short-circuits upon encountering the first mismatch. The outputs of `it` are
examined in order of iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.toListRev` always terminates after finitely many steps.

Returns `ULift.up true` if the monadic predicate `p` returns `ULift.up true` for
all elements emitted by the iterator `it`.

`O(|it|)`. Short-circuits upon encountering the first mismatch. The outputs of `it` are
examined in order of iteration.

Returns the first output of the iterator for which the predicate `p` returns `true`, or `none` if
no such output is found.

`O(|it|)`. Short-circuits upon encountering the first match. The elements in `it` are examined in
order of iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.find?` always terminates after finitely many steps.

Examples:

- `([7, 6, 5, 8, 1, 2, 6].iterM Id).find? (· < 5) = pure (some 1)`
- `([7, 6, 5, 8, 1, 2, 6].iterM Id).find? (· < 1) = pure none`

Returns the first output of the iterator for which the monadic predicate `p` returns `true`, or
`none` if no such element is found.

`O(|it|)`. Short-circuits when `f` returns `true`. The outputs of `it` are examined in order of
iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.findM?` always terminates after finitely many steps.

Example:

```
#eval ([7, 6, 5, 8, 1, 2, 6].iterM IO).findM? fun i => do
  if i < 5 then
    return true
  if i ≤ 6 then
    IO.println s!"Almost! {i}"
  return false
```

```lean
Almost! 6
Almost! 5
```

```lean
some 1
```

Returns the first non-`none` result of applying `f` to each output of the iterator, in order.
Returns `none` if `f` returns `none` for all outputs.

`O(|it|)`. Short-circuits when `f` returns `some _`.The outputs of `it` are examined in order of
iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.findSome?` always terminates after finitely many steps.

Examples:

- `([7, 6, 5, 8, 1, 2, 6].iterM Id).findSome? (fun x => if x < 5 then some (10 * x) else none) = pure (some 10)`
- `([7, 6, 5, 8, 1, 2, 6].iterM Id).findSome? (fun x => if x < 1 then some (10 * x) else none) = pure none`

Returns the first non-`none` result of applying the monadic function `f` to each output
of the iterator, in order. Returns `none` if `f` returns `none` for all outputs.

`O(|it|)`. Short-circuits when `f` returns `some _`. The outputs of `it` are
examined in order of iteration.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.findSomeM?` always terminates after finitely many steps.

Example:

```lean
#eval ([7, 6, 5, 8, 1, 2, 6].iterM IO).findSomeM? fun i => do
  if i < 5 then
    return some (i * 10)
  if i ≤ 6 then
    IO.println s!"Almost! {i}"
  return none
```

```lean
Almost! 6
Almost! 5
```

```lean
some 10
```

Returns the `n`-th value emitted by `it`, or `none` if `it` terminates earlier.

For monadic iterators, the monadic effects of this operation may differ from manually iterating
to the `n`-th value because `atIdx?` can take shortcuts. By the signature, the return value
is guaranteed to plausible in the sense of `IterM.IsPlausibleNthOutputStep`.

This function is only available for iterators that explicitly support it by implementing
the `IteratorAccess` typeclass.

== Collectors

Collectors consume an iterator, returning all of its data in a list or array. To be collected, an iterator must be finite.

Traverses the given iterator and stores the emitted values in an array.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.toArray` always terminates after finitely many steps.

Traverses the given iterator and stores the emitted values in an array.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.toArray` always terminates after finitely many steps.

Traverses the given iterator and stores the emitted values in a list. Because
lists are prepend-only, `toListRev` is usually more efficient that `toList`.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.toList` always terminates after finitely many steps.

Traverses the given iterator and stores the emitted values in a list. Because
lists are prepend-only, `toListRev` is usually more efficient that `toList`.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.toList` always terminates after finitely many steps.

Traverses the given iterator and stores the emitted values in reverse order in a list. Because
lists are prepend-only, this `toListRev` is usually more efficient that `toList`.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.toListRev` always terminates after finitely many steps.

Traverses the given iterator and stores the emitted values in reverse order in a list. Because
lists are prepend-only, this `toListRev` is usually more efficient that `toList`.

If the iterator is not finite, this function might run forever. The variant
`it.ensureTermination.toListRev` always terminates after finitely many steps.
