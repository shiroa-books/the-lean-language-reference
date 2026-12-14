#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.11.0 (2024-09-02)")

#metadata(none) <release-v4-11-0>

== Language features, tactics, and metaprograms

- The variable inclusion mechanism has been changed. Like before, when a definition mentions a variable, Lean will add it as an argument of the definition, but now in theorem bodies, variables are not included based on usage in order to ensure that changes to the proof cannot change the statement of the overall theorem. Instead, variables are only available to the proof if they have been mentioned in the theorem header or in an *`include` command* or are instance implicit and depend only on such variables. The *`omit` command* can be used to omit included variables.

  See breaking changes below.

  PRs: #link("https://github.com/leanprover/lean4/pull/4883")[\#4883], #link("https://github.com/leanprover/lean4/pull/4814")[\#4814], #link("https://github.com/leanprover/lean4/pull/5000")[\#5000], #link("https://github.com/leanprover/lean4/pull/5036")[\#5036], #link("https://github.com/leanprover/lean4/pull/5138")[\#5138], #link("https://github.com/leanprover/lean4/commit/0edf1bac392f7e2fe0266b28b51c498306363a84")[0edf1b].
- *Recursive definitions*

  - Structural recursion can now be explicitly requested using

    ```
    termination_by structural x
    ```

    in analogy to the existing `termination_by x` syntax that causes well-founded recursion to be used.
    #link("https://github.com/leanprover/lean4/pull/4542")[\#4542]
  - #link("https://github.com/leanprover/lean4/pull/4672")[\#4672] fixes a bug that could lead to ill-typed terms.
  - The `termination_by?` syntax no longer forces the use of well-founded recursion, and when structural
    recursion is inferred, it will print the result using the `termination_by structural` syntax.
  - *Mutual structural recursion* is now supported. This feature supports both mutual recursion over a non-mutual
    data type, as well as recursion over mutual or nested data types:

    ```
    mutual
    def Even : Nat → Prop
      | 0 => True
      | n+1 => Odd n

    def Odd : Nat → Prop
      | 0 => False
      | n+1 => Even n
    end

    mutual
    inductive A
    | other : B → A
    | empty
    inductive B
    | other : A → B
    | empty
    end

    mutual
    def A.size : A → Nat
    | .other b => b.size + 1
    | .empty => 0

    def B.size : B → Nat
    | .other a => a.size + 1
    | .empty => 0
    end

    inductive Tree where | node : List Tree → Tree

    mutual
    def Tree.size : Tree → Nat
    | node ts => Tree.list_size ts

    def Tree.list_size : List Tree → Nat
    | [] => 0
    | t::ts => Tree.size t + Tree.list_size ts
    end
    ```

    Functional induction principles are generated for these functions as well (`A.size.induct`, `A.size.mutual_induct`).

    Nested structural recursion is still not supported.

    PRs: #link("https://github.com/leanprover/lean4/pull/4639")[\#4639], #link("https://github.com/leanprover/lean4/pull/4715")[\#4715], #link("https://github.com/leanprover/lean4/pull/4642")[\#4642], #link("https://github.com/leanprover/lean4/pull/4656")[\#4656], #link("https://github.com/leanprover/lean4/pull/4684")[\#4684], #link("https://github.com/leanprover/lean4/pull/4715")[\#4715], #link("https://github.com/leanprover/lean4/pull/4728")[\#4728], #link("https://github.com/leanprover/lean4/pull/4575")[\#4575], #link("https://github.com/leanprover/lean4/pull/4731")[\#4731], #link("https://github.com/leanprover/lean4/pull/4658")[\#4658], #link("https://github.com/leanprover/lean4/pull/4734")[\#4734], #link("https://github.com/leanprover/lean4/pull/4738")[\#4738], #link("https://github.com/leanprover/lean4/pull/4718")[\#4718], #link("https://github.com/leanprover/lean4/pull/4733")[\#4733], #link("https://github.com/leanprover/lean4/pull/4787")[\#4787], #link("https://github.com/leanprover/lean4/pull/4788")[\#4788], #link("https://github.com/leanprover/lean4/pull/4789")[\#4789], #link("https://github.com/leanprover/lean4/pull/4807")[\#4807], #link("https://github.com/leanprover/lean4/pull/4772")[\#4772]
  - #link("https://github.com/leanprover/lean4/pull/4809")[\#4809] makes unnecessary `termination_by` clauses cause warnings, not errors.
  - #link("https://github.com/leanprover/lean4/pull/4831")[\#4831] improves handling of nested structural recursion through non-recursive types.
  - #link("https://github.com/leanprover/lean4/pull/4839")[\#4839] improves support for structural recursive over inductive predicates when there are reflexive arguments.
