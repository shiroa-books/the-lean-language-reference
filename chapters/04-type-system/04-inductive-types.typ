#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "4.4. Inductive Types")

#metadata(none) <inductive-types>

_Inductive types_ are the primary means of introducing new types to Lean. While universes, functions, and quotient types are built-in primitives that could not be added by users, every other type in Lean is either an inductive type or defined in terms of universes, functions, and inductive types. Inductive types are specified by their _type constructors_  and their _constructors_;  their other properties are derived from these. Each inductive type has a single type constructor, which may take both universe parameters and ordinary parameters. Inductive types may have any number of constructors; these constructors introduce new values whose types are headed by the inductive type's type constructor.

Based on the type constructor and the constructors for an inductive type, Lean derives a _recursor_. Logically, recursors represent induction principles or elimination rules; computationally, they represent primitive recursive computations. The termination of recursive functions is justified by translating them into uses of the recursors, so Lean's kernel only needs to perform type checking of recursor applications, rather than including a separate termination analysis. Lean additionally produces a number of helper constructions based on the recursor,#footnote[The term _recursor_ is always used, even for non-recursive types.] which are used elsewhere in the system.

_Structures_ are a special case of inductive types that have exactly one constructor. When a structure is declared, Lean generates helpers that enable additional language features to be used with the new structure.

This section describes the specific details of the syntax used to specify both inductive types and structures, the new constants and definitions in the environment that result from inductive type declarations, and the run-time representation of inductive types' values in compiled code.

== Inductive Type Declarations <inductive-declarations>

Inductive Type Declarations

Declares a new inductive type. The meaning of the `declModifiers` is as described in the section #cross-link("/chapters/07-definitions/01-declaration-modifiers.typ")[on declaration modifiers].

After declaring an inductive type, its type constructor, constructors, and recursor are present in the environment. New inductive types extend Lean's core logic—they are not encoded or represented by some other already-present data. Inductive type declarations must satisfy #link(<well-formed-inductives>)[a number of well-formedness requirements] to ensure that the logic remains consistent.

The first line of the declaration, from `inductive` to `where`, specifies the new type constructor's name and type. If a type signature for the type constructor is provided, then its result type must be a universe, but the parameters do not need to be types. If no signature is provided, then Lean will attempt to infer a universe that's just big enough to contain the resulting type. In some situations, this process may fail to find a minimal universe or fail to find one at all, necessitating an annotation.

The constructor specifications follow `where`. Constructors are not mandatory, as constructorless inductive types such as `False` and `Empty` are perfectly sensible. Each constructor specification begins with a vertical bar (`'|'`, Unicode `'VERTICAL BAR' (U+007c)`), declaration modifiers, and a name. The name is a raw identifier. A declaration signature follows the name. The signature may specify any parameters, modulo the well-formedness requirements for inductive type declarations, but the return type in the signature must be a saturated application of the type constructor of the inductive type being specified. If no signature is provided, then the constructor's type is inferred by inserting sufficient implicit parameters to construct a well-formed return type.

The new inductive type's name is defined in the current namespace. Each constructor's name is in the inductive type's namespace.

=== Parameters and Indices <inductive-datatypes-parameters-and-indices>

Type constructors may take two kinds of arguments: _parameters_  and _indices_. Parameters must be used consistently in the entire definition; all occurrences of the type constructor in each constructor in the declaration must take precisely the same argument. Indices may vary among the occurrences of the type constructor. All parameters must precede all indices in the type constructor's signature.

Parameters that occur prior to the colon (`':'`) in the type constructor's signature are considered parameters to the entire inductive type declaration. They are always parameters that must be uniform throughout the type's definition. Generally speaking, parameters that occur after the colon are indices that may vary throughout the definition of the type. However, if the option `inductive.autoPromoteIndices` is `true`, then syntactic indices that could have been parameters are made into parameters. An index could have been a parameter if all of its type dependencies are themselves parameters and it is used uniformly as an uninstantiated variable in all occurrences of the inductive type's type constructor in all constructors.

```lean
true
```

Indices can be seen as defining a _family_ of types. Each choice of indices selects a type from the family, which has its own set of available constructors. Type constructors with indices are said to specify _indexed families_  of types.

=== Example Inductive Types <example-inductive-types>

A constructorless type

`Vacant` is an empty inductive type, equivalent to Lean's `Empty` type:

```lean
inductive Vacant : Type where
```

Empty inductive types are not useless; they can be used to indicate unreachable code.

A constructorless proposition

`No` is a false proposition, equivalent to Lean's `False`:

```lean
inductive No : Prop where
```

A unit type

`Solo` is equivalent to Lean's `Unit` type:

```lean
inductive Solo where
  | solo
```

It is an example of an inductive type in which the signatures have been omitted for both the type constructor and the constructor. Lean assigns `Solo` to `Type`:

```lean
#check Solo
```

#lean-output("info")[
```text
Solo : Type
```
]

The constructor is named `Solo.solo`, because constructor names are in the type constructor's namespace. Because `Solo` expects no arguments, the signature inferred for `Solo.solo` is:

```lean
#check Solo.solo
```

#lean-output("info")[
```text
Solo.solo : Solo
```
]

A true proposition

`Yes` is equivalent to Lean's `True` proposition:

```lean
inductive Yes : Prop where
  | intro
```

Unlike `One`, the new inductive type `Yes` is specified to be in the `Prop` universe.

```lean
#check Yes
```

#lean-output("info")[
```text
Yes : Prop
```
]

The signature inferred for `Yes.intro` is:

```lean
#check Yes.intro
```

#lean-output("info")[
```text
Yes.intro : Yes
```
]

A type with parameter and index

An `EvenOddList α b` is a list where `α` is the type of the data stored in the list and `b` is `true` when there are an even number of entries:

```lean
inductive EvenOddList (α : Type u) : Bool → Type u where
  | nil : EvenOddList α true
  | cons : α → EvenOddList α isEven → EvenOddList α (not isEven)
```

This example is well typed because there are two entries in the list:

```lean
example : EvenOddList String true :=
  .cons "a" (.cons "b" .nil)
```

This example is not well typed because there are three entries in the list:

```lean
example : EvenOddList String true :=
  .cons "a" (.cons "b" (.cons "c" .nil))
```

#lean-output("error")[
```text
Type mismatch
  EvenOddList.cons "a" (EvenOddList.cons "b" (EvenOddList.cons "c" EvenOddList.nil))
has type
  EvenOddList String !!!true
but is expected to have type
  EvenOddList String true
```
]

In this declaration, `α` is a parameter, because it is used consistently in all occurrences of `EvenOddList`. `b` is an index, because different `Bool` values are used for it at different occurrences.

Parameters before and after the colon

In this example, both parameters are specified before the colon in `Either`'s signature.

```lean
inductive Either (α : Type u) (β : Type v) : Type (max u v) where
  | left : α → Either α β
  | right : β → Either α β
```

In this version, there are two types named `α` that might not be identical:

```lean
inductive Either' (α : Type u) (β : Type v) : Type (max u v) where
  | left : {α : Type u} → {β : Type v} → α → Either' α β
  | right : β → Either' α β
```

#lean-output("error")[
```text
Mismatched inductive type parameter in
  Either' α β
The provided argument
  α
is not definitionally equal to the expected parameter
  α✝

Note: The value of parameter `α✝` must be fixed throughout the inductive declaration. Consider making this parameter an index if it must vary.
```
]

Placing the parameters after the colon results in parameters that can be instantiated by the constructors:

```lean
inductive Either'' : Type u → Type v → Type (max u v + 1) where
  | left : {α : Type u} → {β : Type v} → α → Either'' α β
  | right : β → Either'' α β
```

A larger universe is required for this type because #link(<inductive-type-universe-levels>)[constructor parameters must be in universes that are smaller than the inductive type's universe]. `Either''.right`'s type parameter is discovered via Lean's ordinary rules for automatic implicit parameters.

=== Anonymous Constructor Syntax <anonymous-constructor-syntax>

