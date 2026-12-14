#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.21. Lazy Computations")

#metadata(none) <thunk>

A _thunk_ delays the computation of a value. In particular, the `Thunk` type is used to delay the computation of a value in compiled code until it is explicitly requested—this request is called _forcing_ the thunk. The computed value is saved, so subsequent requests do not result in recomputation. Computing values at most once, when explicitly requested, is called _lazy evaluation_. This caching is invisible to Lean's logic, in which `Thunk` is equivalent to a function from `Unit`.

== Logical Model <thunk-model>

Thunks are modeled as a single-field structure that contains a function from `Unit`. The structure's field is private, so the function itself cannot be directly accessed. Instead, `Thunk.get` should be used. From the perspective of the logic, they are equivalent; `Thunk.get` exists to be overridden in the compiler by the platform primitive that implements lazy evaluation.

Delays evaluation. The delayed code is evaluated at most once.

A thunk is code that constructs a value when it is requested via `Thunk.get`, `Thunk.map`, or
`Thunk.bind`. The resulting value is cached, so the code is executed at most once. This is also
known as lazy or call-by-need evaluation.

The Lean runtime has special support for the `Thunk` type in order to implement the caching
behavior.

```lean
Thunk.mk.{u}
```

Extract the getter function out of a thunk. Use `Thunk.get` instead.

== Runtime Representation <thunk-runtime>

Memory layout of thunks

```
open Illuminate in
open Manual.Diagram in
layoutDiagram [
  ("m_header", .header, txt "Lean object header"),
  ("m_value", .object, twoLine "Saved value" "lean_object *"),
  ("m_closure", .object, twoLine "Closure" "lean_object *")
]
```

Thunks are one of the primitive object types supported by the Lean runtime. The object header contains a specific tag that indicates that an object is a thunk.

Thunks have two fields:

- `m_value` is a pointer to a saved value, which is a null pointer if the value has not yet been computed.
- `m_closure` is a closure which is to be called when the value should be computed.

The runtime system maintains the invariant that either the closure or the saved value is a null pointer. If both are null pointers, then the thunk is being forced on another thread.

When a thunk is forced, the runtime system first checks whether the saved value has already been computed, returning it if so. Otherwise, it attempts to acquire a lock on the closure by atomically swapping it with a null pointer. If the lock is acquired, it is invoked to compute the value; the computed value is stored in the saved value field and the reference to the closure is dropped. If not, then another thread is already computing the value; the system waits until it is computed.

== Coercions <thunk-coercions>

There is a coercion from any type `α` to `Thunk α` that converts a term `e` into `Thunk.mk fun () => e`. Because the elaborator #cross-link("/chapters/11-coercions/01-coercion-insertion.typ")[unfolds coercions], evaluation of the original term `e` is delayed; the coercion is not equivalent to `Thunk.pure`.

Lazy Lists

Lazy lists are lists that may contain thunks. The `delayed` constructor causes part of the list to be computed on demand.

```lean
inductive LazyList (α : Type u) where
  | nil
  | cons : α → LazyList α → LazyList α
  | delayed : Thunk (LazyList α) → LazyList α
deriving Inhabited
```

Lazy lists can be converted to ordinary lists by forcing all the embedded thunks.

```lean
def LazyList.toList : LazyList α → List α
  | .nil => []
  | .cons x xs => x :: xs.toList
  | .delayed xs => xs.get.toList
```

Many operations on lazy lists can be implemented without forcing the embedded thunks, instead building up further thunks. The body of `delayed` does not need to be an explicit call to `Thunk.mk` because of the coercion.

```lean
def LazyList.take : Nat → LazyList α → LazyList α
  | 0, _ => .nil
  | _, .nil => .nil
  | n + 1, .cons x xs => .cons x <| .delayed <| take n xs
  | n + 1, .delayed xs => .delayed <| take (n + 1) xs.get

def LazyList.ofFn (f : Fin n → α) : LazyList α :=
  Fin.foldr n (init := .nil) fun i xs =>
    .delayed <| LazyList.cons (f i) xs

def LazyList.append (xs ys : LazyList α) : LazyList α :=
  .delayed <|
    match xs with
    | .nil => ys
    | .cons x xs' => LazyList.cons x (append xs' ys)
    | .delayed xs' => append xs'.get ys
```

Laziness is ordinarily invisible to Lean programs: there is no way to check whether a thunk has been forced. However, `dbg_trace` can be used to gain insight into thunk evaluation.

```lean
def observe (tag : String) (i : Fin n) : Nat :=
  dbg_trace "{tag}: {i.val}"
  i.val
```

The lazy lists `xs` and `ys` emit traces when evaluated.

```lean
def xs := LazyList.ofFn (n := 3) (observe "xs")
def ys := LazyList.ofFn (n := 3) (observe "ys")
```

Converting `xs` to an ordinary list forces all of the embedded thunks:

```lean
#eval xs.toList
```

#lean-output("info")[
```text
xs: 0
xs: 1
xs: 2
```
]

#lean-output("info")[
```text
[0, 1, 2]
```
]

Likewise, converting `xs.append ys` to an ordinary list forces the embedded thunks:

```lean
#eval xs.append ys |>.toList
```

#lean-output("info")[
```text
xs: 0
xs: 1
xs: 2
ys: 0
ys: 1
ys: 2
```
]

#lean-output("info")[
```text
[0, 1, 2, 0, 1, 2]
```
]

Appending `xs` to itself before forcing the thunks results in a single set of traces, because each thunk's code is evaluated just once:

```lean
#eval xs.append xs |>.toList
```

#lean-output("info")[
```text
xs: 0
xs: 1
xs: 2
```
]

#lean-output("info")[
```text
[0, 1, 2, 0, 1, 2]
```
]

Finally, taking a prefix of `xs.append ys` results in only some of the thunks in `ys` being evaluated:

```lean
#eval xs.append ys |>.take 4 |>.toList
```

#lean-output("info")[
```text
xs: 0
xs: 1
xs: 2
ys: 0
```
]

#lean-output("info")[
```text
[0, 1, 2, 0]
```
]

== API Reference <thunk-api>

Gets the thunk's value. If the value is cached, it is returned in constant time; if not, it is
computed.

Computed values are cached, so the value is not recomputed.

Constructs a new thunk that forces `x` and then applies `x` to the result. Upon forcing, the result
of `f` is cached and the reference to the thunk `x` is dropped.

Stores an already-computed value in a thunk.

Because the value has already been computed, there is no laziness.

Constructs a new thunk that applies `f` to the result of `x` when forced.