- `simp` tactic

  - #link("https://github.com/leanprover/lean4/pull/4784")[\#4784] sets configuration `Simp.Config.implicitDefEqProofs` to `true` by default.
- `omega` tactic

  - #link("https://github.com/leanprover/lean4/pull/4612")[\#4612] normalizes the order that constraints appear in error messages.
  - #link("https://github.com/leanprover/lean4/pull/4695")[\#4695] prevents pushing casts into multiplications unless it produces a non-trivial linear combination.
  - #link("https://github.com/leanprover/lean4/pull/4989")[\#4989] fixes a regression.
- `decide` tactic

  - #link("https://github.com/leanprover/lean4/pull/4711")[\#4711] switches from using default transparency to _at least_ default transparency when reducing the `Decidable` instance.
  - #link("https://github.com/leanprover/lean4/pull/4674")[\#4674] adds detailed feedback on `decide` tactic failure. It tells you which `Decidable` instances it unfolded, if it get stuck on `Eq.rec` it gives a hint about avoiding tactics when defining `Decidable` instances, and if it gets stuck on `Classical.choice` it gives hints about classical instances being in scope. During this process, it processes `Decidable.rec`s and matches to pin blame on a non-reducing instance.
- `@[ext]` attribute

  - #link("https://github.com/leanprover/lean4/pull/4543")[\#4543] and #link("https://github.com/leanprover/lean4/pull/4762")[\#4762] make `@[ext]` realize `ext_iff` theorems from user `ext` theorems. Fixes the attribute so that `@[local ext]` and `@[scoped ext]` are usable. The `@[ext (iff := false)]` option can be used to turn off `ext_iff` realization.
  - #link("https://github.com/leanprover/lean4/pull/4694")[\#4694] makes "go to definition" work for the generated lemmas. Also adjusts the core library to make use of `ext_iff` generation.
  - #link("https://github.com/leanprover/lean4/pull/4710")[\#4710] makes `ext_iff` theorem preserve inst implicit binder types, rather than making all binder types implicit.
- `#eval` command

  - #link("https://github.com/leanprover/lean4/pull/4810")[\#4810] introduces a safer `#eval` command that prevents evaluation of terms that contain `sorry`. The motivation is that failing tactics, in conjunction with operations such as array accesses, can lead to the Lean process crashing. Users can use the new `#eval!` command to use the previous unsafe behavior. (#link("https://github.com/leanprover/lean4/pull/4829")[\#4829] adjusts a test.)
- #link("https://github.com/leanprover/lean4/pull/4447")[\#4447] adds `#discr_tree_key` and `#discr_tree_simp_key` commands, for helping debug discrimination tree failures. The `#discr_tree_key t` command prints the discrimination tree keys for a term `t` (or, if it is a single identifier, the type of that constant). It uses the default configuration for generating keys. The `#discr_tree_simp_key` command is similar to `#discr_tree_key`, but treats the underlying type as one of a simp lemma, that is it transforms it into an equality and produces the key of the left-hand side.

  For example,

  ```
  #discr_tree_key (∀ {a n : Nat}, bar a (OfNat.ofNat n))
  -- bar _ (@OfNat.ofNat Nat _ _)

  #discr_tree_simp_key Nat.add_assoc
  -- @HAdd.hAdd Nat Nat Nat _ (@HAdd.hAdd Nat Nat Nat _ _ _) _
  ```
- #link("https://github.com/leanprover/lean4/pull/4741")[\#4741] changes option parsing to allow user-defined options from the command line. Initial options are now re-parsed and validated after importing. Command line option assignments prefixed with `weak.` are silently discarded if the option name without the prefix does not exist.
- *Deriving handlers*

  - #link("https://github.com/leanprover/lean4/commit/7253ef8751f76bcbe0e6f46dcfa8069699a2bac7")[7253ef] and #link("https://github.com/leanprover/lean4/commit/a04f3cab5a9fe2870825af6544ca13c5bb766706")[a04f3c] improve the construction of the `BEq` deriving handler.
  - #link("https://github.com/leanprover/lean4/commit/86af04cc08c0dbbe0e735ea13d16edea3465f850")[86af04] makes `BEq` deriving handler work when there are dependently typed fields.
  - #link("https://github.com/leanprover/lean4/pull/4826")[\#4826] refactors the `DecidableEq` deriving handle to use `termination_by structural`.
