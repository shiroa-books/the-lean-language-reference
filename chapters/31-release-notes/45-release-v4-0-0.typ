#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.0.0 (2023-09-08)")

#metadata(none) <release-v4-0-0>

- #link("https://github.com/leanprover/lean4/pull/2454")[`Lean.Meta.getConst?` has been renamed].
  We have renamed `getConst?` to `getUnfoldableConst?` (and `getConstNoEx?` to `getUnfoldableConstNoEx?`).
  These were not intended to be part of the public API, but downstream projects had been using them
  (sometimes expecting different behaviour) incorrectly instead of `Lean.getConstInfo`.
- #link("https://github.com/leanprover/lean4/pull/2336")[`dsimp` / `simp` / `simp_all` now fail by default if they make no progress].

  This can be overridden with the `(config := { failIfUnchanged := false })` option.
  This change was made to ease manual use of `simp` (with complicated goals it can be hard to tell if it was effective)
  and to allow easier flow control in tactics internally using `simp`.
  See the #link("https://leanprover.zulipchat.com/#narrow/stream/270676-lean4/topic/simp.20fails.20if.20no.20progress/near/380153295")[summary discussion]
  on zulip for more details.
- #link("https://github.com/leanprover/lean4/pull/2334")[`simp_all` now preserves order of hypotheses].

  In order to support the `failIfUnchanged` configuration option for `dsimp` / `simp` / `simp_all`
  the way `simp_all` replaces hypotheses has changed.
  In particular it is now more likely to preserve the order of hypotheses.
  See #link("https://github.com/leanprover/lean4/pull/2334")[`simp_all` reorders hypotheses unnecessarily].
  (Previously all non-dependent propositional hypotheses were reverted and reintroduced.
  Now only such hypotheses which were changed, or which come after a changed hypothesis,
  are reverted and reintroduced.
  This has the effect of preserving the ordering amongst the non-dependent propositional hypotheses,
  but now any dependent or non-propositional hypotheses retain their position amongst the unchanged
  non-dependent propositional hypotheses.)
  This may affect proofs that use `rename_i`, `case ... =>`, or `next ... =>`.
- #link("https://github.com/leanprover/lean4/pull/2247")[New `have this` implementation].

  `this` is now a regular identifier again that is implicitly introduced by anonymous `have :=` for the remainder of the tactic block. It used to be a keyword that was visible in all scopes and led to unexpected behavior when explicitly used as a binder name.
- #link("https://github.com/leanprover/lean4/pull/2170")[Show type class and tactic names in profile output].
- #link("https://github.com/leanprover/lean4/pull/1844")[Make `calc` require the sequence of relation/proof-s to have the same indentation],
  and #link("https://github.com/leanprover/lean4/pull/1844")[add `calc` alternative syntax allowing underscores `_` in the first relation].

  The flexible indentation in `calc` was often used to align the relation symbols:

  ```
  example (x y : Nat) : (x + y) * (x + y) = x * x + y * x + x * y + y * y :=
    calc
        (x + y) * (x + y) = (x + y) * x + (x + y) * y       := by rw [Nat.mul_add]
                        -- improper indentation
                        _ = x * x + y * x + (x + y) * y     := by rw [Nat.add_mul]
                        _ = x * x + y * x + (x * y + y * y) := by rw [Nat.add_mul]
                        _ = x * x + y * x + x * y + y * y   := by rw [←Nat.add_assoc]
  ```

  This is no longer legal.  The new syntax puts the first term right after the `calc` and each step has the same indentation:

  ```
  example (x y : Nat) : (x + y) * (x + y) = x * x + y * x + x * y + y * y :=
    calc (x + y) * (x + y)
      _ = (x + y) * x + (x + y) * y       := by rw [Nat.mul_add]
      _ = x * x + y * x + (x + y) * y     := by rw [Nat.add_mul]
      _ = x * x + y * x + (x * y + y * y) := by rw [Nat.add_mul]
      _ = x * x + y * x + x * y + y * y   := by rw [←Nat.add_assoc]
  ```
- Update Lake to latest prerelease.
- #link("https://github.com/leanprover/lean4/pull/1767")[Make go-to-definition on a type class projection application go to the instance(s)].
- #link("https://github.com/leanprover/lean4/pull/1995")[Include timings in trace messages when `profiler` is true].
- #link("https://github.com/leanprover/lean4/pull/1943")[Pretty-print signatures in hover and `#check <ident>`].
- #link("https://github.com/leanprover/lean4/pull/1799")[Introduce parser memoization to avoid exponential behavior].
- #link("https://github.com/leanprover/lean4/pull/1809")[feat: allow `doSeq` in `let x <- e | seq`].
- #link("https://github.com/leanprover/lean4/pull/1783")[Add hover/go-to-def/refs for options].
- #link("https://github.com/leanprover/lean4/pull/1797")[Add empty type ascription syntax `(e :)`].
- #link("https://github.com/leanprover/lean4/pull/1744")[Make tokens in `<|>` relevant to syntax match].
- #link("https://github.com/leanprover/lean4/pull/1768")[Add `linter.deprecated` option to silence deprecation warnings].
- #link("https://github.com/leanprover/lean4/pull/1710")[Improve fuzzy-matching heuristics].
- #link("https://github.com/leanprover/lean4/pull/1692")[Implementation-detail hypotheses].
- #link("https://github.com/leanprover/lean4/pull/1660")[Hover information for `cases`/`induction` case names].
- #link("https://github.com/leanprover/lean4/pull/1658")[Prefer longer parse even if unsuccessful].
- #link("https://github.com/leanprover/lean4/pull/1638")[Show declaration module in hover].
- #link("https://github.com/leanprover/lean4/pull/1636")[New `conv` mode structuring tactics].
- `simp` can track information and can print an equivalent `simp only`. #link("https://github.com/leanprover/lean4/pull/1626")[PR \#1626].
- Enforce uniform indentation in tactic blocks / do blocks. See issue #link("https://github.com/leanprover/lean4/issues/1606")[\#1606].
- Moved `AssocList`, `HashMap`, `HashSet`, `RBMap`, `RBSet`, `PersistentArray`, `PersistentHashMap`, `PersistentHashSet` to the Lean package. The #link("https://github.com/leanprover/std4")[standard library] contains versions that will evolve independently to simplify bootstrapping process.
- Standard library moved to the #link("https://github.com/leanprover/std4")[std4 GitHub repository].
- `InteractiveGoals` now has information that a client infoview can use to show what parts of the goal have changed after applying a tactic. #link("https://github.com/leanprover/lean4/pull/1610")[PR \#1610].
- Add `[inheritDoc]` attribute. #link("https://github.com/leanprover/lean4/pull/1480")[PR \#1480].
- Expose that `panic = default`. #link("https://github.com/leanprover/lean4/pull/1614")[PR \#1614].
- New #link("https://github.com/leanprover/lean4/tree/master/src/Lean/Compiler/LCNF")[code generator] project has started.
- Remove description argument from `register_simp_attr`. #link("https://github.com/leanprover/lean4/pull/1566")[PR \#1566].
- #link("https://github.com/leanprover/lean4/pull/1555")[Additional concurrency primitives].
- #link("https://github.com/leanprover/lean4/pull/1448")[Collapsible traces with messages].
- #link("https://github.com/leanprover/lean4/pull/1442")[Hygienic resolution of namespaces].
- #link("https://github.com/leanprover/lean4/pull/1460")[New `Float` functions].
- Many new doc strings have been added to declarations at `Init`.
