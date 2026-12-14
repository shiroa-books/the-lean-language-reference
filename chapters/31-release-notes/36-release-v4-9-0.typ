#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.9.0 (2024-07-01)")

#metadata(none) <release-v4-9-0>

== Language features, tactics, and metaprograms

- *Definition transparency*

  - #link("https://github.com/leanprover/lean4/pull/4053")[\#4053] adds the `seal` and `unseal` commands, which make definitions locally be irreducible or semireducible.
  - #link("https://github.com/leanprover/lean4/pull/4061")[\#4061] marks functions defined by well-founded recursion with `@[irreducible]` by default,
    which should prevent the expensive and often unfruitful unfolding of such definitions (see breaking changes below).
- *Incrementality*

  - #link("https://github.com/leanprover/lean4/pull/3940")[\#3940] extends incremental elaboration into various steps inside of declarations:
    definition headers, bodies, and tactics.

    #link("https://github.com/leanprover/lean4/assets/109126/c9d67b6f-c131-4bc3-a0de-7d63eaf1bfc9")[Screen recording].
  - #link("https://github.com/leanprover/lean4/commit/250994166ce036ab8644e459129f51ea79c1c2d2")[250994]
    and #link("https://github.com/leanprover/lean4/commit/67338bac2333fa39a8656e8f90574784e4c23d3d")[67338b]
    add `@[incremental]` attribute to mark an elaborator as supporting incremental elaboration.
  - #link("https://github.com/leanprover/lean4/pull/4259")[\#4259] improves resilience by ensuring incremental commands and tactics are reached only in supported ways.
  - #link("https://github.com/leanprover/lean4/pull/4268")[\#4268] adds special handling for `:= by` so that stray tokens in tactic blocks do not inhibit incrementality.
  - #link("https://github.com/leanprover/lean4/pull/4308")[\#4308] adds incremental `have` tactic.
  - #link("https://github.com/leanprover/lean4/pull/4340")[\#4340] fixes incorrect info tree reuse.
  - #link("https://github.com/leanprover/lean4/pull/4364")[\#4364] adds incrementality for careful command macros such as `set_option in theorem`, `theorem foo.bar`, and `lemma`.
  - #link("https://github.com/leanprover/lean4/pull/4395")[\#4395] adds conservative fix for whitespace handling to avoid incremental reuse leading to goals in front of the text cursor being shown.
  - #link("https://github.com/leanprover/lean4/pull/4407")[\#4407] fixes non-incremental commands in macros blocking further incremental reporting.
  - #link("https://github.com/leanprover/lean4/pull/4436")[\#4436] fixes incremental reporting when there are nested tactics in terms.
  - #link("https://github.com/leanprover/lean4/pull/4459")[\#4459] adds incrementality support for `next` and `if` tactics.
  - #link("https://github.com/leanprover/lean4/pull/4554")[\#4554] disables incrementality for tactics in terms in tactics.
- *Functional induction*

  - #link("https://github.com/leanprover/lean4/pull/4135")[\#4135] ensures that the names used for functional induction are reserved.
  - #link("https://github.com/leanprover/lean4/pull/4327")[\#4327] adds support for structural recursion on reflexive types.
    For example,

    ```
    inductive Many (α : Type u) where
      | none : Many α
      | more : α → (Unit → Many α) → Many α

    def Many.map {α β : Type u} (f : α → β) : Many α → Many β
      | .none => .none
      | .more x xs => .more (f x) (fun _ => (xs ()).map f)

    #check Many.map.induct
    /-
    Many.map.induct {α β : Type u} (f : α → β) (motive : Many α → Prop)
      (case1 : motive Many.none)
      (case2 : ∀ (x : α) (xs : Unit → Many α), motive (xs ()) → motive (Many.more x xs)) :
      ∀ (a : Many α), motive a
    -/
    ```
- #link("https://github.com/leanprover/lean4/pull/3903")[\#3903] makes the Lean frontend normalize all line endings to LF before processing.
  This lets Lean be insensitive to CRLF vs LF line endings, improving the cross-platform experience and making Lake hashes be faithful to what Lean processes.