- *Metaprogramming*

  - #link("https://github.com/leanprover/lean4/pull/4593")[\#4593] adds `unresolveNameGlobalAvoidingLocals`.
  - #link("https://github.com/leanprover/lean4/pull/4618")[\#4618] deletes deprecated functions from 2022.
  - #link("https://github.com/leanprover/lean4/pull/4642")[\#4642] adds `Meta.lambdaBoundedTelescope`.
  - #link("https://github.com/leanprover/lean4/pull/4731")[\#4731] adds `Meta.withErasedFVars`, to enter a context with some fvars erased from the local context.
  - #link("https://github.com/leanprover/lean4/pull/4777")[\#4777] adds assignment validation at `closeMainGoal`, preventing users from circumventing the occurs check for tactics such as `exact`.
  - #link("https://github.com/leanprover/lean4/pull/4807")[\#4807] introduces `Lean.Meta.PProdN` module for packing and projecting nested `PProd`s.
  - #link("https://github.com/leanprover/lean4/pull/5170")[\#5170] fixes `Syntax.unsetTrailing`. A consequence of this is that "go to definition" now works on the last module name in an `import` block (issue #link("https://github.com/leanprover/lean4/issues/4958")[\#4958]).

== Language server, widgets, and IDE extensions

- #link("https://github.com/leanprover/lean4/pull/4727")[\#4727] makes it so that responses to info view requests come as soon as the relevant tactic has finished execution.
- #link("https://github.com/leanprover/lean4/pull/4580")[\#4580] makes it so that whitespace changes do not invalidate imports, and so starting to type the first declaration after imports should no longer cause them to reload.
- #link("https://github.com/leanprover/lean4/pull/4780")[\#4780] fixes an issue where hovering over unimported builtin names could result in a panic.

== Pretty printing

- #link("https://github.com/leanprover/lean4/pull/4558")[\#4558] fixes the `pp.instantiateMVars` setting and changes the default value to `true`.
- #link("https://github.com/leanprover/lean4/pull/4631")[\#4631] makes sure syntax nodes always run their formatters. Fixes an issue where if `ppSpace` appears in a `macro` or `elab` command then it does not format with a space.
- #link("https://github.com/leanprover/lean4/pull/4665")[\#4665] fixes a bug where pretty printed signatures (for example in `#check`) were overly hoverable due to `pp.tagAppFns` being set.
- #link("https://github.com/leanprover/lean4/pull/4724")[\#4724] makes `match` pretty printer be sensitive to `pp.explicit`, which makes hovering over a `match` in the Infoview show the underlying term.
- #link("https://github.com/leanprover/lean4/pull/4764")[\#4764] documents why anonymous constructor notation isn't pretty printed with flattening.
- #link("https://github.com/leanprover/lean4/pull/4786")[\#4786] adjusts the parenthesizer so that only the parentheses are hoverable, implemented by having the parentheses "steal" the term info from the parenthesized expression.
- #link("https://github.com/leanprover/lean4/pull/4854")[\#4854] allows arbitrarily long sequences of optional arguments to be omitted from the end of applications, versus the previous conservative behavior of omitting up to one optional argument.

== Library

- `Nat`

  - #link("https://github.com/leanprover/lean4/pull/4597")[\#4597] adds bitwise lemmas `Nat.and_le_(left|right)`.
  - #link("https://github.com/leanprover/lean4/pull/4874")[\#4874] adds simprocs for simplifying bit expressions.
- `Int`

  - #link("https://github.com/leanprover/lean4/pull/4903")[\#4903] fixes performance of `HPow Int Nat Int` synthesis by rewriting it as a `NatPow Int` instance.
- `UInt*` and `Fin`

  - #link("https://github.com/leanprover/lean4/pull/4605")[\#4605] adds lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4629")[\#4629] adds `*.and_toNat`.
- `Option`

  - #link("https://github.com/leanprover/lean4/pull/4599")[\#4599] adds `get` lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4600")[\#4600] adds `Option.or`, a version of `Option.orElse` that is strict in the second argument.
- `GetElem`

  - #link("https://github.com/leanprover/lean4/pull/4603")[\#4603] adds `getElem_congr` to help with rewriting indices.
