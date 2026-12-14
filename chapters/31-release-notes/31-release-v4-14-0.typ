#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.14.0 (2024-12-02)")

#metadata(none) <release-v4-14-0>

*Full Changelog*: https://github.com/leanprover/lean4/compare/v4.13.0...v4.14.0

== Language features, tactics, and metaprograms

- `structure` and `inductive` commands

  - #link("https://github.com/leanprover/lean4/pull/5517")[\#5517] improves universe level inference for the resulting type of an `inductive` or `structure.` Recall that a `Prop`-valued inductive type is a syntactic subsingleton if it has at most one constructor and all the arguments to the constructor are in `Prop`. Such types have large elimination, so they could be defined in `Type` or `Prop` without any trouble. The way inference has changed is that if a type is a syntactic subsingleton with exactly one constructor, and the constructor has at least one parameter/field, then the `inductive`/`structure` command will prefer creating a `Prop` instead of a `Type`. The upshot is that the `: Prop` in `structure S : Prop` is often no longer needed. (With \@arthur-adjedj).
  - #link("https://github.com/leanprover/lean4/pull/5842")[\#5842] and #link("https://github.com/leanprover/lean4/pull/5783")[\#5783] implement a feature where the `structure` command can now define recursive inductive types:

    ```
    structure Tree where
      n : Nat
      children : Fin n → Tree

    def Tree.size : Tree → Nat
      | {n, children} => Id.run do
        let mut s := 0
        for h : i in [0 : n] do
          s := s + (children ⟨i, h.2⟩).size
        pure s
    ```
  - #link("https://github.com/leanprover/lean4/pull/5814")[\#5814] fixes a bug where Mathlib's `Type*` elaborator could lead to incorrect universe parameters with the `inductive` command.
  - #link("https://github.com/leanprover/lean4/pull/3152")[\#3152] and #link("https://github.com/leanprover/lean4/pull/5844")[\#5844] fix bugs in default value processing for structure instance notation (with \@arthur-adjedj).
  - #link("https://github.com/leanprover/lean4/pull/5399")[\#5399] promotes instance synthesis order calculation failure from a soft error to a hard error.
  - #link("https://github.com/leanprover/lean4/pull/5542")[\#5542] deprecates `:=` variants of `inductive` and `structure` (see breaking changes).
- *Application elaboration improvements*

  - #link("https://github.com/leanprover/lean4/pull/5671")[\#5671] makes `@[elab_as_elim]` require at least one discriminant, since otherwise there is no advantage to this alternative elaborator.
  - #link("https://github.com/leanprover/lean4/pull/5528")[\#5528] enables field notation in explicit mode. The syntax `@x.f` elaborates as `@S.f` with `x` supplied to the appropriate parameter.
  - #link("https://github.com/leanprover/lean4/pull/5692")[\#5692] modifies the dot notation resolution algorithm so that it can apply `CoeFun` instances. For example, Mathlib has `Multiset.card : Multiset α →+ Nat`, and now with `m : Multiset α`, the notation `m.card` resolves to `⇑Multiset.card m`.
  - #link("https://github.com/leanprover/lean4/pull/5658")[\#5658] fixes a bug where 'don't know how to synthesize implicit argument' errors might have the incorrect local context when the eta arguments feature is activated.
  - #link("https://github.com/leanprover/lean4/pull/5933")[\#5933] fixes a bug where `..` ellipses in patterns made use of optparams and autoparams.
  - #link("https://github.com/leanprover/lean4/pull/5770")[\#5770] makes dot notation for structures resolve using _all_ ancestors. Adds a _resolution order_ for generalized field notation. This is the order of namespaces visited during resolution when trying to resolve names. The algorithm to compute a resolution order is the commonly used C3 linearization (used for example by Python), which when successful ensures that immediate parents' namespaces are considered before more distant ancestors' namespaces. By default we use a relaxed version of the algorithm that tolerates inconsistencies, but using `set_option structure.strictResolutionOrder true` makes inconsistent parent orderings into warnings.