If an inductive type has just one constructor, then this constructor is eligible for _anonymous constructor syntax_. Instead of writing the constructor's name applied to its arguments, the explicit arguments can be enclosed in angle brackets (`'⟨'` and `'⟩'`, Unicode `MATHEMATICAL LEFT ANGLE BRACKET	(U+0x27e8)` and `MATHEMATICAL RIGHT ANGLE BRACKET	(U+0x27e9)`) and separated with commas. This works in both pattern and expression contexts. Providing arguments by name or converting all implicit parameters to explicit parameters with `@` requires using the ordinary constructor syntax.

Anonymous Constructors

Constructors can be invoked anonymously by enclosing their explicit arguments in angle brackets, separated by commas.

Anonymous constructors

The type `AtLeastOne α` is similar to `List α`, except there's always at least one element present:

```lean
inductive AtLeastOne (α : Type u) : Type u where
  | mk : α → Option (AtLeastOne α) → AtLeastOne α
```

Anonymous constructor syntax can be used to construct them:

```lean
def oneTwoThree : AtLeastOne Nat :=
  ⟨1, some ⟨2, some ⟨3, none⟩⟩⟩
```

and to match against them:

```lean
def AtLeastOne.head : AtLeastOne α → α
  | ⟨x, _⟩ => x
```

Equivalently, traditional constructor syntax could have been used:

```lean
def oneTwoThree' : AtLeastOne Nat :=
  .mk 1 (some (.mk 2 (some (.mk 3 none))))

def AtLeastOne.head' : AtLeastOne α → α
  | .mk x _ => x
```

=== Deriving Instances <inductive-declarations-deriving-instances>

The optional `deriving` clause of an inductive type declaration can be used to derive instances of type classes. Please refer to #cross-link("/chapters/10-type-classes/04-deriving-instances.typ")[the section on instance deriving] for more information.

== Structure Declarations <structures>

Structure Declarations

Declares a new structure type.

Structures are inductive types that have only a single constructor and no indices. In exchange for these restrictions, Lean generates code for structures that offers a number of conveniences: projection functions are generated for each field, an additional constructor syntax based on field names rather than positional arguments is available, a similar syntax may be used to replace the values of certain named fields, and structures may extend other structures. Just like other inductive types, structures may be recursive; they are subject to the same restrictions regarding strict positivity. Structures do not add any expressive power to Lean; all of their features are implemented in terms of code generation.

=== Structure Parameters <structure-params>

Just like ordinary inductive type declarations, the header of the structure declaration contains a signature that may specify both parameters and a resulting universe. Structures may not define indexed families.

=== Fields <structure-fields>

Each field of a structure declaration corresponds to a parameter of the constructor.

Inferring Universes

The structure `MyProd` is the same as `Prod`.

```lean
structure MyProd (α β : Type _) where
  fst : α
  snd : β
```

The two parameters and the two fields are constructor parameters:

```lean
MyProd.mk.{u, v}
  {α : Type u}
  {β : Type v}
  (fst : α)
  (snd : β)
  : MyProd.{u, v} α β
```

Additionally, the constructor is universe polymorphic; the type constructor `MyProd` takes two universe parameters:

```lean
MyProd.{u, v} (α : Type u) (β : Type v) : Type (max u v)
```

The universe level of each type of each field must be less than or equal to the universe level of the structure. Lean infers that `Type (max u v)` is the least universe that can accommodate both `Type u` and `Type v`.

Auto-implicit arguments are inserted in each field separately, even if their names coincide, and the fields become constructor parameters that quantify over types.

Auto-Implicit Parameters in Structure Fields

The structure `MyStructure` contains fields whose types have auto-implicit parameters:

```lean
structure MyStructure where
  field1 : Fin n
  field2 : Fin n
```

Each fields in the constructor `MyStructure.mk` takes its own implicit parameter `n` of type `Nat`:

```lean
MyStructure.mk
  (field1 : {n : Nat} → Fin n)
  (field2 : {n : Nat} → Fin n)
  : MyStructure
```

The type constructor `MyStructure` takes no universe parameters, and the resulting type is in `Type`, which is the universe for `Nat` and `Fin n`:

```lean
MyStructure : Type
```

For each field, a projection function is generated that extracts the field's value from the underlying type's constructor. This function is in the structure's name's namespace. Structure field projections are handled specially by the elaborator (as described in the #link(<structure-inheritance>)[section on structure inheritance]), which performs extra steps beyond looking up a namespace. When field types depend on prior fields, the types of the dependent projection functions are written in terms of earlier projections, rather than explicit pattern matching.

Dependent projection types

The structure `ArraySized` contains a field whose type depends on both a structure parameter and an earlier field:

```lean
structure ArraySized (α : Type u) (length : Nat)  where
  array : Array α
  size_eq_length : array.size = length
```

The signature of the projection function `size_eq_length` takes the structure type's parameter as an implicit parameter and refers to the earlier field using the corresponding projection:

```lean
ArraySized.size_eq_length.{u}
  {α : Type u} {length : Nat}
  (self : ArraySized α length)
  : self.array.size = length
```

Structure fields may have default values, specified with `:=`. These values are used if no explicit value is provided.

Default values

An adjacency list representation of a graph can be represented as an array of lists of `Nat`. The size of the array indicates the number of vertices, and the outgoing edges from each vertex are stored in the array at the vertex's index. Because the default value `#[]` is provided for the field `adjacency`, the empty graph `Graph.empty` can be constructed without providing any field values.

```lean
structure Graph where
  adjacency : Array (List Nat) := #[]

def Graph.empty : Graph := {}
```

Structure fields may additionally be accessed via their index, using dot notation. Fields are numbered beginning with `1`.

=== Structure Constructors <structure-constructors>

Structure constructors may be explicitly named by providing the constructor name and `::` prior to the fields. If no name is explicitly provided, then the constructor is named `mk` in the structure type's namespace. #cross-link("/chapters/07-definitions/01-declaration-modifiers.typ")[Declaration modifiers] may additionally be provided along with an explicit constructor name.

Non-default constructor name

The structure  `Palindrome` contains a string and a proof that the string is the same when reversed:

```lean
structure Palindrome where
  ofString ::
  text : String
  is_palindrome : text.toList.reverse = text.toList
```

Its constructor is named `Palindrome.ofString`, rather than `Palindrome.mk`.

Modifiers on structure constructor

The structure `NatStringBimap` maintains a finite bijection between natural numbers and strings. It consists of a pair of maps, such that the keys each occur as values exactly once in the other map. Because the constructor is private, code outside the defining module can't construct new instances and must use the provided API, which maintains the invariants of the type. Additionally, providing the default constructor name explicitly is an opportunity to attach a documentation comment to the constructor.

```lean
structure NatStringBimap where
  /--
  Build a finite bijection between some
  natural numbers and strings
  -/
  private mk ::
  natToString : Std.HashMap Nat String
  stringToNat : Std.HashMap String Nat

def NatStringBimap.empty : NatStringBimap := ⟨{}, {}⟩

def NatStringBimap.insert
    (nat : Nat) (string : String)
    (map : NatStringBimap) :
    Option NatStringBimap :=
  if map.natToString.contains nat ||
      map.stringToNat.contains string then
    none
  else
    some <|
      NatStringBimap.mk
        (map.natToString.insert nat string)
        (map.stringToNat.insert string nat)
```

Because structures are represented by single-constructor inductive types, their constructors can be invoked or matched against using anonymous constructor syntax. Additionally, structures may be constructed or matched against using _structure instance_ notation, which includes the names of the fields together with values for them.

Structure Instances

Constructs a value of a constructor type given values for named fields. Field specifiers may take two forms:

A `structInstLVal` is a field name (an identifier), a field index (a natural number), or a term in square brackets, followed by a sequence of zero or more subfields. Subfields are either a field name or index preceded by a dot, or a term in square brackets.

This syntax is elaborated to applications of structure constructors. The values provided for fields are by name, and they may be provided in any order. The values provided for subfields are used to initialize fields of constructors of structures that are themselves found in fields. Terms in square brackets are not allowed when constructing a structure; they are used in structure updates.

Field specifiers that do not contain `:=` are field abbreviations. In this context, the identifier `f` is an abbreviation for `f := f`; that is, the value of `f` in the current scope is used to initialize the field `f`.

Every field that does not have a default value must be provided. If a tactic is specified as the default argument, then it is run at elaboration time to construct the argument's value.

In a pattern context, field names are mapped to patterns that match the corresponding projection, and field abbreviations bind a pattern variable that is the field's name. Default arguments are still present in patterns; if a pattern does not specify a value for a field with a default value, then the pattern only matches the default.

When a field definition contains the `private` modifier, the value is placed in the current module's private scope, even if the structure value is itself in the public scope. The value is wrapped in a public but non-exposed helper definition. This is particularly useful with instances of type classes, because the implementation of methods in public instances of type classes are exposed by default. This modifier allows them to be made private.

The optional type annotation allows the structure type to be specified in contexts where it is not otherwise determined.

Patterns and default values

The structure `AugmentedIntList` contains a list together with some extra information, which is empty if omitted:

```lean
structure AugmentedIntList where
  list : List Int
  augmentation : String := ""
```

When testing whether the list is empty, the function `isEmpty` must explicitly match the `augmentation` field, even though it has a default value:

```lean
def AugmentedIntList.isEmpty : AugmentedIntList → Bool
  | {list := [], augmentation := ""} => true
  | _ => false

#eval {list := [], augmentation := "extra" : AugmentedIntList}.isEmpty
```

#lean-output("info")[
```text
false
```
]