- `List` and `Array`

  - Upstreamed from Batteries: #link("https://github.com/leanprover/lean4/pull/4586")[\#4586] upstreams `List.attach` and `Array.attach`, #link("https://github.com/leanprover/lean4/pull/4697")[\#4697] upstreams `List.Subset` and `List.Sublist` and API, #link("https://github.com/leanprover/lean4/pull/4706")[\#4706] upstreams basic material on `List.Pairwise` and `List.Nodup`, #link("https://github.com/leanprover/lean4/pull/4720")[\#4720] upstreams more `List.erase` API, #link("https://github.com/leanprover/lean4/pull/4836")[\#4836] and #link("https://github.com/leanprover/lean4/pull/4837")[\#4837] upstream `List.IsPrefix`/`List.IsSuffix`/`List.IsInfix` and add `Decidable` instances, #link("https://github.com/leanprover/lean4/pull/4855")[\#4855] upstreams `List.tail`, `List.findIdx`, `List.indexOf`, `List.countP`, `List.count`, and `List.range'`, #link("https://github.com/leanprover/lean4/pull/4856")[\#4856] upstreams more List lemmas, #link("https://github.com/leanprover/lean4/pull/4866")[\#4866] upstreams `List.pairwise_iff_getElem`, #link("https://github.com/leanprover/lean4/pull/4865")[\#4865] upstreams `List.eraseIdx` lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4687")[\#4687] adjusts `List.replicate` simp lemmas and simprocs.
  - #link("https://github.com/leanprover/lean4/pull/4704")[\#4704] adds characterizations of `List.Sublist`.
  - #link("https://github.com/leanprover/lean4/pull/4707")[\#4707] adds simp normal form tests for `List.Pairwise` and `List.Nodup`.
  - #link("https://github.com/leanprover/lean4/pull/4708")[\#4708] and #link("https://github.com/leanprover/lean4/pull/4815")[\#4815] reorganize lemmas on list getters.
  - #link("https://github.com/leanprover/lean4/pull/4765")[\#4765] adds simprocs for literal array accesses such as `#[1,2,3,4,5][2]`.
  - #link("https://github.com/leanprover/lean4/pull/4790")[\#4790] removes type class assumptions for `List.Nodup.eraseP`.
  - #link("https://github.com/leanprover/lean4/pull/4801")[\#4801] adds efficient `usize` functions for array types.
  - #link("https://github.com/leanprover/lean4/pull/4820")[\#4820] changes `List.filterMapM` to run left-to-right.
  - #link("https://github.com/leanprover/lean4/pull/4835")[\#4835] fills in and cleans up gaps in List API.
  - #link("https://github.com/leanprover/lean4/pull/4843")[\#4843], #link("https://github.com/leanprover/lean4/pull/4868")[\#4868], and #link("https://github.com/leanprover/lean4/pull/4877")[\#4877] correct `List.Subset` lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4863")[\#4863] splits `Init.Data.List.Lemmas` into function-specific files.
  - #link("https://github.com/leanprover/lean4/pull/4875")[\#4875] fixes statement of `List.take_takeWhile`.
  - Lemmas: #link("https://github.com/leanprover/lean4/pull/4602")[\#4602], #link("https://github.com/leanprover/lean4/pull/4627")[\#4627], #link("https://github.com/leanprover/lean4/pull/4678")[\#4678] for `List.head` and `list.getLast`, #link("https://github.com/leanprover/lean4/pull/4723")[\#4723] for `List.erase`, #link("https://github.com/leanprover/lean4/pull/4742")[\#4742]
- `ByteArray`

  - #link("https://github.com/leanprover/lean4/pull/4582")[\#4582] eliminates `partial` from `ByteArray.toList` and `ByteArray.findIdx?`.
- `BitVec`

  - #link("https://github.com/leanprover/lean4/pull/4568")[\#4568] adds recurrence theorems for bitblasting multiplication.
  - #link("https://github.com/leanprover/lean4/pull/4571")[\#4571] adds `shiftLeftRec` lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4872")[\#4872] adds `ushiftRightRec` and lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4873")[\#4873] adds `getLsb_replicate`.
- `Std.HashMap` added:

  - #link("https://github.com/leanprover/lean4/pull/4583")[\#4583] *adds `Std.HashMap`* as a verified replacement for `Lean.HashMap`. See the PR for naming differences, but #link("https://github.com/leanprover/lean4/pull/4725")[\#4725] renames `HashMap.remove` to `HashMap.erase`.
  - #link("https://github.com/leanprover/lean4/pull/4682")[\#4682] adds `Inhabited` instances.
  - #link("https://github.com/leanprover/lean4/pull/4732")[\#4732] improves `BEq` argument order in hash map lemmas.
  - #link("https://github.com/leanprover/lean4/pull/4759")[\#4759] makes lemmas resolve instances via unification.
  - #link("https://github.com/leanprover/lean4/pull/4771")[\#4771] documents that hash maps should be used linearly to avoid expensive copies.
  - #link("https://github.com/leanprover/lean4/pull/4791")[\#4791] removes `bif` from hash map lemmas, which is inconvenient to work with in practice.
  - #link("https://github.com/leanprover/lean4/pull/4803")[\#4803] adds more lemmas.
