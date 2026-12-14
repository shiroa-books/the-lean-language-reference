#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.13.0 (2024-11-01)")

#metadata(none) <release-v4-13-0>

*Full Changelog*: https://github.com/leanprover/lean4/compare/v4.12.0...v4.13.0

== Language features, tactics, and metaprograms

- `structure` command

  - #link("https://github.com/leanprover/lean4/pull/5511")[\#5511] allows structure parents to be type synonyms.
  - #link("https://github.com/leanprover/lean4/pull/5531")[\#5531] allows default values for structure fields to be noncomputable.
- `rfl` and `apply_rfl` tactics

  - #link("https://github.com/leanprover/lean4/pull/3714")[\#3714], #link("https://github.com/leanprover/lean4/pull/3718")[\#3718] improve the `rfl` tactic and give better error messages.
  - #link("https://github.com/leanprover/lean4/pull/3772")[\#3772] makes `rfl` no longer use kernel defeq for ground terms.
  - #link("https://github.com/leanprover/lean4/pull/5329")[\#5329] tags `Iff.refl` with `@[refl]` (\@Parcly-Taxel)
  - #link("https://github.com/leanprover/lean4/pull/5359")[\#5359] ensures that the `rfl` tactic tries `Iff.rfl` (\@Parcly-Taxel)
- `unfold` tactic

  - #link("https://github.com/leanprover/lean4/pull/4834")[\#4834] let `unfold` do zeta-delta reduction of local definitions, incorporating functionality of the Mathlib `unfold_let` tactic.
- `omega` tactic

  - #link("https://github.com/leanprover/lean4/pull/5382")[\#5382] fixes spurious error in #link("https://github.com/leanprover/lean4/issues/5315")[\#5315]
  - #link("https://github.com/leanprover/lean4/pull/5523")[\#5523] supports `Int.toNat`
- `simp` tactic

  - #link("https://github.com/leanprover/lean4/pull/5479")[\#5479] lets `simp` apply rules with higher-order patterns.
- `induction` tactic

  - #link("https://github.com/leanprover/lean4/pull/5494")[\#5494] fixes `induction`’s "pre-tactic" block to always be indented, avoiding unintended uses of it.
- `ac_nf` tactic

  - #link("https://github.com/leanprover/lean4/pull/5524")[\#5524] adds `ac_nf`, a counterpart to `ac_rfl`, for normalizing expressions with respect to associativity and commutativity. Tests it with `BitVec` expressions.
- `bv_decide`

  - #link("https://github.com/leanprover/lean4/pull/5211")[\#5211] makes `extractLsb'` the primitive `bv_decide` understands, rather than `extractLsb` (\@alexkeizer)
  - #link("https://github.com/leanprover/lean4/pull/5365")[\#5365] adds `bv_decide` diagnoses.
  - #link("https://github.com/leanprover/lean4/pull/5375")[\#5375] adds `bv_decide` normalization rules for `ofBool (a.getLsbD i)` and `ofBool a[i]` (\@alexkeizer)
  - #link("https://github.com/leanprover/lean4/pull/5423")[\#5423] enhances the rewriting rules of `bv_decide`
  - #link("https://github.com/leanprover/lean4/pull/5433")[\#5433] presents the `bv_decide` counterexample at the API
  - #link("https://github.com/leanprover/lean4/pull/5484")[\#5484] handles `BitVec.ofNat` with `Nat` fvars in `bv_decide`
  - #link("https://github.com/leanprover/lean4/pull/5506")[\#5506], #link("https://github.com/leanprover/lean4/pull/5507")[\#5507] add `bv_normalize` rules.
  - #link("https://github.com/leanprover/lean4/pull/5568")[\#5568] generalize the `bv_normalize` pipeline to support more general preprocessing passes
  - #link("https://github.com/leanprover/lean4/pull/5573")[\#5573] gets `bv_normalize` up-to-date with the current `BitVec` rewrites
  - Cleanups: #link("https://github.com/leanprover/lean4/pull/5408")[\#5408], #link("https://github.com/leanprover/lean4/pull/5493")[\#5493], #link("https://github.com/leanprover/lean4/pull/5578")[\#5578]