Private Field Values

Even when a definition of a structure is exposed, individual fields may be hidden using the field-level `private` modifier. In this module, the exposed public definition of `x` may use the private definition `secret` because the `imaginary` field's value is not exposed:

```lean
module

public structure Complex where
  real : Float
  imaginary : Float

private def secret := 2.3

@[expose]
public def x : Complex := {
  real := 5.0
  imaginary := private 2 * secret
}
```

Private Methods

In this module, the existence of the `State` structure is public, but its constructor and field are private. The function `State.toString` is also private, and is intended to be accessed via the `ToString` instance. However, because the implementations of methods are exposed for public instances, this is not allowed:

```lean
module

public structure State where
  private mk ::
  private count : Nat

private def State.toString (s : State) : String :=
  s!"⟨{s.count}⟩"

public instance : ToString State where
  toString s := s.toString
```

#lean-output("error")[
```text
Invalid field `toString`: The environment does not contain `State.toString`, so it is not possible to project the field `toString` from an expression
  s
of type `State`

Note: A private declaration `State.toString` (from the current module) exists but would need to be public to access here.
```
]

Marking the implementation of `toString` as `private` removes it from the module's public scope, giving it access to private functions:

```lean
module

public structure State where
  private mk ::
  private count : Nat

private def State.toString (s : State) : String :=
  s!"⟨{s.count}⟩"

public instance : ToString State where
  toString s := private s.toString
```

Structure Updates

Updates a value of a constructor type. The term that precedes the `with` clause is expected to have a structure type; it is the value that is being updated. A new instance of the structure is created in which every field not specified is copied from the value that is being updated, and the specified fields are replaced with their new values. When updating a structure, array values may also be replaced by including the index to be updated in square brackets. This updating does not require that the index expression be in bounds for the array, and out-of-bounds updates are discarded.

Updating arrays

Updating structures may use array indices as well as projection names. Updates at indices that are out of bounds are ignored:

```lean
structure AugmentedIntArray where
  array : Array Int
  augmentation : String := ""
deriving Repr

def one : AugmentedIntArray := {array := #[1]}
def two : AugmentedIntArray := {one with array := #[1, 2]}
def two' : AugmentedIntArray := {two with array[0] := 2}
def two'' : AugmentedIntArray := {two with array[99] := 3}
#eval (one, two, two', two'')
```

#lean-output("info")[
```text
({ array := #[1], augmentation := "" },
 { array := #[1, 2], augmentation := "" },
 { array := #[2, 2], augmentation := "" },
 { array := #[1, 2], augmentation := "" })
```
]

Values of structure types may also be declared using `where`, followed by definitions for each field. This may only be used as part of a definition, not in an expression context.

`where` for structures

The product type in Lean is a structure named `Prod`. Products can be defined using their projections:

```lean
def location : Float × Float where
  fst := 22.807
  snd := -13.923
```

=== Structure Inheritance <structure-inheritance>

Structures may be declared as extending other structures using the optional `extends` clause. The resulting structure type has all of the fields of all of the parent structure types. If the parent structure types have overlapping field names, then all overlapping field names must have the same type.

The resulting structure has a _field resolution order_ that affects the values of fields. When possible, this resolution order is the #link("https://en.wikipedia.org/wiki/C3_linearization")[C3 linearization] of the structure's parents. Essentially, the field resolution order should be a total ordering of the entire set of parents such that every `extends` list is in order. When there is no C3 linearization, a heuristic is used to find an order nonetheless. Every structure type is first in its own field resolution order.

The field resolution order is used to compute the default values of optional fields. When the value of a field is not specified, the first default value defined in the resolution order is used. References to fields in the default value use the field resolution order as well; this means that child structures that override default fields of parent constructors may also change the computed default values of parent fields. Because the child structure is the first element of its own resolution order, default values in the child structure take precedence over default values from the parent structures.

When the new structure extends existing structures, the new structure's constructor takes the existing structure's information as additional arguments. Typically, this is in the form of a constructor parameter for each parent structure type. This parent value contains all of the parent's fields. If the parents' fields overlap, however, then the subset of non-overlapping fields from one or more of the parents is included instead of an entire value of the parent structure to prevent duplicating field information.

There is no subtyping relation between a parent structure type and its children. Even if structure `B` extends structure `A`, a function expecting an `A` will not accept a `B`. However, conversion functions are generated that convert a structure into each of its parents. These conversion functions are called _parent projections_. Parent projections are in the child structure's namespace, and their name is the parent structure's name preceded by `to`.

Structure type inheritance with overlapping fields

In this example, a `Textbook` is a `Book` that is also an `AcademicWork`:

```lean
structure Book where
  title : String
  author : String

structure AcademicWork where
  author : String
  discipline : String

structure Textbook extends Book, AcademicWork

#check Textbook.toBook
```

Because the field `author` occurs in both `Book` and `AcademicWork`, the constructor `Textbook.mk` does not take both parents as arguments. Its signature is:

```lean
Textbook.mk (toBook : Book) (discipline : String) : Textbook
```

The conversion functions are:

```lean
Textbook.toBook (self : Textbook) : Book
```

```lean
Textbook.toAcademicWork (self : Textbook) : AcademicWork
```

The latter combines the `author` field of the included `Book` with the unbundled `Discipline` field, and is equivalent to:

```lean
def toAcademicWork (self : Textbook) : AcademicWork :=
  let .mk book discipline := self
  let .mk _title author := book
  .mk author discipline
```

The resulting structure's projections can be used as if its fields are simply the union of the parents' fields. The Lean elaborator automatically generates an appropriate projection when fields are used. Likewise, the field-based initialization and structure update notations hide the details of the encoding of inheritance. The encoding is, however, visible when using the constructor's name, when using anonymous constructor syntax, or when referring to fields by their index rather than their name.

Field Indices and Structure Inheritance

```lean
structure Pair (α : Type u) where
  fst : α
  snd : α
deriving Repr

structure Triple (α : Type u) extends Pair α where
  thd : α
deriving Repr

def coords : Triple Nat := {fst := 17, snd := 2, thd := 95}
```

Evaluating the first field index of `coords` yields the underlying `Pair`, rather than the contents of the field `fst`:

```lean
#eval coords.1
```

#lean-output("info")[
```text
{ fst := 17, snd := 2 }
```
]

The elaborator translates `coords.fst` into `coords.toPair.fst`.

No structure subtyping

Given these definitions of even numbers, even prime numbers, and a concrete even prime:

```lean
structure EvenNumber where
  val : Nat
  isEven : 2 ∣ val := by decide

structure EvenPrime extends EvenNumber where
  notOne : val ≠ 1 := by decide
  isPrime : ∀ n, n ≤ val → n ∣ val  → n = 1 ∨ n = val

def two : EvenPrime where
  val := 2
  isPrime := by
    intros
    repeat' (cases ‹Nat.le _ _›)
    all_goals omega

def printEven (num : EvenNumber) : IO Unit :=
  IO.print num.val
```

it is a type error to apply `printEven` directly to `two`:

```lean
#check printEven two
```

#lean-output("error")[
```text
Application type mismatch: The argument
  two
has type
  EvenPrime
but is expected to have type
  EvenNumber
in the application
  printEven two
```
]

because values of type `EvenPrime` are not also values of type `EvenNumber`.

The `#print` command displays the most important information about structure types, including the parent projections, all the fields with their default values, the constructor, and the field resolution order. When working with deep hierarchies that contain inheritance diamonds, this information can be very useful.

`#print` and Structure Types

This collection of structure types models a variety of bicycles, both electric and non-electric and both ordinary-sized and large family bicycles. The final structure type, `ElectricFamilyBike`, contains a diamond in its inheritance graph, because both `FamilyBike` and `ElectricBike` extend `Bicycle`.

```lean
structure Vehicle where
  wheels : Nat

structure Bicycle extends Vehicle where
  wheels := 2

structure ElectricVehicle extends Vehicle where
  batteries : Nat := 1

structure FamilyBike extends Bicycle where
  wheels := 3

structure ElectricBike extends Bicycle, ElectricVehicle

structure ElectricFamilyBike
    extends FamilyBike, ElectricBike where
  batteries := 2
```

The `#print` command displays the important information about each structure type:

```lean
#print ElectricBike
```

#lean-output("info")[
```text
structure ElectricBike : Type
number of parameters: 0
parents:
  ElectricBike.toBicycle : Bicycle
  ElectricBike.toElectricVehicle : ElectricVehicle
fields:
  Vehicle.wheels : Nat :=
    2
  ElectricVehicle.batteries : Nat :=
    1
constructor:
  ElectricBike.mk (toBicycle : Bicycle) (batteries : Nat) : ElectricBike
field notation resolution order:
  ElectricBike, Bicycle, ElectricVehicle, Vehicle
```
]

An `ElectricFamilyBike` has three wheels by default because `FamilyBike` precedes `Bicycle` in its resolution order:

```lean
#print ElectricFamilyBike
```

#lean-output("info")[
```text
structure ElectricFamilyBike : Type
number of parameters: 0
parents:
  ElectricFamilyBike.toFamilyBike : FamilyBike
  ElectricFamilyBike.toElectricBike : ElectricBike
fields:
  Vehicle.wheels : Nat :=
    3
  ElectricVehicle.batteries : Nat :=
    2
constructor:
  ElectricFamilyBike.mk (toFamilyBike : FamilyBike) (batteries : Nat) : ElectricFamilyBike
field notation resolution order:
  ElectricFamilyBike, FamilyBike, ElectricBike, Bicycle, ElectricVehicle, Vehicle
```
]

== Logical Model <inductive-types-logical-model>

=== Recursors <recursors>

Every inductive type is equipped with a recursor. The recursor is completely determined by the signatures of the type constructor and the constructors. Recursors have function types, but they are primitive and are not definable using `fun`.

==== Recursor Types <recursor-types>

The recursor takes the following parameters:

/ The inductive type's parameters: Because parameters are consistent, they can be abstracted over the entire recursor.
/ The _motive_: The motive determines the type of an application of the recursor. The motive is a function whose arguments are the type's indices and an instance of the type with these indices instantiated. The specific universe for the type that the motive determines depends on the inductive type's universe and the specific constructors—see the section on #link(<subsingleton-elimination>)[subsingleton elimination] for details.
/ A _minor premise_ for each constructor: For each constructor, the recursor expects a function that satisfies the motive for an arbitrary application of the constructor. Each minor premise abstracts over all of the constructor's parameters. If the constructor's parameter's type is the inductive type itself, then the minor premise additionally takes a parameter whose type is the motive applied to that parameter's value—this will receive the result of recursively processing the recursive parameter.
/ The _major premise_, or target: Finally, the recursor takes an instance of the type as an argument, along with any index values.

The result type of the recursor is the motive applied to these indices and the major premise.

The recursor for `Bool`

`Bool`'s recursor `Bool.rec` has the following parameters:

- The motive computes a type in any universe, given a `Bool`.
- There are minor premises for both constructors, in which the motive is satisfied for both `false` and `true`.
- The major premise is some `Bool`.

The return type is the motive applied to the major premise.

```lean
Bool.rec.{u} {motive : Bool → Sort u}
  (false : motive false)
  (true : motive true)
  (t : Bool) : motive t
```

The recursor for `List`

`List`'s recursor `List.rec` has the following parameters:

- The parameter `α` comes first, because the motive, minor premises, and major premise need to refer to it.
- The motive computes a type in any universe, given a `List α`. There is no connection between the universe levels `u` and `v`.
- There are minor premises for both constructors:

  - The motive is satisfied for `List.nil`
  - The motive should be satisfiable for any application of `List.cons`, given that it is satisfiable for the tail. The extra parameter `motive tail` is because `tail`'s type is a recursive occurrence of `List`.
- The major premise is some `List α`.

Once again, the return type is the motive applied to the major premise.

```lean
List.rec.{u, v} {α : Type v} {motive : List α → Sort u}
  (nil : motive [])
  (cons : (head : α) → (tail : List α) → motive tail →
    motive (head :: tail))
  (t : List α) : motive t
```

Recursor with parameters and indices

Given the definition of `EvenOddList`:

```lean
inductive EvenOddList (α : Type u) : Bool → Type u where
  | nil : EvenOddList α true
  | cons : α → EvenOddList α isEven → EvenOddList α (not isEven)
```

The recursor `EvenOddList.rec` is very similar to that for `List`. The difference comes from the presence of the index:

- The motive now abstracts over any arbitrary choice of index.
- The minor premise for `nil` applies the motive to `nil`'s index value `true`.
- The minor premise `cons` abstracts over the index value used in its recursive occurrence, and instantiates the motive with its negation.
- The major premise additionally abstracts over an arbitrary choice of index.

```lean
EvenOddList.rec.{u, v} {α : Type v}
  {motive : (isEven : Bool) → EvenOddList α isEven → Sort u}
  (nil : motive true EvenOddList.nil)
  (cons : {isEven : Bool} →
    (head : α) →
    (tail : EvenOddList α isEven) → motive isEven tail →
    motive (!isEven) (EvenOddList.cons head tail)) :
  {isEven : Bool} → (t : EvenOddList α isEven) → motive isEven t
```

When using a predicate (that is, a function that returns a `Prop`) for the motive, recursors express induction. The minor premises for non-recursive constructors are the base cases, and the additional arguments supplied to minor premises for constructors with recursive arguments are the induction hypotheses.

===== Subsingleton Elimination <subsingleton-elimination>

Proofs in Lean are computationally irrelevant. In other words, having been provided with *some* proof of a proposition, it should be impossible for a program to check *which* proof it has received. This is reflected in the types of recursors for inductively defined propositions or predicates. For these types, if there's more than one potential proof of the theorem then the motive may only return another `Prop`. If the type is structured such that there's only at most one proof anyway, then the motive may return a type in any universe. A proposition that has at most one inhabitant is called a _subsingleton_. Rather than obligating users to _prove_ that there's only one possible proof, a conservative syntactic approximation is used to check whether a proposition is a subsingleton. Propositions that fulfill both of the following requirements are considered to be subsingletons:

- There is at most one constructor.
- Each of the constructor's parameter types is either a `Prop`, a parameter, or an index.

`True` is a subsingleton

`True` is a subsingleton because it has one constructor, and this constructor has no parameters. Its recursor has the following signature:

```lean
True.rec.{u} {motive : True → Sort u}
  (intro : motive True.intro)
  (t : True) : motive t
```

`False` is a subsingleton

