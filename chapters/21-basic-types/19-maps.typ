#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.19. Maps and Sets")

#metadata(none) <maps>

A _map_ is a data structure that associates keys with values. They are also referred to as _dictionaries_, _associative arrays_, or simply as hash tables.

In Lean, maps may have the following properties:

/ Representation: The in-memory representation of a map may be either a tree or a hash table. Tree-based representations are better when the #cross-link("/chapters/12-runtime/02-reference-counting.typ")[reference] to the data structure is shared, because hash tables are based on #cross-link("/chapters/21-basic-types/16-array.typ")[arrays]. Arrays are copied in full on modification when the reference is not unique, while only the path from the root of the tree to the modified nodes must be copied on modification of a tree. Hash tables, on the other hand, can be more efficient when references are not shared, because non-shared arrays can be modified in constant time. Furthermore, tree-based maps store data in order and thus support ordered traversals of the data.
/ Extensionality: Maps can be viewed as partial functions from keys to values. _Extensional maps_ are maps for which propositional equality matches this interpretation. This can be convenient for reasoning, but it also rules out some useful operations that would be able to distinguish between them. In general, extensional maps should be used only when needed for verification.
/ Dependent or Not: A _dependent map_ is one in which the type of each value is determined by its corresponding key, rather than being constant. Dependent maps have more expressive power, but are also more difficult to use. They impose more requirements on their users. For example, many operations on `DHashMap` require `LawfulBEq` instances rather than `BEq`.

#table(
  columns: 4,
  table.header([Map], [Representation], [Extensional?], [Dependent?]),
  [`TreeMap`],
  [Tree],
  [No],
  [No],
  [`DTreeMap`],
  [Tree],
  [No],
  [Yes],
  [`HashMap`],
  [Hash Table],
  [No],
  [No],
  [`DHashMap`],
  [Hash Table],
  [No],
  [Yes],
  [`ExtHashMap`],
  [Hash Table],
  [Yes],
  [No],
  [`ExtDHashMap`],
  [Hash Table],
  [Yes],
  [Yes],
)

A map can always be used as a set by setting its type of values to `Unit`. The following set types are provided:

- `Std.HashSet` is a set based on hash tables. Its performance characteristics are like those of `Std.HashMap`: it is based on arrays and can be efficiently updated, but only when not shared.
- `Std.TreeSet` is a set based on balanced trees. Its performance characteristics are like those of `Std.TreeMap`.
- `Std.ExtHashSet` is an extensional hash set type that matches the mathematical notion of finite sets: two sets are equal if they contain the same elements.

== Library Design

All the basic operations on maps and sets are fully verified. They are proven correct with respect to simpler models implemented with lists. At the same time, maps and sets have predictable performance.

Some types include additional operations that are not yet fully verified. These operations are useful, and not all programs need full verification. Examples include `HashMap.partition` and `TreeMap.filterMap`.

=== Fused Operations

It is common to modify a table based on its pre-existing contents. To avoid having to traverse a data structure twice, many query/modification pairs are provided in “fused” variants that perform a query while modifying a map or set. In some cases, the result of the query affects the modification.

For example, `Std.HashMap` provides `containsThenInsert`, which inserts a key-value pair into a map while signalling whether it was previously found, and `containsThenInsertIfNew`, which inserts the new mapping only if it was not previously present. The `alter` function modifies the value for a given key without having to search for the key multiple times; the alternation is performed by a function in which missing values are represented by `none`.

=== Raw Data and Invariants <raw-data>

Both hash-based and tree-based maps rely on certain internal well-formedness invariants, such as that trees are balanced and ordered. In Lean's standard library, these data structures are represented as a pair of the underlying data with a proof that it is well formed. This fact is mostly an internal implementation detail; however, it is relevant to users in one situation: this representation prevents them from being used in nested inductive types.

To enable their use in nested inductive types, the standard library provides “raw” variants of each container along with separate “unbundled” versions of their invariants. These use the following naming convention:

- `T.Raw` is the version of type `T` without its invariants. For example, `Std.HashMap.Raw` is a version of `Std.HashMap` without the embedded proofs.
- `T.Raw.WF` is the corresponding well-formedness predicate. For example, `Std.HashMap.Raw.WF` asserts that a `Std.HashMap.Raw` is well-formed.
- Each operation on `T`, called `T.f`, has a corresponding operation on `T.Raw` called `T.Raw.f`. For example, `Std.HashMap.Raw.insert` is the version of `Std.HashMap.insert` to be used with raw hash maps.
- Each operation `T.Raw.f` has an associated well-formedness lemma `T.Raw.WF.f`. For example, `Std.HashMap.Raw.WF.insert` asserts that inserting a new key-value pair into a well-formed raw hash map results in a well-formed raw hash map.

Because the vast majority of use cases do not require them, not all lemmas about raw types are imported by default with the data structures. It is usually necessary to import `Std.Data.T.RawLemmas` (where `T` is the data structure in question).

A nested inductive type that occurs inside a map or set should be defined in three stages:

+ First, define a raw version of the nested inductive type that uses the raw version of the map or set type. Define any necessary operations.
+ Next, define an inductive predicate that asserts that all maps or sets in the raw nested type are well formed. Show that the operations on the raw type preserve well-formedness.
+ Construct an appropriate interface to the nested inductive type by defining an API that proves well-formedness properties as needed, hiding them from users.

Nested Inductive Types with `Std.HashMap`

This example requires that `Std.Data.HashMap.RawLemmas` is imported. To keep the code shorter, the `Std` namespace is opened:

```lean
open Std
```

The map of an adventure game may consist of a series of rooms, connected by passages. Each room has a description, and each passage faces in a particular direction. This can be represented as a recursive structure.

```lean
structure Maze where
  description : String
  passages : HashMap String Maze
```

This definition is rejected:

#lean-output("error")[
```text
(kernel) application type mismatch
  DHashMap.Raw.WF inner
argument has type
  _nested.Std.DHashMap.Raw_3
but function has type
  (DHashMap.Raw String fun x => Maze) → Prop
```
]

Making this work requires separating the well-formedness predicates from the structure. The first step is to redefine the type without embedded hash map invariants:

```lean
structure RawMaze where
  description : String
  passages : Std.HashMap.Raw String RawMaze
```

The most basic raw maze has no passages:

```lean
def RawMaze.base (description : String) : RawMaze where
  description := description
  passages := ∅
```

A passage to a further maze can be added to a raw maze using `RawMaze.insert`:

```lean
def RawMaze.insert (maze : RawMaze)
    (direction : String) (next : RawMaze) : RawMaze :=
  { maze with
    passages := maze.passages.insert direction next
  }
```

The second step is to define a well-formedness predicate for `RawMaze` that ensures that each included hash map is well-formed. If the `passages` field itself is well-formed, and all raw mazes included in it are well-formed, then a raw maze is well-formed.

```lean
inductive RawMaze.WF : RawMaze → Prop
  | mk {description passages} :
    (∀ (dir : String) v, passages[dir]? = some v → WF v) →
    passages.WF →
    WF { description, passages := passages }
```

Base mazes are well-formed, and inserting a passage to a well-formed maze into some other well-formed maze produces a well-formed maze:

```lean
theorem RawMaze.base_wf (description : String) :
    RawMaze.WF (.base description) := by
  constructor
  . intro v h h'
    simp [Std.HashMap.Raw.getElem?_empty] at *
  . exact HashMap.Raw.WF.empty

def RawMaze.insert_wf (maze : RawMaze) :
    WF maze → WF next → WF (maze.insert dir next) := by
  let ⟨desc, passages⟩ := maze
  intro ⟨wfMore, wfPassages⟩ wfNext
  constructor
  . intro dir' v
    rw [HashMap.Raw.getElem?_insert wfPassages]
    split <;> intros <;> simp_all [wfMore dir']
  . simp_all [HashMap.Raw.WF.insert]
```

Finally, a more friendly interface can be defined that frees users from worrying about well-formedness. A `Maze` bundles up a `RawMaze` with a proof that it is well-formed:

```lean
structure Maze where
  raw : RawMaze
  wf : raw.WF
```

The `base` and `insert` operators take care of the well-formedness proof obligations:

```lean
def Maze.base (description : String) : Maze where
  raw := .base description
  wf := by apply RawMaze.base_wf

def Maze.insert (maze : Maze)
    (dir : String) (next : Maze) : Maze where
  raw := maze.raw.insert dir next.raw
  wf := RawMaze.insert_wf maze.raw maze.wf next.wf
```

Users of the `Maze` API may either check the description of the current maze or attempt to go in a direction to a new maze:

```lean
def Maze.description (maze : Maze) : String :=
  maze.raw.description

def Maze.go? (maze : Maze) (dir : String) : Option Maze :=
  match h : maze.raw.passages[dir]? with
  | none => none
  | some m' =>
    Maze.mk m' <| by
      let ⟨r, wf⟩ := maze
      let ⟨wfAll, _⟩ := wf
      apply wfAll dir
      apply h
```

=== Suitable Operators for Uniqueness

Care should be taken when working with data structures to ensure that as many references are unique as possible, which enables Lean to use destructive mutation behind the scenes while maintaining a pure functional interface. The map and set library provides operators that can be used to maintain uniqueness of references. In particular, when possible, operations such as `alter` or `modify` should be preferred over explicitly retrieving a value, modifying it, and reinserting it. These operations avoid creating a second reference to the value during modification.

Modifying Values in Maps

```lean
open Std
```

The function `addAlias` is used to track aliases of a string in some data set. One way to add an alias is to first look up the existing aliases, defaulting to the empty array, then insert the new alias, and finally save the resulting array in the map:

```lean
def addAlias (aliases : HashMap String (Array String))
    (key value : String) :
    HashMap String (Array String) :=
  let prior := aliases.getD key #[]
  aliases.insert key (prior.push value)
```

This implementation has poor performance characteristics. Because the map retains a reference to the prior values, the array must be copied rather than mutated. A better implementation explicitly erases the prior value from the map before modifying it:

```lean
def addAlias' (aliases : HashMap String (Array String))
    (key value : String) :
    HashMap String (Array String) :=
  let prior := aliases.getD key #[]
  let aliases := aliases.erase key
  aliases.insert key (prior.push value)
```

Using `HashMap.alter` is even better. It removes the need to explicitly delete and re-insert the value:

```lean
def addAlias'' (aliases : HashMap String (Array String))
    (key value : String) :
    HashMap String (Array String) :=
  aliases.alter key fun prior? =>
    some ((prior?.getD #[]).push value)
```

== Hash Maps <hashmap>

The declarations in this section should be imported using `import Std.HashMap`.

Hash maps.

This is a simple separate-chaining hash table. The data of the hash map consists of a cached size
and an array of buckets, where each bucket is a linked list of key-value pairs. The number of buckets
is always a power of two. The hash map doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash map is used linearly to
avoid expensive copies.

The hash map uses `==` (provided by the `BEq` typeclass) to compare keys and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

These hash maps contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.Data.HashMap.Raw` and
`Std.Data.HashMap.Raw.WF` unbundle the invariant from the hash map. When in doubt, prefer
`HashMap` over `HashMap.Raw`.

Dependent hash maps, in which keys may occur in their values' types, are available as
`Std.Data.DHashMap`.

=== Creation

Creates a new empty hash map. The optional parameter `capacity` can be supplied to presize the
map so that it can hold the given number of mappings without reallocating. It is also possible to
use the empty collection notations `∅` and `{}` to create an empty hash map with the default
capacity.

=== Properties

The number of mappings present in the hash map

Returns `true` if the hash map contains no mappings.

Note that if your `BEq` instance is not reflexive or your `Hashable` instance is not
lawful, then it is possible that this function returns `false` even though is not possible
to get anything out of the hash map.

Two hash maps are equivalent in the sense of `Equiv` iff
all the keys and values are equal.

```lean
Std.HashMap.Equiv.mk.{u, v}
```

Internal implementation detail of the hash map

Equivalence

The relation `HashMap.Equiv` can also be written with an infix operator, which is scoped to its namespace:

=== Queries

Returns `true` if there is a mapping for the given key. There is also a `Prop`-valued version
of this: `a ∈ m` is equivalent to `m.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` uses
`==` for comparisons, while for hash maps, both use `==`.

The notation `m[a]` or `m[a]'h` is preferred over calling this function directly.

Retrieves the mapping for the given key. Ensures that such a mapping exists by requiring a proof of
`a ∈ m`.

The notation `m[a]!` is preferred over calling this function directly.

Tries to retrieve the mapping for the given key, panicking if no such mapping is present.

The notation `m[a]?` is preferred over calling this function directly.

Tries to retrieve the mapping for the given key, returning `none` if no such mapping is present.

Tries to retrieve the mapping for the given key, returning `fallback` if no such mapping is present.

Retrieves the key from the mapping that matches `a`. Ensures that such a mapping exists by
requiring a proof of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `fallback`.
If a mapping exists the result is guaranteed to be pointer equal to the key in the map.

Returns a list of all keys present in the hash map in some order.

Returns an array of all keys present in the hash map in some order.

Returns a list of all values present in the hash map in some order.

Returns an array of all values present in the hash map in some order.

=== Modification

Modifies in place the value associated with a given key,
allowing creating new values and deleting values via an `Option` valued replacement function.

This function ensures that the value is used linearly.

Modifies in place the value associated with a given key.

This function ensures that the value is used linearly.

Checks whether a key is present in a map, and unconditionally inserts a value for the key.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Checks whether a key is present in a map and inserts a value for the key if it was not found.

If the returned `Bool` is `true`, then the returned map is unaltered. If the `Bool` is `false`, then
the returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `contains` followed by `insertIfNew`.

Removes the mapping for the given key if it exists.

Removes all mappings of the hash map for which the given function returns `false`.

Updates the values of the hash map by applying the given function to all mappings, keeping
only those mappings where the function returns `some` value.

Inserts the given mapping into the map. If there is already a mapping for the given key, then both
key and value will be replaced.

Note: this replacement behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insert` function on `HashSet` and `HashSet.Raw` behaves differently: it will return the set
unchanged if a matching key is already present.

If there is no mapping for the given key, inserts the given mapping into the map. Otherwise,
returns the map unaltered.

Checks whether a key is present in a map, returning the associated value, and inserts a value for
the key if it was not found.

If the returned value is `some v`, then the returned map is unaltered. If it is `none`, then the
returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `get?` followed by `insertIfNew`.

Inserts multiple mappings into the hash map by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the last occurrence takes precedence.

Note: this precedence behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insertMany` function on `HashSet` and `HashSet.Raw` behaves differently: it will prefer the first
appearance.

Inserts multiple keys with the value `()` into the hash map by iterating over the given collection
and calling `insertIfNew`. If the same key appears multiple times, the first occurrence takes
precedence.

This is mainly useful to implement `HashSet.insertMany`, so if you are considering using this,
`HashSet` or `HashSet.Raw` might be a better fit for you.

Partition a hash map into two hash map based on a predicate.

Computes the union of the given hash maps. If a key appears in both maps, the entry contained in
the second argument will appear in the result.

This function always merges the smaller map into the larger map, so the expected runtime is
`O(min(m₁.size, m₂.size))`.

=== Iteration

Returns a finite iterator over the entries of a hash map.
The iterator yields the elements of the map in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the entries of a hash map.
The iterator yields the elements of the map in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the entries of a hash map.
The iterator yields the elements of the map in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Updates the values of the hash map by applying the given function to all mappings.

Folds the given function over the mappings in the hash map in some order.

Monadically computes a value by folding the given function over the mappings in the hash
map in some order.

Support for the `for` loop construct in `do` blocks.

Carries out a monadic action on each mapping in the hash map in some order.

=== Conversion

Creates a hash map from a list of mappings. If the same key appears multiple times, the last
occurrence takes precedence.

Transforms the hash map into an array of mappings in some order.

Transforms the hash map into a list of mappings in some order.

Creates a hash map from an array of keys, associating the value `()` with each key.

This is mainly useful to implement `HashSet.ofArray`, so if you are considering using this,
`HashSet` or `HashSet.Raw` might be a better fit for you.

Creates a hash map from a list of keys, associating the value `()` with each key.

This is mainly useful to implement `HashSet.ofList`, so if you are considering using this,
`HashSet` or `HashSet.Raw` might be a better fit for you.

=== Unbundled Variants

Unbundled maps separate well-formedness proofs from data. This is primarily useful when defining #link(<raw-data>)[nested inductive types]. To use these variants, import the modules `Std.HashMap.Raw` and `Std.HashMap.RawLemmas`.

Hash maps without a bundled well-formedness invariant, suitable for use in nested
inductive types. The well-formedness invariant is called `Raw.WF`. When in doubt, prefer `HashMap`
over `HashMap.Raw`. Lemmas about the operations on `Std.Data.HashMap.Raw` are available in the
module `Std.Data.HashMap.RawLemmas`.

This is a simple separate-chaining hash table. The data of the hash map consists of a cached size
and an array of buckets, where each bucket is a linked list of key-value pairs. The number of buckets
is always a power of two. The hash map doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash map is used linearly to
avoid expensive copies.

The hash map uses `==` (provided by the `BEq` typeclass) to compare keys and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

Dependent hash maps, in which keys may occur in their values' types, are available as
`Std.Data.Raw.DHashMap`.

```lean
Std.HashMap.Raw.mk.{u, v}
```

Internal implementation detail of the hash map

Well-formedness predicate for hash maps. Users of `HashMap` will not need to interact with this.
Users of `HashMap.Raw` will need to provide proofs of `WF` to lemmas and should use lemmas
`WF.empty` and `WF.insert` (which are always named exactly like the operations they are about) to
show that map operations preserve well-formedness.

```lean
Std.HashMap.Raw.WF.mk.{u, v}
```

Internal implementation detail of the hash map

== Dependent Hash Maps <dhashmap>

The declarations in this section should be imported using `import Std.DHashMap`.

Dependent hash maps.

This is a simple separate-chaining hash table. The data of the hash map consists of a cached size
and an array of buckets, where each bucket is a linked list of key-value pairs. The number of buckets
is always a power of two. The hash map doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash map is used linearly to
avoid expensive copies.

The hash map uses `==` (provided by the `BEq` typeclass) to compare keys and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