- *Recursion and induction principles*

  - #link("https://github.com/leanprover/lean4/pull/5619")[\#5619] fixes functional induction principle generation to avoid over-eta-expanding in the preprocessing step.
  - #link("https://github.com/leanprover/lean4/pull/5766")[\#5766] fixes structural nested recursion so that it is not confused when a nested type appears first.
  - #link("https://github.com/leanprover/lean4/pull/5803")[\#5803] fixes a bug in functional induction principle generation when there are `let` bindings.
  - #link("https://github.com/leanprover/lean4/pull/5904")[\#5904] improves functional induction principle generation to unfold aux definitions more carefully.
  - #link("https://github.com/leanprover/lean4/pull/5850")[\#5850] refactors code for `Predefinition.Structural`.
- *Error messages*

  - #link("https://github.com/leanprover/lean4/pull/5276")[\#5276] fixes a bug in "type mismatch" errors that would structurally assign metavariables during the algorithm to expose differences.
  - #link("https://github.com/leanprover/lean4/pull/5919")[\#5919] makes "type mismatch" errors add type ascriptions to expose differences for numeric literals.
  - #link("https://github.com/leanprover/lean4/pull/5922")[\#5922] makes "type mismatch" errors expose differences in the bodies of functions and pi types.
  - #link("https://github.com/leanprover/lean4/pull/5888")[\#5888] improves the error message for invalid induction alternative names in `match` expressions (\@josojo).
  - #link("https://github.com/leanprover/lean4/pull/5719")[\#5719] improves `calc` error messages.
- #link("https://github.com/leanprover/lean4/pull/5627")[\#5627] and #link("https://github.com/leanprover/lean4/pull/5663")[\#5663] improve the *`#eval` command* and introduce some new features.

  - Now results can be pretty printed if there is a `ToExpr` instance, which means *hoverable output*. If `ToExpr` fails, it then tries looking for a `Repr` or `ToString` instance like before. Setting `set_option eval.pp false` disables making use of `ToExpr` instances.
  - There is now *auto-derivation* of `Repr` instances, enabled with the `pp.derive.repr` option (default to *true*). For example:

    ```
    inductive Baz
    | a | b

    #eval Baz.a
    -- Baz.a
    ```

    It simply does `deriving instance Repr for Baz` when there's no way to represent `Baz`.
  - The option `eval.type` controls whether or not to include the type in the output. For now the default is false.
  - Now expressions such as `#eval do return 2`, where monad is unknown, work. It tries unifying the monad with `CommandElabM`, `TermElabM`, or `IO`.
  - The classes `Lean.Eval` and `Lean.MetaEval` have been removed. These each used to be responsible for adapting monads and printing results. Now the `MonadEval` class is responsible for adapting monads for evaluation (it is similar to `MonadLift`, but instances are allowed to use default data when initializing state), and representing results is handled through a separate process.
  - Error messages about failed instance synthesis are now more precise. Once it detects that a `MonadEval` class applies, then the error message will be specific about missing `ToExpr`/`Repr`/`ToString` instances.
  - Fixes bugs where evaluating `MetaM` and `CoreM` wouldn't collect log messages.
  - Fixes a bug where `let rec` could not be used in `#eval`.
- `partial` definitions

  - #link("https://github.com/leanprover/lean4/pull/5780")[\#5780] improves the error message when `partial` fails to prove a type is inhabited. Add delta deriving.
  - #link("https://github.com/leanprover/lean4/pull/5821")[\#5821] gives `partial` inhabitation the ability to create local `Inhabited` instances from parameters.
- *New tactic configuration syntax.* The configuration syntax for all core tactics has been given an upgrade. Rather than `simp (config := { contextual := true, maxSteps := 22})`, one can now write `simp +contextual (maxSteps := 22)`. Tactic authors can migrate by switching from `(config)?` to `optConfig` in tactic syntaxes and potentially deleting `mkOptionalNode` in elaborators. #link("https://github.com/leanprover/lean4/pull/5883")[\#5883], #link("https://github.com/leanprover/lean4/pull/5898")[\#5898],  #link("https://github.com/leanprover/lean4/pull/5928")[\#5928], and #link("https://github.com/leanprover/lean4/pull/5932")[\#5932]. (Tactic authors, see breaking changes.)
- `simp` tactic

  - #link("https://github.com/leanprover/lean4/pull/5632")[\#5632] fixes the simpproc for `Fin` literals to reduce more consistently.
  - #link("https://github.com/leanprover/lean4/pull/5648")[\#5648] fixes a bug in `simpa ... using t` where metavariables in `t` were not properly accounted for, and also improves the type mismatch error.
  - #link("https://github.com/leanprover/lean4/pull/5838")[\#5838] fixes the docstring of `simp!` to actually talk about `simp!`.
  - #link("https://github.com/leanprover/lean4/pull/5870")[\#5870] adds support for `attribute [simp ←]` (note the reverse direction). This adds the reverse of a theorem as a global simp theorem.