`False` is a subsingleton because it has no constructors. Its recursor has the following signature:

```lean
False.rec.{u} (motive : False → Sort u) (t : False) : motive t
```

Note that the motive is an explicit parameter. This is because it is not mentioned in any further parameters' types, so it could not be solved by unification.

`And` is a subsingleton

`And` is a subsingleton because it has one constructor, and both of the constructor's parameters' types are propositions. Its recursor has the following signature:

```lean
And.rec.{u} {a b : Prop} {motive : a ∧ b → Sort u}
  (intro : (left : a) → (right : b) → motive (And.intro left right))
  (t : a ∧ b) : motive t
```

`Or` is not a subsingleton

`Or` is not a subsingleton because it has more than one constructor. Its recursor has the following signature:

```lean
Or.rec {a b : Prop} {motive : a ∨ b → Prop}
  (inl : ∀ (h : a), motive (.inl h))
  (inr : ∀ (h : b), motive (.inr h))
  (t : a ∨ b) : motive t
```

The motive's type indicates that `Or.rec` can only be used to produce proofs. A proof of a disjunction can be used to prove something else, but there's no way for a program to inspect _which_ of the two disjuncts was true and used for the proof.

`Eq` is a subsingleton

`Eq` is a subsingleton because it has just one constructor, `Eq.refl`. This constructor instantiates `Eq`'s index with a parameter value, so all arguments are parameters:

```lean
Eq.refl.{u} {α : Sort u} (x : α) : Eq x x
```

Its recursor has the following signature:

```lean
Eq.rec.{u, v} {α : Sort v} {x : α}
  {motive : (y : α) → x = y → Sort u}
  (refl : motive x (.refl x))
  {y : α} (t : x = y) : motive y t
```

This means that proofs of equality can be used to rewrite the types of non-propositions.

==== Reduction <iota-reduction>

In addition to adding new constants to the logic, inductive type declarations also add new reduction rules. These rules govern the interaction between recursors and constructors; specifically recursors that have constructors as their major premise. This form of reduction is called _ι-reduction_ (iota reduction).

When the recursor's major premise is a constructor with no recursive parameters, the recursor application reduces to an application of the constructor's minor premise to the constructor's arguments. If there are recursive parameters, then these arguments to the minor premise are found by applying the recursor to the recursive occurrence.

=== Well-Formedness Requirements <well-formed-inductives>

Inductive type declarations are subject to a number of well-formedness requirements. These requirements ensure that Lean remains consistent as a logic when it is extended with the inductive type's new rules. They are conservative: there exist potential inductive types that do not undermine consistency, but that these requirements nonetheless reject.

==== Universe Levels <inductive-type-universe-levels>

Type constructors of inductive types must either inhabit a universe or a function type whose return type is a universe. Each constructor must inhabit a function type that returns a saturated application of the inductive type. If the inductive type's universe is `Prop`, then there are no further restrictions on universes, because `Prop` is impredicative. If the universe is not `Prop`, then the following must hold for each parameter to the constructor:

- If the constructor's parameter is a parameter (in the sense of parameters vs indices) of the inductive type, then this parameter's type may be no larger than the type constructor's universe.
- All other constructor parameters must be smaller than the type constructor's universe.

Universes, constructors, and parameters

`Either` is in the greater of its arguments' universes, because both are parameters to the inductive type:

```lean
inductive Either (α : Type u) (β : Type v) : Type (max u v) where
  | inl : α → Either α β
  | inr : β → Either α β
```

`CanRepr` is in a larger universe than the constructor parameter `α`, because `α` is not one of the inductive type's parameters:

```lean
inductive CanRepr : Type (u + 1) where
  | mk : (α : Type u) → [Repr α] → CanRepr
```

Constructorless inductive types may be in universes smaller than their parameters:

```lean
inductive Spurious (α : Type 5) : Type 0 where
```

It would, however, be impossible to add a constructor to `Spurious` without changing its levels.

==== Strict Positivity <strict-positivity>

All occurrences of the type being defined in the types of the parameters of the constructors must be in _strictly positive_ positions. A position is strictly positive if it is not in a function's argument type (no matter how many function types are nested around it) and it is not an argument of any expression other than type constructors of inductive types. This restriction rules out unsound inductive type definitions, at the cost of also ruling out some unproblematic ones.

Non-strictly-positive inductive types

The type `Bad` would make Lean inconsistent if it were not rejected:

```lean
inductive Bad where
  | bad : (Bad → Bad) → Bad
```

#lean-output("error")[
```text
(kernel) arg #1 of 'Bad.bad' has a non positive occurrence of the datatypes being declared
```
]

This is because it would be possible to write a circular argument that proves `False` under the assumption `Bad`. `Bad.bad` is rejected because the constructor's parameter has type `Bad → Bad`, which is a function type in which `Bad` occurs as an argument type.

This declaration of a fixed point operator is rejected, because `Fix` occurs as an argument to `f`:

```lean
inductive Fix (f : Type u → Type u) where
  | fix : f (Fix f) → Fix f
```

#lean-output("error")[
```text
(kernel) arg #2 of 'Fix.fix' contains a non valid occurrence of the datatypes being declared
```
]

`Fix.fix` is rejected because `f` is not a type constructor of an inductive type, but `Fix` itself occurs as an argument to it. In this case, `Fix` is also sufficient to construct a type equivalent to `Bad`:

```lean
def Bad : Type := Fix fun t => t → t
```

==== Prop vs Type <prop-vs-type>

Lean rejects universe-polymorphic types that could not, in practice, be used polymorphically. This could arise if certain instantiations of the universe parameters would cause the type itself to be a `Prop`. If this type is not a subsingleton, then its recursor can only target propositions (that is, the motive must return a `Prop`). These types only really make sense as `Prop`s themselves, so the universe polymorphism is probably a mistake. Because they are largely useless, Lean's inductive type elaborator has not been designed to support these types.

When such universe-polymorphic inductive types are indeed subsingletons, it can make sense to define them. Lean's standard library defines `PUnit` and `PEmpty`. To define a subsingleton that can inhabit `Prop` or a `Type`, set the option `bootstrap.inductiveCheckResultingUniverse` to `false`.

```lean
true
```

Overly-universe-polymorphic `Bool`

Defining a version of `Bool` that can be in any universe is not allowed:

```lean
inductive PBool : Sort u where
  | true
  | false
```

#lean-output("error")[
```text
Invalid universe polymorphic resulting type: The resulting universe is not `Prop`, but it may be `Prop` for some parameter values:
  Sort u

Hint: A possible solution is to use levels of the form `max 1 _` or `_ + 1` to ensure the universe is of the form `Type _`
```
]

=== Constructions for Termination Checking <recursor-elaboration-helpers>

In addition to the type constructor, constructors, and recursors that Lean's core type theory prescribes for inductive types, Lean constructs a number of useful helpers. First, the equation compiler (which translates recursive functions with pattern matching in to applications of recursors) makes use of these additional constructs:

- `recOn` is a version of the recursor in which the major premise is prior to the minor premise for each constructor.
- `casesOn` is a version of the recursor in which the major premise is prior to the minor premise for each constructor, and recursive arguments do not yield induction hypotheses. It expresses case analysis rather than primitive recursion.
- `below` computes a type that, for some motive, expresses that _all_ inhabitants of the inductive type that are subtrees of the major premise satisfy the motive. It transforms a motive for induction or primitive recursion into a motive for strong recursion or strong induction.
- `brecOn` is a version of the recursor in which `below` is used to provide access to all subtrees, rather than just immediate recursive parameters. It represents strong induction.
- `noConfusion` is a general statement from which injectivity and disjointness of constructors can be derived.
- `noConfusionType` is the motive used for `noConfusion` that determines what the consequences of two constructors being equal would be. For separate constructors, this is `False`; if both constructors are the same, then the consequence is the equality of their respective parameters.

These constructions follow the description in .

For well-founded recursion, it is frequently useful to have a generic notion of size available. This is captured in the `SizeOf` class.