These hash maps contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.DHashMap.Raw` and
`Std.DHashMap.Raw.WF` unbundle the invariant from the hash map. When in doubt, prefer
`DHashMap` over `DHashMap.Raw`.

For a variant that is more convenient for use in proofs because of extensionalities, see
`Std.ExtDHashMap` which is defined in the module `Std.Data.ExtDHashMap`.

=== Creation

Creates a new empty hash map. The optional parameter `capacity` can be supplied to presize the
map so that it can hold the given number of mappings without reallocating. It is also possible to
use the empty collection notations `∅` and `{}` to create an empty hash map with the default
capacity.

=== Properties

The number of mappings present in the hash map

Returns `true` if the hash map contains no mappings.

Note that if your `BEq` instance is not reflexive or your `Hashable` instance is not
lawful, then it is possible that this function returns `false` even though is not possible
to get anything out of the hash map.

Two hash maps are equivalent in the sense of `Equiv` iff
all the keys and values are equal.

```lean
Std.DHashMap.Equiv.mk.{u, v}
```

Internal implementation detail of the hash map

Equivalence

The relation `DHashMap.Equiv` can also be written with an infix operator, which is scoped to its namespace:

=== Queries

Returns `true` if there is a mapping for the given key. There is also a `Prop`-valued version
of this: `a ∈ m` is equivalent to `m.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` uses
`==` for comparisons, while for hash maps, both use `==`.

Retrieves the mapping for the given key. Ensures that such a mapping exists by requiring a proof
of `a ∈ m`.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, panicking if no such mapping is present.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `none` if no such mapping is present.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `fallback` if no such mapping is present.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Retrieves the key from the mapping that matches `a`. Ensures that such a mapping exists by
requiring a proof of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `fallback`.
If a mapping exists the result is guaranteed to be pointer equal to the key in the map.

Returns a list of all keys present in the hash map in some order.

Returns an array of all keys present in the hash map in some order.

Returns a list of all values present in the hash map in some order.

Returns an array of all values present in the hash map in some order.

=== Modification

Modifies in place the value associated with a given key,
allowing creating new values and deleting values via an `Option` valued replacement function.

This function ensures that the value is used linearly.

Modifies in place the value associated with a given key.

This function ensures that the value is used linearly.

Checks whether a key is present in a map, and unconditionally inserts a value for the key.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Checks whether a key is present in a map and inserts a value for the key if it was not found.

If the returned `Bool` is `true`, then the returned map is unaltered. If the `Bool` is `false`, then
the returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `contains` followed by `insertIfNew`.

Removes the mapping for the given key if it exists.

Removes all mappings of the hash map for which the given function returns `false`.

Updates the values of the hash map by applying the given function to all mappings, keeping
only those mappings where the function returns `some` value.

Inserts the given mapping into the map. If there is already a mapping for the given key, then both
key and value will be replaced.

Note: this replacement behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insert` function on `HashSet` and `HashSet.Raw` behaves differently: it will return the set
unchanged if a matching key is already present.

If there is no mapping for the given key, inserts the given mapping into the map. Otherwise,
returns the map unaltered.

Checks whether a key is present in a map, returning the associated value, and inserts a value for
the key if it was not found.

If the returned value is `some v`, then the returned map is unaltered. If it is `none`, then the
returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `get?` followed by `insertIfNew`.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Inserts multiple mappings into the hash map by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the last occurrence takes precedence.

Note: this precedence behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insertMany` function on `HashSet` and `HashSet.Raw` behaves differently: it will prefer the first
appearance.

Partition a hash map into two hash map based on a predicate.

Computes the union of the given hash maps. If a key appears in both maps, the entry contained in
the second argument will appear in the result.

This function always merges the smaller map into the larger map, so the expected runtime is
`O(min(m₁.size, m₂.size))`.

=== Iteration

Returns a finite iterator over the entries of a dependent hash map.
The iterator yields the elements of the map in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the keys of a dependent hash map.
The iterator yields the keys in order and then terminates.

The key and value types must live in the same universe.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the values of a hash map.
The iterator yields the values in order and then terminates.

The key and value types must live in the same universe.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Updates the values of the hash map by applying the given function to all mappings.

Folds the given function over the mappings in the hash map in some order.

Monadically computes a value by folding the given function over the mappings in the hash
map in some order.

Support for the `for` loop construct in `do` blocks.

Carries out a monadic action on each mapping in the hash map in some order.

=== Conversion

Creates a hash map from a list of mappings. If the same key appears multiple times, the last
occurrence takes precedence.

Transforms the hash map into an array of mappings in some order.

Transforms the hash map into a list of mappings in some order.

=== Unbundled Variants

Unbundled maps separate well-formedness proofs from data. This is primarily useful when defining #link(<raw-data>)[nested inductive types]. To use these variants, import the modules `Std.DHashMap.Raw` and `Std.DHashMap.RawLemmas`.

Dependent hash maps without a bundled well-formedness invariant, suitable for use in nested
inductive types. The well-formedness invariant is called `Raw.WF`. When in doubt, prefer `DHashMap`
over `DHashMap.Raw`. Lemmas about the operations on `Std.Data.DHashMap.Raw` are available in the
module `Std.Data.DHashMap.RawLemmas`.

The hash table is backed by an `Array`. Users should make sure that the hash map is used linearly to
avoid expensive copies.

This is a simple separate-chaining hash table. The data of the hash map consists of a cached size
and an array of buckets, where each bucket is a linked list of key-value pairs. The number of buckets
is always a power of two. The hash map doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash map uses `==` (provided by the `BEq` typeclass) to compare keys and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

```lean
Std.DHashMap.Raw.mk.{u, v}
```

The number of mappings present in the hash map

Internal implementation detail of the hash map

Well-formedness predicate for hash maps. Users of `DHashMap` will not need to interact with
this. Users of `DHashMap.Raw` will need to provide proofs of `WF` to lemmas and should use lemmas
like `WF.empty` and `WF.insert` (which are always named exactly like the operations they are about)
to show that map operations preserve well-formedness. The constructors of this type are internal
implementation details and should not be accessed by users.

```lean
Std.DHashMap.Raw.WF.wf.{u, v} {α : Type u} {β : α → Type v}
  [BEq α] [Hashable α] {m : Std.DHashMap.Raw α β} :
  0 < m.buckets.size →
    (∀ [EquivBEq α] [LawfulHashable α],
        Std.DHashMap.Internal.Raw.WFImp m) →
      m.WF
```

```lean
Std.DHashMap.Raw.WF.emptyWithCapacity₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α] {c : Nat} :
  (Std.DHashMap.Internal.Raw₀.emptyWithCapacity c).val.WF
```

```lean
Std.DHashMap.Raw.WF.insert₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} {b : β a} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.insert ⟨m, h⟩ a b).val.WF
```

```lean
Std.DHashMap.Raw.WF.containsThenInsert₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} {b : β a} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.containsThenInsert ⟨m, h⟩ a
            b).snd.val.WF
```

```lean
Std.DHashMap.Raw.WF.containsThenInsertIfNew₀.{u, v}
  {α : Type u} {β : α → Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} {b : β a} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.containsThenInsertIfNew
            ⟨m, h⟩ a b).snd.val.WF
```

```lean
Std.DHashMap.Raw.WF.erase₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} :
  m.WF → (Std.DHashMap.Internal.Raw₀.erase ⟨m, h⟩ a).val.WF
```

```lean
Std.DHashMap.Raw.WF.insertIfNew₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} {b : β a} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.insertIfNew ⟨m, h⟩ a
          b).val.WF
```

```lean
Std.DHashMap.Raw.WF.getThenInsertIfNew?₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α] [LawfulBEq α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} {b : β a} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.getThenInsertIfNew? ⟨m, h⟩ a
            b).snd.val.WF
```

```lean
Std.DHashMap.Raw.WF.filter₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {f : (a : α) → β a → Bool} :
  m.WF → (Std.DHashMap.Internal.Raw₀.filter f ⟨m, h⟩).val.WF
```

```lean
Std.DHashMap.Raw.WF.constGetThenInsertIfNew?₀.{u, v}
  {α : Type u} {β : Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α fun x => β}
  {h : 0 < m.buckets.size} {a : α} {b : β} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.Const.getThenInsertIfNew?
            ⟨m, h⟩ a b).snd.val.WF
```

```lean
Std.DHashMap.Raw.WF.modify₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α] [LawfulBEq α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} {f : β a → β a} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.modify ⟨m, h⟩ a f).val.WF
```

```lean
Std.DHashMap.Raw.WF.constModify₀.{u, v} {α : Type u}
  {β : Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α fun x => β}
  {h : 0 < m.buckets.size} {a : α} {f : β → β} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.Const.modify ⟨m, h⟩ a
          f).val.WF
```

```lean
Std.DHashMap.Raw.WF.alter₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α] [LawfulBEq α]
  {m : Std.DHashMap.Raw α β} {h : 0 < m.buckets.size}
  {a : α} {f : Option (β a) → Option (β a)} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.alter ⟨m, h⟩ a f).val.WF
```

```lean
Std.DHashMap.Raw.WF.constAlter₀.{u, v} {α : Type u}
  {β : Type v} [BEq α] [Hashable α]
  {m : Std.DHashMap.Raw α fun x => β}
  {h : 0 < m.buckets.size} {a : α}
  {f : Option β → Option β} :
  m.WF →
    (Std.DHashMap.Internal.Raw₀.Const.alter ⟨m, h⟩ a
          f).val.WF
```

```lean
Std.DHashMap.Raw.WF.inter₀.{u, v} {α : Type u}
  {β : α → Type v} [BEq α] [Hashable α]
  {m₁ m₂ : Std.DHashMap.Raw α β} {h₁ : 0 < m₁.buckets.size}
  {h₂ : 0 < m₂.buckets.size} :
  m₁.WF →
    m₂.WF →
      (Std.DHashMap.Internal.Raw₀.inter ⟨m₁, h₁⟩
            ⟨m₂, h₂⟩).val.WF
```

== Extensional Hash Maps <exthashmap>

The declarations in this section should be imported using `import Std.ExtHashMap`.

Hash maps.

This is a simple separate-chaining hash table. The data of the hash map consists of a cached size
and an array of buckets, where each bucket is a linked list of key-value pairs. The number of buckets
is always a power of two. The hash map doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash map is used linearly to
avoid expensive copies.

The hash map uses `==` (provided by the `BEq` typeclass) to compare keys and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

In contrast to regular hash maps, `Std.ExtHashMap` offers several extensionality lemmas
and therefore has more lemmas about equality of hash maps. This however also makes it lose the
ability to iterate freely over hash maps.

These hash maps contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.HashMap.Raw` and
`Std.HashMap.Raw.WF` unbundle the invariant from the hash map. When in doubt, prefer
`HashMap` or `ExtHashMap` over `HashMap.Raw`.

