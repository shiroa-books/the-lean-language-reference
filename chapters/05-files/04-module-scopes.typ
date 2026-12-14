#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "5.4. Modules and Visibility")

#metadata(none) <module-scopes>

A module is a source file that has opted in to a distinction between public and private information. Lean ensures that private information can change without affecting clients that import only its public information. This discipline brings a number of benefits:

/ Much-improved average build times: Changes to files that affect only non-exported information (e.g. proofs, comments, and docstrings) will not trigger rebuilds outside of these files. Even when dependent files have to be rebuilt, those files that cannot be affected (as determined by their `import` annotations) can be skipped.
/ Control over API evolution: Library authors can trust that changes to non-exported information will not affect downstream users of their library. If only a function's signature is exposed, then downstream users cannot rely on definitional equalities that involve its unfolding; this means that the library's author is free to adopt a more efficient algorithm without unintentionally breaking client code.
/ Avoiding accidental unfolding: Limiting the scope in which definitions can be unfolded allows for avoiding both reductions that should be replaced by application of more specific theorems as well as unproductive reductions that were not in fact necessary. This improves the speed of proof elaboration.
/ Smaller executables: Separating compile-time and run-time code allows for more aggressive dead code elimination, guaranteeing that metaprograms such as tactics do not make it into the final binary.
/ Reduced memory usage: Excluding private information such as proofs from importing can improve Lean's memory use both while building and editing a project. Porting mathlib4 to the module system has shown savings close to 50% from this even before imports are further minimized.

Modules contain two separate scopes: the _public scope_ consists of information that is visible in modules that import a module, while the _private scope_ consists of information that is generally visible only within the module. Some examples of information that can be private or public include:

/ Names: Constants (such as definitions, inductive types, or constructors) may be private or public. A public constant's type may only refer to public names.
/ Definitions: A public definition may be exposed or not. If a public definition is not exposed, then it cannot be unfolded in contexts that only have access to the public scope. Instead, clients must rely on the theorems about the definition that are provided in the public scope.

Each declaration has default visibility rules. Generally speaking, all names are private by default, unless defined in a public section. Even public names usually place the bodies of definitions in the private scope, and even proofs in exposed definitions are kept private. The specific visibility rules for each declaration command are documented together with the declaration itself.

Private and Public Definitions

The module `Greet.Create` defines a function `greeting`. Because there are no visibility modifiers, this function defaults to the private scope:

```lean
module
def greeting (name : String) : String :=
  s!"Hello, {name}"
```

The definition of `greeting` is not visible in the module `Greet`, even though it imports `Greet.Create`:

```lean
module
import Greet.Create
def greetTwice (name1 name2 : String) : String :=
  greeting name1 ++ "\n" ++ greeting name2
```

#lean-output("error")[
```text
Unknown identifier `greeting`
```
]

If `greeting` is made public, then `greetTwice` can refer to it:

```lean
module
public def greeting (name : String) : String :=
  s!"Hello, {name}"
```

```lean
module
import Greet.Create
def greetTwice (name1 name2 : String) : String :=
  greeting name1 ++ "\n" ++ greeting name2
```

Exposed and Unexposed Definitions

The module `Greet.Create` defines a public function `greeting`.

```lean
module
public def greeting (name : String) : String :=
  s!"Hello, {name}"
```

Although the definition of `greeting` is visible in the module `Greet`, it cannot be unfolded in a proof because the definition's body is in the private scope of `Greet`:

```lean
module
import Greet.Create
def greetTwice (name1 name2 : String) : String :=
  greeting name1 ++ "\n" ++ greeting name2

theorem greetTwice_is_greet_twice {name1 name2 : String} :
    greetTwice name1 name2 = "Hello, " ++ name1 ++ "\n" ++ "Hello, " ++ name2 := by
  simp [greetTwice, greeting]
```

#lean-output("error")[
```text
Invalid simp theorem `greeting`: Expected a definition with an exposed body
```
]

Adding the `@[expose]` attribute exposes the definition so that downstream modules can unfold `greeting`:

```lean
module
@[expose]
public def greeting (name : String) : String :=
  s!"Hello, {name}"
```

Now, the proof can proceed:

```lean
module
import Greet.Create
def greetTwice (name1 name2 : String) : String :=
  greeting name1 ++ "\n" ++ greeting name2

theorem greetTwice_is_greet_twice {name1 name2 : String} :
    greetTwice name1 name2 = "Hello, " ++ name1 ++ "\n" ++ "Hello, " ++ name2 := by
  simp [greetTwice, greeting, toString]
  grind [String.append_assoc]
```

Proofs are Private

In this module, the function `incr` is public, but its implementation is not exposed:

```lean
module

public def incr : Nat → Nat
  | 0 => 1
  | n + 1 => incr n + 1

public theorem incr_eq_plus1 : incr = (· + 1) := by
  funext n
  induction n <;> simp [incr, *]
```

Nonetheless, the proof of the theorem `incr_eq_plus1` can unfold its definition. This is because proofs of theorems are in the private scope. This is the case both for public and private theorems.

The option `backward.privateInPublic` can be used while transitioning from ordinary source files to modules. When it is set to `true`, private definitions are exported, though their names are not accessible in importing modules. However, references to them in the public part of their defining module are allowed. Such references result in a warning unless the option `backward.privateInPublic.warn` is set to `false`. These warnings can be used to locate and eventually eliminate these references, allowing `backward.privateInPublic` to be disabled. Similarly, `backward.proofsInPublic` causes proofs created with `by` to be public, rather than private; this can enable `by` to fill in metavariables in its expected type. Most use cases for `backward.proofsInPublic` also require that `backward.privateInPublic` is enabled.

```lean
false
```

```lean
true
```

```lean
false
```

Exporting Private Definitions

In the module `L.Defs`, the public definition of `f` refers to the private definition `drop2` in its signature. Because `backward.privateInPublic` is `true`, this is allowed, resulting in a warning:

```lean
module

set_option backward.privateInPublic true

def drop2 (xs : List α) : List α := xs.drop 2

public def f (xs : List α) (transform : List α → List α:= drop2) : List α :=
  transform xs
```

#lean-output("warning")[
```text
Private declaration `drop2` accessed publicly; this is allowed only because the `backward.privateInPublic` option is enabled. 

Disable `backward.privateInPublic.warn` to silence this warning.
```
]

When the module is imported, references to `f` use `drop2` as a default argument value; however, its name is inaccessible in the module `L`:

```lean
module
import L.Defs

def xs := [1, 2, 3]

set_option pp.explicit true in
#check f xs
```

#lean-output("info")[
```text
@f Nat xs (@drop2✝ Nat) : List Nat
```
]

Proofs in Public

In the plain source file `NotMod`, the definition of `two` uses the content of the proof to fill out the numeric value in the definition by solving a `metavariable`:

```lean
structure Half (n : Nat) where
  val : Nat
  ok : val + val = n

abbrev two := Half.mk _ <| by
  show 2 + 2 = 4
  rfl
```

Converting this file to a module results in an error, because the body of the definition is exposed in the public part but the proof is private and thus cannot change the public type:

```lean
module
public section

structure Half (n : Nat) where
  val : Nat
  ok : val + val = n

abbrev two := Half.mk _ <| by
  show 2 + 2 = 4
  rfl
```

#lean-output("error")[
```text
tactic execution is stuck, goal contains metavariables
  ?m.3 + ?m.3 = ?m.5
```
]

Setting the option `backward.proofsInPublic` causes the proof to be in the public part of the module so it can solve the metavariable:

```lean
module
public section

structure Half (n : Nat) where
  val : Nat
  ok : val + val = n

set_option backward.proofsInPublic true in
abbrev two := Half.mk _ <| by
  show 2 + 2 = 4
  rfl
```

However, it is typically better style to reformulate the definition so that the proof has a complete goal:

```lean
module
public section

structure Half (n : Nat) where
  val : Nat
  ok : val + val = n

abbrev two : Half 4 := Half.mk 2 <| by
  rfl
```

