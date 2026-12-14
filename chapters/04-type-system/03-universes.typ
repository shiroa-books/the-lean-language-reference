#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "4.3. Universes")

Types are classified by _universes_. #footnote[Universes are also referred to as _sorts_.] Each universe has a _level_,  which is a natural number. The `Sort` operator constructs a universe from a given level.  If the level of a universe is smaller than that of another, the universe itself is said to be smaller. With the exception of propositions (described later in this chapter), types in a given universe may only quantify over types in smaller universes. `Sort 0` is the type of propositions, while each `Sort (u + 1)` is a type that describes data.

Every universe is an element of the next larger universe, so `Sort 5` includes `Sort 4`. This means that the following examples are accepted:

```lean
example : Sort 5 := Sort 4
example : Sort 2 := Sort 1
```

On the other hand, `Sort 3` is not an element of `Sort 5`:

```lean
example : Sort 5 := Sort 3
```

#lean-output("error")[
```text
Type mismatch
  Type 2
has type
  Type 3
of sort `Type 4` but is expected to have type
  Type 4
of sort `Type 5`
```
]

Similarly, because `Unit` is in `Sort 1`, it is not in `Sort 2`:

```lean
example : Sort 1 := Unit
```

```lean
example : Sort 2 := Unit
```

#lean-output("error")[
```text
Type mismatch
  Unit
has type
  Type
of sort `Type 1` but is expected to have type
  Type 1
of sort `Type 2`
```
]

Because propositions and data are used differently and are governed by different rules, the abbreviations `Type` and `Prop` are provided to make the distinction more convenient.    `Type u` is an abbreviation for `Sort (u + 1)`, so `Type 0` is `Sort 1` and `Type 3` is `Sort 4`. `Type 0` can also be abbreviated `Type`, so `Unit : Type` and `Type : Type 1`. `Prop` is an abbreviation for `Sort 0`.

== Predicativity

Each universe contains dependent function types, which additionally represent universal quantification and implication. A function type's universe is determined by the universes of its argument and return types. The specific rules depend on whether the return type of the function is a proposition.

Predicates, which are functions that return propositions (that is, where the result of the function is some type in `Prop`) may have argument types in any universe whatsoever, but the function type itself remains in `Prop`. In other words, propositions feature _impredicative_  quantification, because propositions can themselves be statements about all propositions (and all other types).

Impredicativity

Proof irrelevance can be written as a proposition that quantifies over all propositions:

```lean
example : Prop := ∀ (P : Prop) (p1 p2 : P), p1 = p2
```

A proposition may also quantify over all types, at any given level:

```lean
example : Prop := ∀ (α : Type), ∀ (x : α), x = x
example : Prop := ∀ (α : Type 5), ∀ (x : α), x = x
```

For universes at level `1` and higher (that is, the `Type u` hierarchy), quantification is _predicative_.  For these universes, the universe of a function type is the least upper bound of the argument and return types' universes.

Universe levels of function types

Both of these types are in `Type 2`:

```lean
example (α : Type 1) (β : Type 2) : Type 2 := α → β
example (α : Type 2) (β : Type 1) : Type 2 := α → β
```

Predicativity of `Type`

This example is not accepted, because `α`'s level is greater than `1`. In other words, the annotated universe is smaller than the function type's universe:

```lean
example (α : Type 2) (β : Type 1) : Type 1 := α → β
```

#lean-output("error")[
```text
Type mismatch
  α → β
has type
  Type 2
of sort `Type 3` but is expected to have type
  Type 1
of sort `Type 2`
```
]

Lean's universes are not cumulative; a type in `Type u` is not automatically also in `Type (u + 1)`. Each type inhabits precisely one universe.

No cumulativity

This example is not accepted because the annotated universe is larger than the function type's universe:

```lean
example (α : Type 2) (β : Type 1) : Type 3 := α → β
```

#lean-output("error")[
```text
Type mismatch
  α → β
has type
  Type 2
of sort `Type 3` but is expected to have type
  Type 3
of sort `Type 4`
```
]

== Polymorphism

Lean supports _universe polymorphism_,   which means that constants defined in the Lean environment can take universe parameters. These parameters can then be instantiated with universe levels when the constant is used. Universe parameters are written in curly braces following a dot after a constant name.

Universe-polymorphic identity function

When fully explicit, the identity function takes a universe parameter `u`. Its signature is:

```lean
id.{u} {α : Sort u} (x : α) : α
```

Universe variables may additionally occur in #link(<level-expressions>)[universe level expressions], which provide specific universe levels in definitions. When the polymorphic definition is instantiated with concrete levels, these universe level expressions are also evaluated to yield concrete levels.

Universe level expressions

In this example, `Codec` is in a universe that is one greater than the universe of the type it contains:

```lean
structure Codec.{u} : Type (u + 1) where
  type : Type u
  encode : Array UInt32 → type → Array UInt32
  decode : Array UInt32 → Nat → Option (type × Nat)
```

Lean automatically infers most level parameters. In the following example, it is not necessary to annotate the type as `Codec.{0}`, because `Char`'s type is `Type 0`, so `u` must be `0`:

```lean
def Codec.char : Codec where
  type := Char
  encode buf ch := buf.push ch.val
  decode buf i := do
    let v ← buf[i]?
    if h : v.isValidChar then
      let ch : Char := ⟨v, h⟩
      return (ch, i + 1)
    else
      failure
```

Universe-polymorphic definitions in fact create a _schematic definition_ that can be instantiated at a variety of levels, and different instantiations of universes create incompatible values.

Universe polymorphism and definitional equality

This can be seen in the following example, in which `T` is a gratuitously-universe-polymorphic function that always returns `true`. Because it is marked `opaque`, Lean can't check equality by unfolding the definitions. Both instantiations of `T` have the parameters and the same type, but their differing universe instantiations make them incompatible.

```lean
opaque T.{u} (_ : Nat) : Bool :=
  (fun (α : Sort u) => true) PUnit.{u}

set_option pp.universes true

def test.{u, v} : T.{u} 0 = T.{v} 0 := rfl
```

#lean-output("error")[
```text
Type mismatch
  rfl.{?u.3}
has type
  Eq.{?u.3} ?m.5 ?m.5
but is expected to have type
  Eq.{1} (T.{u} 0) (T.{v} 0)
```
]

Auto-bound implicit arguments are as universe-polymorphic as possible. Defining the identity function as follows:

```lean
def id' (x : α) := x
```

results in the signature:

```lean
id'.{u} {α : Sort u} (x : α) : α
```

Universe monomorphism in auto-bound implicit parameters

On the other hand, because `Nat` is in universe `Type 0`, this function automatically ends up with a concrete universe level for `α`, because `m` is applied to both `Nat` and `α`, so both must have the same type and thus be in the same universe:

```lean
partial def count [Monad m] (p : α → Bool) (act : m α) : m Nat := do
  if p (← act) then
    return 1 + (← count p act)
  else
    return 0
```

=== Level Expressions <level-expressions>

Levels that occur in a definition are not restricted to just variables and addition of constants. More complex relationships between universes can be defined using level expressions.

```
Level ::= 0 | 1 | 2 | ...  -- Concrete levels
        | u, v             -- Variables
        | Level + n        -- Addition of constants
        | max Level Level  -- Least upper bound
        | imax Level Level -- Impredicative LUB
```

Given an assignment of level variables to concrete numbers, evaluating these expressions follows the usual rules of arithmetic. The `imax` operation is defined as follows:

$ "imax" u v = cases(
0 & "when "v = 0,
"max" u v&"otherwise"
) $

`imax` is used to implement impredicative quantification for `Prop`. In particular, if `A : Sort u` and `B : Sort v`, then `(x : A) → B : Sort (imax u v)`. If `B : Prop`, then the function type is itself a `Prop`; otherwise, the function type's level is the maximum of `u` and `v`.

=== Universe Variable Bindings

Universe-polymorphic definitions bind universe variables. These bindings may be either explicit or implicit. Explicit universe variable binding and instantiation occurs as a suffix to the definition's name. Universe parameters are defined or provided by suffixing the name of a constant with a period (`.`) followed by a comma-separated sequence of universe variables between curly braces.

Universe-polymorphic `map`

The following declaration of `map` declares two universe parameters (`u` and `v`) and instantiates the polymorphic `List` with each in turn:

```lean
def map.{u, v} {α : Type u} {β : Type v}
    (f : α → β) :
    List.{u} α → List.{v} β
  | [] => []
  | x :: xs => f x :: map f xs
```

