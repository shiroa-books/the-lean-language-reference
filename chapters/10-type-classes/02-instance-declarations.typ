#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "10.2. Instance Declarations")

#metadata(none) <instance-declarations>

The syntax of instance declarations is almost identical to that of definitions. The only syntactic differences are that the keyword `def` is replaced by `instance` and the name is optional:

Instance Declarations

Most instances define each method using `where` syntax:

However, type classes are inductive types, so instances can be constructed using any expression with an appropriate type:

Instances may also be defined by cases; however, this feature is rarely used outside of `Decidable` instances:

Instances defined with explicit terms often consist of either anonymous constructors (`⟨...⟩`) wrapping method implementations or of invocations of `inferInstanceAs` on definitionally equal types.

Elaboration of instances is almost identical to the elaboration of ordinary definitions, with the exception of the caveats documented below. If no name is provided, then one is created automatically. It is possible to refer to this generated name directly, but the algorithm used to generate the names has changed in the past and may change in the future. It's better to explicitly name instances that will be referred to directly. After elaboration, the new instance is registered as a candidate for instance search. Adding the attribute `instance` to a name can be used to mark any other defined name as a candidate.

Instance Name Generation

Following these declarations:

```lean
structure NatWrapper where
  val : Nat

instance : BEq NatWrapper where
  beq
    | ⟨x⟩, ⟨y⟩ => x == y
```

the name `instBEqNatWrapper` refers to the new instance.

Variations in Instance Definitions

Given this structure type:

```lean
structure NatWrapper where
  val : Nat
```

all of the following ways of defining a `BEq` instance are equivalent:

```lean
instance : BEq NatWrapper where
  beq
    | ⟨x⟩, ⟨y⟩ => x == y

instance : BEq NatWrapper :=
  ⟨fun x y => x.val == y.val⟩

instance : BEq NatWrapper :=
  ⟨fun ⟨x⟩ ⟨y⟩ => x == y⟩
```

Aside from introducing different names into the environment, the following are also equivalent:

```lean
@[instance]
def instBeqNatWrapper : BEq NatWrapper where
  beq
    | ⟨x⟩, ⟨y⟩ => x == y

instance : BEq NatWrapper :=
  ⟨fun x y => x.val == y.val⟩

instance : BEq NatWrapper :=
  ⟨fun ⟨x⟩ ⟨y⟩ => x == y⟩
```

== Recursive Instances <recursive-instances>

Functions defined in `where` structure definition syntax are not recursive. Because instance declaration is a version of structure definition, type class methods are also not recursive by default. Instances for recursive inductive types are common, however. There is a standard idiom to work around this limitation: define a recursive function independently of the instance, and then refer to it in the instance definition. By convention, these recursive functions have the name of the corresponding method, but are defined in the type's namespace.

Instances are not recursive

Given this definition of `NatTree`:

```lean
inductive NatTree where
  | leaf
  | branch (left : NatTree) (val : Nat) (right : NatTree)
```

the following `BEq` instance fails:

```lean
instance : BEq NatTree where
  beq
    | .leaf, .leaf =>
      true
    | .branch l1 v1 r1, .branch l2 v2 r2 =>
      l1 == l2 && v1 == v2 && r1 == r2
    | _, _ =>
      false
```

with errors in both the left and right recursive calls that read:

#lean-output("error")[
```text
failed to synthesize instance of type class
  BEq NatTree

Hint: Adding the command `deriving instance BEq for NatTree` may allow Lean to derive the missing instance.
```
]

Given a suitable recursive function, such as `NatTree.beq`:

```lean
def NatTree.beq : NatTree → NatTree → Bool
  | .leaf, .leaf =>
    true
  | .branch l1 v1 r1, .branch l2 v2 r2 =>
    NatTree.beq l1 l2 && v1 == v2 && NatTree.beq r1 r2
  | _, _ =>
    false
```

the instance can be created in a second step:

```lean
instance : BEq NatTree where
  beq := NatTree.beq
```

or, equivalently, using anonymous constructor syntax:

```lean
instance : BEq NatTree := ⟨NatTree.beq⟩
```

Furthermore, instances are not available for instance synthesis during their own definitions. They are first marked as being available for instance synthesis after they are defined. Nested inductive types, in which the recursive occurrence of the type occurs as a parameter to some other inductive type, may require an instance to be available to write even the recursive function. The standard idiom to work around this limitation is to create a local instance in a recursively-defined function that includes a reference to the function being defined, taking advantage of the fact that instance synthesis may use every binding in the local context with the right type.

Instances for nested types

In this definition of `NatRoseTree`, the type being defined occurs nested under another inductive type constructor (`Array`):

```lean
inductive NatRoseTree where
  | node (val : Nat) (children : Array NatRoseTree)
```

Checking the equality of rose trees requires checking equality of arrays. However, instances are not typically available for instance synthesis during their own definitions, so the following definition fails, even though `NatRoseTree.beq` is a recursive function and is in scope in its own definition.

```lean
def NatRoseTree.beq : (tree1 tree2 : NatRoseTree) → Bool
  | .node val1 children1, .node val2 children2 =>
    val1 == val2 &&
    children1 == children2
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  BEq (Array NatRoseTree)

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

To solve this, a local `BEq NatRoseTree` instance may be `let`-bound:

```lean
partial def NatRoseTree.beq : (tree1 tree2 : NatRoseTree) → Bool
  | .node val1 children1, .node val2 children2 =>
    let _ : BEq NatRoseTree := ⟨NatRoseTree.beq⟩
    val1 == val2 &&
    children1 == children2