- Elaboration improvements

  - #link("https://github.com/leanprover/lean4/pull/5266")[\#5266] preserve order of overapplied arguments in `elab_as_elim` procedure.
  - #link("https://github.com/leanprover/lean4/pull/5510")[\#5510] generalizes `elab_as_elim` to allow arbitrary motive applications.
  - #link("https://github.com/leanprover/lean4/pull/5283")[\#5283], #link("https://github.com/leanprover/lean4/pull/5512")[\#5512] refine how named arguments suppress explicit arguments. Breaking change: some previously omitted explicit arguments may need explicit `_` arguments now.
  - #link("https://github.com/leanprover/lean4/pull/5376")[\#5376] modifies projection instance binder info for instances, making parameters that are instance implicit in the type be implicit.
  - #link("https://github.com/leanprover/lean4/pull/5402")[\#5402] localizes universe metavariable errors to `let` bindings and `fun` binders if possible. Makes "cannot synthesize metavariable" errors take precedence over unsolved universe level errors.
  - #link("https://github.com/leanprover/lean4/pull/5419")[\#5419] must not reduce `ite` in the discriminant of `match`-expression when reducibility setting is `.reducible`
  - #link("https://github.com/leanprover/lean4/pull/5474")[\#5474] have autoparams report parameter/field on failure
  - #link("https://github.com/leanprover/lean4/pull/5530")[\#5530] makes automatic instance names about types with hygienic names be hygienic.
- Deriving handlers

  - #link("https://github.com/leanprover/lean4/pull/5432")[\#5432] makes `Repr` deriving instance handle explicit type parameters
- Functional induction

  - #link("https://github.com/leanprover/lean4/pull/5364")[\#5364] adds more equalities in context, more careful cleanup.
- Linters

  - #link("https://github.com/leanprover/lean4/pull/5335")[\#5335] fixes the unused variables linter complaining about match/tactic combinations
  - #link("https://github.com/leanprover/lean4/pull/5337")[\#5337] fixes the unused variables linter complaining about some wildcard patterns
- Other fixes

  - #link("https://github.com/leanprover/lean4/pull/4768")[\#4768] fixes a parse error when `..` appears with a `.` on the next line
- Metaprogramming

  - #link("https://github.com/leanprover/lean4/pull/3090")[\#3090] handles level parameters in `Meta.evalExpr` (\@eric-wieser)
  - #link("https://github.com/leanprover/lean4/pull/5401")[\#5401] instance for `Inhabited (TacticM α)` (\@alexkeizer)
  - #link("https://github.com/leanprover/lean4/pull/5412")[\#5412] expose Kernel.check for debugging purposes
  - #link("https://github.com/leanprover/lean4/pull/5556")[\#5556] improves the "invalid projection" type inference error in `inferType`.
  - #link("https://github.com/leanprover/lean4/pull/5587")[\#5587] allows `MVarId.assertHypotheses` to set `BinderInfo` and `LocalDeclKind`.
  - #link("https://github.com/leanprover/lean4/pull/5588")[\#5588] adds `MVarId.tryClearMany'`, a variant of `MVarId.tryClearMany`.

== Language server, widgets, and IDE extensions

- #link("https://github.com/leanprover/lean4/pull/5205")[\#5205] decreases the latency of auto-completion in tactic blocks.
- #link("https://github.com/leanprover/lean4/pull/5237")[\#5237] fixes symbol occurrence highlighting in VS Code not highlighting occurrences when moving the text cursor into the identifier from the right.
- #link("https://github.com/leanprover/lean4/pull/5257")[\#5257] fixes several instances of incorrect auto-completions being reported.
- #link("https://github.com/leanprover/lean4/pull/5299")[\#5299] allows auto-completion to report completions for global identifiers when the elaborator fails to provide context-specific auto-completions.
- #link("https://github.com/leanprover/lean4/pull/5312")[\#5312] fixes the server breaking when changing whitespace after the module header.
- #link("https://github.com/leanprover/lean4/pull/5322")[\#5322] fixes several instances of auto-completion reporting non-existent namespaces.
- #link("https://github.com/leanprover/lean4/pull/5428")[\#5428] makes sure to always report some recent file range as progress when waiting for elaboration.

