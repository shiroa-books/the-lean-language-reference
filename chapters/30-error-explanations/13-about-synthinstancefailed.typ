#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "About:  synthInstanceFailed")

#cross-link("/chapters/10-type-classes.typ")[Type classes] are the mechanism that Lean and many other programming languages use to handle overloaded operations. The code that handles a particular overloaded operation is an _instance_ of a type class; deciding which instance to use for a given overloaded operation is called _synthesizing_ an instance.

As an example, when Lean encounters an expression `x + y` where `x` and `y` both have type `Int`, it is necessary to look up how it should add two integers and also look up what the resulting type will be. This is described as synthesizing an instance of the type class `HAdd Int Int t` for some type `t`.

Many failures to synthesize an instance of a type class are the result of using the wrong binary operation. Both success and failure are not always straightforward, because some instances are defined in terms of other instances, and Lean must recursively search to find appropriate instances. It's possible to #cross-link("/chapters/10-type-classes/03-instance-synth.typ")[inspect Lean's instance synthesis], and this can be helpful for diagnosing tricky failures of type class instance synthesis.

== Examples

Using the Wrong Binary Operation

```lean
#eval "A" + "3"
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  HAdd String String ?m.4

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

```lean
#eval "A" ++ "3"
```

The binary operation `+` is associated with the `HAdd` type class, and there's no way to add two strings. The binary operation `++`, associated with the `HAppend` type class, is the correct way to append strings.

Arguments Have the Wrong Type

```lean
def x : Int := 3
#eval x ++ "meters"
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  HAppend Int String ?m.4

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

```lean
def x : Int := 3
#eval ToString.toString x ++ "meters"
```

Lean does not allow integers and strings to be added directly. The function `ToString.toString` uses type class overloading to convert values to strings; by successfully searching for an instance of `ToString Int`, the second example will succeed.

Missing Type Class Instance

```lean
inductive MyColor where
  | chartreuse | sienna | thistle

def forceColor (oc : Option MyColor) :=
  oc.get!
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  Inhabited MyColor

Hint: Adding the command `deriving instance Inhabited for MyColor` may allow Lean to derive the missing instance.
```
]

```lean
inductive MyColor where
  | chartreuse | sienna | thistle
deriving Inhabited

def forceColor (oc : Option MyColor) :=
  oc.get!
```

```lean
inductive MyColor where
  | chartreuse | sienna | thistle

deriving instance Inhabited for MyColor

def forceColor (oc : Option MyColor) :=
  oc.get!
```

```lean
inductive MyColor where
  | chartreuse | sienna | thistle

instance : Inhabited MyColor where
  default := .sienna

def forceColor (oc : Option MyColor) :=
  oc.get!
```

Type class synthesis can fail because an instance of the type class simply needs to be provided. This commonly happens for type classes like `Repr`, `BEq`, `ToJson` and `Inhabited`. Lean can often #cross-link("/chapters/10-type-classes/04-deriving-instances.typ")[automatically generate instances of the type class with the `deriving` keyword] either when the type is defined or with the stand-alone `deriving` command.