- #link("https://github.com/leanprover/lean4/pull/4130")[\#4130] makes the tactic framework be able to recover from runtime errors (for example, deterministic timeouts or maximum recursion depth errors).
- `split` tactic

  - #link("https://github.com/leanprover/lean4/pull/4211")[\#4211] fixes `split at h` when `h` has forward dependencies.
  - #link("https://github.com/leanprover/lean4/pull/4349")[\#4349] allows `split` for `if`-expressions to work on non-propositional goals.
- `apply` tactic

  - #link("https://github.com/leanprover/lean4/pull/3929")[\#3929] makes error message for `apply` show implicit arguments in unification errors as needed.
    Modifies `MessageData` type (see breaking changes below).
- `cases` tactic

  - #link("https://github.com/leanprover/lean4/pull/4224")[\#4224] adds support for unification of offsets such as `x + 20000 = 20001` in `cases` tactic.
- `omega` tactic

  - #link("https://github.com/leanprover/lean4/pull/4073")[\#4073] lets `omega` fall back to using classical `Decidable` instances when setting up contradiction proofs.
  - #link("https://github.com/leanprover/lean4/pull/4141")[\#4141] and #link("https://github.com/leanprover/lean4/pull/4184")[\#4184] fix bugs.
  - #link("https://github.com/leanprover/lean4/pull/4264")[\#4264] improves `omega` error message if no facts found in local context.
  - #link("https://github.com/leanprover/lean4/pull/4358")[\#4358] improves expression matching in `omega` by using `match_expr`.
- `simp` tactic

  - #link("https://github.com/leanprover/lean4/pull/4176")[\#4176] makes names of erased lemmas clickable.
  - #link("https://github.com/leanprover/lean4/pull/4208")[\#4208] adds a pretty printer for discrimination tree keys.
  - #link("https://github.com/leanprover/lean4/pull/4202")[\#4202] adds `Simp.Config.index` configuration option,
    which controls whether to use the full discrimination tree when selecting candidate simp lemmas.
    When `index := false`, only the head function is taken into account, like in Lean 3.
    This feature can help users diagnose tricky simp failures or issues in code from libraries
    developed using Lean 3 and then ported to Lean 4.

    In the following example, it will report that `foo` is a problematic theorem.

    ```
    opaque f : Nat → Nat → Nat

    @[simp] theorem foo : f x (x, y).2 = y := by sorry

    example : f a b ≤ b := by
      set_option diagnostics true in
      simp (config := { index := false })
    /-
    [simp] theorems with bad keys
      foo, key: f _ (@Prod.mk ℕ ℕ _ _).2
    -/
    ```

    With the information above, users can annotate theorems such as `foo` using `no_index` for problematic subterms. Example:

    ```
    opaque f : Nat → Nat → Nat

    @[simp] theorem foo : f x (no_index (x, y).2) = y := by sorry

    example : f a b ≤ b := by
      simp -- `foo` is still applied with `index := true`
    ```
  - #link("https://github.com/leanprover/lean4/pull/4274")[\#4274] prevents internal `match` equational theorems from appearing in simp trace.
  - #link("https://github.com/leanprover/lean4/pull/4177")[\#4177] and #link("https://github.com/leanprover/lean4/pull/4359")[\#4359] make `simp` continue even if a simp lemma does not elaborate, if the tactic state is in recovery mode.
  - #link("https://github.com/leanprover/lean4/pull/4341")[\#4341] fixes panic when applying `@[simp]` to malformed theorem syntax.
  - #link("https://github.com/leanprover/lean4/pull/4345")[\#4345] fixes `simp` so that it does not use the forward version of a user-specified backward theorem.
  - #link("https://github.com/leanprover/lean4/pull/4352")[\#4352] adds missing `dsimp` simplifications for fixed parameters of generated congruence theorems.
  - #link("https://github.com/leanprover/lean4/pull/4362")[\#4362] improves trace messages for `simp` so that constants are hoverable.