== Pretty printing

- #link("https://github.com/leanprover/lean4/pull/4979")[\#4979] make pretty printer escape identifiers that are tokens.
- #link("https://github.com/leanprover/lean4/pull/5389")[\#5389] makes formatter use the current token table.
- #link("https://github.com/leanprover/lean4/pull/5513")[\#5513] use breakable instead of unbreakable whitespace when formatting tokens.

== Library

- #link("https://github.com/leanprover/lean4/pull/5222")[\#5222] reduces allocations in `Json.compress`.
- #link("https://github.com/leanprover/lean4/pull/5231")[\#5231] upstreams `Zero` and `NeZero`
- #link("https://github.com/leanprover/lean4/pull/5292")[\#5292] refactors `Lean.Elab.Deriving.FromToJson` (\@arthur-adjedj)
- #link("https://github.com/leanprover/lean4/pull/5415")[\#5415] implements `Repr Empty` (\@TomasPuverle)
- #link("https://github.com/leanprover/lean4/pull/5421")[\#5421] implements `To/FromJSON Empty` (\@TomasPuverle)
- Logic

  - #link("https://github.com/leanprover/lean4/pull/5263")[\#5263] allows simplifying `dite_not`/`decide_not` with only `Decidable (¬p)`.
  - #link("https://github.com/leanprover/lean4/pull/5268")[\#5268] fixes binders on `ite_eq_left_iff`
  - #link("https://github.com/leanprover/lean4/pull/5284")[\#5284] turns off `Inhabited (Sum α β)` instances
  - #link("https://github.com/leanprover/lean4/pull/5355")[\#5355] adds simp lemmas for `LawfulBEq`
  - #link("https://github.com/leanprover/lean4/pull/5374")[\#5374] add `Nonempty` instances for products, allowing more `partial` functions to elaborate successfully
  - #link("https://github.com/leanprover/lean4/pull/5447")[\#5447] updates Pi instance names
  - #link("https://github.com/leanprover/lean4/pull/5454")[\#5454] makes some instance arguments implicit
  - #link("https://github.com/leanprover/lean4/pull/5456")[\#5456] adds `heq_comm`
  - #link("https://github.com/leanprover/lean4/pull/5529")[\#5529] moves `@[simp]` from `exists_prop'` to `exists_prop`
- `Bool`

  - #link("https://github.com/leanprover/lean4/pull/5228")[\#5228] fills gaps in Bool lemmas
  - #link("https://github.com/leanprover/lean4/pull/5332")[\#5332] adds notation `^^` for Bool.xor
  - #link("https://github.com/leanprover/lean4/pull/5351")[\#5351] removes `_root_.and` (and or/not/xor) and instead exports/uses `Bool.and` (etc.).