Dependent hash maps, in which keys may occur in their values' types, are available as
`Std.ExtDHashMap` in the module `Std.Data.ExtDHashMap`.

=== Creation

Creates a new empty hash map. The optional parameter `capacity` can be supplied to presize the
map so that it can hold the given number of mappings without reallocating. It is also possible to
use the empty collection notations `∅` and `{}` to create an empty hash map with the default
capacity.

=== Properties

The number of mappings present in the hash map

Returns `true` if the hash map contains no mappings.

Note that if your `BEq` instance is not reflexive or your `Hashable` instance is not
lawful, then it is possible that this function returns `false` even though is not possible
to get anything out of the hash map.

=== Queries

Returns `true` if there is a mapping for the given key. There is also a `Prop`-valued version
of this: `a ∈ m` is equivalent to `m.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` uses
`==` for comparisons, while for hash maps, both use `==`.

The notation `m[a]` or `m[a]'h` is preferred over calling this function directly.

Retrieves the mapping for the given key. Ensures that such a mapping exists by requiring a proof of
`a ∈ m`.

The notation `m[a]!` is preferred over calling this function directly.

Tries to retrieve the mapping for the given key, panicking if no such mapping is present.

The notation `m[a]?` is preferred over calling this function directly.

Tries to retrieve the mapping for the given key, returning `none` if no such mapping is present.

Tries to retrieve the mapping for the given key, returning `fallback` if no such mapping is present.

Retrieves the key from the mapping that matches `a`. Ensures that such a mapping exists by
requiring a proof of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `fallback`.
If a mapping exists the result is guaranteed to be pointer equal to the key in the map.

=== Modification

Modifies in place the value associated with a given key,
allowing creating new values and deleting values via an `Option` valued replacement function.

This function ensures that the value is used linearly.

Modifies in place the value associated with a given key.

This function ensures that the value is used linearly.

Checks whether a key is present in a map, and unconditionally inserts a value for the key.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Checks whether a key is present in a map and inserts a value for the key if it was not found.

If the returned `Bool` is `true`, then the returned map is unaltered. If the `Bool` is `false`, then
the returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `contains` followed by `insertIfNew`.

Removes the mapping for the given key if it exists.

Removes all mappings of the hash map for which the given function returns `false`.

Updates the values of the hash map by applying the given function to all mappings, keeping
only those mappings where the function returns `some` value.

Inserts the given mapping into the map. If there is already a mapping for the given key, then both
key and value will be replaced.

Note: this replacement behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insert` function on `HashSet` and `HashSet.Raw` behaves differently: it will return the set
unchanged if a matching key is already present.

If there is no mapping for the given key, inserts the given mapping into the map. Otherwise,
returns the map unaltered.

Checks whether a key is present in a map, returning the associated value, and inserts a value for
the key if it was not found.

If the returned value is `some v`, then the returned map is unaltered. If it is `none`, then the
returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `get?` followed by `insertIfNew`.

Inserts multiple mappings into the hash map by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the last occurrence takes precedence.

Note: this precedence behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insertMany` function on `HashSet` and `HashSet.Raw` behaves differently: it will prefer the first
appearance.

Inserts multiple keys with the value `()` into the hash map by iterating over the given collection
and calling `insertIfNew`. If the same key appears multiple times, the first occurrence takes
precedence.

This is mainly useful to implement `HashSet.insertMany`, so if you are considering using this,
`HashSet` or `HashSet.Raw` might be a better fit for you.

=== Iteration

Updates the values of the hash map by applying the given function to all mappings.

=== Conversion

Creates a hash map from a list of mappings. If the same key appears multiple times, the last
occurrence takes precedence.

Creates a hash map from an array of keys, associating the value `()` with each key.

This is mainly useful to implement `HashSet.ofArray`, so if you are considering using this,
`HashSet` or `HashSet.Raw` might be a better fit for you.

Creates a hash map from a list of keys, associating the value `()` with each key.

This is mainly useful to implement `HashSet.ofList`, so if you are considering using this,
`HashSet` or `HashSet.Raw` might be a better fit for you.

== Extensional Dependent Hash Maps <extdhashmap>

The declarations in this section should be imported using `import Std.ExtDHashMap`.

Extensional dependent hash maps.

This is a simple separate-chaining hash table. The data of the hash map consists of a cached size
and an array of buckets, where each bucket is a linked list of key-value pairs. The number of buckets
is always a power of two. The hash map doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash map is used linearly to
avoid expensive copies.

The hash map uses `==` (provided by the `BEq` typeclass) to compare keys and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
must be an equivalence relation and `a == b` must imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

In contrast to regular dependent hash maps, `Std.ExtDHashMap` offers several extensionality lemmas
and therefore has more lemmas about equality of hash maps. This however also makes it lose the
ability to iterate freely over the hash map.

These hash maps contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.DHashMap.Raw` and
`Std.DHashMap.Raw.WF` unbundle the invariant from the hash map. When in doubt, prefer
`DHashMap` over `DHashMap.Raw`.

=== Creation

Creates a new empty hash map. The optional parameter `capacity` can be supplied to presize the
map so that it can hold the given number of mappings without reallocating. It is also possible to
use the empty collection notations `∅` and `{}` to create an empty hash map with the default
capacity.

=== Properties

The number of mappings present in the hash map

Returns `true` if the hash map contains no mappings.

Note that if your `BEq` instance is not reflexive or your `Hashable` instance is not
lawful, then it is possible that this function returns `false` even though is not possible
to get anything out of the hash map.

=== Queries

Returns `true` if there is a mapping for the given key. There is also a `Prop`-valued version
of this: `a ∈ m` is equivalent to `m.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` uses
`==` for comparisons, while for hash maps, both use `==`.

Retrieves the mapping for the given key. Ensures that such a mapping exists by requiring a proof
of `a ∈ m`.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, panicking if no such mapping is present.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `none` if no such mapping is present.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `fallback` if no such mapping is present.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Retrieves the key from the mapping that matches `a`. Ensures that such a mapping exists by
requiring a proof of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `fallback`.
If a mapping exists the result is guaranteed to be pointer equal to the key in the map.

=== Modification

Modifies in place the value associated with a given key,
allowing creating new values and deleting values via an `Option` valued replacement function.

This function ensures that the value is used linearly.

Modifies in place the value associated with a given key.

This function ensures that the value is used linearly.

Checks whether a key is present in a map, and unconditionally inserts a value for the key.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Checks whether a key is present in a map and inserts a value for the key if it was not found.

If the returned `Bool` is `true`, then the returned map is unaltered. If the `Bool` is `false`, then
the returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `contains` followed by `insertIfNew`.

Removes the mapping for the given key if it exists.

Removes all mappings of the hash map for which the given function returns `false`.

Updates the values of the hash map by applying the given function to all mappings, keeping
only those mappings where the function returns `some` value.

Inserts the given mapping into the map. If there is already a mapping for the given key, then both
key and value will be replaced.

Note: this replacement behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insert` function on `HashSet` and `HashSet.Raw` behaves differently: it will return the set
unchanged if a matching key is already present.

If there is no mapping for the given key, inserts the given mapping into the map. Otherwise,
returns the map unaltered.

Checks whether a key is present in a map, returning the associated value, and inserts a value for
the key if it was not found.

If the returned value is `some v`, then the returned map is unaltered. If it is `none`, then the
returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `get?` followed by `insertIfNew`.

Uses the `LawfulBEq` instance to cast the retrieved value to the correct type.

Inserts multiple mappings into the hash map by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the last occurrence takes precedence.

Note: this precedence behavior is true for `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw`.
The `insertMany` function on `HashSet` and `HashSet.Raw` behaves differently: it will prefer the first
appearance.

=== Iteration

Updates the values of the hash map by applying the given function to all mappings.

=== Conversion

Creates a hash map from a list of mappings. If the same key appears multiple times, the last
occurrence takes precedence.

== Hash Sets <hashset>

Hash sets.

This is a simple separate-chaining hash table. The data of the hash set consists of a cached size
and an array of buckets, where each bucket is a linked list of keys. The number of buckets
is always a power of two. The hash set doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash set is used linearly to
avoid expensive copies.

The hash set uses `==` (provided by the `BEq` typeclass) to compare elements and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