- `decide` tactic

  - #link("https://github.com/leanprover/lean4/pull/5665")[\#5665] adds `decide!` tactic for using kernel reduction (warning: this is renamed to `decide +kernel` in a future release).
- `bv_decide` tactic

  - #link("https://github.com/leanprover/lean4/pull/5714")[\#5714] adds inequality regression tests (\@alexkeizer).
  - #link("https://github.com/leanprover/lean4/pull/5608")[\#5608] adds `bv_toNat` tag for `toNat_ofInt` (\@bollu).
  - #link("https://github.com/leanprover/lean4/pull/5618")[\#5618] adds support for `at` in `ac_nf` and uses it in `bv_normalize` (\@tobiasgrosser).
  - #link("https://github.com/leanprover/lean4/pull/5628")[\#5628] adds udiv support.
  - #link("https://github.com/leanprover/lean4/pull/5635")[\#5635] adds auxiliary bitblasters for negation and subtraction.
  - #link("https://github.com/leanprover/lean4/pull/5637")[\#5637] adds more `getLsbD` bitblaster theory.
  - #link("https://github.com/leanprover/lean4/pull/5652")[\#5652] adds umod support.
  - #link("https://github.com/leanprover/lean4/pull/5653")[\#5653] adds performance benchmark for modulo.
  - #link("https://github.com/leanprover/lean4/pull/5655")[\#5655] reduces error on `bv_check` to warning.
  - #link("https://github.com/leanprover/lean4/pull/5670")[\#5670] adds `~~~(-x)` support.
  - #link("https://github.com/leanprover/lean4/pull/5673")[\#5673] disables `ac_nf` by default.
  - #link("https://github.com/leanprover/lean4/pull/5675")[\#5675] fixes context tracking in `bv_decide` counter example.
  - #link("https://github.com/leanprover/lean4/pull/5676")[\#5676] adds an error when the LRAT proof is invalid.
  - #link("https://github.com/leanprover/lean4/pull/5781")[\#5781] introduces uninterpreted symbols everywhere.
  - #link("https://github.com/leanprover/lean4/pull/5823")[\#5823] adds `BitVec.sdiv` support.
  - #link("https://github.com/leanprover/lean4/pull/5852")[\#5852] adds `BitVec.ofBool` support.
  - #link("https://github.com/leanprover/lean4/pull/5855")[\#5855] adds `if` support.
  - #link("https://github.com/leanprover/lean4/pull/5869")[\#5869] adds support for all the SMTLIB BitVec division/remainder operations.
  - #link("https://github.com/leanprover/lean4/pull/5886")[\#5886] adds embedded constraint substitution.
  - #link("https://github.com/leanprover/lean4/pull/5918")[\#5918] fixes loose mvars bug in `bv_normalize`.
  - Documentation:

    - #link("https://github.com/leanprover/lean4/pull/5636")[\#5636] adds remarks about multiplication.
- `conv` mode

  - #link("https://github.com/leanprover/lean4/pull/5861")[\#5861] improves the `congr` conv tactic to handle "over-applied" functions.
  - #link("https://github.com/leanprover/lean4/pull/5894")[\#5894] improves the `arg` conv tactic so that it can access more arguments and so that it can handle "over-applied" functions (it generates a specialized congruence lemma for the specific argument in question). Makes `arg 1` and `arg 2` apply to pi types in more situations. Adds negative indexing, for example `arg -2` is equivalent to the `lhs` tactic. Makes the `enter [...]` tactic show intermediate states like `rw`.
- *Other tactics*

  - #link("https://github.com/leanprover/lean4/pull/4846")[\#4846] fixes a bug where `generalize ... at *` would apply to implementation details (\@ymherklotz).
  - #link("https://github.com/leanprover/lean4/pull/5730")[\#5730] upstreams the `classical` tactic combinator.
  - #link("https://github.com/leanprover/lean4/pull/5815")[\#5815] improves the error message when trying to unfold a local hypothesis that is not a local definition.
  - #link("https://github.com/leanprover/lean4/pull/5862")[\#5862] and #link("https://github.com/leanprover/lean4/pull/5863")[\#5863] change how `apply` and `simp` elaborate, making them not disable error recovery. This improves hovers and completions when the term has elaboration errors.