Just as Lean automatically instantiates implicit parameters, it also automatically instantiates universe parameters. When #cross-link("/chapters/07-definitions/02-signature-syntax.typ")[automatic implicit parameter insertion] is enabled (i.e. the `autoImplicit` option is set to `true`, which is the default), it is not necessary to explicitly bind universe variables; they are inserted automatically. When it is set to `false`, then they must be added explicitly or declared using the `universe` command.

Automatic Implicit Parameters and Universe Polymorphism

When `autoImplicit` is `true` (which is the default setting), this definition is accepted even though it does not bind its universe parameters:

```lean
set_option autoImplicit true
def map {α : Type u} {β : Type v} (f : α → β) : List α → List β
  | [] => []
  | x :: xs => f x :: map f xs
```

When `autoImplicit` is `false`, the definition is rejected because `u` and `v` are not in scope:

```lean
set_option autoImplicit false
def map {α : Type u} {β : Type v} (f : α → β) : List α → List β
  | [] => []
  | x :: xs => f x :: map f xs
```

#lean-output("error")[
```text
unknown universe level `u`
```
]

#lean-output("error")[
```text
unknown universe level `v`
```
]

In addition to using `autoImplicit`, particular identifiers can be declared as universe variables in a particular section scope using the `universe` command.

Universe Parameter Declarations

Declares one or more universe variables for the extent of the current scope.

Just as the `variable` command causes a particular identifier to be treated as a parameter with a particular type, the `universe` command causes the subsequent identifiers to be implicitly quantified as universe parameters in declarations that mention them, even if the option `autoImplicit` is `false`.

The `universe` command when `autoImplicit` is `false`

```lean
set_option autoImplicit false
universe u
def id₃ (α : Type u) (a : α) := a
```

Because the automatic implicit parameter feature only inserts parameters that are used in the declaration's header, universe variables that occur only on the right-hand side of a definition are not inserted as arguments unless they have been declared with `universe` even when `autoImplicit` is `true`.

Automatic universe parameters and the `universe` command

This definition with an explicit universe parameter is accepted:

```lean
def L.{u} := List (Type u)
```

Even with automatic implicit parameters, this definition is rejected, because `u` is not mentioned in the header, which precedes the `:=`:

```lean
set_option autoImplicit true
def L := List (Type u)
```

#lean-output("error")[
```text
unknown universe level `u`
```
]

With a universe declaration, `u` is accepted as a parameter even on the right-hand side:

```lean
universe u
def L := List (Type u)
```

The resulting definition of `L` is universe-polymorphic, with `u` inserted as a universe parameter.

Declarations in the scope of a `universe` command are not made polymorphic if the universe variables do not occur in them or in other automatically-inserted arguments.

```lean
universe u
def L := List (Type 0)
#check L
```

=== Universe Lifting

When a type's universe is smaller than the one expected in some context, _universe lifting_ operators can bridge the gap. These are wrappers around terms of a given type that are in larger universes than the wrapped type. There are two lifting operators:

- `PLift` can lift any type, including propositions, by one level. It can be used to include proofs in data structures such as lists.
- `ULift` can lift any non-proposition type by any number of levels.

Lifts a proposition or type to a higher universe level.

`PLift α` wraps a proof or value of type `α`. The resulting type is in the next largest universe
after that of `α`. In particular, propositions become data.

The related type `ULift` can be used to lift a non-proposition type by any number of levels.

Examples:

- `(False : Prop)`
- `(PLift False : Type)`
- `([.up (by trivial), .up (by simp), .up (by decide)] : List (PLift True))`
- `(Nat : Type 0)`
- `(PLift Nat : Type 1)`

```lean
PLift.up.{u}
```

Extracts a wrapped proof or value from a universe-lifted proposition or type.

Lifts a type to a higher universe level.

`ULift α` wraps a value of type `α`. Instead of occupying the same universe as `α`, which would be
the minimal level, it takes a further level parameter and occupies their maximum. The resulting type
may occupy any universe that's at least as large as that of `α`.

The resulting universe of the lifting operator is the first parameter, and may be written explicitly
while allowing `α`'s level to be inferred.

The related type `PLift` can be used to lift a proposition or type by one level.

Examples:

- `(Nat : Type 0)`
- `(ULift Nat : Type 0)`
- `(ULift Nat : Type 1)`
- `(ULift Nat : Type 5)`
- `(ULift.{7} (PUnit : Type 3) : Type 7)`

```lean
ULift.up.{r, s}
```

Extracts a wrapped value from a universe-lifted type.
