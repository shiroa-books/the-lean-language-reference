#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "15.6. Configuring Simplification")

#metadata(none) <simp-config>

`simp` is primarily configured via a configuration parameter, passed as a named argument called `config`.

The configuration for `simp`.
Passed to `simp` using, for example, the `simp +contextual` or `simp (maxSteps := 100000)` syntax.

See also `Lean.Meta.Simp.neutralConfig` and `Lean.Meta.DSimp.Config`.

```lean
Lean.Meta.Simp.Config.mk
```

The maximum number of subexpressions to visit when performing simplification.
The default is 100000.

When simp discharges side conditions for conditional lemmas, it can recursively apply simplification.
The `maxDischargeDepth` (default: 2) is the maximum recursion depth when recursively applying simplification to side conditions.

When `contextual` is true (default: `false`) and simplification encounters an implication `p → q`
it includes `p` as an additional simp lemma when simplifying `q`.

When true (default: `true`) then the simplifier caches the result of simplifying each sub-expression, if possible.

When `singlePass` is `true` (default: `false`), the simplifier runs through a single round of simplification,
which consists of running pre-methods, recursing using congruence lemmas, and then running post-methods.
Otherwise, when it is `false`, it iteratively applies this simplification procedure.

When `true` (default: `true`), performs zeta reduction of `let` and `have` expressions.
That is, `let x := v; e[x]` reduces to `e[v]`.
If `zetaHave` is `false` then `have` expressions are not zeta reduced.
See also `zetaDelta`.

When `true` (default: `true`), performs beta reduction of applications of `fun` expressions.
That is, `(fun x => e[x]) v` reduces to `e[v]`.

TODO (currently unimplemented). When `true` (default: `true`), performs eta reduction for `fun` expressions.
That is, `(fun x => f x)` reduces to `f`.

Configures how to determine definitional equality between two structure instances.
See documentation for `Lean.Meta.EtaStructMode`.

When `true` (default: `true`), reduces `match` expressions applied to constructors.

When `true` (default: `true`), reduces projections of structure constructors.

When `true` (default: `false`), rewrites a proposition `p` to `True` or `False` by inferring
a `Decidable p` instance and reducing it.

When `true` (default: `false`), simplifies simple arithmetic expressions.

When `true` (default: `false`), unfolds applications of functions defined by pattern matching, when one of the patterns applies.
This can be enabled using the `simp!` syntax.

When `true` (default: `true`) then switches to `dsimp` on dependent arguments
if there is no congruence theorem that would allow `simp` to visit them.
When `dsimp` is `false`, then the argument is not visited.

If `failIfUnchanged` is `true` (default: `true`), then calls to `simp`, `dsimp`, or `simp_all`
will fail if they do not make progress.

If `ground` is `true` (default: `false`), then ground terms are reduced.
A term is ground when it does not contain free or meta variables.
Reduction is interrupted at a function application `f ...` if `f` is marked to not be unfolded.
Ground term reduction applies `@[seval]` lemmas.

If `unfoldPartialApp` is `true` (default: `false`), then calls to `simp`, `dsimp`, or `simp_all`
will unfold even partial applications of `f` when we request `f` to be unfolded.

When `true` (default: `false`), local definitions are unfolded.
That is, given a local context containing `x : t := e`, then the free variable `x` reduces to `e`.
Otherwise, `x` must be provided as a `simp` argument.

When `index` (default : `true`) is `false`, `simp` will only use the root symbol
to find candidate `simp` theorems. It approximates Lean 3 `simp` behavior.

If `implicitDefEqProofs := true`, `simp` does not create proof terms when the
input and output terms are definitionally equal.

When `true` (default : `true`), then `simp` removes unused `let` and `have` expressions:
`let x := v; e` simplifies to `e` when `x` does not occur in `e`.
This option takes precedence over `zeta` and `zetaHave`.

When `true` (default : `true`), then `simp` catches runtime exceptions and
converts them into `simp` exceptions.

When `false` (default: `true`), then disables zeta reduction of `have` expressions.
If `zeta` is `false`, then this option has no effect.
Unused `have`s are still removed if `zeta` or `zetaUnused` are true.

