#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "25.6. Elaborators")

#metadata(none) <elaborators>

See Also

- Elaborators process #cross-link("/chapters/25-language-extension/04-syntax-ext.typ")[new syntax extensions].
- #cross-link("/chapters/25-language-extension/05-macros.typ")[Quotation patterns] are the most typical way to destructure syntax.

While macros allow Lean to be extended by translating new syntax into existing syntax, _elaborators_ allow the new syntax to be processed directly. Elaborators have access to everything that Lean itself uses to implement each feature of the language. Defining a new elaborator allows a language extension to be just as powerful as any built-in feature of Lean.

Elaborators come in two varieties:

- _Command elaborators_ are used to add new commands to Lean. Commands are implemented as side effects: they may add new constants to the global environment, extend compile-time tables such as the one that tracks instances, they can provide feedback in the form of information, warnings, or errors, and they have full access to the `IO` monad. Command elaborators are associated with the syntax kinds that they can handle.
- _Term elaborators_ are used to implement new terms by translating the syntax into Lean's core type theory. They can do everything that command elaborators can do, and they additionally have access to the local context in which the term is being elaborated. Term elaborators can look up bound variables, bind new variables, unify two terms, and much more. A term elaborator must return a value of type `Lean.Expr`, which is the AST of the core type theory.

This section provides an overview and a few examples of elaborators. Because Lean's own elaborator uses the same tools, the source code of the elaborator is a good source of further examples. Just like macros, multiple elaborators may be associated with a syntax kind; they are tried in order, and elaborators may delegate to the next elaborator in the table by throwing the `unsupportedSyntax` exception.

Elaboration Rules

The `elab_rules` command takes a sequence of elaboration rules, specified as syntax pattern matches, and adds each as an elaborator. The rules are attempted in order, before previously-defined elaborators, and later elaborators may add further options.

Commands, terms, and tactics each maintain a table that maps syntax kinds to elaborators. The syntax category for which the elaborator should be used is specified after the colon, and must be `term`, `command`, or `tactic`. The `<=` binds the provided identifier to the current expected type in the context in which a term is being elaborated; it may only be used for term elaborators, and if present, then `term` is implied as the syntax category.

Elaborator Attribute

Elaborators can be directly associated with syntax kinds by applying the appropriate attributes. Each takes the name of a syntax kind and associates the definition with the kind.

== Command Elaborators

A command elaborator has type `CommandElab`, which is an abbreviation for `Syntax → CommandElabM Unit`. Command elaborators may be implicitly defined using `elab_rules`, or explicitly by defining a function and applying the `command_elab` attribute.

Querying the Environment

A command elaborator can be used to query the environment to discover how many constants have a given name. This example uses `getEnv` from the `MonadEnv` class to get the current environment. `Environment.constants` yields a mapping from names to information about them (e.g. their type and whether they are a definition, inductive type declaration, etc). `logInfoAt` allows informational output to be associated with syntax from the original program, and a token antiquotation is used to implement the Lean convention that output from interactive commands is associated with their keyword.

```lean
syntax "#count_constants " ident : command

elab_rules : command
  | `(#count_constants%$tok $x) => do
    let pattern := x.getId
    let env ← getEnv
    let mut count : Nat := 0
    for (y, _) in env.constants do
      if pattern.isSuffixOf y then
        count := count + 1
    logInfoAt tok m!"Found {count} instances of '{pattern}'"
```

```lean
def interestingName := 55
def NS.interestingName := "Another one"

#count_constants interestingName
```

#lean-output("info")[
```text
Found 2 instances of 'interestingName'
```
]

== Term Elaborators

A term elaborator has type `TermElab`, which is an abbreviation for `Syntax → Option Expr → TermElabM Expr`. The optional `Expr` parameter is the type expected for the term being elaborated, which is `none` if no type is yet known. Like command elaborators, term elaborators may be implicitly defined using `elab_rules`, or explicitly by defining a function and applying the `term_elab` attribute.

Avoiding a Type

This examples demonstrates an elaborator for syntax that is the opposite of a type ascription. The provided term may have any type _other_ than the one indicated, and metavariables are solved pessimistically. In this example, `elabType` invokes the term elaborator and then ensures that the resulting term is a type. `Meta.inferType` infers a type for a term, and `Meta.isDefEq` attempts to make two terms definitionally equal by unification, returning `true` if it succeeds.

```lean
syntax (name := notType) "(" term  " !: " term ")" : term

@[term_elab notType]
def elabNotType : TermElab := fun stx _ => do
  let `(($tm:term !: $ty:term)) := stx
    | throwUnsupportedSyntax
  let unexpected ← elabType ty
  let e ← elabTerm tm none
  let eTy ← Meta.inferType e
  if (← Meta.isDefEq eTy unexpected) then
    throwErrorAt tm m!"Got unwanted type {eTy}"
  else pure e
```

If the type position does not contain a type, then `elabType` throws an error:

```lean
#eval ([1, 2, 3] !: "not a type")
```

#lean-output("error")[
```text
type expected, got
  ("not a type" : String)
```
]

If the term's type is definitely not equal to the provided type, then elaboration succeeds:

```lean
#eval ([1, 2, 3] !: String)
```

#lean-output("info")[
```text
[1, 2, 3]
```
]

If the types match, an error is thrown:

```lean
#eval (5 !: Nat)
```

#lean-output("error")[
```text
Got unwanted type Nat
```
]

The type equality check may fill in missing information, so `sorry` (which may have any type) is also rejected:

```lean
#eval (sorry !: String)
```

#lean-output("error")[
```text
Got unwanted type String
```
]

Using Any Local Variable

Term elaborators have access to the expected type and to the local context. This can be used to create a term analogue of the `assumption` tactic.

The first step is to access the local context using `getLocalHyps`. It returns the context with the outermost bindings on the left, so it is traversed in reverse order. For each local assumption, a type is inferred with `Meta.inferType`. If it can be equal to the expected type, then the assumption is returned; if no assumption is suitable, then an error is produced.

```lean
syntax "anything!" : term

elab_rules <= expected
  | `(anything!) => do
    let hyps ← getLocalHyps
    for h in hyps.reverse do
      let t ← Meta.inferType h
      if (← Meta.isDefEq t expected) then return h

    throwError m!"No assumption in {hyps} has type {expected}"
```

The new syntax finds the function's bound variable:

```lean
#eval (fun (n : Nat) => 2 + anything!) 5
```

#lean-output("info")[
```text
7
```
]

It chooses the most recent suitable variable, as desired:

```lean
#eval
  let x := "x"
  let y := "y"
  "It was " ++ anything!
```

#lean-output("info")[
```text
"It was y"
```
]

When no assumption is suitable, it returns an error that describes the attempt:

```lean
#eval
  let x := Nat.zero
  let y := "hello"
  fun (f : Nat → Nat) =>
    (anything! : Int → Int)
```

#lean-output("error")[
```text
No assumption in [x, y, f] has type Int → Int
```
]

Because it uses unification, the natural number literal is chosen here, because numeric literals may have any type with an `OfNat` instance. Unfortunately, there is no `OfNat` instance for functions, so instance synthesis later fails.

```lean
#eval
  let x := 5
  let y := "hello"
  (anything! : Int → Int)
```

#lean-output("error")[
```text
failed to synthesize instance of type class
  OfNat (Int → Int) 5
numerals are polymorphic in Lean, but the numeral `5` cannot be used in a context where the expected type is
  Int → Int
due to the absence of the instance above

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

== Custom Tactics

Custom tactics are described in the #cross-link("/chapters/14-tactics/08-custom-tactics.typ")[section on tactics].
