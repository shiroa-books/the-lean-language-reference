#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "22.10. Random Numbers")

Seeds the random number generator state used by `IO.rand`.

Returns a pseudorandom number between `lo` and `hi`, using and updating a saved random generator
state.

This state can be seeded using `IO.setRandSeed`.

Generates a random Boolean.

Generates a random natural number in the interval \[lo, hi\].

== Random Generators

Interface for random number generators.

```lean
RandomGen.mk.{u}
```

`range` returns the range of values returned by
the generator.

`next` operation returns a natural number that is uniformly distributed
the range returned by `range` (including both end points),
and a new generator.

The `split` operation allows one to obtain two distinct random number
generators. This is very useful in functional programs (for example, when
passing a random number generator down to recursive calls).

"Standard" random number generator.

The range of values returned by `StdGen`

The next value from a `StdGen`, paired with an updated generator state.

Splits a `StdGen` into two separate states.

Returns a standard number generator.

== System Randomness

Reads bytes from a system entropy source. It is not guaranteed to be cryptographically secure.

If `nBytes` is `0`, returns immediately with an empty buffer.