- *Elaboration*

  - #link("https://github.com/leanprover/lean4/pull/4046")[\#4046] makes subst notation (`he ▸ h`) try rewriting in both directions even when there is no expected type available.
  - #link("https://github.com/leanprover/lean4/pull/3328")[\#3328] adds support for identifiers in autoparams (for example, `rfl` in `(h : x = y := by exact rfl)`).
  - #link("https://github.com/leanprover/lean4/pull/4096")[\#4096] changes how the type in `let` and `have` is elaborated, requiring that any tactics in the type be evaluated before proceeding, improving performance.
  - #link("https://github.com/leanprover/lean4/pull/4215")[\#4215] ensures the expression tree elaborator commits to the computed "max type" for the entire arithmetic expression.
  - #link("https://github.com/leanprover/lean4/pull/4267")[\#4267] cases signature elaboration errors to show even if there are parse errors in the body.
  - #link("https://github.com/leanprover/lean4/pull/4368")[\#4368] improves error messages when numeric literals fail to synthesize an `OfNat` instance,
    including special messages warning when the expected type of the numeral can be a proposition.
  - #link("https://github.com/leanprover/lean4/pull/4643")[\#4643] fixes issue leading to nested error messages and info trees vanishing, where snapshot subtrees were not restored on reuse.
  - #link("https://github.com/leanprover/lean4/pull/4657")[\#4657] calculates error suppression per snapshot, letting elaboration errors appear even when there are later parse errors (#link("https://github.com/leanprover/lean4/issues/3556")[RFC \#3556]).
- *Metaprogramming*

  - #link("https://github.com/leanprover/lean4/pull/4167")[\#4167] adds `Lean.MVarId.revertAll` to revert all free variables.
  - #link("https://github.com/leanprover/lean4/pull/4169")[\#4169] adds `Lean.MVarId.ensureNoMVar` to ensure the goal's target contains no expression metavariables.
  - #link("https://github.com/leanprover/lean4/pull/4180")[\#4180] adds `cleanupAnnotations` parameter to `forallTelescope` methods.
  - #link("https://github.com/leanprover/lean4/pull/4307")[\#4307] adds support for parser aliases in syntax quotations.
- Work toward implementing `grind` tactic

  - #link("https://github.com/leanprover/lean4/commit/0a515e2ec939519dafb4b99daa81d6bf3c411404")[0a515e]
    and #link("https://github.com/leanprover/lean4/pull/4164")[\#4164]
    add `grind_norm` and `grind_norm_proc` attributes and `@[grind_norm]` theorems.
  - #link("https://github.com/leanprover/lean4/pull/4170")[\#4170], #link("https://github.com/leanprover/lean4/pull/4221")[\#4221],
    and #link("https://github.com/leanprover/lean4/pull/4249")[\#4249] create `grind` preprocessor and core module.
  - #link("https://github.com/leanprover/lean4/pull/4235")[\#4235] and #link("https://github.com/leanprover/lean4/commit/d6709eb1576c5d40fc80462637dc041f970e4d9f")[d6709e]
    add special `cases` tactic to `grind` along with `@[grind_cases]` attribute to mark types that this `cases` tactic should automatically apply to.
  - #link("https://github.com/leanprover/lean4/pull/4243")[\#4243] adds special `injection?` tactic to `grind`.
- *Other fixes or improvements*

  - #link("https://github.com/leanprover/lean4/pull/4065")[\#4065] fixes a bug in the `Nat.reduceLeDiff` simproc.
  - #link("https://github.com/leanprover/lean4/pull/3969")[\#3969] makes deprecation warnings activate even for generalized field notation ("dot notation").
  - #link("https://github.com/leanprover/lean4/pull/4132")[\#4132] fixes the `sorry` term so that it does not activate the implicit lambda feature
  - #link("https://github.com/leanprover/lean4/commit/9803c5dd63dc993628287d5f998525e74af03839")[9803c5]
    and #link("https://github.com/leanprover/lean4/commit/47c8e340d65b01f4d9f011686e3dda0d4bb30a20")[47c8e3]
    move `cdot` and `calc` parsers to `Lean` namespace.
  - #link("https://github.com/leanprover/lean4/pull/4252")[\#4252] fixes the `case` tactic so that it is usable in macros by having it erase macro scopes from the tag.
  - #link("https://github.com/leanprover/lean4/commit/26b67184222e75529e1b166db050aaebee323d2d")[26b671]
    and #link("https://github.com/leanprover/lean4/commit/cc33c39cb022d8a3166b1e89677c78835ead1fc7")[cc33c3]
    extract `haveId` syntax.
  - #link("https://github.com/leanprover/lean4/pull/4335")[\#4335] fixes bugs in partial `calc` tactic when there is mdata or metavariables.
  - #link("https://github.com/leanprover/lean4/pull/4329")[\#4329] makes `termination_by?` report unused each unused parameter as `_`.