- `BitVec`

  - #link("https://github.com/leanprover/lean4/pull/5240")[\#5240] removes BitVec simps with complicated RHS
  - #link("https://github.com/leanprover/lean4/pull/5247")[\#5247] `BitVec.getElem_zeroExtend`
  - #link("https://github.com/leanprover/lean4/pull/5248")[\#5248] simp lemmas for BitVec, improving confluence
  - #link("https://github.com/leanprover/lean4/pull/5249")[\#5249] removes `@[simp]` from some BitVec lemmas
  - #link("https://github.com/leanprover/lean4/pull/5252")[\#5252] changes `BitVec.intMin/Max` from abbrev to def
  - #link("https://github.com/leanprover/lean4/pull/5278")[\#5278] adds `BitVec.getElem_truncate` (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5281")[\#5281] adds udiv/umod bitblasting for `bv_decide` (\@bollu)
  - #link("https://github.com/leanprover/lean4/pull/5297")[\#5297] `BitVec` unsigned order theoretic results
  - #link("https://github.com/leanprover/lean4/pull/5313")[\#5313] adds more basic BitVec ordering theory for UInt
  - #link("https://github.com/leanprover/lean4/pull/5314")[\#5314] adds `toNat_sub_of_le` (\@bollu)
  - #link("https://github.com/leanprover/lean4/pull/5357")[\#5357] adds `BitVec.truncate` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5358")[\#5358] introduces `BitVec.setWidth` to unify zeroExtend and truncate (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5361")[\#5361] some BitVec GetElem lemmas
  - #link("https://github.com/leanprover/lean4/pull/5385")[\#5385] adds `BitVec.ofBool_[and|or|xor]_ofBool` theorems (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5404")[\#5404] more of `BitVec.getElem_*` (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5410")[\#5410] BitVec analogues of `Nat.{mul_two, two_mul, mul_succ, succ_mul}` (\@bollu)
  - #link("https://github.com/leanprover/lean4/pull/5411")[\#5411] `BitVec.toNat_{add,sub,mul_of_lt}` for BitVector non-overflow reasoning (\@bollu)
  - #link("https://github.com/leanprover/lean4/pull/5413")[\#5413] adds `_self`, `_zero`, and `_allOnes` for `BitVec.[and|or|xor]` (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5416")[\#5416] adds LawCommIdentity + IdempotentOp for `BitVec.[and|or|xor]` (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5418")[\#5418] decidable quantifers for BitVec
  - #link("https://github.com/leanprover/lean4/pull/5450")[\#5450] adds `BitVec.toInt_[intMin|neg|neg_of_ne_intMin]` (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5459")[\#5459] missing BitVec lemmas
  - #link("https://github.com/leanprover/lean4/pull/5469")[\#5469] adds `BitVec.[not_not, allOnes_shiftLeft_or_shiftLeft, allOnes_shiftLeft_and_shiftLeft]` (\@luisacicolini)
  - #link("https://github.com/leanprover/lean4/pull/5478")[\#5478] adds `BitVec.(shiftLeft_add_distrib, shiftLeft_ushiftRight)` (\@luisacicolini)
  - #link("https://github.com/leanprover/lean4/pull/5487")[\#5487] adds `sdiv_eq`, `smod_eq` to allow `sdiv`/`smod` bitblasting (\@bollu)
  - #link("https://github.com/leanprover/lean4/pull/5491")[\#5491] adds `BitVec.toNat_[abs|sdiv|smod]` (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5492")[\#5492] `BitVec.(not_sshiftRight, not_sshiftRight_not, getMsb_not, msb_not)` (\@luisacicolini)
  - #link("https://github.com/leanprover/lean4/pull/5499")[\#5499] `BitVec.Lemmas` - drop non-terminal simps (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5505")[\#5505] unsimps `BitVec.divRec_succ'`
  - #link("https://github.com/leanprover/lean4/pull/5508")[\#5508] adds `BitVec.getElem_[add|add_add_bool|mul|rotateLeft|rotateRight…` (\@tobiasgrosser)
  - #link("https://github.com/leanprover/lean4/pull/5554")[\#5554] adds `Bitvec.[add, sub, mul]_eq_xor` and `width_one_cases` (\@luisacicolini)