- `SMap`

  - #link("https://github.com/leanprover/lean4/pull/4690")[\#4690] upstreams `SMap.foldM`.
- `BEq`

  - #link("https://github.com/leanprover/lean4/pull/4607")[\#4607] adds `PartialEquivBEq`, `ReflBEq`, `EquivBEq`, and `LawfulHashable` classes.
- `IO`

  - #link("https://github.com/leanprover/lean4/pull/4660")[\#4660] adds `IO.Process.Child.tryWait`.
- #link("https://github.com/leanprover/lean4/pull/4747")[\#4747], #link("https://github.com/leanprover/lean4/pull/4730")[\#4730], and #link("https://github.com/leanprover/lean4/pull/4756")[\#4756] add `×'` syntax for `PProd`. Adds a delaborator for `PProd` and `MProd` values to pretty print as flattened angle bracket tuples.
- *Other fixes or improvements*

  - #link("https://github.com/leanprover/lean4/pull/4604")[\#4604] adds lemmas for cond.
  - #link("https://github.com/leanprover/lean4/pull/4619")[\#4619] changes some definitions into theorems.
  - #link("https://github.com/leanprover/lean4/pull/4616")[\#4616] fixes some names with duplicated namespaces.
  - #link("https://github.com/leanprover/lean4/pull/4620")[\#4620] fixes simp lemmas flagged by the simpNF linter.
  - #link("https://github.com/leanprover/lean4/pull/4666")[\#4666] makes the `Antisymm` class be a `Prop`.
  - #link("https://github.com/leanprover/lean4/pull/4621")[\#4621] cleans up unused arguments flagged by linter.
  - #link("https://github.com/leanprover/lean4/pull/4680")[\#4680] adds imports for orphaned `Init` modules.
  - #link("https://github.com/leanprover/lean4/pull/4679")[\#4679] adds imports for orphaned `Std.Data` modules.
  - #link("https://github.com/leanprover/lean4/pull/4688")[\#4688] adds forward and backward directions of `not_exists`.
  - #link("https://github.com/leanprover/lean4/pull/4689")[\#4689] upstreams `eq_iff_true_of_subsingleton`.
  - #link("https://github.com/leanprover/lean4/pull/4709")[\#4709] fixes precedence handling for `Repr` instances for negative numbers for `Int` and `Float`.
  - #link("https://github.com/leanprover/lean4/pull/4760")[\#4760] renames `TC` ("transitive closure") to `Relation.TransGen`.
  - #link("https://github.com/leanprover/lean4/pull/4842")[\#4842] fixes `List` deprecations.
  - #link("https://github.com/leanprover/lean4/pull/4852")[\#4852] upstreams some Mathlib attributes applied to lemmas.
  - #link("https://github.com/leanprover/lean4/commit/93ac635a89daa5a8e8ef33ec96b0bcbb5d7ec1ea")[93ac63] improves proof.
  - #link("https://github.com/leanprover/lean4/pull/4862")[\#4862] and #link("https://github.com/leanprover/lean4/pull/4878")[\#4878] generalize the universe for `PSigma.exists` and rename it to `Exists.of_psigma_prop`.
  - Typos: #link("https://github.com/leanprover/lean4/pull/4737")[\#4737], #link("https://github.com/leanprover/lean4/commit/7d2155943c67c743409420b4546d47fadf73af1c")[7d2155]
  - Docs: #link("https://github.com/leanprover/lean4/pull/4782")[\#4782], #link("https://github.com/leanprover/lean4/pull/4869")[\#4869], #link("https://github.com/leanprover/lean4/pull/4648")[\#4648]

== Lean internals

- *Elaboration*

  - #link("https://github.com/leanprover/lean4/pull/4596")[\#4596] enforces `isDefEqStuckEx` at `unstuckMVar` procedure, causing isDefEq to throw a stuck defeq exception if the metavariable was created in a previous level. This results in some better error messages, and it helps `rw` succeed in synthesizing instances (see issue #link("https://github.com/leanprover/lean4/issues/2736")[\#2736]).
  - #link("https://github.com/leanprover/lean4/pull/4713")[\#4713] fixes deprecation warnings when there are overloaded symbols.
  - `elab_as_elim` algorithm:

    - #link("https://github.com/leanprover/lean4/pull/4722")[\#4722] adds check that inferred motive is type-correct.
    - #link("https://github.com/leanprover/lean4/pull/4800")[\#4800] elaborates arguments for parameters appearing in the types of targets.
    - #link("https://github.com/leanprover/lean4/pull/4817")[\#4817] makes the algorithm correctly handle eliminators with explicit motive arguments.
  - #link("https://github.com/leanprover/lean4/pull/4792")[\#4792] adds term elaborator for `Lean.Parser.Term.namedPattern` (e.g. `n@(n' + 1)`) to report errors when used in non-pattern-matching contexts.
  - #link("https://github.com/leanprover/lean4/pull/4818")[\#4818] makes anonymous dot notation work when the expected type is a pi-type-valued type synonym.