The private scope of a module may be imported into another module using the `all` modifier. By default, this is only allowed if the imported module and the current module are from the same Lake package, as its main purpose is to allow for separating definitions and proofs into separate modules for internal organization of a library. The Lake package or library option `allowImportAll` can be set to allow other packages to access to the current package's private scopes via `import all`. The imported private scope includes private imports of the imported module, including nested `import all`s. As a consequence, the set of private scopes accessible to the current module is the transitive closure of `import all` declarations.

The module system's `import all` is more powerful than `import` without the module system. It makes imported private definitions accessible directly by name, as if they were defined in the current module. A secondary use case for `import all` is to access code in multiple modules within a library that should nonetheless not be provided to downstream consumers, as well as to allow tests to access information that is not part of the public API.

Importing Private Information

This library separates a module of definitions from a module of lemmas. This is a common pattern in Lean code.

```lean
module

public inductive Tree (α : Type u) : Type u where
  | leaf
  | branch (left : Tree α) (val : α) (right : Tree α)

public def Tree.count : Tree α → Nat
  | .leaf => 0
  | .branch left _ right => left.count + 1 + right.count
```

However, because `Tree.count` is not exposed, the proof in the lemma file cannot unfold it:

```lean
module
public import Tree.Basic
theorem Tree.count_leaf_eq_zero : count (.leaf : Tree α) = 0 := by
  simp [count]
```

#lean-output("error")[
```text
Invalid simp theorem `count`: Expected a definition with an exposed body
```
]

Importing the private scope from `Tree.Basic` into the lemma module allows the definition to be unfolded in the proof.

```lean
module

public inductive Tree (α : Type u) : Type u where
  | leaf
  | branch (left : Tree α) (val : α) (right : Tree α)

public def Tree.count : Tree α → Nat
  | .leaf => 0
  | .branch left _ right => left.count + 1 + right.count
```

```lean
module
import all Tree.Basic
public import Tree.Basic
theorem Tree.count_leaf_eq_zero : count (.leaf : Tree α) = 0 := by
  simp [count]
```

== The Meta Phase <meta-phase>

Definitions in Lean result in both a representation in the type theory that is designed for formal reasoning and a compiled representation that is designed for execution. This compiled representation is used to generate machine code, but it can also be executed directly using an interpreter. The code that runs during elaboration, such as #cross-link("/chapters/14-tactics.typ")[tactics] or #cross-link("/chapters/25-language-extension/05-macros.typ")[macros], is the compiled form of definitions. If this compiled representation changes, then any code created by it may no longer be up to date, and it must be re-run. Because the compiler performs non-trivial optimizations, changes to any definition in the transitive dependency chain of a function could in principle invalidate its compiled representation. This means that metaprograms exported by modules induce a much stronger coupling than ordinary definitions. Furthermore, metaprograms run _during_ the construction of ordinary terms; thus, they must be fully defined and compiled before use. After all, a function definition without a body cannot be run. The time at which metaprograms are run is referred to as the _metaprogramming phase_, frequently just called the _meta phase_.

Just as they distinguish between public and private information, modules additionally distinguish code that is available in the meta phase from ordinary code. Any declaration used as an entry point to compile-time execution has to be tagged with the `meta` modifier, which indicates that the declaration is available for use as a metaprogram. This is automatically done in built-in metaprogramming syntax such as `syntax`, `macro`, and `elab` but may need to be done explicitly when manually applying metaprogramming attributes such as `app_delab` or when defining helper declarations. A `meta` definition may only access (and thus invoke) other `meta` definitions in execution-relevant positions; a non-`meta` definition likewise may only access other non-`meta` definitions.

Meta Definitions

In this module, the helper function `revArrays` reverses the order of the elements in each array literal in a term. This is called by the macro `rev!`.