These hash sets contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.Data.HashSet.Raw` and
`Std.Data.HashSet.Raw.WF` unbundle the invariant from the hash set. When in doubt, prefer
`HashSet` over `HashSet.Raw`.

```lean
Std.HashSet.mk.{u}
```

Internal implementation detail of the hash set.

=== Creation

Creates a new empty hash set. The optional parameter `capacity` can be supplied to presize the
set so that it can hold the given number of elements without reallocating. It is also possible to
use the empty collection notations `∅` and `{}` to create an empty hash set with the default
capacity.

=== Properties

Returns `true` if the hash set contains no elements.

Note that if your `BEq` instance is not reflexive or your `Hashable` instance is not
lawful, then it is possible that this function returns `false` even though `m.contains a = false`
for all `a`.

The number of elements present in the set

Two hash sets are equivalent in the sense of `Equiv` iff all their values are equal.

```lean
Std.HashSet.Equiv.mk.{u}
```

Internal implementation detail of the hash map

Equivalence

The relation `HashSet.Equiv` can also be written with an infix operator, which is scoped to its namespace:

=== Queries

Returns `true` if the given key is present in the set. There is also a `Prop`-valued version of
this: `a ∈ m` is equivalent to `m.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` use
`==` for comparisons, while for hash sets, both use `==`.

Retrieves the key from the set that matches `a`. Ensures that such a key exists by requiring a proof
of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise `fallback`.
If they key is contained the result is guaranteed to be pointer equal to the key in the set.

=== Modification

Inserts the given element into the set. If the hash set already contains an element that is
equal (with regard to `==`) to the given element, then the hash set is returned unchanged.

Note: this non-replacement behavior is true for `HashSet` and `HashSet.Raw`.
The `insert` function on `HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw` behaves
differently: it will overwrite an existing mapping.

Inserts multiple mappings into the hash set by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the first occurrence takes precedence.

Note: this precedence behavior is true for `HashSet` and `HashSet.Raw`. The `insertMany` function on
`HashMap`, `DHashMap`, `HashMap.Raw` and `DHashMap.Raw` behaves differently: it will prefer the last
appearance.

Removes the element if it exists.

Removes all elements from the hash set for which the given function returns `false`.

Checks whether an element is present in a set and inserts the element if it was not found.
If the hash set already contains an element that is equal (with regard to `==`) to the given
element, then the hash set is returned unchanged.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Partition a hashset into two hashsets based on a predicate.

Computes the union of the given hash sets.

This function always merges the smaller set into the larger set, so the expected runtime is
`O(min(m₁.size, m₂.size))`.

=== Iteration

Returns a finite iterator over the elements of a hash set.
The iterator yields the elements of the set in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Check if all elements satisfy the predicate, short-circuiting if a predicate fails.

Check if any element satisfies the predicate, short-circuiting if a predicate succeeds.

Folds the given function over the elements of the hash set in some order.

Monadically computes a value by folding the given function over the elements in the hash set in some
order.

Support for the `for` loop construct in `do` blocks.

Carries out a monadic action on each element in the hash set in some order.

=== Conversion

Creates a hash set from a list of elements. Note that unlike repeatedly calling `insert`, if the
collection contains multiple elements that are equal (with regard to `==`), then the last element
in the collection will be present in the returned hash set.

Transforms the hash set into a list of elements in some order.

Creates a hash set from an array of elements. Note that unlike repeatedly calling `insert`, if the
collection contains multiple elements that are equal (with regard to `==`), then the last element
in the collection will be present in the returned hash set.

Transforms the hash set into an array of elements in some order.

=== Unbundled Variants

Unbundled maps separate well-formedness proofs from data. This is primarily useful when defining #link(<raw-data>)[nested inductive types]. To use these variants, import the modules `Std.HashSet.Raw` and `Std.HashSet.RawLemmas`.

Hash sets without a bundled well-formedness invariant, suitable for use in nested
inductive types. The well-formedness invariant is called `Raw.WF`. When in doubt, prefer `HashSet`
over `HashSet.Raw`. Lemmas about the operations on `Std.Data.HashSet.Raw` are available in the
module `Std.Data.HashSet.RawLemmas`.

This is a simple separate-chaining hash table. The data of the hash set consists of a cached size
and an array of buckets, where each bucket is a linked list of keys. The number of buckets
is always a power of two. The hash set doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash set is used linearly to
avoid expensive copies.

The hash set uses `==` (provided by the `BEq` typeclass) to compare elements and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

```lean
Std.HashSet.Raw.mk.{u}
```

Internal implementation detail of the hash set.

Well-formedness predicate for hash sets. Users of `HashSet` will not need to interact with this.
Users of `HashSet.Raw` will need to provide proofs of `WF` to lemmas and should use lemmas like
`WF.empty` and `WF.insert` (which are always named exactly like the operations they are about) to
show that set operations preserve well-formedness.

```lean
Std.HashSet.Raw.WF.mk.{u}
```

Internal implementation detail of the hash set

== Extensional Hash Sets <exthashset>

Hash sets.

This is a simple separate-chaining hash table. The data of the hash set consists of a cached size
and an array of buckets, where each bucket is a linked list of keys. The number of buckets
is always a power of two. The hash set doubles its size upon inserting an element such that the
number of elements is more than 75% of the number of buckets.

The hash table is backed by an `Array`. Users should make sure that the hash set is used linearly to
avoid expensive copies.

The hash set uses `==` (provided by the `BEq` typeclass) to compare elements and `hash` (provided by
the `Hashable` typeclass) to hash them. To ensure that the operations behave as expected, `==`
should be an equivalence relation and `a == b` should imply `hash a = hash b` (see also the
`EquivBEq` and `LawfulHashable` typeclasses). Both of these conditions are automatic if the BEq
instance is lawful, i.e., if `a == b` implies `a = b`.

In contrast to regular hash sets, `Std.ExtHashSet` offers several extensionality lemmas
and therefore has more lemmas about equality of hash maps. This however also makes it lose the
ability to iterate freely over hash sets.

These hash sets contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.HashSet.Raw` and
`Std.HashSet.Raw.WF` unbundle the invariant from the hash set. When in doubt, prefer
`HashSet` or `ExtHashSet` over `HashSet.Raw`.

```lean
Std.ExtHashSet.mk.{u}
```

Internal implementation detail of the hash set.

=== Creation

Creates a new empty hash set. The optional parameter `capacity` can be supplied to presize the
set so that it can hold the given number of elements without reallocating. It is also possible to
use the empty collection notations `∅` and `{}` to create an empty hash set with the default
capacity.

=== Properties

Returns `true` if the hash set contains no elements.

Note that if your `BEq` instance is not reflexive or your `Hashable` instance is not
lawful, then it is possible that this function returns `false` even though `m.contains a = false`
for all `a`.

The number of elements present in the set

=== Queries

Returns `true` if the given key is present in the set. There is also a `Prop`-valued version of
this: `a ∈ m` is equivalent to `m.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` use
`==` for comparisons, while for hash sets, both use `==`.

Retrieves the key from the set that matches `a`. Ensures that such a key exists by requiring a proof
of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise `fallback`.
If they key is contained the result is guaranteed to be pointer equal to the key in the set.

=== Modification

Inserts the given element into the set. If the hash set already contains an element that is
equal (with regard to `==`) to the given element, then the hash set is returned unchanged.

Note: this non-replacement behavior is true for `ExtHashSet` and `ExtHashSet.Raw`.
The `insert` function on `ExtHashMap`, `DExtHashMap`, `ExtHashMap.Raw` and `DExtHashMap.Raw` behaves
differently: it will overwrite an existing mapping.

Inserts multiple mappings into the hash set by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the first occurrence takes precedence.

Note: this precedence behavior is true for `ExtHashSet` and `ExtHashSet.Raw`. The `insertMany` function on
`ExtHashMap`, `DExtHashMap`, `ExtHashMap.Raw` and `DExtHashMap.Raw` behaves differently: it will prefer the last
appearance.

Removes the element if it exists.

Removes all elements from the hash set for which the given function returns `false`.

Checks whether an element is present in a set and inserts the element if it was not found.
If the hash set already contains an element that is equal (with regard to `==`) to the given
element, then the hash set is returned unchanged.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

=== Conversion

Creates a hash set from a list of elements. Note that unlike repeatedly calling `insert`, if the
collection contains multiple elements that are equal (with regard to `==`), then the last element
in the collection will be present in the returned hash set.

Creates a hash set from an array of elements. Note that unlike repeatedly calling `insert`, if the
collection contains multiple elements that are equal (with regard to `==`), then the last element
in the collection will be present in the returned hash set.

== Tree-Based Maps <treemap>

The declarations in this section should be imported using `import Std.TreeMap`.

Tree maps.

A tree map stores an assignment of keys to values. It depends on a comparator function that
defines an ordering on the keys and provides efficient order-dependent queries, such as retrieval
of the minimum or maximum.

To ensure that the operations behave as expected, the comparator function `cmp` should satisfy
certain laws that ensure a consistent ordering:

- If `a` is less than (or equal) to `b`, then `b` is greater than (or equal) to `a`
  and vice versa (see the `OrientedCmp` typeclass).
- If `a` is less than or equal to `b` and `b` is, in turn, less than or equal to `c`, then `a`
  is less than or equal to `c` (see the `TransCmp` typeclass).

Keys for which `cmp a b = Ordering.eq` are considered the same, i.e., there can be only one entry
with key either `a` or `b` in a tree map. Looking up either `a` or `b` always yields the same entry,
if any is present.

To avoid expensive copies, users should make sure that the tree map is used linearly.

Internally, the tree maps are represented as size-bounded trees, a type of self-balancing binary
search tree with efficient order statistic lookups.

For use in proofs, the type `Std.ExtTreeMap` of extensional tree maps should be preferred. This
type comes with several extensionality lemmas and provides the same functions but requires a
`TransCmp` instance to work with.