- `deriving` clauses

  - #link("https://github.com/leanprover/lean4/pull/5899")[\#5899] adds declaration ranges for delta-derived instances.
  - #link("https://github.com/leanprover/lean4/pull/5265")[\#5265] removes unused syntax in `deriving` clauses for providing arguments to deriving handlers (see breaking changes).
- #link("https://github.com/leanprover/lean4/pull/5065")[\#5065] upstreams and updates `#where`, a command that reports the current scope information.
- *Linters*

  - #link("https://github.com/leanprover/lean4/pull/5338")[\#5338] makes the unused variables linter ignore variables defined in tactics by default now, avoiding performance bottlenecks.
  - #link("https://github.com/leanprover/lean4/pull/5644")[\#5644] ensures that linters in general do not run on `#guard_msgs` itself.
- *Metaprogramming interface*

  - #link("https://github.com/leanprover/lean4/pull/5720")[\#5720] adds `pushGoal`/`pushGoals` and `popGoal` for manipulating the goal state. These are an alternative to `replaceMainGoal` and `getMainGoal`, and with them you don't need to worry about making sure nothing clears assigned metavariables from the goal list between assigning the main goal and using `replaceMainGoal`. Modifies `closeMainGoalUsing`, which is like a `TacticM` version of `liftMetaTactic`. Now the callback is run in a context where the main goal is removed from the goal list, and the callback is free to modify the goal list. Furthermore, the `checkUnassigned` argument has been replaced with `checkNewUnassigned`, which checks whether the value assigned to the goal has any _new_ metavariables, relative to the start of execution of the callback. Modifies `withCollectingNewGoalsFrom` to take the `parentTag` argument explicitly rather than indirectly via `getMainTag`. Modifies `elabTermWithHoles` to optionally take `parentTag?`.
  - #link("https://github.com/leanprover/lean4/pull/5563")[\#5563] fixes `getFunInfo` and `inferType` to use `withAtLeastTransparency` rather than `withTransparency`.
  - #link("https://github.com/leanprover/lean4/pull/5679")[\#5679] fixes `RecursorVal.getInduct` to return the name of major argument’s type. This makes "structure eta" work for nested inductives.
  - #link("https://github.com/leanprover/lean4/pull/5681")[\#5681] removes unused `mkRecursorInfoForKernelRec`.
  - #link("https://github.com/leanprover/lean4/pull/5686")[\#5686] makes discrimination trees index the domains of foralls, for better performance of the simplify and type class search.
  - #link("https://github.com/leanprover/lean4/pull/5760")[\#5760] adds `Lean.Expr.name?` recognizer for `Name` expressions.
  - #link("https://github.com/leanprover/lean4/pull/5800")[\#5800] modifies `liftCommandElabM` to preserve more state, fixing an issue where using it would drop messages.
  - #link("https://github.com/leanprover/lean4/pull/5857")[\#5857] makes it possible to use dot notation in `m!` strings, for example `m!"{.ofConstName n}"`.
  - #link("https://github.com/leanprover/lean4/pull/5841")[\#5841] and #link("https://github.com/leanprover/lean4/pull/5853")[\#5853] record the complete list of `structure` parents in the `StructureInfo` environment extension.
- *Other fixes or improvements*

  - #link("https://github.com/leanprover/lean4/pull/5566")[\#5566] fixes a bug introduced in #link("https://github.com/leanprover/lean4/pull/4781")[\#4781] where heartbeat exceptions were no longer being handled properly. Now such exceptions are tagged with `runtime.maxHeartbeats` (\@eric-wieser).
  - #link("https://github.com/leanprover/lean4/pull/5708")[\#5708] modifies the proof objects produced by the proof-by-reflection tactics `ac_nf0` and `simp_arith` so that the kernel is less prone to reducing expensive atoms.
  - #link("https://github.com/leanprover/lean4/pull/5768")[\#5768] adds a `#version` command that prints Lean's version information.
  - #link("https://github.com/leanprover/lean4/pull/5822")[\#5822] fixes elaborator algorithms to match kernel algorithms for primitive projections (`Expr.proj`).
  - #link("https://github.com/leanprover/lean4/pull/5811")[\#5811] improves the docstring for the `rwa` tactic.

