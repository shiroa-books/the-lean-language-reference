#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "3.1. Evaluating Terms")

#metadata(none) <hash-eval>

The `#eval` command is used to run code as a program. In particular, it is capable of executing `IO` actions, it uses a call-by-value evaluation strategy, #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[`partial` functions are executed], and both types and proofs are erased. Use `#reduce` to instead reduce terms using the reduction rules that are part of definitional equality.

Evaluating Terms

`#eval e` evaluates the expression `e` by compiling it and running the compiled code. It then
prints the resulting value.

- The command attempts to use `ToExpr`, `Repr`, or `ToString` instances to print the result.
- If `e` is a monadic value of type `m ty`, then the command tries to adapt the monad `m`
  to one of the monads that `#eval` supports, which include `IO`, `CoreM`, `MetaM`, `TermElabM`, and `CommandElabM`.
  Users can define `MonadEval` instances to extend the list of supported monads.

The `#eval` command gracefully degrades in capability depending on what is imported.
Importing the `Lean.Elab.Command` module provides full capabilities.

Due to unsoundness, `#eval` refuses to evaluate expressions that depend on `sorry`, even indirectly,
since the presence of `sorry` can lead to runtime instability and crashes.
This check can be overridden with the `#eval! e` command.

Options:

- If `eval.pp` is true (default: true) then tries to use `ToExpr` instances to make use of the
  usual pretty printer. Otherwise, only tries using `Repr` and `ToString` instances.
- If `eval.type` is true (default: false) then pretty prints the type of the evaluated value.
- If `eval.derive.repr` is true (default: true) then attempts to auto-derive a `Repr` instance
  when there is no other way to print the result.

See also: `#reduce e` for evaluation by term reduction.

`#eval` always elaborates and compiles the provided term. It then checks whether the term transitively depends on any uses of `sorry`, in which case evaluation is terminated unless the command was invoked as `#eval!`. This is because compiled code may rely on compile-time invariants (such as array lookups being in-bounds) that are ensured by proofs of suitable statements, and running code that contains incomplete proofs (or uses of `sorry` that “prove” incorrect statements) can cause Lean itself to crash.

The way the code is run depends on its type:

- If the type is in the `IO` monad, then it is executed in a context where standard output and standard error are captured and redirected to the Lean message log. If the returned value's type is not `Unit`, then it is displayed as if it were the result of a non-monadic expression.
- If the type is in one of the internal Lean metaprogramming monads (`CommandElabM`, `TermElabM`, `MetaM`, or `CoreM`), then it is run in the current context. For example, the environment will contain the definitions that are in scope where `#eval` is invoked. As with `IO`, the resulting value is displayed as if it were the result of a non-monadic expression. When Lean is running under #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[Lake], its working directory (and thus the working directory for `IO` actions) is the current `workspace`.
- If the type is in some other monad `m`, and there is a `MonadLiftT m CommandElabM` or `MonadEvalT m CommandElabM` instance, then `MonadLiftT.monadLift` or `MonadEvalT.monadEval` is used to transform the monad into one that may be run with `#eval`, after which it is run as usual.
- If the term's type is not in any of the supported monads, then it is treated as a pure value. The compiled code is run, and the result is displayed.

Auxiliary definitions or other environment modifications that result from elaborating the term in `#eval` are discarded. If the term is an action in a metaprogramming monad, then changes made to the environment by running the monadic action are preserved.

When used in a `module`, `#eval` reveals a difference between the way the Lean language server and the Lean compiler process files. Because it runs code at compile time, `#eval` requires that its code is available in the meta phase. To make easier to experiment with a module, the language server makes all imported modules available in the meta phase, while the compiler strictly adheres to the `meta` declarations. As a result, modules that use `#guard_msgs` together with `#eval` to embed lightweight tests may elaborate successfully in the language server but fail during a build. To fix this, the definitions can be imported with `meta import` in the module that contains the test:

Evaluation and Meta

```lean
module
public section
def isEven (n : Nat) : Bool :=
  n % 2 = 0
```

```lean
module
import Eval.Even

/-- info: [true, false] -/
#guard_msgs in
#eval [isEven 4, isEven 5]
```

#lean-output("error")[
```text
❌️ Docstring on `#guard_msgs` does not match generated message:

- info: [true, false]
+ error: Invalid `meta` definition `_eval`, `isEven` is not accessible here; consider adding `public meta import Eval.Even`
```
]

Importing `isEven` to the meta phase fixes the problem:

```lean
module
public section
def isEven (n : Nat) : Bool :=
  n % 2 = 0
```

```lean
module
meta import Eval.Even

/-- info: [true, false] -/
#guard_msgs in
#eval [isEven 4, isEven 5]
```

Results are displayed using a `ToExpr`, `ToString`, or `Repr` instance, if they exist. If not, and `eval.derive.repr` is `true`, Lean attempts to derive a suitable `Repr` instance. It is an error if no suitable instance can be found or derived. Setting `eval.pp` to `false` disables the use of `ToExpr` instances by `#eval`.

Displaying Output

`#eval` cannot display functions:

```lean
#eval fun x => x + 1
```

#lean-output("error")[
```text
Could not synthesize a `ToExpr`, `Repr`, or `ToString` instance for type
  Nat → Nat
```
]

It is capable of deriving instances to display output that has no `ToString` or `Repr` instance:

```lean
inductive Quadrant where
  | nw | sw | se | ne

#eval Quadrant.nw
```

#lean-output("info")[
```text
Quadrant.nw
```
]

The derived instance is not saved. Disabling `eval.derive.repr` causes `#eval` to fail:

```lean
set_option eval.derive.repr false
#eval Quadrant.nw
```

#lean-output("error")[
```text
Could not synthesize a `ToExpr`, `Repr`, or `ToString` instance for type
  Quadrant
```
]

```lean
true
```

```lean
false
```

```lean
true
```

Monads can be given the ability to execute in `#eval` by defining a suitable `MonadLift`#footnote[`MonadLift` is described in #cross-link("/chapters/19-monads-and-do/02-lifting-monads.typ")[the section on lifting monads.]] or `MonadEval` instance. Just as `MonadLiftT` is the transitive closure of `MonadLift` instances, `MonadEvalT` is the transitive closure of `MonadEval` instances. As with `MonadLiftT` users should not define additional instances of `MonadEvalT` directly.

Typeclass used for adapting monads. This is similar to `MonadLift`, but instances are allowed to
make use of default state for the purpose of synthesizing such an instance, if necessary.
Every `MonadLift` instance gives a `MonadEval` instance.

The purpose of this class is for the `#eval` command,
which looks for a `MonadEval m CommandElabM` or `MonadEval m IO` instance.

```lean
MonadEval.mk.{u, v, w}
```

Evaluates a value from monad `m` into monad `n`.

The transitive closure of `MonadEval`.

```lean
MonadEvalT.mk.{u, v, w}
```

Evaluates a value from monad `m` into monad `n`.