- *Typeclass inference*

  - #link("https://github.com/leanprover/lean4/pull/4646")[\#4646] improves `synthAppInstances`, the function responsible for synthesizing instances for the `rw` and `apply` tactics. Adds a synthesis loop to handle functions whose instances need to be synthesized in a complex order.
- *Inductive types*

  - #link("https://github.com/leanprover/lean4/pull/4684")[\#4684] (backported as #link("https://github.com/leanprover/lean4/commit/98ee789990f91ff5935627787b537911ef8773c4")[98ee78]) refactors `InductiveVal` to have a `numNested : Nat` field instead of `isNested : Bool`. This modifies the kernel.
- *Definitions*

  - #link("https://github.com/leanprover/lean4/pull/4776")[\#4776] improves performance of `Replacement.apply`.
  - #link("https://github.com/leanprover/lean4/pull/4712")[\#4712] fixes `.eq_def` theorem generation with messy universes.
  - #link("https://github.com/leanprover/lean4/pull/4841")[\#4841] improves success of finding `T.below x` hypothesis when transforming `match` statements for `IndPredBelow`.
- *Diagnostics and profiling*

  - #link("https://github.com/leanprover/lean4/pull/4611")[\#4611] makes kernel diagnostics appear when `diagnostics` is enabled even if it is the only section.
  - #link("https://github.com/leanprover/lean4/pull/4753")[\#4753] adds missing `profileitM` functions.
  - #link("https://github.com/leanprover/lean4/pull/4754")[\#4754] adds `Lean.Expr.numObjs` to compute the number of allocated sub-expressions in a given expression, primarily for diagnosing performance issues.
  - #link("https://github.com/leanprover/lean4/pull/4769")[\#4769] adds missing `withTraceNode`s to improve `trace.profiler` output.
  - #link("https://github.com/leanprover/lean4/pull/4781")[\#4781] and #link("https://github.com/leanprover/lean4/pull/4882")[\#4882] make the "use `set_option diagnostics true`" message be conditional on current setting of `diagnostics`.
- *Performance*

  - #link("https://github.com/leanprover/lean4/pull/4767")[\#4767], #link("https://github.com/leanprover/lean4/pull/4775")[\#4775], and #link("https://github.com/leanprover/lean4/pull/4887")[\#4887] add `ShareCommon.shareCommon'` for sharing common terms. In an example with 16 million subterms, it is 20 times faster than the old `shareCommon` procedure.
  - #link("https://github.com/leanprover/lean4/pull/4779")[\#4779] ensures `Expr.replaceExpr` preserves DAG structure in `Expr`s.
  - #link("https://github.com/leanprover/lean4/pull/4783")[\#4783] documents performance issue in `Expr.replaceExpr`.
  - #link("https://github.com/leanprover/lean4/pull/4794")[\#4794], #link("https://github.com/leanprover/lean4/pull/4797")[\#4797], #link("https://github.com/leanprover/lean4/pull/4798")[\#4798] make `for_each` use precise cache.
  - #link("https://github.com/leanprover/lean4/pull/4795")[\#4795] makes `Expr.find?` and `Expr.findExt?` use the kernel implementations.
  - #link("https://github.com/leanprover/lean4/pull/4799")[\#4799] makes `Expr.replace` use the kernel implementation.
  - #link("https://github.com/leanprover/lean4/pull/4871")[\#4871] makes `Expr.foldConsts` use a precise cache.
  - #link("https://github.com/leanprover/lean4/pull/4890")[\#4890] makes `expr_eq_fn` use a precise cache.
- *Utilities*

  - #link("https://github.com/leanprover/lean4/pull/4453")[\#4453] upstreams `ToExpr FilePath` and `compile_time_search_path%`.
- *Module system*

  - #link("https://github.com/leanprover/lean4/pull/4652")[\#4652] fixes handling of `const2ModIdx` in `finalizeImport`, making it prefer the original module for a declaration when a declaration is redeclared.