`SizeOf` is a typeclass automatically derived for every inductive type,
which equips the type with a "size" function to `Nat`.
The default instance defines each constructor to be `1` plus the sum of the
sizes of all the constructor fields.

This is used for proofs by well-founded induction, since every field of the
constructor has a smaller size than the constructor itself,
and in many cases this will suffice to do the proof that a recursive function
is only called on smaller values.
If the default proof strategy fails, it is recommended to supply a custom
size measure using the `termination_by` argument on the function definition.

```lean
SizeOf.mk.{u}
```

The "size" of an element, a natural number which decreases on fields of
each inductive type.

== Run-Time Representation <run-time-inductives>

An inductive type's run-time representation depends both on how many constructors it has, how many arguments each constructor takes, and whether these arguments are relevant.

=== Exceptions <inductive-types-runtime-special-support>

Not every inductive type is represented as indicated here—some inductive types have special support from the Lean compiler:

- The representation of the fixed-width integer types `UInt8`, …, `UInt64`, `Int8`, …, `Int64`, and `USize` depends on whether the code is compiled for a 32- or 64-bit architecture. Their representation is described #cross-link("/chapters/21-basic-types/04-fixed-ints.typ")[in a dedicated section].
- `Char` is represented by `uint32_t`. Because `Char` values never require more than 21 bits, they are always unboxed.
- `Float` is represented by a pointer to a Lean object that contains a “double”.
- An _enum inductive_ type of at least 2 and at most $2^(32)$ constructors, each of which has no parameters, is represented by the first type of `uint8_t`, `uint16_t`, `uint32_t` that is sufficient to assign a unique value to each constructor. For example, the type `Bool` is represented by `uint8_t`, with values `0` for `false` and `1` for `true`.
- `Decidable α` is represented the same way as `Bool`
- `Nat` and `Int` are represented by `lean_object *`. Their representations are described in more detail in #cross-link("/chapters/21-basic-types/01-nat.typ")[the section on natural numbers] and #cross-link("/chapters/21-basic-types/02-int.typ")[the section on integers].

=== Relevance <inductive-types-runtime-relevance>

Types and proofs have no run-time representation. That is, if an inductive type is a `Prop`, then its values are erased prior to compilation. Similarly, all theorem statements and types are erased. Types with run-time representations are called _relevant_, while types without run-time representations are called _irrelevant_.

Types are irrelevant

Even though `List.cons` has the following signature, which indicates three parameters:

```lean
List.cons.{u} {α : Type u} : α → List α → List α
```

its run-time representation has only two, because the type argument is run-time irrelevant.

Proofs are irrelevant

Even though `Fin.mk` has the following signature, which indicates three parameters:

```lean
Fin.mk {n : Nat} (val : Nat) : val < n → Fin n
```

its run-time representation has only two, because the proof is erased.

In most cases, irrelevant values simply disappear from compiled code. However, in cases where some representation is required (such as when they are arguments to polymorphic constructors), they are represented by a trivial value.

=== Trivial Wrappers <inductive-types-trivial-wrappers>

An inductive type is a trivial wrapper if it has exactly one constructor and that constructor has exactly one run-time relevant parameter. Trivial wrappers are represented identically to their constructor's parameter in the following circumstances:

- The inductive type is private.
- The type is public, and the public scope of the module in which it is defined contains enough information to determine that it is a trivial wrapper.
- The type is defined in a source file that is not a module.

Zero-Overhead Subtypes

The structure `Subtype` bundles an element of some type with a proof that it satisfies a predicate. Its constructor takes four arguments, but three of them are irrelevant:

```lean
Subtype.mk.{u} {α : Sort u} {p : α → Prop}
  (val : α) (property : p val) : Subtype p
```

Thus, subtypes impose no runtime overhead in compiled code, and are represented identically to the type of the `val` field.

Signed Integers

The signed integer types `Int8`, …, `Int64`, `ISize` are structures with a single field that wraps the corresponding unsigned integer type. They are represented by the unsigned C types `uint8_t`, …, `uint64_t`, `size_t`, respectively, because they have a trivial structure.

=== Other Inductive Types <inductive-types-standard-representation>

If an inductive type doesn't fall into one of the categories above, then its representation is determined by its constructors. Constructors without relevant parameters are represented by their index into the list of constructors, as unboxed unsigned machine integers (scalars). Constructors with relevant parameters are represented as an object with a header, the constructor's index, an array of pointers to other objects, and then arrays of scalar fields sorted by their types. The header tracks the object's reference count and other necessary bookkeeping.

Recursive functions are compiled as they are in most programming languages, rather than by using the inductive type's recursor. Elaborating recursive functions to recursors serves to provide reliable termination evidence, not executable code.

==== FFI <inductive-types-ffi>

From the perspective of C, these other inductive types are represented by `lean_object *`. Each constructor is stored as a `lean_ctor_object`, and `lean_is_ctor` will return true.

There are no guarantees about the exact layout of fields in a constructor object; the compiler is free to select any layout. Thus, constructor objects should only be created or unpacked by functions defined in Lean code. These functions can be made available to C via the `export` attribute. Because the resulting C and Lean code call symbols defined in each other, they should be linked together. Each C should be compiled to an object file using a custom target in Lake and added to the Lean library configuration's `moreLinkObjs` field.

== Mutual Inductive Types <mutual-inductive-types>

Inductive types may be mutually recursive. Mutually recursive definitions of inductive types are specified by defining the types in a `mutual ... end` block.

Mutually Defined Inductive Types

The type `EvenOddList` in a prior example used a Boolean index to select whether the list in question should have an even or odd number of elements. This distinction can also be expressed by the choice of one of two mutually inductive types `EvenList` and `OddList`:

```lean
mutual
  inductive EvenList (α : Type u) : Type u where
    | nil : EvenList α
    | cons : α → OddList α → EvenList α
  inductive OddList (α : Type u) : Type u where
    | cons : α → EvenList α → OddList α
end

example : EvenList String := .cons "x" (.cons "y" .nil)
example : OddList String := .cons "x" (.cons "y" (.cons "z" .nil))
```

```lean
example : OddList String := .cons "x" (.cons "y" .nil)
```

#lean-output("error")[
```text
Unknown constant `OddList.nil`

Note: Inferred this name from the expected resulting type of `.nil`:
  OddList String
```
]

=== Requirements <mutual-inductive-types-requirements>

The inductive types declared in a `mutual` block are considered as a group; they must collectively satisfy generalized versions of the well-formedness criteria for non-mutually-recursive inductive types. This is true even if they could be defined without the `mutual` block, because they are not in fact mutually recursive.

==== Mutual Dependencies <mutual-inductive-types-dependencies>

Each type constructor's signature must be able to be elaborated without reference to the other inductive types in the `mutual` group. In other words, the inductive types in the `mutual` group may not take each other as arguments. The constructors of each inductive type may mention the other type constructors in the group in their parameter types, with restrictions that are a generalization of those for recursive occurrences in non-mutual inductive types.

Mutual inductive type constructors may not mention each other

These inductive types are not accepted by Lean:

```lean
mutual
  inductive FreshList (α : Type) (r : α → α → Prop) : Type where
    | nil : FreshList α r
    | cons (x : α) (xs : FreshList α r) (fresh : Fresh r x xs)
  inductive Fresh
      (r : α → FreshList α → Prop) :
      α → FreshList α r → Prop where
    | nil : Fresh r x .nil
    | cons : r x y → (f : Fresh r x ys) → Fresh r x (.cons y ys f)
end
```

The type constructors may not refer to the other type constructors in the `mutual` group, so `FreshList` is not in scope in the type constructor of `Fresh`:

#lean-output("error")[
```text
Unknown identifier `FreshList`
```
]

==== Parameters Must Match <mutual-inductive-types-same-parameters>

All inductive types in the `mutual` group must have the same parameters. Their indices may differ.

Differing numbers of parameters

Even though `Both` and `Optional` are not mutually recursive, they are declared in the same `mutual` block and must therefore have identical parameters:

```lean
mutual
  inductive Both (α : Type u) (β : Type v) where
    | mk : α → β → Both α β
  inductive Optional (α : Type u) where
    | none
    | some : α → Optional α
end
```