- *Docs:* #link("https://github.com/leanprover/lean4/pull/4238")[\#4238], #link("https://github.com/leanprover/lean4/pull/4294")[\#4294],
  #link("https://github.com/leanprover/lean4/pull/4338")[\#4338].

== Language server, widgets, and IDE extensions

- #link("https://github.com/leanprover/lean4/pull/4066")[\#4066] fixes features like "Find References" when browsing core Lean sources.
- #link("https://github.com/leanprover/lean4/pull/4254")[\#4254] allows embedding user widgets in structured messages.
  Companion PR is #link("https://github.com/leanprover/vscode-lean4/pull/449")[vscode-lean4\#449].
- #link("https://github.com/leanprover/lean4/pull/4445")[\#4445] makes watchdog more resilient against badly behaving clients.

== Library

- #link("https://github.com/leanprover/lean4/pull/4059")[\#4059] upstreams many `List` and `Array` operations and theorems from Batteries.
- #link("https://github.com/leanprover/lean4/pull/4055")[\#4055] removes the unused `Inhabited` instance for `Subtype`.
- #link("https://github.com/leanprover/lean4/pull/3967")[\#3967] adds dates in existing `@[deprecated]` attributes.
- #link("https://github.com/leanprover/lean4/pull/4231")[\#4231] adds boilerplate `Char`, `UInt`, and `Fin` theorems.
- #link("https://github.com/leanprover/lean4/pull/4205")[\#4205] fixes the `MonadStore` type classes to use `semiOutParam`.
- #link("https://github.com/leanprover/lean4/pull/4350")[\#4350] renames `IsLawfulSingleton` to `LawfulSingleton`.
- `Nat`

  - #link("https://github.com/leanprover/lean4/pull/4094")[\#4094] swaps `Nat.zero_or` and `Nat.or_zero`.
  - #link("https://github.com/leanprover/lean4/pull/4098")[\#4098] and #link("https://github.com/leanprover/lean4/pull/4145")[\#4145]
    change the definition of `Nat.mod` so that `n % (m + n)` reduces when `n` is literal without relying on well-founded recursion,
    which becomes irreducible by default in #link("https://github.com/leanprover/lean4/pull/4061")[\#4061].
  - #link("https://github.com/leanprover/lean4/pull/4188")[\#4188] redefines `Nat.testBit` to be more performant.
  - Theorems: #link("https://github.com/leanprover/lean4/pull/4199")[\#4199].
- `Array`

  - #link("https://github.com/leanprover/lean4/pull/4074")[\#4074] improves the functional induction principle `Array.feraseIdx.induct`.
- `List`

  - #link("https://github.com/leanprover/lean4/pull/4172")[\#4172] removes `@[simp]` from `List.length_pos`.
- `Option`

  - #link("https://github.com/leanprover/lean4/pull/4037")[\#4037] adds theorems to simplify `Option`-valued dependent if-then-else.
  - #link("https://github.com/leanprover/lean4/pull/4314")[\#4314] removes `@[simp]` from `Option.bind_eq_some`.