- `List`

  - #link("https://github.com/leanprover/lean4/pull/5242")[\#5242] improve naming for `List.mergeSort` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5302")[\#5302] provide `mergeSort` comparator autoParam
  - #link("https://github.com/leanprover/lean4/pull/5373")[\#5373] fix name of `List.length_mergeSort`
  - #link("https://github.com/leanprover/lean4/pull/5377")[\#5377] upstream `map_mergeSort`
  - #link("https://github.com/leanprover/lean4/pull/5378")[\#5378] modify signature of lemmas about `mergeSort`
  - #link("https://github.com/leanprover/lean4/pull/5245")[\#5245] avoid importing `List.Basic` without List.Impl
  - #link("https://github.com/leanprover/lean4/pull/5260")[\#5260] review of List API
  - #link("https://github.com/leanprover/lean4/pull/5264")[\#5264] review of List API
  - #link("https://github.com/leanprover/lean4/pull/5269")[\#5269] remove HashMap's duplicated Pairwise and Sublist
  - #link("https://github.com/leanprover/lean4/pull/5271")[\#5271] remove \@\[simp\] from `List.head_mem` and similar
  - #link("https://github.com/leanprover/lean4/pull/5273")[\#5273] lemmas about `List.attach`
  - #link("https://github.com/leanprover/lean4/pull/5275")[\#5275] reverse direction of `List.tail_map`
  - #link("https://github.com/leanprover/lean4/pull/5277")[\#5277] more `List.attach` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5285")[\#5285] `List.count` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5287")[\#5287] use boolean predicates in `List.filter`
  - #link("https://github.com/leanprover/lean4/pull/5289")[\#5289] `List.mem_ite_nil_left` and analogues
  - #link("https://github.com/leanprover/lean4/pull/5293")[\#5293] cleanup of `List.findIdx` / `List.take` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5294")[\#5294] switch primes on `List.getElem_take`
  - #link("https://github.com/leanprover/lean4/pull/5300")[\#5300] more `List.findIdx` theorems
  - #link("https://github.com/leanprover/lean4/pull/5310")[\#5310] fix `List.all/any` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5311")[\#5311] fix `List.countP` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5316")[\#5316] `List.tail` lemma
  - #link("https://github.com/leanprover/lean4/pull/5331")[\#5331] fix implicitness of `List.getElem_mem`
  - #link("https://github.com/leanprover/lean4/pull/5350")[\#5350] `List.replicate` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5352")[\#5352] `List.attachWith` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5353")[\#5353] `List.head_mem_head?`
  - #link("https://github.com/leanprover/lean4/pull/5360")[\#5360] lemmas about `List.tail`
  - #link("https://github.com/leanprover/lean4/pull/5391")[\#5391] review of `List.erase` / `List.find` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5392")[\#5392] `List.fold` / `attach` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5393")[\#5393] `List.fold` relators
  - #link("https://github.com/leanprover/lean4/pull/5394")[\#5394] lemmas about `List.maximum?`
  - #link("https://github.com/leanprover/lean4/pull/5403")[\#5403] theorems about `List.toArray`
  - #link("https://github.com/leanprover/lean4/pull/5405")[\#5405] reverse direction of `List.set_map`
  - #link("https://github.com/leanprover/lean4/pull/5448")[\#5448] add lemmas about `List.IsPrefix` (\@Command-Master)
  - #link("https://github.com/leanprover/lean4/pull/5460")[\#5460] missing `List.set_replicate_self`
  - #link("https://github.com/leanprover/lean4/pull/5518")[\#5518] rename `List.maximum?` to `max?`
  - #link("https://github.com/leanprover/lean4/pull/5519")[\#5519] upstream `List.fold` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5520")[\#5520] restore `@[simp]` on `List.getElem_mem` etc.
  - #link("https://github.com/leanprover/lean4/pull/5521")[\#5521] List simp fixes
  - #link("https://github.com/leanprover/lean4/pull/5550")[\#5550] `List.unattach` and simp lemmas
  - #link("https://github.com/leanprover/lean4/pull/5594")[\#5594] induction-friendly `List.min?_cons`