```lean
module

open Lean

variable [Monad m] [MonadRef m] [MonadQuotation m]

partial def revArrays : Syntax → m Term
  | `(#[$xs,*]) => `(#[$((xs : Array Term).reverse),*])
  | other => do
    match other with
    | .node k i args =>
      pure ⟨.node k i (← args.mapM revArrays)⟩
    | _ => pure ⟨other⟩

macro "rev!" e:term : term => do
  revArrays e
```

The error message indicates that `revArrays` cannot be used from the macro because it is not defined in the module's metaprogramming phase:

#lean-output("error")[
```text
Invalid `meta` definition `_aux___macroRules_termRev!__1`, `revArrays` not marked `meta`
```
]

Marking `revArrays` with the `meta` modifier allows the macro definition to call it:

```lean
module

open Lean

variable [Monad m] [MonadRef m] [MonadQuotation m]

meta partial def revArrays : Syntax → m Term
  | `(#[$xs,*]) => `(#[$((xs : Array Term).reverse),*])
  | other => do
    match other with
    | .node k i args =>
      pure ⟨.node k i (← args.mapM revArrays)⟩
    | _ => pure ⟨other⟩

macro "rev!" e:term : term => do
  revArrays e

#eval rev! #[1, 2, 3]
```

#lean-output("info")[
```text
#[3, 2, 1]
```
]

Libraries that were not originally part of the meta phase can be brought into it by importing a module with `meta import`. When a module is imported at the meta phase, all of its definitions are made available at that phase, whether or not they were marked `meta`. There is no meta-meta phase. In addition to making the imported module's public contents available at the meta phase, `meta import` indicates that the current module should be rebuilt if the compiled representation of the imported module changes, ensuring that modified metaprograms are re-run. If a definition should be usable in both phases, then it must be defined in a separate module and imported at both phases.

Cross-Phase Code Reuse

In this module, the function `toPalindrome` is defined in the meta phase, which allows it to be used in a macro but not in an ordinary definition:

```lean
module

open Lean

variable [Monad m] [MonadRef m] [MonadQuotation m]

meta def toPalindrome (xs : Array α) : Array α := xs ++ xs.reverse

meta partial def palArrays : Syntax → m Term
  | `(#[$xs,*]) => `(#[$(toPalindrome (xs : Array Term)),*])
  | other => do
    match other with
    | .node k i args =>
      pure ⟨.node k i (← args.mapM palArrays)⟩
    | _ => pure ⟨other⟩

macro "pal!" e:term : term => do
  palArrays e

#check pal! (#[1, 2, 3] ++ [6, 7, 8])

public def colors := toPalindrome #["red", "green", "blue"]
```

#lean-output("error")[
```text
Invalid definition `colors`, may not access declaration `toPalindrome` marked as `meta`
```
]

Moving `toPalindrome` to its own module, `Phases.Pal`, allows this module to be imported at both phases:

```lean
module

public def toPalindrome (xs : Array α) : Array α := xs ++ xs.reverse
```

```lean
module

meta import Phases.Pal
import Phases.Pal

open Lean

variable [Monad m] [MonadRef m] [MonadQuotation m]

meta partial def palArrays : Syntax → m Term
  | `(#[$xs,*]) => `(#[$(toPalindrome (xs : Array Term)),*])
  | other => do
    match other with
    | .node k i args =>
      pure ⟨.node k i (← args.mapM palArrays)⟩
    | _ => pure ⟨other⟩

local macro "pal!" e:term : term => do
  palArrays e

#check pal! (#[1, 2, 3] ++ [6, 7, 8])

public def colors := toPalindrome #["red", "green", "blue"]
```

If the macro `pal!` were public (that is, if it was not declared with the `local` modifier) then the `meta import` of `Phases.Pal` would need to be declared `public` as well.

In addition, the import must be public if the imported definition may be executed at compile time outside the current module, i.e. if it is reachable from some public `meta` definition in the current module. Use `public meta import`. If the declaration is already declared `meta`, then `public import` is sufficient.

Unlike definitions, most metaprograms are public by default. Thus, most `meta import` are also `public` in practice. The exception is when a definition is imported solely for use in local metaprograms, such as those declared with `local syntax`, `local macro`, or `local elab`.

As a guideline, it is usually preferable to keep the amount of `meta` annotations as small as possible. This avoids locking otherwise-reusable declarations into the meta phase and it helps the build system avoid more rebuilds. Thus, when a metaprogram depends on other code that does not itself need to be marked `meta`, this other code should be placed in a separate module and not marked `meta`. Only the final module that actually registers a metaprogram needs the helpers to be in the meta phase. This module should use `public meta import` to import those helpers and then define its metaprograms using built-in syntax like `elab`, using `meta def`, or using `meta section`.