#lean-output("error")[
```text
Invalid mutually inductive types: `Optional` has 1 parameter(s), but the preceding type `Both` has 2

Note: All inductive types declared in the same `mutual` block must have the same parameters
```
]

Differing parameter types

Even though `Many` and `Optional` are not mutually recursive, they are declared in the same `mutual` block and must therefore have identical parameters. They both have exactly one parameter, but `Many`'s parameter is not necessarily in the same universe as `Optional`'s:

```lean
mutual
  inductive Many (α : Type) : Type u where
    | nil : Many α
    | cons : α → Many α → Many α
  inductive Optional (α : Type u) where
    | none
    | some : α → Optional α
end
```

#lean-output("error")[
```text
Invalid mutually inductive types: Parameter `α` has type
  Type u
of sort `Type (u + 1)` but is expected to have type
  Type
of sort `Type 1`
```
]

==== Universe Levels <mutual-inductive-types-same-universe>

The universe levels of each inductive type in a mutual group must obey the same requirements as non-mutually-recursive inductive types. Additionally, all the inductive types in a mutual group must be in the same universe, which implies that their constructors are similarly limited with respect to their parameters' universes.

Universe mismatch

These mutually-inductive types are a somewhat complicated way to represent run-length encoding of a list:

```lean
mutual
  inductive RLE : List α → Type where
  | nil : RLE []
  | run (x : α) (n : Nat) :
    n ≠ 0 → PrefixRunOf n x xs ys → RLE ys → RLE xs

  inductive PrefixRunOf : Nat → α → List α → List α → Type where
  | zero
    (noMore : ¬∃zs, xs = x :: zs := by simp) :
    PrefixRunOf 0 x xs xs
  | succ :
    PrefixRunOf n x xs ys →
    PrefixRunOf (n + 1) x (x :: xs) ys
end

example : RLE [1, 1, 2, 2, 3, 1, 1, 1] :=
  .run 1 2 (by decide) (.succ (.succ .zero)) <|
  .run 2 2 (by decide) (.succ (.succ .zero)) <|
  .run 3 1 (by decide) (.succ .zero) <|
  .run 1 3 (by decide) (.succ (.succ (.succ (.zero)))) <|
  .nil
```

Specifying `PrefixRunOf` as a `Prop` would be sensible, but it cannot be done because the types would be in different universes:

```lean
mutual
  inductive RLE : List α → Type where
  | nil : RLE []
  | run
    (x : α) (n : Nat) :
    n ≠ 0 → PrefixRunOf n x xs ys → RLE ys →
    RLE xs

  inductive PrefixRunOf : Nat → α → List α → List α → Prop where
  | zero
    (noMore : ¬∃zs, xs = x :: zs := by simp) :
    PrefixRunOf 0 x xs xs
  | succ :
    PrefixRunOf n x xs ys →
    PrefixRunOf (n + 1) x (x :: xs) ys
end
```

#lean-output("error")[
```text
Invalid mutually inductive types: The resulting type of this declaration
  Prop
differs from a preceding one
  Type

Note: All inductive types declared in the same `mutual` block must belong to the same type universe
```
]

This particular property can be expressed by separately defining the well-formedness condition and using a subtype:

```lean
def RunLengths α := List (α × Nat)
def NoRepeats : RunLengths α → Prop
  | [] => True
  | [_] => True
  | (x, _) :: ((y, n) :: xs) =>
    x ≠ y ∧ NoRepeats ((y, n) :: xs)
def RunsMatch : RunLengths α → List α → Prop
  | [], [] => True
  | (x, n) :: xs, ys =>
    ys.take n = List.replicate n x ∧
    RunsMatch xs (ys.drop n)
  | _, _ => False
def NonZero : RunLengths α → Prop
  | [] => True
  | (_, n) :: xs => n ≠ 0 ∧ NonZero xs
structure RLE (xs : List α) where
  rle : RunLengths α
  noRepeats : NoRepeats rle
  runsMatch : RunsMatch rle xs
  nonZero : NonZero rle

example : RLE [1, 1, 2, 2, 3, 1, 1, 1] where
  rle := [(1, 2), (2, 2), (3, 1), (1, 3)]
  noRepeats := by simp [NoRepeats]
  runsMatch := by simp [RunsMatch]
  nonZero := by simp [NonZero]
```

==== Positivity <mutual-inductive-types-positivity>

Each inductive type that is defined in the `mutual` group may occur only strictly positively in the types of the parameters of the constructors of all the types in the group. In other words, in the type of each parameter to each constructor in all the types of the group, none of the type constructors in the group occur to the left of any arrows, and none of them occur in argument positions unless they are an argument to an inductive type's type constructor.

Mutual strict positivity

In the following mutual group, `Tm` occurs in a negative position in the argument to `Binding.scope`:

```lean
mutual
  inductive Tm where
    | app : Tm → Tm → Tm
    | lam : Binding → Tm
  inductive Binding where
    | scope : (Tm → Tm) → Binding
end
```

Because `Tm` is part of the same mutual group, it must occur only strictly positively in the arguments to the constructors of `Binding`. It occurs, however, negatively:

#lean-output("error")[
```text
(kernel) arg #1 of 'Binding.scope' has a non positive occurrence of the datatypes being declared
```
]

Nested positions

The definitions of `LocatedStx` and `Stx` satisfy the positivity condition because the recursive occurrences are not to the left of any arrows and, when they are arguments, they are arguments to inductive type constructors.

```lean
mutual
  inductive LocatedStx where
    | mk (line col : Nat) (val : Stx)
  inductive Stx where
    | atom (str : String)
    | node (kind : String) (args : List LocatedStx)
end
```

=== Recursors <mutual-inductive-types-recursors>

Mutual inductive types are provided with primitive recursors, just like non-mutually-defined inductive types. These recursors take into account that they must process the other types in the group, and thus will have a motive for each inductive type. Because all inductive types in the `mutual` group are required to have identical parameters, the recursors still take the parameters first, abstracting them over the motives and the rest of the recursor. Additionally, because the recursor must process the group's other types, it will require cases for each constructor of each of the types in the group. The actual dependency structure between the types is not taken into account; even if an additional motive or constructor case is not really required due to there being fewer mutual dependencies than there could be, the generated recursor still requires them.

Even and odd

```lean
mutual
  inductive Even : Nat → Prop where
    | zero : Even 0
    | succ : Odd n → Even (n + 1)
  inductive Odd : Nat → Prop where
    | succ : Even n → Odd (n + 1)
end
```

```lean
Even.rec
  {motive_1 : (a : Nat) → Even a → Prop}
  {motive_2 : (a : Nat) → Odd a → Prop}
  (zero : motive_1 0 Even.zero)
  (succ : {n : Nat} → (a : Odd n) → motive_2 n a → motive_1 (n + 1) (Even.succ a)) :
  (∀ {n : Nat} (a : Even n), motive_1 n a → motive_2 (n + 1) (Odd.succ a)) →
  ∀ {a : Nat} (t : Even a), motive_1 a t
```

```lean
Odd.rec
  {motive_1 : (a : Nat) → Even a → Prop}
  {motive_2 : (a : Nat) → Odd a → Prop}
  (zero : motive_1 0 Even.zero)
  (succ : ∀ {n : Nat} (a : Odd n), motive_2 n a → motive_1 (n + 1) (Even.succ a)) :
  (∀ {n : Nat} (a : Even n), motive_1 n a → motive_2 (n + 1) (Odd.succ a)) → ∀ {a : Nat} (t : Odd a), motive_2 a t
```

Spuriously mutual types

The types `Two` and `Three` are defined in a mutual block, even though they do not refer to each other:

```lean
mutual
  inductive Two (α : Type) where
    | mk : α → α → Two α
  inductive Three (α : Type) where
    | mk : α → α → α → Three α
end
```

`Two`'s recursor, `Two.rec`, nonetheless requires a motive and a case for `Three`:

```lean
Two.rec.{u} {α : Type}
  {motive_1 : Two α → Sort u}
  {motive_2 : Three α → Sort u}
  (mk : (a a_1 : α) → motive_1 (Two.mk a a_1)) :
  ((a a_1 a_2 : α) → motive_2 (Three.mk a a_1 a_2)) → (t : Two α) → motive_1 t
```

=== Run-Time Representation <mutual-inductive-types-run-time>

Mutual inductive types are represented identically to #link(<run-time-inductives>)[non-mutual inductive types] in compiled code and in the runtime. The restrictions on mutual inductive types exist to ensure Lean's consistency as a logic, and do not impact compiled code.

=== Nested Inductive Types <nested-inductive-types>

_Nested inductive types_ are inductive types in which recursive occurrences of the type being defined are parameters to other inductive type constructors. These recursive occurrences are “nested” underneath the other type constructors. Nested inductive types that satisfy certain requirements can be translated into mutual inductive types; this translation demonstrates that they are sound. Internally, the kernel performs this translation; if it succeeds, then the _original_ nested inductive type is accepted. This avoids performance and usability issues that would arise from details of the translation surfacing.

Nested recursive occurrences must satisfy the following requirements:

- They must be nested _directly_ under an inductive type's type constructor. Terms that reduce to such nested occurrences are not accepted.
- Local variables such as the constructor's parameters may not occur in the arguments to the nested occurrence.
- The nested occurrences must occur strictly positively. They must occur strictly positively in the position in which they are nested, and the type constructor in which they are nested must itself occur in a strictly positive position.
- Constructor parameters whose types include nested occurrences may not be used in ways that rely on the specific choice of outer type constructor. The translated version will not be usable in those contexts.
- Nested occurrences may not be used as parameters to the outer type constructor that occur in the types of the outer type's indices.

Nested Inductive Types

Instead of using two constructors, the natural numbers can be defined using `Option`:

```lean
inductive ONat : Type where
  | mk (pred : Option ONat)
```

Arbitrarily-branching trees, also known as _rose trees_, are nested inductive types:

```lean
inductive RTree (α : Type u) : Type u where
  | empty
  | node (val : α) (children : List (RTree α))
```

Invalid Nested Inductive Types

This declaration of arbitrarily-branching rose trees declares an alias for `List`, rather than using `List` directly:

```lean
abbrev Children := List

inductive RTree (α : Type u) : Type u where
  | empty
  | node (val : α) (children : Children (RTree α))
```

#lean-output("error")[
```text
(kernel) arg #3 of 'RTree.node' contains a non valid occurrence of the datatypes being declared
```
]

This declaration of arbitrarily-branching rose trees tracks the depth of the tree using an index. The constructor `DRTree.node` has an automatic implicit parameter `n` that represents the depths of all sub-trees. However, local variables such as constructor parameters are not permitted as arguments to nested occurrences:

```lean
inductive DRTree (α : Type u) : Nat → Type u where
  | empty : DRTree α 0
  | node (val : α) (children : List (DRTree α n)) : DRTree α (n + 1)
```

This declaration includes a non-strictly-positive occurrence of the inductive type, nested under an `Option`:

```lean
inductive WithCheck where
  | done
  | check (f : Option WithCheck → Bool)
```

#lean-output("error")[
```text
(kernel) arg #1 of 'WithCheck.check' has a non positive occurrence of the datatypes being declared
```
]

This rose tree has a branching factor that's limited by its parameter:

```lean
inductive BRTree (branches : Nat) (α : Type u) : Type u where
  | mk :
    (children : List (BRTree branches α)) →
    children.length < branches →
    BRTree branches α
```

Only nested inductive types that can be translated to mutual inductive types are allowed. However, translating this type would require a translation of `List.length` to the translated types, but function definitions may not occur in mutual blocks with inductive types. The resulting error message shows that the function was not translated, but was applied to a term of the translated type:

#lean-output("error")[
```text
(kernel) application type mismatch
  List.length children
argument has type
  _nested.List_1
but function has type
  List (BRTree branches α) → Nat
```
]

It is acceptable to use the parameter with the nested occurrence with fully polymorphic functions, such as `id`:

```lean
inductive RTree'' (α : Type u) : Type u where
  | mk :
    (children : List (BRTree branches α)) →
    id children = children →
    BRTree branches α
```

In this case, the function applies equally well to the translated version as it does to the original.

The translation from nested inductive types to mutual inductive types proceeds as follows:

/ Nested occurrences become inductive types: Nested occurrences of the inductive type are translated into new inductive types in the same mutual group, which replace the original nested occurrences. These new inductive types have the same constructors as the outer inductive type, except the original parameters are instantiated by the translated version of the type. The original inductive type becomes an alias for the version in which the nested occurrences have been rewritten. This process is repeated if the resulting type is also a nested inductive type (e.g. a type nested under `Array` becomes a type nested under `List`, because `Array`'s constructor takes a `List`).
/ Conversions to and from the nested types: Conversions between the outer inductive type applied to the new alias and the generated auxiliary types are generated. These conversions are then proved to be mutual inverses.
/ Constructor reconstruction: Each constructor of the original type is defined as a function that returns the constructor of the translated type, after applying the appropriate conversions.
/ Recursor reconstruction: The recursor for the nested inductive type is constructed from the recursor for the translated type. In the translation, the motives for the nested occurrences are composed with the conversion functions and the minor premises use them as needed. The proofs that the conversion functions are mutually inverse are needed because the encoded constructors convert in one direction, but end up applied to the result of the conversion in the other direction.

Translating Nested Inductive Types

This nested inductive type represents the natural numbers:

```lean
inductive ONat where
  | mk (pred : Option ONat) : ONat

#check ONat.rec
```

The first step in the internal translation is to replace the nested occurrences with auxiliary inductive types that “inline” the resulting type. In this case, the nested occurrence is under `Option`; thus, the auxiliary type has the constructors of `Option`, with `ONat'` substituted for the type parameter:

```lean
mutual
inductive ONat' where
  | mk (pred : OptONat) : ONat'

inductive OptONat where
  | none
  | some : ONat' → OptONat
end
```

`ONat'` is the encoding of `ONat`:

```lean
def ONat := ONat'
```

The next step is to define conversion functions that translate the original nested type to and from the auxiliary type:

```lean
def OptONat.ofOption : Option ONat → OptONat
  | Option.none => OptONat.none
  | Option.some o => OptONat.some o
def OptONat.toOption : OptONat → Option ONat
  | OptONat.none => Option.none
  | OptONat.some o => Option.some o
```

These conversion functions are mutually inverse:

```lean
def OptONat.to_of_eq_id o :
    OptONat.toOption (ofOption o) = o := by
  cases o <;> rfl
def OptONat.of_to_eq_id o :
    OptONat.ofOption (OptONat.toOption o) = o := by
  cases o <;> rfl
```

The original constructor is translated to an application of the translation's corresponding constructor, with the appropriate conversion applied for the nested occurrence:

```lean
def ONat.mk (pred : Option ONat) : ONat :=
  ONat'.mk (.ofOption pred)
```

Finally, the original type's recursor can be translated. The translated recursor uses the translated type's recursor. The original nested occurrences are translated using the conversions, and the proofs that the conversions are mutually inverse are used to rewrite types as needed.

```lean
noncomputable def ONat.rec
    {motive1 : ONat → Sort u}
    {motive2 : Option ONat → Sort u}
    (h1 :
      (pred : Option ONat) → motive2 pred →
      motive1 (ONat.mk pred))
    (h2 : motive2 none)
    (h3 : (o : ONat) → motive1 o → motive2 (some o)) :
    (t : ONat) → motive1 t :=
  @ONat'.rec motive1 (motive2 ∘ OptONat.toOption)
    (fun pred ih =>
      OptONat.of_to_eq_id pred ▸ h1 pred.toOption ih)
    h2
    h3
```

=== Lattice-Theoretic Inductive and Coinductive Predicates

The syntax of inductive type declarations can be used to specify both inductive and coinductive predicates. These are not a built-in feature of Lean's type system, but are instead elaborated to a suitable encoding. They are described in #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[a dedicated section].