- `Array`

  - #link("https://github.com/leanprover/lean4/pull/5246")[\#5246] cleanup imports of Array.Lemmas
  - #link("https://github.com/leanprover/lean4/pull/5255")[\#5255] split Init.Data.Array.Lemmas for better bootstrapping
  - #link("https://github.com/leanprover/lean4/pull/5288")[\#5288] rename `Array.data` to `Array.toList`
  - #link("https://github.com/leanprover/lean4/pull/5303")[\#5303] cleanup of `List.getElem_append` variants
  - #link("https://github.com/leanprover/lean4/pull/5304")[\#5304] `Array.not_mem_empty`
  - #link("https://github.com/leanprover/lean4/pull/5400")[\#5400] reorganization in Array/Basic
  - #link("https://github.com/leanprover/lean4/pull/5420")[\#5420] make `Array` functions either semireducible or use structural recursion
  - #link("https://github.com/leanprover/lean4/pull/5422")[\#5422] refactor `DecidableEq (Array α)`
  - #link("https://github.com/leanprover/lean4/pull/5452")[\#5452] refactor of Array
  - #link("https://github.com/leanprover/lean4/pull/5458")[\#5458] cleanup of Array docstrings after refactor
  - #link("https://github.com/leanprover/lean4/pull/5461")[\#5461] restore `@[simp]` on `Array.swapAt!_def`
  - #link("https://github.com/leanprover/lean4/pull/5465")[\#5465] improve Array GetElem lemmas
  - #link("https://github.com/leanprover/lean4/pull/5466")[\#5466] `Array.foldX` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5472")[\#5472] \@\[simp\] lemmas about `List.toArray`
  - #link("https://github.com/leanprover/lean4/pull/5485")[\#5485] reverse simp direction for `toArray_concat`
  - #link("https://github.com/leanprover/lean4/pull/5514")[\#5514] `Array.eraseReps`
  - #link("https://github.com/leanprover/lean4/pull/5515")[\#5515] upstream `Array.qsortOrd`
  - #link("https://github.com/leanprover/lean4/pull/5516")[\#5516] upstream `Subarray.empty`
  - #link("https://github.com/leanprover/lean4/pull/5526")[\#5526] fix name of `Array.length_toList`
  - #link("https://github.com/leanprover/lean4/pull/5527")[\#5527] reduce use of deprecated lemmas in Array
  - #link("https://github.com/leanprover/lean4/pull/5534")[\#5534] cleanup of Array GetElem lemmas
  - #link("https://github.com/leanprover/lean4/pull/5536")[\#5536] fix `Array.modify` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5551")[\#5551] upstream `Array.flatten` lemmas
  - #link("https://github.com/leanprover/lean4/pull/5552")[\#5552] switch obvious cases of array "bang"`[]!` indexing to rely on hypothesis (\@TomasPuverle)
  - #link("https://github.com/leanprover/lean4/pull/5577")[\#5577] add missing simp to `Array.size_feraseIdx`
  - #link("https://github.com/leanprover/lean4/pull/5586")[\#5586] `Array/Option.unattach`
- `Option`

  - #link("https://github.com/leanprover/lean4/pull/5272")[\#5272] remove \@\[simp\] from `Option.pmap/pbind` and add simp lemmas
  - #link("https://github.com/leanprover/lean4/pull/5307")[\#5307] restoring Option simp confluence
  - #link("https://github.com/leanprover/lean4/pull/5354")[\#5354] remove \@\[simp\] from `Option.bind_map`
  - #link("https://github.com/leanprover/lean4/pull/5532")[\#5532] `Option.attach`
  - #link("https://github.com/leanprover/lean4/pull/5539")[\#5539] fix explicitness of `Option.mem_toList`
- `Nat`

  - #link("https://github.com/leanprover/lean4/pull/5241")[\#5241] add \@\[simp\] to `Nat.add_eq_zero_iff`
  - #link("https://github.com/leanprover/lean4/pull/5261")[\#5261] Nat bitwise lemmas
  - #link("https://github.com/leanprover/lean4/pull/5262")[\#5262] `Nat.testBit_add_one` should not be a global simp lemma
  - #link("https://github.com/leanprover/lean4/pull/5267")[\#5267] protect some Nat bitwise theorems
  - #link("https://github.com/leanprover/lean4/pull/5305")[\#5305] rename Nat bitwise lemmas
  - #link("https://github.com/leanprover/lean4/pull/5306")[\#5306] add `Nat.self_sub_mod` lemma
  - #link("https://github.com/leanprover/lean4/pull/5503")[\#5503] restore \@\[simp\] to upstreamed `Nat.lt_off_iff`
- `Int`

  - #link("https://github.com/leanprover/lean4/pull/5301")[\#5301] rename `Int.div/mod` to `Int.tdiv/tmod`
  - #link("https://github.com/leanprover/lean4/pull/5320")[\#5320] add `ediv_nonneg_of_nonpos_of_nonpos` to DivModLemmas (\@sakehl)