- `BitVec`

  - Theorems: #link("https://github.com/leanprover/lean4/pull/3920")[\#3920], #link("https://github.com/leanprover/lean4/pull/4095")[\#4095],
    #link("https://github.com/leanprover/lean4/pull/4075")[\#4075], #link("https://github.com/leanprover/lean4/pull/4148")[\#4148],
    #link("https://github.com/leanprover/lean4/pull/4165")[\#4165], #link("https://github.com/leanprover/lean4/pull/4178")[\#4178],
    #link("https://github.com/leanprover/lean4/pull/4200")[\#4200], #link("https://github.com/leanprover/lean4/pull/4201")[\#4201],
    #link("https://github.com/leanprover/lean4/pull/4298")[\#4298], #link("https://github.com/leanprover/lean4/pull/4299")[\#4299],
    #link("https://github.com/leanprover/lean4/pull/4257")[\#4257], #link("https://github.com/leanprover/lean4/pull/4179")[\#4179],
    #link("https://github.com/leanprover/lean4/pull/4321")[\#4321], #link("https://github.com/leanprover/lean4/pull/4187")[\#4187].
  - #link("https://github.com/leanprover/lean4/pull/4193")[\#4193] adds simprocs for reducing `x >>> i` and `x <<< i` where `i` is a bitvector literal.
  - #link("https://github.com/leanprover/lean4/pull/4194")[\#4194] adds simprocs for reducing `(x <<< i) <<< j` and `(x >>> i) >>> j` where `i` and `j` are natural number literals.
  - #link("https://github.com/leanprover/lean4/pull/4229")[\#4229] redefines `rotateLeft`/`rotateRight` to use modulo reduction of shift offset.
  - #link("https://github.com/leanprover/lean4/commit/0d30517dca094a07bcb462252f718e713b93ffba")[0d3051] makes `<num>#<term>` bitvector literal notation global.
- `Char`/`String`

  - #link("https://github.com/leanprover/lean4/pull/4143")[\#4143] modifies `String.substrEq` to avoid linter warnings in downstream code.
  - #link("https://github.com/leanprover/lean4/pull/4233")[\#4233] adds simprocs for `Char` and `String` inequalities.
  - #link("https://github.com/leanprover/lean4/pull/4348")[\#4348] upstreams Mathlib lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4354")[\#4354] upstreams basic `String` lemmas.
- `HashMap`

  - #link("https://github.com/leanprover/lean4/pull/4248")[\#4248] fixes implicitness of type class arguments in `HashMap.ofList`.
- `IO`

  - #link("https://github.com/leanprover/lean4/pull/4036")[\#4036] adds `IO.Process.getCurrentDir` and `IO.Process.setCurrentDir` for adjusting the current process's working directory.
- *Cleanup:* #link("https://github.com/leanprover/lean4/pull/4077")[\#4077], #link("https://github.com/leanprover/lean4/pull/4189")[\#4189],
  #link("https://github.com/leanprover/lean4/pull/4304")[\#4304].
- *Docs:* #link("https://github.com/leanprover/lean4/pull/4001")[\#4001], #link("https://github.com/leanprover/lean4/pull/4166")[\#4166],
  #link("https://github.com/leanprover/lean4/pull/4332")[\#4332].

== Lean internals

- *Defeq and WHNF algorithms*

  - #link("https://github.com/leanprover/lean4/pull/4029")[\#4029] remove unnecessary `checkpointDefEq`
  - #link("https://github.com/leanprover/lean4/pull/4206")[\#4206] fixes `isReadOnlyOrSyntheticOpaque` to respect metavariable depth.
  - #link("https://github.com/leanprover/lean4/pull/4217")[\#4217] fixes missing occurs check for delayed assignments.
- *Definition transparency*

  - #link("https://github.com/leanprover/lean4/pull/4052")[\#4052] adds validation to application of `@[reducible]`/`@[semireducible]`/`@[irreducible]` attributes (with `local`/`scoped` modifiers as well).
    Setting `set_option allowUnsafeReductibility true` turns this validation off.
- *Inductive types*

  - #link("https://github.com/leanprover/lean4/pull/3591")[\#3591] fixes a bug where indices could be incorrectly promoted to parameters.
  - #link("https://github.com/leanprover/lean4/pull/3398")[\#3398] fixes a bug in the injectivity theorem generator.
  - #link("https://github.com/leanprover/lean4/pull/4342")[\#4342] fixes elaboration of mutual inductives with instance parameters.
- *Diagnostics and profiling*

  - #link("https://github.com/leanprover/lean4/pull/3986")[\#3986] adds option `trace.profiler.useHeartbeats` to switch `trace.profiler.threshold` to being in terms of heartbeats instead of milliseconds.
  - #link("https://github.com/leanprover/lean4/pull/4082")[\#4082] makes `set_option diagnostics true` report kernel diagnostic information.