These tree maps contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.TreeMap.Raw` and
`Std.TreeMap.Raw.WF` unbundle the invariant from the tree map. When in doubt, prefer
`TreeMap` over `TreeMap.Raw`.

=== Creation

Creates a new empty tree map. It is also possible and recommended to
use the empty collection notations `∅` and `{}` to create an empty tree map. `simp` replaces
`empty` with `∅`.

=== Properties

Returns the number of mappings present in the map.

Returns `true` if the tree map contains no mappings.

=== Queries

Returns `true` if there is a mapping for the given key `a` or a key that is equal to `a` according
to the comparator `cmp`. There is also a `Prop`-valued version
of this: `a ∈ t` is equivalent to `t.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` uses
`==` for equality checks, while for tree maps, both use the given comparator `cmp`.

Given a proof that a mapping for the given key is present, retrieves the mapping for the given key.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, panicking if no such mapping is present.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `none` if no such mapping is present.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `fallback` if no such mapping is present.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Retrieves the key from the mapping that matches `a`. Ensures that such a mapping exists by
requiring a proof of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `fallback`.
If a mapping exists the result is guaranteed to be pointer equal to the key in the map.

Returns a list of all keys present in the tree map in ascending  order.

Returns an array of all keys present in the tree map in ascending  order.

Returns a list of all values present in the tree map in ascending  order.

Returns an array of all values present in the tree map in ascending  order.

==== Ordering-Based Queries

Returns the key-value pair with the `n`-th smallest key.

Returns the key-value pair with the `n`-th smallest key, or panics if `n` is at least `t.size`.

Returns the key-value pair with the `n`-th smallest key, or `none` if `n` is at least `t.size`.

Returns the key-value pair with the `n`-th smallest key, or `fallback` if `n` is at least `t.size`.

Given a proof that such a mapping exists, retrieves the key-value pair with the smallest key that is
greater than or equal to the given key.

Tries to retrieve the key-value pair with the smallest key that is greater than or equal to the
given key, panicking if no such pair exists.

Tries to retrieve the key-value pair with the smallest key that is greater than or equal to the
given key, returning `none` if no such pair exists.

Tries to retrieve the key-value pair with the smallest key that is greater than or equal to the
given key, returning `fallback` if no such pair exists.

Given a proof that such a mapping exists, retrieves the key-value pair with the smallest key that is
greater than the given key.

Tries to retrieve the key-value pair with the smallest key that is greater than the given key,
panicking if no such pair exists.

Tries to retrieve the key-value pair with the smallest key that is greater than the given key,
returning `none` if no such pair exists.

Tries to retrieve the key-value pair with the smallest key that is greater than the given key,
returning `fallback` if no such pair exists.

Given a proof that such a mapping exists, retrieves the key-value pair with the largest key that is
less than or equal to the given key.

Tries to retrieve the key-value pair with the largest key that is less than or equal to the
given key, panicking if no such pair exists.

Tries to retrieve the key-value pair with the largest key that is less than or equal to the
given key, returning `none` if no such pair exists.

Tries to retrieve the key-value pair with the largest key that is less than or equal to the
given key, returning `fallback` if no such pair exists.

Given a proof that such a mapping exists, retrieves the key-value pair with the largest key that is
less than the given key.

Tries to retrieve the key-value pair with the largest key that is less than the given key,
panicking if no such pair exists.

Tries to retrieve the key-value pair with the largest key that is less than the given key,
returning `none` if no such pair exists.

Tries to retrieve the key-value pair with the largest key that is less than the given key,
returning `fallback` if no such pair exists.

Given a proof that such a mapping exists, retrieves the smallest key that is
greater than or equal to the given key.

Tries to retrieve the smallest key that is greater than or equal to the
given key, panicking if no such key exists.

Tries to retrieve the smallest key that is greater than or equal to the
given key, returning `none` if no such key exists.

Tries to retrieve the smallest key that is greater than or equal to the
given key, returning `fallback` if no such key exists.

Given a proof that such a mapping exists, retrieves the smallest key that is
greater than the given key.

Tries to retrieve the smallest key that is greater than the given key,
panicking if no such key exists.

Tries to retrieve the smallest key that is greater than the given key,
returning `none` if no such key exists.

Tries to retrieve the smallest key that is greater than the given key,
returning `fallback` if no such key exists.

Given a proof that such a mapping exists, retrieves the largest key that is
less than or equal to the given key.

Tries to retrieve the largest key that is less than or equal to the
given key, panicking if no such key exists.

Tries to retrieve the largest key that is less than or equal to the
given key, returning `none` if no such key exists.

Tries to retrieve the largest key that is less than or equal to the
given key, returning `fallback` if no such key exists.

Given a proof that such a mapping exists, retrieves the largest key that is
less than the given key.

Tries to retrieve the largest key that is less than the given key,
panicking if no such key exists.

Tries to retrieve the largest key that is less than the given key,
returning `none` if no such key exists.

Tries to retrieve the largest key that is less than the given key,
returning `fallback` if no such key exists.

Returns the `n`-th smallest key.

Returns the `n`-th smallest key, or panics if `n` is at least `t.size`.

Returns the `n`-th smallest key, or `none` if `n` is at least `t.size`.

Returns the `n`-th smallest key, or `fallback` if `n` is at least `t.size`.

Given a proof that the tree map is not empty, retrieves the key-value pair with the smallest key.

Tries to retrieve the key-value pair with the smallest key in the tree map, panicking if the map is
empty.

Tries to retrieve the key-value pair with the smallest key in the tree map, returning `none` if the
map is empty.

Tries to retrieve the key-value pair with the smallest key in the tree map, returning `fallback` if
the tree map is empty.

Given a proof that the tree map is not empty, retrieves the smallest key.

Tries to retrieve the smallest key in the tree map, panicking if the map is empty.

Tries to retrieve the smallest key in the tree map, returning `none` if the map is empty.

Tries to retrieve the smallest key in the tree map, returning `fallback` if the tree map is empty.

Given a proof that the tree map is not empty, retrieves the key-value pair with the largest key.

Tries to retrieve the key-value pair with the largest key in the tree map, panicking if the map is
empty.

Tries to retrieve the key-value pair with the largest key in the tree map, returning `none` if the
map is empty.

Tries to retrieve the key-value pair with the largest key in the tree map, returning `fallback` if
the tree map is empty.

Given a proof that the tree map is not empty, retrieves the largest key.

Tries to retrieve the largest key in the tree map, panicking if the map is empty.

Tries to retrieve the largest key in the tree map, returning `none` if the map is empty.

Tries to retrieve the largest key in the tree map, returning `fallback` if the tree map is empty.

=== Modification

Modifies in place the value associated with a given key,
allowing creating new values and deleting values via an `Option` valued replacement function.

This function ensures that the value is used linearly.

Modifies in place the value associated with a given key.

This function ensures that the value is used linearly.

Checks whether a key is present in a map and unconditionally inserts a value for the key.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Checks whether a key is present in a map and inserts a value for the key if it was not found.
If the returned `Bool` is `true`, then the returned map is unaltered. If the `Bool` is `false`,
then the returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `contains` followed by `insertIfNew`.

Removes the mapping for the given key if it exists.

Erases multiple mappings from the tree map by iterating over the given collection and calling
`erase`.

Removes all mappings of the map for which the given function returns `false`.

Updates the values of the map by applying the given function to all mappings, keeping
only those mappings where the function returns `some` value.

Inserts the given mapping into the map. If there is already a mapping for the given key, then both
key and value will be replaced.

If there is no mapping for the given key, inserts the given mapping into the map. Otherwise,
returns the map unaltered.

Checks whether a key is present in a map, returning the associated value, and inserts a value for
the key if it was not found.

If the returned value is `some v`, then the returned map is unaltered. If it is `none`, then the
returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `get?` followed by `insertIfNew`.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Inserts multiple mappings into the tree map by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the last occurrence takes precedence.

Note: this precedence behavior is true for `TreeMap`, `DTreeMap`, `TreeMap.Raw` and `DTreeMap.Raw`.
The `insertMany` function on `TreeSet` and `TreeSet.Raw` behaves differently: it will prefer the first
appearance.

Inserts multiple elements into the tree map by iterating over the given collection and calling
`insertIfNew`. If the same key appears multiple times, the first occurrence takes precedence.

Returns a map that contains all mappings of `t₁` and `t₂`. In case that both maps contain the
same key `k` with respect to `cmp`, the provided function is used to determine the new value from
the respective values in `t₁` and `t₂`.

This function ensures that `t₁` is used linearly. It also uses the individual values in `t₁`
linearly if the merge function uses the second argument (i.e. the first of type `β a`) linearly.
Hence, as long as `t₁` is unshared, the performance characteristics follow the following imperative
description: Iterate over all mappings in `t₂`, inserting them into `t₁` if `t₁` does not contain a
conflicting mapping yet. If `t₁` does contain a conflicting mapping, use the given merge function to
merge the mapping in `t₂` into the mapping in `t₁`. Then return `t₁`.

Hence, the runtime of this method scales logarithmically in the size of `t₁` and linearly in the size of
`t₂` as long as `t₁` is unshared.

Partitions a tree map into two tree maps based on a predicate.

=== Iteration

Returns a finite iterator over the entries of a tree map.
The iterator yields the elements of the map in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the keys of a tree map.
The iterator yields the keys in order and then terminates.

The key and value types must live in the same universe.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the values of a tree map.
The iterator yields the values in order and then terminates.

The key and value types must live in the same universe.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Updates the values of the map by applying the given function to all mappings.

Check if all elements satisfy the predicate, short-circuiting if a predicate fails.

Check if any element satisfies the predicate, short-circuiting if a predicate fails.

Folds the given function over the mappings in the map in ascending order.

Folds the given monadic function over the mappings in the map in ascending order.

Folds the given function over the mappings in the map in descending order.

Folds the given monadic function over the mappings in the map in descending order.

Support for the `for` loop construct in `do` blocks. Iteration happens in ascending order.

Carries out a monadic action on each mapping in the tree map in ascending order.

=== Conversion

Transforms a list of mappings into a tree map.

Transforms the tree map into a list of mappings in ascending order.

Transforms a list of mappings into a tree map.

Transforms the tree map into a list of mappings in ascending order.

Transforms an array of keys into a tree map.

Transforms a list of keys into a tree map.

==== Unbundled Variants

Unbundled maps separate well-formedness proofs from data. This is primarily useful when defining #link(<raw-data>)[nested inductive types]. To use these variants, import the module `Std.TreeMap.Raw`.

Tree maps without a bundled well-formedness invariant, suitable for use in nested
inductive types. The well-formedness invariant is called `Raw.WF`. When in doubt, prefer `TreeMap`
over `TreeMap.Raw`. Lemmas about the operations on `Std.TreeMap.Raw` are available in the
module `Std.Data.TreeMap.Raw.Lemmas`.

A tree map stores an assignment of keys to values. It depends on a comparator function that
defines an ordering on the keys and provides efficient order-dependent queries, such as retrieval
of the minimum or maximum.

To ensure that the operations behave as expected, the comparator function `cmp` should satisfy
certain laws that ensure a consistent ordering:

- If `a` is less than (or equal) to `b`, then `b` is greater than (or equal) to `a`
  and vice versa (see the `OrientedCmp` typeclass).
- If `a` is less than or equal to `b` and `b` is, in turn, less than or equal to `c`, then `a`
  is less than or equal to `c` (see the `TransCmp` typeclass).

Keys for which `cmp a b = Ordering.eq` are considered the same, i.e., there can be only one entry
with key either `a` or `b` in a tree map. Looking up either `a` or `b` always yields the same entry,
if any is present.

To avoid expensive copies, users should make sure that the tree map is used linearly.

Internally, the tree maps are represented as size-bounded trees, a type of self-balancing binary
search tree with efficient order statistic lookups.

```lean
Std.TreeMap.Raw.mk.{u, v}
```

Internal implementation detail of the tree map.

Well-formedness predicate for tree maps. Users of `TreeMap` will not need to interact with
this. Users of `TreeMap.Raw` will need to provide proofs of `WF` to lemmas and should use lemmas
like `WF.empty` and `WF.insert` (which are always named exactly like the operations they are about)
to show that map operations preserve well-formedness. The constructors of this type are internal
implementation details and should not be accessed by users.

```lean
Std.TreeMap.Raw.WF.mk.{u, v}
```

Internal implementation detail of the tree map.

== Dependent Tree-Based Maps <dtreemap>

The declarations in this section should be imported using `import Std.DTreeMap`.

Dependent tree maps.

A tree map stores an assignment of keys to values. It depends on a comparator function that
defines an ordering on the keys and provides efficient order-dependent queries, such as retrieval
of the minimum or maximum.

To ensure that the operations behave as expected, the comparator function `cmp` should satisfy
certain laws that ensure a consistent ordering:

- If `a` is less than (or equal) to `b`, then `b` is greater than (or equal) to `a`
  and vice versa (see the `OrientedCmp` typeclass).
- If `a` is less than or equal to `b` and `b` is, in turn, less than or equal to `c`, then `a`
  is less than or equal to `c` (see the `TransCmp` typeclass).

Keys for which `cmp a b = Ordering.eq` are considered the same, i.e., there can be only one entry
with key either `a` or `b` in a tree map. Looking up either `a` or `b` always yields the same entry,
if any is present. The `get` operations of the _dependent_ tree map additionally require a
`LawfulEqCmp` instance to ensure that `cmp a b = .eq` always implies `a = b`, so that their
respective value types are equal.

To avoid expensive copies, users should make sure that the tree map is used linearly.

Internally, the tree maps are represented as size-bounded trees, a type of self-balancing binary
search tree with efficient order statistic lookups.

For use in proofs, the type `Std.ExtDTreeMap` of extensional dependent tree maps should be
preferred. This type comes with several extensionality lemmas and provides the same functions but
requires a `TransCmp` instance to work with.

These tree maps contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.DTreeMap.Raw` and
`Std.DTreeMap.Raw.WF` unbundle the invariant from the tree map. When in doubt, prefer
`DTreeMap` over `DTreeMap.Raw`.