- `Fin`

  - #link("https://github.com/leanprover/lean4/pull/5250")[\#5250] missing lemma about `Fin.ofNat'`
  - #link("https://github.com/leanprover/lean4/pull/5356")[\#5356] `Fin.ofNat'` uses `NeZero`
  - #link("https://github.com/leanprover/lean4/pull/5379")[\#5379] remove some \@\[simp\]s from Fin lemmas
  - #link("https://github.com/leanprover/lean4/pull/5380")[\#5380] missing Fin \@\[simp\] lemmas
- `HashMap`

  - #link("https://github.com/leanprover/lean4/pull/5244")[\#5244] (`DHashMap`|`HashMap`|`HashSet`).(`getKey?`|`getKey`|`getKey!`|`getKeyD`)
  - #link("https://github.com/leanprover/lean4/pull/5362")[\#5362] remove the last use of `Lean.(HashSet|HashMap)`
  - #link("https://github.com/leanprover/lean4/pull/5369")[\#5369] `HashSet.ofArray`
  - #link("https://github.com/leanprover/lean4/pull/5370")[\#5370] `HashSet.partition`
  - #link("https://github.com/leanprover/lean4/pull/5581")[\#5581] `Singleton`/`Insert`/`Union` instances for `HashMap`/`Set`
  - #link("https://github.com/leanprover/lean4/pull/5582")[\#5582] `HashSet.all`/`any`
  - #link("https://github.com/leanprover/lean4/pull/5590")[\#5590] adding `Insert`/`Singleton`/`Union` instances for `HashMap`/`Set.Raw`
  - #link("https://github.com/leanprover/lean4/pull/5591")[\#5591] `HashSet.Raw.all/any`
- `Monads`

  - #link("https://github.com/leanprover/lean4/pull/5463")[\#5463] upstream some monad lemmas
  - #link("https://github.com/leanprover/lean4/pull/5464")[\#5464] adjust simp attributes on monad lemmas
  - #link("https://github.com/leanprover/lean4/pull/5522")[\#5522] more monadic simp lemmas
- Simp lemma cleanup

  - #link("https://github.com/leanprover/lean4/pull/5251")[\#5251] remove redundant simp annotations
  - #link("https://github.com/leanprover/lean4/pull/5253")[\#5253] remove Int simp lemmas that can't fire
  - #link("https://github.com/leanprover/lean4/pull/5254")[\#5254] variables appearing on both sides of an iff should be implicit
  - #link("https://github.com/leanprover/lean4/pull/5381")[\#5381] cleaning up redundant simp lemmas

== Compiler, runtime, and FFI

- #link("https://github.com/leanprover/lean4/pull/4685")[\#4685] fixes a typo in the C `run_new_frontend` signature
- #link("https://github.com/leanprover/lean4/pull/4729")[\#4729] has IR checker suggest using `noncomputable`
- #link("https://github.com/leanprover/lean4/pull/5143")[\#5143] adds a shared library for Lake
- #link("https://github.com/leanprover/lean4/pull/5437")[\#5437] removes (syntactically) duplicate imports (\@euprunin)
- #link("https://github.com/leanprover/lean4/pull/5462")[\#5462] updates `src/lake/lakefile.toml` to the adjusted Lake build process
- #link("https://github.com/leanprover/lean4/pull/5541")[\#5541] removes new shared libs before build to better support Windows
- #link("https://github.com/leanprover/lean4/pull/5558")[\#5558] make `lean.h` compile with MSVC (\@kant2002)
- #link("https://github.com/leanprover/lean4/pull/5564")[\#5564] removes non-conforming size-0 arrays (\@eric-wieser)

== Lake