- *Kernel*

  - #link("https://github.com/leanprover/lean4/pull/4637")[\#4637] adds a check to prevent large `Nat` exponentiations from evaluating. Elaborator reduction is controlled by the option `exponentiation.threshold`.
  - #link("https://github.com/leanprover/lean4/pull/4683")[\#4683] updates comments in `kernel/declaration.h`, making sure they reflect the current Lean 4 types.
  - #link("https://github.com/leanprover/lean4/pull/4796")[\#4796] improves performance by using `replace` with a precise cache.
  - #link("https://github.com/leanprover/lean4/pull/4700")[\#4700] improves performance by fixing the implementation of move constructors and move assignment operators. Expression copying was taking 10% of total runtime in some workloads. See issue #link("https://github.com/leanprover/lean4/issues/4698")[\#4698].
  - #link("https://github.com/leanprover/lean4/pull/4702")[\#4702] improves performance in `replace_rec_fn::apply` by avoiding expression copies. These copies represented about 13% of time spent in `save_result` in some workloads. See the same issue.
- *Other fixes or improvements*

  - #link("https://github.com/leanprover/lean4/pull/4590")[\#4590] fixes a typo in some constants and `trace.profiler.useHeartbeats`.
  - #link("https://github.com/leanprover/lean4/pull/4617")[\#4617] add 'since' dates to `deprecated` attributes.
  - #link("https://github.com/leanprover/lean4/pull/4625")[\#4625] improves the robustness of the constructor-as-variable test.
  - #link("https://github.com/leanprover/lean4/pull/4740")[\#4740] extends test with nice example reported on Zulip.
  - #link("https://github.com/leanprover/lean4/pull/4766")[\#4766] moves `Syntax.hasIdent` to be available earlier and shakes dependencies.
  - #link("https://github.com/leanprover/lean4/pull/4881")[\#4881] splits out `Lean.Language.Lean.Types`.
  - #link("https://github.com/leanprover/lean4/pull/4893")[\#4893] adds `LEAN_EXPORT` for `sharecommon` functions.
  - Typos: #link("https://github.com/leanprover/lean4/pull/4635")[\#4635], #link("https://github.com/leanprover/lean4/pull/4719")[\#4719], #link("https://github.com/leanprover/lean4/commit/af40e618111581c82fc44de922368a02208b499f")[af40e6]
  - Docs: #link("https://github.com/leanprover/lean4/pull/4748")[\#4748] (`Command.Scope`)

== Compiler, runtime, and FFI

- #link("https://github.com/leanprover/lean4/pull/4661")[\#4661] moves `Std` from `libleanshared` to much smaller `libInit_shared`. This fixes the Windows build.
- #link("https://github.com/leanprover/lean4/pull/4668")[\#4668] fixes initialization, explicitly initializing `Std` in `lean_initialize`.
- #link("https://github.com/leanprover/lean4/pull/4746")[\#4746] adjusts `shouldExport` to exclude more symbols to get below Windows symbol limit. Some exceptions are added by #link("https://github.com/leanprover/lean4/pull/4884")[\#4884] and #link("https://github.com/leanprover/lean4/pull/4956")[\#4956] to support Verso.
- #link("https://github.com/leanprover/lean4/pull/4778")[\#4778] adds `lean_is_exclusive_obj` (`Lean.isExclusiveUnsafe`) and `lean_set_external_data`.
- #link("https://github.com/leanprover/lean4/pull/4515")[\#4515] fixes calling programs with spaces on Windows.

== Lake

- #link("https://github.com/leanprover/lean4/pull/4735")[\#4735] improves a number of elements related to Git checkouts, cloud releases,
  and related error handling.

  - On error, Lake now prints all top-level logs. Top-level logs are those produced by Lake outside of the job monitor (e.g., when cloning dependencies).
  - When fetching a remote for a dependency, Lake now forcibly fetches tags. This prevents potential errors caused by a repository recreating tags already fetched.
  - Git error handling is now more informative.
  - The builtin package facets `release`, `optRelease`, `extraDep` are now captions in the same manner as other facets.
  - `afterReleaseSync` and `afterReleaseAsync` now fetch `optRelease` rather than `release`.
  - Added support for optional jobs, whose failure does not cause the whole build to failure. Now `optRelease` is such a job.
- #link("https://github.com/leanprover/lean4/pull/4608")[\#4608] adds draft CI workflow when creating new projects.
- #link("https://github.com/leanprover/lean4/pull/4847")[\#4847] adds CLI options to control log levels. The `--log-level=<lv>` controls the minimum log level Lake should output. For instance, `--log-level=error` will only print errors (not warnings or info). Also, adds an analogous `--fail-level` option to control the minimum log level for build failures. The existing `--iofail` and `--wfail` options are respectively equivalent to `--fail-level=info` and `--fail-level=warning`.
- Docs: #link("https://github.com/leanprover/lean4/pull/4853")[\#4853]

== DevOps/CI