== Language server, widgets, and IDE extensions

- #link("https://github.com/leanprover/lean4/pull/5224")[\#5224] fixes `WorkspaceClientCapabilities` to make `applyEdit` optional, in accordance with the LSP specification (\@pzread).
- #link("https://github.com/leanprover/lean4/pull/5340")[\#5340] fixes a server deadlock when shutting down the language server and a desync between client and language server after a file worker crash.
- #link("https://github.com/leanprover/lean4/pull/5560")[\#5560] makes `initialize` and `builtin_initialize` participate in the call hierarchy and other requests.
- #link("https://github.com/leanprover/lean4/pull/5650")[\#5650] makes references in attributes participate in the call hierarchy and other requests.
- #link("https://github.com/leanprover/lean4/pull/5666")[\#5666] add auto-completion in tactic blocks without having to type the first character of the tactic, and adds tactic completion docs to tactic auto-completion items.
- #link("https://github.com/leanprover/lean4/pull/5677")[\#5677] fixes several cases where goal states were not displayed in certain text cursor positions.
- #link("https://github.com/leanprover/lean4/pull/5707")[\#5707] indicates deprecations in auto-completion items.
- #link("https://github.com/leanprover/lean4/pull/5736")[\#5736], #link("https://github.com/leanprover/lean4/pull/5752")[\#5752], #link("https://github.com/leanprover/lean4/pull/5763")[\#5763], #link("https://github.com/leanprover/lean4/pull/5802")[\#5802], and #link("https://github.com/leanprover/lean4/pull/5805")[\#5805] fix various performance issues in the language server.
- #link("https://github.com/leanprover/lean4/pull/5801")[\#5801] distinguishes theorem auto-completions from non-theorem auto-completions.

== Pretty printing

- #link("https://github.com/leanprover/lean4/pull/5640")[\#5640] fixes a bug where goal states in messages might print newlines as spaces.
- #link("https://github.com/leanprover/lean4/pull/5643")[\#5643] adds option `pp.mvars.delayed` (default false), which when false causes delayed assignment metavariables to pretty print with what they are assigned to. Now `fun x : Nat => ?a` pretty prints as `fun x : Nat => ?a` rather than `fun x ↦ ?m.7 x`.
- #link("https://github.com/leanprover/lean4/pull/5711")[\#5711] adds options `pp.mvars.anonymous` and `pp.mvars.levels`, which when false respectively cause expression metavariables and level metavariables to pretty print as `?_`.
- #link("https://github.com/leanprover/lean4/pull/5710")[\#5710] adjusts the `⋯` elaboration warning to mention `pp.maxSteps`.
- #link("https://github.com/leanprover/lean4/pull/5759")[\#5759] fixes the app unexpander for `sorryAx`.
- #link("https://github.com/leanprover/lean4/pull/5827")[\#5827] improves accuracy of binder names in the signature pretty printer (like in output of `#check`). Also fixes the issue where consecutive hygienic names pretty print without a space separating them, so we now have `(x✝ y✝ : Nat)` rather than `(x✝y✝ : Nat)`.
- #link("https://github.com/leanprover/lean4/pull/5830")[\#5830] makes sure all the core delaborators respond to `pp.explicit` when appropriate.
- #link("https://github.com/leanprover/lean4/pull/5639")[\#5639] makes sure name literals use escaping when pretty printing.
- #link("https://github.com/leanprover/lean4/pull/5854")[\#5854] adds delaborators for `<|>`, `<*>`, `>>`, `<*`, and `*>`.

== Library