- Reservoir build cache. Lake will now attempt to fetch a pre-built copy of the package from Reservoir before building it. This is only enabled for packages in the leanprover or leanprover-community organizations on versions indexed by Reservoir. Users can force Lake to build packages from the source by passing --no-cache on the CLI or by setting the  LAKE\_NO\_CACHE environment variable to true. #link("https://github.com/leanprover/lean4/pull/5486")[\#5486], #link("https://github.com/leanprover/lean4/pull/5572")[\#5572], #link("https://github.com/leanprover/lean4/pull/5583")[\#5583], #link("https://github.com/leanprover/lean4/pull/5600")[\#5600], #link("https://github.com/leanprover/lean4/pull/5641")[\#5641], #link("https://github.com/leanprover/lean4/pull/5642")[\#5642].
- #link("https://github.com/leanprover/lean4/pull/5504")[\#5504] lake new and lake init now produce TOML configurations by default.
- #link("https://github.com/leanprover/lean4/pull/5878")[\#5878] fixes a serious issue where Lake would delete path dependencies when attempting to cleanup a dependency required with an incorrect name.
- *Breaking changes*

  - #link("https://github.com/leanprover/lean4/pull/5641")[\#5641] A Lake build of target within a package will no longer build a package's dependencies package-level extra target dependencies. At the technical level, a package's extraDep facet no longer transitively builds its dependencies’ extraDep facets (which include their extraDepTargets).

== Documentation fixes

- #link("https://github.com/leanprover/lean4/pull/3918")[\#3918] `@[builtin_doc]` attribute (\@digama0)
- #link("https://github.com/leanprover/lean4/pull/4305")[\#4305] explains the borrow syntax (\@eric-wieser)
- #link("https://github.com/leanprover/lean4/pull/5349")[\#5349] adds documentation for `groupBy.loop` (\@vihdzp)
- #link("https://github.com/leanprover/lean4/pull/5473")[\#5473] fixes typo in `BitVec.mul` docstring (\@llllvvuu)
- #link("https://github.com/leanprover/lean4/pull/5476")[\#5476] fixes typos in `Lean.MetavarContext`
- #link("https://github.com/leanprover/lean4/pull/5481")[\#5481] removes mention of `Lean.withSeconds` (\@alexkeizer)
- #link("https://github.com/leanprover/lean4/pull/5497")[\#5497] updates documentation and tests for `toUIntX` functions (\@TomasPuverle)
- #link("https://github.com/leanprover/lean4/pull/5087")[\#5087] mentions that `inferType` does not ensure type correctness
- Many fixes to spelling across the docstrings, (\@euprunin): #link("https://github.com/leanprover/lean4/pull/5425")[\#5425] #link("https://github.com/leanprover/lean4/pull/5426")[\#5426] #link("https://github.com/leanprover/lean4/pull/5427")[\#5427] #link("https://github.com/leanprover/lean4/pull/5430")[\#5430]  #link("https://github.com/leanprover/lean4/pull/5431")[\#5431] #link("https://github.com/leanprover/lean4/pull/5434")[\#5434] #link("https://github.com/leanprover/lean4/pull/5435")[\#5435] #link("https://github.com/leanprover/lean4/pull/5436")[\#5436] #link("https://github.com/leanprover/lean4/pull/5438")[\#5438] #link("https://github.com/leanprover/lean4/pull/5439")[\#5439] #link("https://github.com/leanprover/lean4/pull/5440")[\#5440] #link("https://github.com/leanprover/lean4/pull/5599")[\#5599]

== Changes to CI

- #link("https://github.com/leanprover/lean4/pull/5343")[\#5343] allows addition of `release-ci` label via comment (\@thorimur)
- #link("https://github.com/leanprover/lean4/pull/5344")[\#5344] sets check level correctly during workflow (\@thorimur)
- #link("https://github.com/leanprover/lean4/pull/5444")[\#5444] Mathlib's `lean-pr-testing-NNNN` branches should use Batteries' `lean-pr-testing-NNNN` branches
- #link("https://github.com/leanprover/lean4/pull/5489")[\#5489] commit `lake-manifest.json` when updating `lean-pr-testing` branches
- #link("https://github.com/leanprover/lean4/pull/5490")[\#5490] use separate secrets for commenting and branching in `pr-release.yml`