- *Typeclass resolution*

  - #link("https://github.com/leanprover/lean4/pull/4119")[\#4119] fixes multiple issues with TC caching interacting with `synthPendingDepth`, adds `maxSynthPendingDepth` option with default value `1`.
  - #link("https://github.com/leanprover/lean4/pull/4210")[\#4210] ensures local instance cache does not contain multiple copies of the same instance.
  - #link("https://github.com/leanprover/lean4/pull/4216")[\#4216] fix handling of metavariables, to avoid needing to set the option `backward.synthInstance.canonInstances` to `false`.
- *Other fixes or improvements*

  - #link("https://github.com/leanprover/lean4/pull/4080")[\#4080] fixes propagation of state for `Lean.Elab.Command.liftCoreM` and `Lean.Elab.Command.liftTermElabM`.
  - #link("https://github.com/leanprover/lean4/pull/3944")[\#3944] makes the `Repr` deriving handler be consistent between `structure` and `inductive` for how types and proofs are erased.
  - #link("https://github.com/leanprover/lean4/pull/4113")[\#4113] propagates `maxHeartbeats` to kernel to control "(kernel) deterministic timeout" error.
  - #link("https://github.com/leanprover/lean4/pull/4125")[\#4125] reverts #link("https://github.com/leanprover/lean4/pull/3970")[\#3970] (monadic generalization of `FindExpr`).
  - #link("https://github.com/leanprover/lean4/pull/4128")[\#4128] catches stack overflow in auto-bound implicits feature.
  - #link("https://github.com/leanprover/lean4/pull/4129")[\#4129] adds `tryCatchRuntimeEx` combinator to replace `catchRuntimeEx` reader state.
  - #link("https://github.com/leanprover/lean4/pull/4155")[\#4155] simplifies the expression canonicalizer.
  - #link("https://github.com/leanprover/lean4/pull/4151")[\#4151] and #link("https://github.com/leanprover/lean4/pull/4369")[\#4369]
    add many missing trace classes.
  - #link("https://github.com/leanprover/lean4/pull/4185")[\#4185] makes congruence theorem generators clean up type annotations of argument types.
  - #link("https://github.com/leanprover/lean4/pull/4192")[\#4192] fixes restoration of infotrees when auto-bound implicit feature is activated,
    fixing a pretty printing error in hovers and strengthening the unused variable linter.
  - #link("https://github.com/leanprover/lean4/commit/dfb496a27123c3864571aec72f6278e2dad1cecf")[dfb496] fixes `declareBuiltin` to allow it to be called multiple times per declaration.
  - #link("https://github.com/leanprover/lean4/pull/4569")[\#4569] fixes an issue introduced in a merge conflict, where the interrupt exception was swallowed by some `tryCatchRuntimeEx` uses.
  - #link("https://github.com/leanprover/lean4/pull/4584")[\#4584] (backported as #link("https://github.com/leanprover/lean4/commit/b056a0b395bb728512a3f3e83bf9a093059d4301")[b056a0]) adapts kernel interruption to the new cancellation system.
  - Cleanup: #link("https://github.com/leanprover/lean4/pull/4112")[\#4112], #link("https://github.com/leanprover/lean4/pull/4126")[\#4126], #link("https://github.com/leanprover/lean4/pull/4091")[\#4091], #link("https://github.com/leanprover/lean4/pull/4139")[\#4139], #link("https://github.com/leanprover/lean4/pull/4153")[\#4153].
  - Tests: #link("https://github.com/leanprover/lean4/commit/03040618b8f9b35b7b757858483e57340900cdc4")[030406], #link("https://github.com/leanprover/lean4/pull/4133")[\#4133].

== Compiler, runtime, and FFI

- #link("https://github.com/leanprover/lean4/pull/4100")[\#4100] improves reset/reuse algorithm; it now runs a second pass relaxing the constraint that reused memory cells must only be for the exact same constructor.
- #link("https://github.com/leanprover/lean4/pull/2903")[\#2903] fixes segfault in old compiler from mishandling `noConfusion` applications.
- #link("https://github.com/leanprover/lean4/pull/4311")[\#4311] fixes bug in constant folding.
- #link("https://github.com/leanprover/lean4/pull/3915")[\#3915] documents the runtime memory layout for inductive types.