=== Creation

Creates a new empty tree map. It is also possible and recommended to
use the empty collection notations `∅` and `{}` to create an empty tree map. `simp` replaces
`empty` with `∅`.

=== Properties

Returns the number of mappings present in the map.

Returns `true` if the tree map contains no mappings.

=== Queries

Returns `true` if there is a mapping for the given key `a` or a key that is equal to `a` according
to the comparator `cmp`. There is also a `Prop`-valued version
of this: `a ∈ t` is equivalent to `t.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` uses
`==` for equality checks, while for tree maps, both use the given comparator `cmp`.

Given a proof that a mapping for the given key is present, retrieves the mapping for the given key.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, panicking if no such mapping is present.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `none` if no such mapping is present.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Tries to retrieve the mapping for the given key, returning `fallback` if no such mapping is present.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Retrieves the key from the mapping that matches `a`. Ensures that such a mapping exists by
requiring a proof of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the map.

Checks if a mapping for the given key exists and returns the key if it does, otherwise `fallback`.
If a mapping exists the result is guaranteed to be pointer equal to the key in the map.

Returns a list of all keys present in the tree map in ascending  order.

Returns an array of all keys present in the tree map in ascending  order.

Returns a list of all values present in the tree map in ascending  order.

Returns an array of all values present in the tree map in ascending  order.

=== Modification

Modifies in place the value associated with a given key,
allowing creating new values and deleting values via an `Option` valued replacement function.

This function ensures that the value is used linearly.

Modifies in place the value associated with a given key.

This function ensures that the value is used linearly.

Checks whether a key is present in a map and unconditionally inserts a value for the key.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Checks whether a key is present in a map and inserts a value for the key if it was not found.
If the returned `Bool` is `true`, then the returned map is unaltered. If the `Bool` is `false`,
then the returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `contains` followed by `insertIfNew`.

Removes the mapping for the given key if it exists.

Removes all mappings of the map for which the given function returns `false`.

Updates the values of the map by applying the given function to all mappings, keeping
only those mappings where the function returns `some` value.

Inserts the given mapping into the map. If there is already a mapping for the given key, then both
key and value will be replaced.

If there is no mapping for the given key, inserts the given mapping into the map. Otherwise,
returns the map unaltered.

Checks whether a key is present in a map, returning the associated value, and inserts a value for
the key if it was not found.

If the returned value is `some v`, then the returned map is unaltered. If it is `none`, then the
returned map has a new value inserted.

Equivalent to (but potentially faster than) calling `get?` followed by `insertIfNew`.

Uses the `LawfulEqCmp` instance to cast the retrieved value to the correct type.

Inserts multiple mappings into the tree map by iterating over the given collection and calling
`insert`. If the same key appears multiple times, the last occurrence takes precedence.

Note: this precedence behavior is true for `TreeMap`, `DTreeMap`, `TreeMap.Raw` and `DTreeMap.Raw`.
The `insertMany` function on `TreeSet` and `TreeSet.Raw` behaves differently: it will prefer the first
appearance.

Partitions a tree map into two tree maps based on a predicate.

=== Iteration

Returns a finite iterator over the entries of a dependent tree map.
The iterator yields the elements of the map in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the keys of a dependent tree map.
The iterator yields the keys in order and then terminates.

The key and value types must live in the same universe.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Returns a finite iterator over the values of a tree map.
The iterator yields the values in order and then terminates.

The key and value types must live in the same universe.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Updates the values of the map by applying the given function to all mappings.

Folds the given function over the mappings in the map in ascending order.

Folds the given monadic function over the mappings in the map in ascending order.

Support for the `for` loop construct in `do` blocks. Iteration happens in ascending order.

Carries out a monadic action on each mapping in the tree map in ascending order.

=== Conversion

Transforms a list of mappings into a tree map.

Transforms the tree map into a list of mappings in ascending order.

Transforms the tree map into a list of mappings in ascending order.

=== Unbundled Variants

Unbundled maps separate well-formedness proofs from data. This is primarily useful when defining #link(<raw-data>)[nested inductive types]. To use these variants, import the module `Std.DTreeMap.Raw`.

Dependent tree maps without a bundled well-formedness invariant, suitable for use in nested
inductive types. The well-formedness invariant is called `Raw.WF`. When in doubt, prefer `DTreeMap`
over `DTreeMap.Raw`. Lemmas about the operations on `Std.DTreeMap.Raw` are available in the
module `Std.Data.DTreeMap.Raw.Lemmas`.

A tree map stores an assignment of keys to values. It depends on a comparator function that
defines an ordering on the keys and provides efficient order-dependent queries, such as retrieval
of the minimum or maximum.

To ensure that the operations behave as expected, the comparator function `cmp` should satisfy
certain laws that ensure a consistent ordering:

- If `a` is less than (or equal) to `b`, then `b` is greater than (or equal) to `a`
  and vice versa (see the `OrientedCmp` typeclass).
- If `a` is less than or equal to `b` and `b` is, in turn, less than or equal to `c`, then `a`
  is less than or equal to `c` (see the `TransCmp` typeclass).

Keys for which `cmp a b = Ordering.eq` are considered the same, i.e., there can be only one entry
with key either `a` or `b` in a tree map. Looking up either `a` or `b` always yields the same entry,
if any is present. The `get` operations of the _dependent_ tree map additionally require a
`LawfulEqCmp` instance to ensure that `cmp a b = .eq` always implies `a = b`, so that their
respective value types are equal.

To avoid expensive copies, users should make sure that the tree map is used linearly.

Internally, the tree maps are represented as size-bounded trees, a type of self-balancing binary
search tree with efficient order statistic lookups.

```lean
Std.DTreeMap.Raw.mk.{u, v}
```

Internal implementation detail of the tree map.

Well-formedness predicate for tree maps. Users of `DTreeMap` will not need to interact with
this. Users of `DTreeMap.Raw` will need to provide proofs of `WF` to lemmas and should use lemmas
like `WF.empty` and `WF.insert` (which are always named exactly like the operations they are about)
to show that map operations preserve well-formedness. The constructors of this type are internal
implementation details and should not be accessed by users.

```lean
Std.DTreeMap.Raw.WF.mk.{u, v}
```