- *Workflows*

  - #link("https://github.com/leanprover/lean4/pull/4531")[\#4531] makes release trigger an update of `release.lean-lang.org`.
  - #link("https://github.com/leanprover/lean4/pull/4598")[\#4598] adjusts `pr-release` to the new `lakefile.lean` syntax.
  - #link("https://github.com/leanprover/lean4/pull/4632")[\#4632] makes `pr-release` use the correct tag name.
  - #link("https://github.com/leanprover/lean4/pull/4638")[\#4638] adds ability to manually trigger nightly release.
  - #link("https://github.com/leanprover/lean4/pull/4640")[\#4640] adds more debugging output for `restart-on-label` CI.
  - #link("https://github.com/leanprover/lean4/pull/4663")[\#4663] bumps up waiting for 10s to 30s for `restart-on-label`.
  - #link("https://github.com/leanprover/lean4/pull/4664")[\#4664] bumps versions for `actions/checkout` and `actions/upload-artifacts`.
  - #link("https://github.com/leanprover/lean4/commit/582d6e7f7168e0dc0819099edaace27d913b893e")[582d6e] bumps version for `actions/download-artifact`.
  - #link("https://github.com/leanprover/lean4/commit/6d971827e253a4dc08cda3cf6524d7f37819eb47")[6d9718] adds back dropped `check-stage3`.
  - #link("https://github.com/leanprover/lean4/commit/0768ad4eb9020af0777587a25a692d181e857c14")[0768ad] adds Jira sync (for FRO).
  - #link("https://github.com/leanprover/lean4/pull/4830")[\#4830] adds support to report CI errors on FRO Zulip.
  - #link("https://github.com/leanprover/lean4/pull/4838")[\#4838] adds trigger for `nightly_bump_toolchain` on mathlib4 upon nightly release.
  - #link("https://github.com/leanprover/lean4/commit/abf4206e9c0fcadf17b6f7933434fd1580175015")[abf420] fixes msys2.
  - #link("https://github.com/leanprover/lean4/pull/4895")[\#4895] deprecates Nix-based builds and removes interactive components. Users who prefer the flake build should maintain it externally.
- #link("https://github.com/leanprover/lean4/pull/4693")[\#4693], #link("https://github.com/leanprover/lean4/pull/4458")[\#4458], and #link("https://github.com/leanprover/lean4/pull/4876")[\#4876] update the *release checklist*.
- #link("https://github.com/leanprover/lean4/pull/4669")[\#4669] fixes the "max dynamic symbols" metric per static library.
- #link("https://github.com/leanprover/lean4/pull/4691")[\#4691] improves compatibility of `tests/list_simp` for retesting simp normal forms with Mathlib.
- #link("https://github.com/leanprover/lean4/pull/4806")[\#4806] updates the quickstart guide.
- #link("https://github.com/leanprover/lean4/commit/c02aa98c6a08c3a9b05f68039c071085a4ef70d7")[c02aa9] documents the *triage team* in the contribution guide.

== Breaking changes

- For `@[ext]`-generated `ext` and `ext_iff` lemmas, the `x` and `y` term arguments are now implicit. Furthermore these two lemmas are now protected (#link("https://github.com/leanprover/lean4/pull/4543")[\#4543]).
- Now `trace.profiler.useHearbeats` is `trace.profiler.useHeartbeats` (#link("https://github.com/leanprover/lean4/pull/4590")[\#4590]).
- A bugfix in the structural recursion code may in some cases break existing code, when a parameter of the type of the recursive argument is bound behind indices of that type. This can usually be fixed by reordering the parameters of the function (#link("https://github.com/leanprover/lean4/pull/4672")[\#4672]).
- Now `List.filterMapM` sequences monadic actions left-to-right (#link("https://github.com/leanprover/lean4/pull/4820")[\#4820]).
- The effect of the `variable` command on proofs of `theorem`s has been changed. Whether such section variables are accessible in the proof now depends only on the theorem signature and other top-level commands, not on the proof itself. This change ensures that

  - the statement of a theorem is independent of its proof. In other words, changes in the proof cannot change the theorem statement.
  - tactics such as `induction` cannot accidentally include a section variable.
  - the proof can be elaborated in parallel to subsequent declarations in a future version of Lean.

  The effect of `variable`s on the theorem header as well as on other kinds of declarations is unchanged.

  Specifically, section variables are included if they

  - are directly referenced by the theorem header,
  - are included via the new `include` command in the current section and not subsequently mentioned in an `omit` statement,
  - are directly referenced by any variable included by these rules, OR
  - are instance-implicit variables that reference only variables included by these rules.

  For porting, a new option `deprecated.oldSectionVars` is included to locally switch back to the old behavior.