When `true` (default : `true`), then `simp` will attempt to transform `let`s into `have`s
if they are non-dependent. This only applies when `zeta := false`.

When `true` (default: `true`), `simp` tries to realize constant `f.congr_simp`
when constructing an auxiliary congruence proof for `f`.
This option exists because the termination prover uses `simp` and `withoutModifyingEnv`
while constructing the termination proof. Thus, any constant realized by `simp`
is deleted.

When `true` (default: `true`), the bitvector simprocs use `BitVec.ofNat` for representing
bitvector literals.

When `true` (default: `true`), the `^` simprocs generate an warning it the exponents are too big.

If `suggestions` is `true`, `simp?` will invoke the currently configured library suggestion engine on the current goal,
and attempt to use the resulting suggestions as parameters to the `simp` tactic.

Maximum number of library suggestions to use. If `none`, uses the default limit.
Only relevant when `suggestions` is `true`.

If `locals` is `true`, `simp` will unfold all definitions from the current file.
For local theorems, use `+suggestions` instead.

If `instances` is `true`, `simp` will visit instance arguments.
If option `backward.dsimp.instances` is `true`, it overrides this field.

A neutral configuration for `simp`, turning off all reductions and other built-in simplifications.

The configuration for `dsimp`.
Passed to `dsimp` using, for example, the `dsimp (config := {zeta := false})` syntax.

Implementation note: this structure is only used for processing the `(config := ...)` syntax, and it is not used internally.
It is immediately converted to `Lean.Meta.Simp.Config` by `Lean.Elab.Tactic.elabSimpConfig`.

```lean
Lean.Meta.DSimp.Config.mk
```

When `true` (default: `true`), performs zeta reduction of `let` and `have` expressions.
That is, `let x := v; e[x]` reduces to `e[v]`.
If `zetaHave` is `false` then `have` expressions are not zeta reduced.
See also `zetaDelta`.

When `true` (default: `true`), performs beta reduction of applications of `fun` expressions.
That is, `(fun x => e[x]) v` reduces to `e[v]`.

TODO (currently unimplemented). When `true` (default: `true`), performs eta reduction for `fun` expressions.
That is, `(fun x => f x)` reduces to `f`.

Configures how to determine definitional equality between two structure instances.
See documentation for `Lean.Meta.EtaStructMode`.

When `true` (default: `true`), reduces `match` expressions applied to constructors.

When `true` (default: `true`), reduces projections of structure constructors.

When `true` (default: `false`), rewrites a proposition `p` to `True` or `False` by inferring
a `Decidable p` instance and reducing it.

When `true` (default: `false`), unfolds applications of functions defined by pattern matching, when one of the patterns applies.
This can be enabled using the `simp!` syntax.

If `failIfUnchanged` is `true` (default: `true`), then calls to `simp`, `dsimp`, or `simp_all`
will fail if they do not make progress.

If `unfoldPartialApp` is `true` (default: `false`), then calls to `simp`, `dsimp`, or `simp_all`
will unfold even partial applications of `f` when we request `f` to be unfolded.

When `true` (default: `false`), local definitions are unfolded.
That is, given a local context containing `x : t := e`, then the free variable `x` reduces to `e`.
Otherwise, `x` must be provided as a `simp` argument.

When `index` (default : `true`) is `false`, `simp` will only use the root symbol
to find candidate `simp` theorems. It approximates Lean 3 `simp` behavior.

When `true` (default : `true`), then `simp` will remove unused `let` and `have` expressions:
`let x := v; e` simplifies to `e` when `x` does not occur in `e`.

When `false` (default: `true`), then disables zeta reduction of `have` expressions.
If `zeta` is `false`, then this option has no effect.
Unused `have`s are still removed if `zeta` or `zetaUnused` are true.

If `locals` is `true`, `dsimp` will unfold all definitions from the current file.
For local theorems, use `+suggestions` instead.

If `instances` is `true`, `dsimp` will visit instance arguments.
If option `backward.dsimp.instances` is `true`, it overrides this field.

== Options <simp-options>

Some global options affect `simp`:

```lean
true
```

```lean
false
```

```lean
true
```

```lean
false
```

```lean
false
```