== Lake

- #link("https://github.com/leanprover/lean4/pull/4518")[\#4518] makes trace reading more robust. Lake now rebuilds if trace files are invalid or unreadable and is backwards compatible with previous pure numeric traces.
- #link("https://github.com/leanprover/lean4/pull/4057")[\#4057] adds support for docstrings on `require` commands.
- #link("https://github.com/leanprover/lean4/pull/4088")[\#4088] improves hovers for `family_def` and `library_data` commands.
- #link("https://github.com/leanprover/lean4/pull/4147")[\#4147] adds default `README.md` to package templates
- #link("https://github.com/leanprover/lean4/pull/4261")[\#4261] extends `lake test` help page, adds help page for `lake check-test`,
  adds `lake lint` and tag `@[lint_driver]`, adds support for specifying test and lint drivers from dependencies,
  adds `testDriverArgs` and `lintDriverArgs` options, adds support for library test drivers,
  makes `lake check-test` and `lake check-lint` only load the package without dependencies.
- #link("https://github.com/leanprover/lean4/pull/4270")[\#4270] adds `lake pack` and `lake unpack` for packing and unpacking Lake build artifacts from an archive.
- #link("https://github.com/leanprover/lean4/pull/4083")[\#4083]
  Switches the manifest format to use `major.minor.patch` semantic
  versions. Major version increments indicate breaking changes (e.g., new
  required fields and semantic changes to existing fields). Minor version
  increments (after `0.x`) indicate backwards-compatible extensions (e.g.,
  adding optional fields, removing fields). This change is backwards
  compatible. Lake will still successfully read old manifests with numeric
  versions. It will treat the numeric version `N` as semantic version
  `0.N.0`. Lake will also accept manifest versions with `-` suffixes
  (e.g., `x.y.z-foo`) and then ignore the suffix.
- #link("https://github.com/leanprover/lean4/pull/4273")[\#4273] adds a lift from `JobM` to `FetchM` for backwards compatibility reasons.
- #link("https://github.com/leanprover/lean4/pull/4351")[\#4351] fixes `LogIO`-to-`CliM`-lifting performance issues.
- #link("https://github.com/leanprover/lean4/pull/4343")[\#4343] make Lake store the dependency trace for a build in
  the cached build long and then verifies that it matches the trace of the current build before replaying the log.
- #link("https://github.com/leanprover/lean4/pull/4402")[\#4402] moves the cached log into the trace file (no more `.log.json`).
  This means logs are no longer cached on fatal errors and this ensures that an out-of-date log is not associated with an up-to-date trace.
  Separately, `.hash` file generation was changed to be more reliable as well.
  The `.hash` files are deleted as part of the build and always regenerate with `--rehash`.
- *Other fixes or improvements*

  - #link("https://github.com/leanprover/lean4/pull/4056")[\#4056] cleans up tests
  - #link("https://github.com/leanprover/lean4/pull/4244")[\#4244] fixes `noRelease` test when Lean repo is tagged
  - #link("https://github.com/leanprover/lean4/pull/4346")[\#4346] improves `tests/serve`
  - #link("https://github.com/leanprover/lean4/pull/4356")[\#4356] adds build log path to the warning for a missing or invalid build log.

== DevOps

- #link("https://github.com/leanprover/lean4/pull/3984")[\#3984] adds a script (`script/rebase-stage0.sh`) for `git rebase -i` that automatically updates each stage0.
- #link("https://github.com/leanprover/lean4/pull/4108")[\#4108] finishes renamings from transition to Std to Batteries.
- #link("https://github.com/leanprover/lean4/pull/4109")[\#4109] adjusts the Github bug template to mention testing using #link("https://live.lean-lang.org")[live.lean-lang.org].
- #link("https://github.com/leanprover/lean4/pull/4136")[\#4136] makes CI rerun only when `full-ci` label is added or removed.
- #link("https://github.com/leanprover/lean4/pull/4175")[\#4175] and #link("https://github.com/leanprover/lean4/commit/72b345c621a9a06d3a5a656da2b793a5eea5f168")[72b345]
  switch to using `#guard_msgs` to run tests as much as possible.
