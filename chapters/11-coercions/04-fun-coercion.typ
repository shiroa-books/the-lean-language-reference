#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "11.4. Coercing to Function Types")

#metadata(none) <fun-coercion>

Another situation where an expected type is not generally available is the function position in a function application term. Dependent function types are common; together with implicit parameters, they cause information to flow from the elaboration of one argument to the elaboration of the others. Attempting to deduce the type required for the function from the expected type of the entire application term and individually-inferred types of arguments will often fail. In these situations, Lean uses the `CoeFun` type class to coerce a non-function in an application position into a function. Like `CoeSort`, `CoeFun` instances do not chain with other coercions while inserting a function coercion, but they can be used as `CoeOut` instances during ordinary coercion insertion.

The second parameter to `CoeFun` is an output parameter that determines the resulting function type. This output parameter is function that computes the function type from the term that's being coerced, rather than the function type itself. Unlike `CoeDep`, the term itself is not taken into account during instance synthesis; it can, however, be used to create dependently typed coercions where the function type is determined by the term.

`CoeFun α (γ : α → Sort v)` is a coercion to a function. `γ a` should be a
(coercion-to-)function type, and this is triggered whenever an element
`f : α` appears in an application like `f x`, which would not make sense since
`f` does not have a function type.
`CoeFun` instances apply to `CoeOut` as well.

```lean
CoeFun.mk.{u, v}
```

Coerces a value `f : α` to type `γ f`, which should be either be a
function type or another `CoeFun` type, in order to resolve a mistyped
application `f x`.

Explicit Coercion to Functions

Coercing Decorated Functions to Function Types

The structure `NamedFun α β` pairs a function from `α` to `β` with a name.

```lean
structure NamedFun (α : Type u) (β : Type v) where
  function : α → β
  name : String
```

Existing functions can be named:

```lean
def succ : NamedFun Nat Nat where
  function n := n + 1
  name := "succ"

def asString [ToString α] : NamedFun α String where
  function := ToString.toString
  name := "asString"

def append : NamedFun (List α) (List α → List α) where
  function := (· ++ ·)
  name := "append"
```

Named functions can also be composed:

```lean
def NamedFun.comp
    (f : NamedFun β γ)
    (g : NamedFun α β) :
    NamedFun α γ where
  function := f.function ∘ g.function
  name := f.name ++ " ∘ " ++ g.name
```

Unlike ordinary functions, named functions have a reasonable representation as a string:

```lean
instance : ToString (NamedFun α α'') where
  toString f := s!"#<{f.name}>"
```

```lean
#eval asString.comp succ
```

#lean-output("info")[
```text
#<asString ∘ succ>
```
]

A `CoeFun` instance allows them to be applied just like ordinary functions:

```lean
instance : CoeFun (NamedFun α α'') (fun _ => α → α'') where
  coe | ⟨f, _⟩ => f
```

```lean
#eval append [1, 2, 3] [4, 5, 6]
```

#lean-output("info")[
```text
[1, 2, 3, 4, 5, 6]
```
]

Dependent Coercion to Functions

Sometimes, the type of the resulting function depends on the specific value that is being coerced. A `Writer` represents a means of appending a representation of some value to a string:

```lean
structure Writer where
  Writes : Type u
  write : Writes → String → String

def natWriter : Writer where
  Writes := Nat
  write n out := out ++ toString n

def stringWriter : Writer where
  Writes := String
  write s out := out ++ s
```

Because the type of the parameter expected by the inner function depend on the `Writer.Writes` field, the `CoeFun` instance extracts the field:

```lean
instance :
    CoeFun Writer (·.Writes → String → String) where
  coe w := w.write
```

With this instance, concrete `Writer`s can be used as functions:

```lean
#eval "" |> natWriter (5 : Nat) |> stringWriter " hello"
```

#lean-output("info")[
```text
"5 hello"
```
]

Coercing to Function Types