- `Array`

  - #link("https://github.com/leanprover/lean4/pull/5687")[\#5687] deprecates `Array.data`.
  - #link("https://github.com/leanprover/lean4/pull/5705")[\#5705] uses a better default value for `Array.swapAt!`.
  - #link("https://github.com/leanprover/lean4/pull/5748")[\#5748] moves `Array.mapIdx` lemmas to a new file.
  - #link("https://github.com/leanprover/lean4/pull/5749")[\#5749] simplifies signature of `Array.mapIdx`.
  - #link("https://github.com/leanprover/lean4/pull/5758")[\#5758] upstreams `Array.reduceOption`.
  - #link("https://github.com/leanprover/lean4/pull/5786")[\#5786] adds simp lemmas for `Array.isEqv` and `BEq`.
  - #link("https://github.com/leanprover/lean4/pull/5796")[\#5796] renames `Array.shrink` to `Array.take`, and relates it to `List.take`.
  - #link("https://github.com/leanprover/lean4/pull/5798")[\#5798] upstreams `List.modify`, adds lemmas, relates to `Array.modify`.
  - #link("https://github.com/leanprover/lean4/pull/5799")[\#5799] relates `Array.forIn` and `List.forIn`.
  - #link("https://github.com/leanprover/lean4/pull/5833")[\#5833] adds `Array.forIn'`, and relates to `List`.
  - #link("https://github.com/leanprover/lean4/pull/5848")[\#5848] fixes deprecations in `Init.Data.Array.Basic` to not recommend the deprecated constant.
  - #link("https://github.com/leanprover/lean4/pull/5895")[\#5895] adds `LawfulBEq (Array α) ↔ LawfulBEq α`.
  - #link("https://github.com/leanprover/lean4/pull/5896")[\#5896] moves `@[simp]` from `back_eq_back?` to `back_push`.
  - #link("https://github.com/leanprover/lean4/pull/5897")[\#5897] renames `Array.back` to `back!`.
- `List`

  - #link("https://github.com/leanprover/lean4/pull/5605")[\#5605] removes `List.redLength`.
  - #link("https://github.com/leanprover/lean4/pull/5696")[\#5696] upstreams `List.mapIdx` and adds lemmas.
  - #link("https://github.com/leanprover/lean4/pull/5697")[\#5697] upstreams `List.foldxM_map`.
  - #link("https://github.com/leanprover/lean4/pull/5701")[\#5701] renames `List.join` to `List.flatten`.
  - #link("https://github.com/leanprover/lean4/pull/5703")[\#5703] upstreams `List.sum`.
  - #link("https://github.com/leanprover/lean4/pull/5706")[\#5706] marks `prefix_append_right_inj` as a simp lemma.
  - #link("https://github.com/leanprover/lean4/pull/5716")[\#5716] fixes `List.drop_drop` addition order.
  - #link("https://github.com/leanprover/lean4/pull/5731")[\#5731] renames `List.bind` and `Array.concatMap` to `flatMap`.
  - #link("https://github.com/leanprover/lean4/pull/5732")[\#5732] renames `List.pure` to `List.singleton`.
  - #link("https://github.com/leanprover/lean4/pull/5742")[\#5742] upstreams `ne_of_mem_of_not_mem`.
  - #link("https://github.com/leanprover/lean4/pull/5743")[\#5743] upstreams `ne_of_apply_ne`.
  - #link("https://github.com/leanprover/lean4/pull/5816")[\#5816] adds more `List.modify` lemmas.
  - #link("https://github.com/leanprover/lean4/pull/5879")[\#5879] renames `List.groupBy` to `splitBy`.
  - #link("https://github.com/leanprover/lean4/pull/5913")[\#5913] relates `for` loops over `List` with `foldlM`.
- `Nat`

  - #link("https://github.com/leanprover/lean4/pull/5694")[\#5694] removes `instBEqNat`, which is redundant with `instBEqOfDecidableEq` but not defeq.
  - #link("https://github.com/leanprover/lean4/pull/5746")[\#5746] deprecates `Nat.sum`.
  - #link("https://github.com/leanprover/lean4/pull/5785")[\#5785] adds `Nat.forall_lt_succ` and variants.
- Fixed width integers

  - #link("https://github.com/leanprover/lean4/pull/5323")[\#5323] redefine unsigned fixed width integers in terms of `BitVec`.
  - #link("https://github.com/leanprover/lean4/pull/5735")[\#5735] adds `UIntX.[val_ofNat, toBitVec_ofNat]`.
  - #link("https://github.com/leanprover/lean4/pull/5790")[\#5790] defines `Int8`.
  - #link("https://github.com/leanprover/lean4/pull/5901")[\#5901] removes native code for `UInt8.modn`.