- #link("https://github.com/leanprover/lean4/pull/3125")[\#3125] explains the Lean4 `pygments` lexer.
- #link("https://github.com/leanprover/lean4/pull/4247")[\#4247] sets up a procedure for preparing release notes.
- #link("https://github.com/leanprover/lean4/pull/4032")[\#4032] modernizes build instructions and workflows.
- #link("https://github.com/leanprover/lean4/pull/4255")[\#4255] moves some expensive checks from merge queue to releases.
- #link("https://github.com/leanprover/lean4/pull/4265")[\#4265] adds aarch64 macOS as native compilation target for CI.
- #link("https://github.com/leanprover/lean4/commit/f05a82799a01569edeb5e2594cd7d56282320f9e")[f05a82] restores macOS aarch64 install suffix in CI
- #link("https://github.com/leanprover/lean4/pull/4317")[\#4317] updates build instructions for macOS.
- #link("https://github.com/leanprover/lean4/pull/4333")[\#4333] adjusts workflow to update Batteries in manifest when creating `lean-pr-testing-NNNN` Mathlib branches.
- #link("https://github.com/leanprover/lean4/pull/4355")[\#4355] simplifies `lean4checker` step of release checklist.
- #link("https://github.com/leanprover/lean4/pull/4361")[\#4361] adds installing elan to `pr-release` CI step.
- #link("https://github.com/leanprover/lean4/pull/4628")[\#4628] fixes the Windows build, which was missing an exported symbol.

== Breaking changes

While most changes could be considered to be a breaking change, this section makes special note of API changes.

- `Nat.zero_or` and `Nat.or_zero` have been swapped (#link("https://github.com/leanprover/lean4/pull/4094")[\#4094]).
- `IsLawfulSingleton` is now `LawfulSingleton` (#link("https://github.com/leanprover/lean4/pull/4350")[\#4350]).
- The `BitVec` literal notation is now `<num>#<term>` rather than `<term>#<term>`, and it is global rather than scoped. Use `BitVec.ofNat w x` rather than `x#w` when `x` is a not a numeric literal (#link("https://github.com/leanprover/lean4/commit/0d30517dca094a07bcb462252f718e713b93ffba")[0d3051]).
- `BitVec.rotateLeft` and `BitVec.rotateRight` now take the shift modulo the bitwidth (#link("https://github.com/leanprover/lean4/pull/4229")[\#4229]).
- These are no longer simp lemmas:
  `List.length_pos` (#link("https://github.com/leanprover/lean4/pull/4172")[\#4172]),
  `Option.bind_eq_some` (#link("https://github.com/leanprover/lean4/pull/4314")[\#4314]).
- Types in `let` and `have` (both the expressions and tactics) may fail to elaborate due to new restrictions on what sorts of elaboration problems may be postponed (#link("https://github.com/leanprover/lean4/pull/4096")[\#4096]).
  In particular, tactics embedded in the type will no longer make use of the type of `value` in expressions such as `let x : type := value; body`.
- Now functions defined by well-founded recursion are marked with `@[irreducible]` by default (#link("https://github.com/leanprover/lean4/pull/4061")[\#4061]).
  Existing proofs that hold by definitional equality (e.g. `rfl`) can be
  rewritten to explicitly unfold the function definition (using `simp`,
  `unfold`, `rw`), or the recursive function can be temporarily made
  semireducible (using `unseal f in` before the command), or the function
  definition itself can be marked as `@[semireducible]` to get the previous
  behavior.
- Due to #link("https://github.com/leanprover/lean4/pull/3929")[\#3929]:

  - The `MessageData.ofPPFormat` constructor has been removed.
    Its functionality has been split into two:

    - for lazy structured messages, please use `MessageData.lazy`;
    - for embedding `Format` or `FormatWithInfos`, use `MessageData.ofFormatWithInfos`.

    An example migration can be found in #link("https://github.com/leanprover/lean4/pull/3929/files#diff-5910592ab7452a0e1b2616c62d22202d2291a9ebb463145f198685aed6299867L109")[\#3929].
  - The `MessageData.ofFormat` constructor has been turned into a function.
    If you need to inspect `MessageData`, you can pattern-match on `MessageData.ofFormatWithInfos`.