Internal implementation detail of the tree map.

== Tree-Based Sets <treeset>

Tree sets.

A tree set stores elements of a certain type in a certain order. It depends on a comparator function
that defines an ordering on the keys and provides efficient order-dependent queries, such as
retrieval of the minimum or maximum.

To ensure that the operations behave as expected, the comparator function `cmp` should satisfy
certain laws that ensure a consistent ordering:

- If `a` is less than (or equal) to `b`, then `b` is greater than (or equal) to `a`
  and vice versa (see the `OrientedCmp` typeclass).
- If `a` is less than or equal to `b` and `b` is, in turn, less than or equal to `c`, then `a`
  is less than or equal to `c` (see the `TransCmp` typeclass).

Keys for which `cmp a b = Ordering.eq` are considered the same, i.e., there can be only one of them
be contained in a single tree set at the same time.

To avoid expensive copies, users should make sure that the tree set is used linearly.

Internally, the tree sets are represented as size-bounded trees, a type of self-balancing binary
search tree with efficient order statistic lookups.

For use in proofs, the type `Std.ExtTreeSet` of extensional tree sets should be preferred. This
type comes with several extensionality lemmas and provides the same functions but requires a
`TransCmp` instance to work with.

These tree sets contain a bundled well-formedness invariant, which means that they cannot
be used in nested inductive types. For these use cases, `Std.TreeSet.Raw` and
`Std.TreeSet.Raw.WF` unbundle the invariant from the tree set. When in doubt, prefer
`TreeSet` over `TreeSet.Raw`.

=== Creation

Creates a new empty tree set. It is also possible and recommended to
use the empty collection notations `∅` and `{}` to create an empty tree set. `simp` replaces
`empty` with `∅`.

=== Properties

Returns `true` if the tree set contains no mappings.

Returns the number of mappings present in the map.

=== Queries

Returns `true` if `a`, or an element equal to `a` according to the comparator `cmp`, is contained
in the set. There is also a `Prop`-valued version of this: `a ∈ t` is equivalent to
`t.contains a = true`.

Observe that this is different behavior than for lists: for lists, `∈` uses `=` and `contains` uses
`==` for equality checks, while for tree sets, both use the given comparator `cmp`.

Retrieves the key from the set that matches `a`. Ensures that such a key exists by requiring a proof
of `a ∈ m`. The result is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise panics.
If no panic occurs the result is guaranteed to be pointer equal to the key in the set.

Checks if given key is contained and returns the key if it is, otherwise `none`.
The result in the `some` case is guaranteed to be pointer equal to the key in the map.

Checks if given key is contained and returns the key if it is, otherwise `fallback`.
If they key is contained the result is guaranteed to be pointer equal to the key in the set.

==== Ordering-Based Queries

Returns the `n`-th smallest element.

Returns the `n`-th smallest element, or panics if `n` is at least `t.size`.

Returns the `n`-th smallest element, or `none` if `n` is at least `t.size`.

Returns the `n`-th smallest element, or `fallback` if `n` is at least `t.size`.

Given a proof that such an element exists, retrieves the smallest element that is
greater than or equal to the given element.

Tries to retrieve the smallest element that is greater than or equal to the
given element, panicking if no such element exists.

Tries to retrieve the smallest element that is greater than or equal to the
given element, returning `none` if no such element exists.

Tries to retrieve the smallest element that is greater than or equal to the
given element, returning `fallback` if no such element exists.

Given a proof that such an element exists, retrieves the smallest element that is
greater than the given element.

Tries to retrieve the smallest element that is greater than the given element,
panicking if no such element exists.

Tries to retrieve the smallest element that is greater than the given element,
returning `none` if no such element exists.

Tries to retrieve the smallest element that is greater than the given element,
returning `fallback` if no such element exists.

Given a proof that such an element exists, retrieves the largest element that is
less than or equal to the given element.

Tries to retrieve the largest element that is less than or equal to the
given element, panicking if no such element exists.

Tries to retrieve the largest element that is less than or equal to the
given element, returning `none` if no such element exists.

Tries to retrieve the largest element that is less than or equal to the
given element, returning `fallback` if no such element exists.

Given a proof that such an element exists, retrieves the smallest element that is
less than the given element.

Tries to retrieve the smallest element that is less than the given element,
panicking if no such element exists.

Tries to retrieve the smallest element that is less than the given element,
returning `none` if no such element exists.

Tries to retrieve the smallest element that is less than the given element,
returning `fallback` if no such element exists.

Given a proof that the tree set is not empty, retrieves the smallest element.

Tries to retrieve the smallest element of the tree set, panicking if the set is empty.

Tries to retrieve the smallest element of the tree set, returning `none` if the set is empty.

Tries to retrieve the smallest element of the tree set, returning `fallback` if the tree set is empty.

Given a proof that the tree set is not empty, retrieves the largest element.

Tries to retrieve the largest element of the tree set, panicking if the set is empty.

Tries to retrieve the largest element of the tree set, returning `none` if the set is empty.

Tries to retrieve the largest element of the tree set, returning `fallback` if the tree set is empty.

=== Modification

Inserts the given element into the set. If the tree set already contains an element that is
equal (with regard to `cmp`) to the given element, then the tree set is returned unchanged.

Note: this non-replacement behavior is true for `TreeSet` and `TreeSet.Raw`.
The `insert` function on `TreeMap`, `DTreeMap`, `TreeMap.Raw` and `DTreeMap.Raw` behaves
differently: it will overwrite an existing mapping.

Inserts multiple elements into the tree set by iterating over the given collection and calling
`insert`. If the same element (with respect to `cmp`) appears multiple times, the first occurrence
takes precedence.

Note: this precedence behavior is true for `TreeSet` and `TreeSet.Raw`. The `insertMany` function on
`TreeMap`, `DTreeMap`, `TreeMap.Raw` and `DTreeMap.Raw` behaves differently: it will prefer the last
appearance.

Checks whether an element is present in a set and inserts the element if it was not found.
If the tree set already contains an element that is equal (with regard to `cmp` to the given
element, then the tree set is returned unchanged.

Equivalent to (but potentially faster than) calling `contains` followed by `insert`.

Removes the given key if it exists.

Erases multiple items from the tree set by iterating over the given collection and calling erase.

Removes all elements from the tree set for which the given function returns `false`.

Returns a set that contains all mappings of `t₁` and \`t₂.

This function ensures that `t₁` is used linearly.
Hence, as long as `t₁` is unshared, the performance characteristics follow the following imperative
description: Iterate over all mappings in `t₂`, inserting them into `t₁`.

Hence, the runtime of this method scales logarithmically in the size of `t₁` and linearly in the
size of `t₂` as long as `t₁` is unshared.

Partitions a tree set into two tree sets based on a predicate.

=== Iteration

Returns a finite iterator over the entries of a tree set.
The iterator yields the elements of the set in order and then terminates.

*Termination properties:*

- `Finite` instance: always
- `Productive` instance: always

Check if any element satisfies the predicate, short-circuiting if a predicate succeeds.

Check if all elements satisfy the predicate, short-circuiting if a predicate fails.

Folds the given function over the elements of the tree set in ascending order.

Monadically computes a value by folding the given function over the elements in the tree set in
ascending order.

Folds the given function over the elements of the tree set in descending order.

Monadically computes a value by folding the given function over the elements in the tree set in
descending order.

Support for the `for` loop construct in `do` blocks. The iteration happens in ascending
order.

Carries out a monadic action on each element in the tree set in ascending order.

=== Conversion

Transforms the tree set into a list of elements in ascending order.

Transforms a list into a tree set.

Transforms the tree set into an array of elements in ascending order.

Transforms an array into a tree set.

==== Unbundled Variants

Unbundled sets separate well-formedness proofs from data. This is primarily useful when defining #link(<raw-data>)[nested inductive types]. To use these variants, import the module `Std.TreeSet.Raw`.

Tree sets without a bundled well-formedness invariant, suitable for use in nested
inductive types. The well-formedness invariant is called `Raw.WF`. When in doubt, prefer `TreeSet`
over `TreeSet.Raw`. Lemmas about the operations on `Std.TreeSet.Raw` are available in the
module `Std.Data.TreeSet.Raw.Lemmas`.

A tree set stores elements of a certain type in a certain order. It depends on a comparator function
that defines an ordering on the keys and provides efficient order-dependent queries, such as
retrieval of the minimum or maximum.

To ensure that the operations behave as expected, the comparator function `cmp` should satisfy
certain laws that ensure a consistent ordering:

- If `a` is less than (or equal) to `b`, then `b` is greater than (or equal) to `a`
  and vice versa (see the `OrientedCmp` typeclass).
- If `a` is less than or equal to `b` and `b` is, in turn, less than or equal to `c`, then `a`
  is less than or equal to `c` (see the `TransCmp` typeclass).

Keys for which `cmp a b = Ordering.eq` are considered the same, i.e only one of them
can be contained in a single tree set at the same time.

To avoid expensive copies, users should make sure that the tree set is used linearly.

Internally, the tree sets are represented as size-bounded trees, a type of self-balancing binary
search tree with efficient order statistic lookups.

```lean
Std.TreeSet.Raw.mk.{u}
```

Internal implementation detail of the tree set.

Well-formedness predicate for tree sets. Users of `TreeSet` will not need to interact with
this. Users of `TreeSet.Raw` will need to provide proofs of `WF` to lemmas and should use lemmas
like `WF.empty` and `WF.insert` (which are always named exactly like the operations they are about)
to show that set operations preserve well-formedness. The constructors of this type are internal
implementation details and should not be accessed by users.

```lean
Std.TreeSet.Raw.WF.mk.{u}
```

Internal implementation detail of the tree map.