```

The use of array equality on the children finds the let-bound instance during instance synthesis.

== Instances of `class inductive`s <class-inductive-instances>

Many instances have function types: any instance that itself recursively invokes instance search is a function, as is any instance with implicit parameters. While most instances only project method implementations from their own instance parameters, instances of class inductive types typically pattern-match one or more of their arguments, allowing the instance to select the appropriate constructor. This is done using ordinary Lean function syntax. Just as with other instances, the function in question is not available for instance synthesis in its own definition.

An instance for a sum class

Because `DecidableEq α` is an abbreviation for `(a b : α) → Decidable (Eq a b)`, its arguments can be used directly, as in this example:

```lean
inductive ThreeChoices where
  | yes | no | maybe

instance : DecidableEq ThreeChoices
  | .yes,   .yes   =>
    .isTrue rfl
  | .no,    .no    =>
    .isTrue rfl
  | .maybe, .maybe =>
    .isTrue rfl
  | .yes,   .maybe | .yes,   .no
  | .maybe, .yes   | .maybe, .no
  | .no,    .yes   | .no,    .maybe =>
    .isFalse nofun
```

A recursive instance for a sum class

The type `StringList` represents monomorphic lists of strings:

```lean
inductive StringList where
  | nil
  | cons (hd : String) (tl : StringList)
```

In the following attempt at defining a `DecidableEq` instance, instance synthesis invoked while elaborating the inner `if` fails because the instance is not available for instance synthesis in its own definition:

```lean
instance : DecidableEq StringList
  | .nil, .nil => .isTrue rfl
  | .cons h1 t1, .cons h2 t2 =>
    if h : h1 = h2 then
      if h' : t1 = t2 then
        .isTrue (by simp [*])
      else
        .isFalse (by intro hEq; cases hEq; trivial)
    else
      .isFalse (by intro hEq; cases hEq; trivial)
  | .nil, .cons _ _ | .cons _ _, .nil => .isFalse nofun
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  Decidable (t1 = t2)

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

However, because it is an ordinary Lean function, it can recursively refer to its own explicitly-provided name:

```lean
instance instDecidableEqStringList : DecidableEq StringList
  | .nil, .nil => .isTrue rfl
  | .cons h1 t1, .cons h2 t2 =>
    let _ : Decidable (t1 = t2) :=
      instDecidableEqStringList t1 t2
    if h : h1 = h2 then
      if h' : t1 = t2 then
        .isTrue (by simp [*])
      else
        .isFalse (by intro hEq; cases hEq; trivial)
    else
      .isFalse (by intro hEq; cases hEq; trivial)
  | .nil, .cons _ _ | .cons _ _, .nil => .isFalse nofun
```

== Instance Priorities <instance-priorities>

Instances may be assigned _priorities_. During instance synthesis, higher-priority instances are preferred; see #cross-link("/chapters/10-type-classes/03-instance-synth.typ")[the section on instance synthesis] for details of instance synthesis.

Instance Priorities

Priorities may be numeric:

If no priority is specified, the default priority that corresponds to 1000 is used:

Three named priorities are available when numeric values are too fine-grained, corresponding to 100, 500, and 10000 respectively. The `mid` priority is lower than `default`.

Finally, priorities can be added and subtracted, so `default + 2` is a valid priority, corresponding to 1002:

== Default Instances <default-instances>

The `default_instance` attribute specifies that an instance #cross-link("/chapters/10-type-classes/03-instance-synth.typ")[should be used as a fallback in situations where there is not enough information to select it otherwise]. If no priority is specified, then the default priority `default` is used.

The `default_instance` Attribute

Default Instances

A default instance of `OfNat Nat` is used to select `Nat` for natural number literals in the absence of other type information. It is declared in the Lean standard library with priority 100. Given this representation of even numbers, in which an even number is represented by half of it:

```lean
structure Even where
  half : Nat
```

the following instances allow numeric literals to be used for small `Even` values (a limit on the depth of type class instance search prevents them from being used for arbitrarily large literals):

```lean
instance ofNatEven0 : OfNat Even 0 where
  ofNat := ⟨0⟩

instance ofNatEvenPlusTwo [OfNat Even n] : OfNat Even (n + 2) where
  ofNat := ⟨(OfNat.ofNat n : Even).half + 1⟩

#eval (0 : Even)
#eval (34 : Even)
#eval (254 : Even)
```

#lean-output("info")[
```text
{ half := 0 }
```
]

#lean-output("info")[
```text
{ half := 17 }
```
]

#lean-output("info")[
```text
{ half := 127 }
```
]

Specifying them as default instances with a priority greater than or equal to 100 causes them to be used instead of `Nat`:

```lean
attribute [default_instance 100] ofNatEven0
attribute [default_instance 100] ofNatEvenPlusTwo
```

```lean
#eval 0
#eval 34
```

#lean-output("info")[
```text
{ half := 0 }
```
]

#lean-output("info")[
```text
{ half := 17 }
```
]

Non-even numerals still use the `OfNat Nat` instance:

```lean
#eval 5
```

#lean-output("info")[
```text
5
```
]

== The Instance Attribute <instance-attribute>

The `instance` attribute declares a name to be an instance, with the specified priority. Like other attributes, `instance` can be applied globally, locally, or only when the current namespace is opened. The `instance` declaration is a form of definition that automatically applies the `instance` attribute.

The `instance` Attribute

Declares the definition to which it is applied to be an instance. If no priority is provided, then the default priority `default` is used.
