#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "1.2. Typographical Conventions")

#metadata(none) <typographical-conventions>

This document makes use of a number of typographical and layout conventions to indicate various aspects of the information being presented.

== Lean Code <code-samples>

This document contains many Lean code examples. They are formatted as follows:

```lean
def hello : IO Unit := IO.println "Hello, world!"
```

Compiler output (which may be errors, warnings, or just information) is shown both in the code and separately:

```lean
#eval s!"The answer is {2 + 2}"

theorem bogus : False := by sorry

example := Nat.succ "two"
```

Informative output, such as the result of `#eval`, is shown like this:

#lean-output("info")[
```text
"The answer is 4"
```
]

Warnings are shown like this:

#lean-output("warning")[
```text
declaration uses `sorry`
```
]

Error messages are shown like this:

#lean-output("error")[
```text
Application type mismatch: The argument
  "two"
has type
  String
but is expected to have type
  Nat
in the application
  Nat.succ "two"
```
]

The presence of tactic proof states is indicated by the presence of small lozenges that can be clicked to show the proof state, such as after `rfl` below:

```lean
example : 2 + 2 = 4 := by rfl
```

Proof states may also be shown on their own. When attempting to prove that `2 + 2 = 4`, the initial proof state is:

```
⊢ 2 + 2 = 4
```

After using `rfl`, the resulting state is:

```

```

Identifiers in code examples are hyperlinked to their documentation.

Examples of code with syntax errors are shown with an indicator of where the parser error occurred, along with the error message:

```
def f : Option Nat → Type
  | some 0 => Unit
  | => Option (f t)
  | none => Empty
```

#lean-output("error")[
```text
<example>:3:3-3:6: unexpected token '=>'; expected term
```
]

== Examples <example-boxes>

Illustrative examples are in callout boxes, as below:

Even Numbers

This is an example of an example.

One way to define even numbers is via an inductive predicate:

```lean
inductive Even : Nat → Prop where
  | zero : Even 0
  | plusTwo : Even n → Even (n + 2)
```

== Technical Terminology <technical-terms>

_Technical terminology_ refers to terms used in a very specific sense when writing technical material, such as this reference. Uses of technical terminology are frequently hyperlinked to their definition sites, using links like this one.

== Constant, Syntax, and Tactic References <reference-boxes>

Definitions, inductive types, syntax formers, and tactics have specific descriptions. These descriptions are marked as follows:

```lean
/--
Evenness: a number is even if it can be evenly divided by two.
-/
inductive Even : Nat → Prop where
  | /-- 0 is considered even here -/
    zero : Even 0
  | /-- If `n` is even, then so is `n + 2`. -/
    plusTwo : Even n → Even (n + 2)
```

Evenness: a number is even if it can be evenly divided by two.

```lean
Even.zero : Even 0
```

```lean
Even.plusTwo {n : Nat} : Even n → Even (n + 2)
```