A well-typed interpreter is an interpreter for a programming language that uses indexed families to rule out run-time type errors. Functions written in the interpreted language can be interpreted as Lean functions, but their underlying source code can also be inspected.

The first step in the well-typed interpreter is to select the subset of Lean types that can be used. These types are represented by an inductive type of codes `Ty` and a function that maps these codes to actual types.

```lean
inductive Ty where
  | nat
  | arr (dom cod : Ty)

abbrev Ty.interp : Ty → Type
  | .nat => Nat
  | .arr t t' => t.interp → t'.interp
```

The language itself is represented by an indexed family over variable contexts and result types. Variables are represented by #link("https://en.wikipedia.org/wiki/De_Bruijn_index")[de Bruijn indices].

```lean
inductive Tm : List Ty → Ty → Type where
  | zero : Tm Γ .nat
  | succ (n : Tm Γ .nat) : Tm Γ .nat
  | rep (n : Tm Γ .nat)
    (start : Tm Γ t)
    (f : Tm Γ (.arr .nat (.arr t t))) :
    Tm Γ t
  | lam (body : Tm (t :: Γ) t') : Tm Γ (.arr t t')
  | app (f : Tm Γ (.arr t t')) (arg : Tm Γ t) : Tm Γ t'
  | var (i : Fin Γ.length) : Tm Γ Γ[i]
deriving Repr
```

Because the `OfNat` instance for `Fin` requires that the upper bound be non-zero, `Tm.var` can be inconvenient to use with numeric literals. The helper `Tm.v` can be used to avoid the need for type annotations in these cases.

```lean
def Tm.v
    (i : Fin (Γ.length + 1)) :
    Tm (t :: Γ) (t :: Γ)[i] :=
  .var (Γ := t :: Γ) i
```

A function that adds two natural numbers uses the `rep` operation to apply the successor `Tm.succ` repeatedly.

```lean
def plus : Tm [] (.arr .nat (.arr .nat .nat)) :=
  .lam <| .lam <| .rep (.v 1) (.v 0) (.lam (.lam (.succ (.v 0))))
```

Each typing context can be interpreted as a type of run-time environments that provide a value for each variable in the context:

```lean
def Env : List Ty → Type
  | [] => Unit
  | t :: Γ => t.interp × Env Γ

def Env.empty : Env [] := ()

def Env.extend (ρ : Env Γ) (v : t.interp) : Env (t :: Γ) :=
  (v, ρ)

def Env.get (i : Fin Γ.length) (ρ : Env Γ) : Γ[i].interp :=
  match Γ, ρ, i with
  | _::_, (v, _), ⟨0, _⟩ => v
  | _::_, (_, ρ'), ⟨i+1, _⟩ => ρ'.get ⟨i, by simp_all⟩
```

Finally, the interpreter is a recursive function over the term:

```lean
def Tm.interp (ρ : Env α'') : Tm α'' t → t.interp
  | .zero => 0
  | .succ n => n.interp ρ + 1
  | .rep n start f =>
    let f' := f.interp ρ
    (n.interp ρ).fold (fun n _ x => f' n x) (start.interp ρ)
  | .lam body => fun x => body.interp (ρ.extend x)
  | .app f arg => f.interp ρ (arg.interp ρ)
  | .var i => ρ.get i
```

Coercing a `Tm` to a function consists of calling the interpreter.

```lean
instance : CoeFun (Tm [] α'') (fun _ => α''.interp) where
  coe f := f.interp .empty
```

Because functions are represented by a first-order inductive type, their code can be inspected:

```lean
#eval plus
```

#lean-output("info")[
```text
Tm.lam (Tm.lam (Tm.rep (Tm.var 1) (Tm.var 0) (Tm.lam (Tm.lam (Tm.succ (Tm.var 0))))))
```
]

At the same time, due to the coercion, they can be applied just like native Lean functions:

```lean
#eval plus 3 5
```

#lean-output("info")[
```text
8
```
]