- `BitVec`

  - #link("https://github.com/leanprover/lean4/pull/5604")[\#5604] completes `BitVec.[getMsbD|getLsbD|msb]` for shifts (\@luisacicolini).
  - #link("https://github.com/leanprover/lean4/pull/5609")[\#5609] adds lemmas for division when denominator is zero (\@bollu).
  - #link("https://github.com/leanprover/lean4/pull/5620")[\#5620] documents Bitblasting (\@bollu)
  - #link("https://github.com/leanprover/lean4/pull/5623")[\#5623] moves `BitVec.udiv/umod/sdiv/smod` after `add/sub/mul/lt` (\@tobiasgrosser).
  - #link("https://github.com/leanprover/lean4/pull/5645")[\#5645] defines `udiv` normal form to be `/`, resp. `umod` and `%` (\@bollu).
  - #link("https://github.com/leanprover/lean4/pull/5646")[\#5646] adds lemmas about arithmetic inequalities (\@bollu).
  - #link("https://github.com/leanprover/lean4/pull/5680")[\#5680] expands relationship with `toFin` (\@tobiasgrosser).
  - #link("https://github.com/leanprover/lean4/pull/5691")[\#5691] adds `BitVec.(getMSbD, msb)_(add, sub)` and `BitVec.getLsbD_sub` (\@luisacicolini).
  - #link("https://github.com/leanprover/lean4/pull/5712")[\#5712] adds `BitVec.[udiv|umod]_[zero|one|self]` (\@tobiasgrosser).
  - #link("https://github.com/leanprover/lean4/pull/5718")[\#5718] adds `BitVec.sdiv_[zero|one|self]` (\@tobiasgrosser).
  - #link("https://github.com/leanprover/lean4/pull/5721")[\#5721] adds `BitVec.(msb, getMsbD, getLsbD)_(neg, abs)` (\@luisacicolini).
  - #link("https://github.com/leanprover/lean4/pull/5772")[\#5772] adds `BitVec.toInt_sub`, simplifies `BitVec.toInt_neg` (\@tobiasgrosser).
  - #link("https://github.com/leanprover/lean4/pull/5778")[\#5778] prove that `intMin` the smallest signed bitvector (\@alexkeizer).
  - #link("https://github.com/leanprover/lean4/pull/5851")[\#5851] adds `(msb, getMsbD)_twoPow` (\@luisacicolini).
  - #link("https://github.com/leanprover/lean4/pull/5858")[\#5858] adds `BitVec.[zero_ushiftRight|zero_sshiftRight|zero_mul]` and cleans up BVDecide (\@tobiasgrosser).
  - #link("https://github.com/leanprover/lean4/pull/5865")[\#5865] adds `BitVec.(msb, getMsbD)_concat` (\@luisacicolini).
  - #link("https://github.com/leanprover/lean4/pull/5881")[\#5881] adds `Hashable (BitVec n)`
- `String`/`Char`

  - #link("https://github.com/leanprover/lean4/pull/5728")[\#5728] upstreams `String.dropPrefix?`.
  - #link("https://github.com/leanprover/lean4/pull/5745")[\#5745] changes `String.dropPrefix?` signature.
  - #link("https://github.com/leanprover/lean4/pull/5747")[\#5747] adds `Hashable Char` instance
- `HashMap`

  - #link("https://github.com/leanprover/lean4/pull/5880")[\#5880] adds interim implementation of `HashMap.modify`/`alter`
- *Other*

  - #link("https://github.com/leanprover/lean4/pull/5704")[\#5704] removes `@[simp]` from `Option.isSome_eq_isSome`.
  - #link("https://github.com/leanprover/lean4/pull/5739")[\#5739] upstreams material on `Prod`.
  - #link("https://github.com/leanprover/lean4/pull/5740")[\#5740] moves `Antisymm` to `Std.Antisymm`.
  - #link("https://github.com/leanprover/lean4/pull/5741")[\#5741] upstreams basic material on `Sum`.
  - #link("https://github.com/leanprover/lean4/pull/5756")[\#5756] adds `Nat.log2_two_pow` (\@spinylobster).
  - #link("https://github.com/leanprover/lean4/pull/5892")[\#5892] removes duplicated `ForIn` instances.
  - #link("https://github.com/leanprover/lean4/pull/5900")[\#5900] removes `@[simp]` from `Sum.forall` and `Sum.exists`.
  - #link("https://github.com/leanprover/lean4/pull/5812")[\#5812] removes redundant `Decidable` assumptions (\@FR-vdash-bot).

== Compiler, runtime, and FFI

- #link("https://github.com/leanprover/lean4/pull/5685")[\#5685] fixes help message flags, removes the `-f` flag and adds the `-g` flag (\@James-Oswald).
- #link("https://github.com/leanprover/lean4/pull/5930")[\#5930] adds `--short-version` (`-V`) option to display short version (\@juhp).
- #link("https://github.com/leanprover/lean4/pull/5144")[\#5144] switches all 64-bit platforms over to consistently using GMP for bignum arithmetic.
- #link("https://github.com/leanprover/lean4/pull/5753")[\#5753] raises the minimum supported Windows version to Windows 10 1903 (released May 2019).

== Lake

- #link("https://github.com/leanprover/lean4/pull/5715")[\#5715] changes `lake new math` to use `autoImplicit false` (\@eric-wieser).
- #link("https://github.com/leanprover/lean4/pull/5688")[\#5688] makes `Lake` not create core aliases in the `Lake` namespace.
- #link("https://github.com/leanprover/lean4/pull/5924")[\#5924] adds a `text` option for `buildFile*` utilities.
- #link("https://github.com/leanprover/lean4/pull/5789")[\#5789] makes `lake init` not `git init` when inside git work tree (\@haoxins).
- #link("https://github.com/leanprover/lean4/pull/5684")[\#5684] has Lake update a package's `lean-toolchain` file on `lake update` if it finds the package's direct dependencies use a newer compatible toolchain. To skip this step, use the `--keep-toolchain` CLI option. (See breaking changes.)
- #link("https://github.com/leanprover/lean4/pull/6218")[\#6218] makes Lake no longer automatically fetch GitHub cloud releases if the package build directory is already present (mirroring the behavior of the Reservoir cache). This prevents the cache from clobbering existing prebuilt artifacts. Users can still manually fetch the cache and clobber the build directory by running `lake build <pkg>:release`.
- #link("https://github.com/leanprover/lean4/pull/6231")[\#6231] improves the errors Lake produces when it fails to fetch a dependency from Reservoir. If the package is not indexed, it will produce a suggestion about how to require it from GitHub.

== Documentation

- #link("https://github.com/leanprover/lean4/pull/5617")[\#5617] fixes MSYS2 build instructions.
- #link("https://github.com/leanprover/lean4/pull/5725")[\#5725] points out that `OfScientific` is called with raw literals (\@eric-wieser).
- #link("https://github.com/leanprover/lean4/pull/5794")[\#5794] adds a stub for application ellipsis notation (\@eric-wieser).

== Breaking changes

- The syntax for providing arguments to deriving handlers has been removed, which was not used by any major Lean projects in the ecosystem. As a result, the  `applyDerivingHandlers` now takes one fewer argument, `registerDerivingHandlerWithArgs` is now simply `registerDerivingHandler`, `DerivingHandler` no longer includes the unused parameter, and `DerivingHandlerNoArgs` has been deprecated. To migrate code, delete the unused `none` argument and use `registerDerivingHandler` and `DerivingHandler`. (#link("https://github.com/leanprover/lean4/pull/5265")[\#5265])
- The minimum supported Windows version has been raised to Windows 10 1903, released May 2019. (#link("https://github.com/leanprover/lean4/pull/5753")[\#5753])
- The `--lean` CLI option for `lake` was removed. Use the `LEAN` environment variable instead. (#link("https://github.com/leanprover/lean4/pull/5684")[\#5684])
- The `inductive ... :=`, `structure ... :=`, and `class ... :=` syntaxes have been deprecated in favor of the `... where` variants. The old syntax produces a warning, controlled by the `linter.deprecated` option. (#link("https://github.com/leanprover/lean4/pull/5542")[\#5542])
- The generated tactic configuration elaborators now land in `TacticM` to make use of the current recovery state. Commands that wish to elaborate configurations should now use `declare_command_config_elab` instead of `declare_config_elab` to get an elaborator landing in `CommandElabM`. Syntaxes should migrate to `optConfig` instead of `(config)?`, but the elaborators are reverse compatible. (#link("https://github.com/leanprover/lean4/pull/5883")[\#5883])
