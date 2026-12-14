#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.3.0 (2023-11-30)")

#metadata(none) <release-v4-3-0>

- `simp [f]` does not unfold partial applications of `f` anymore. See issue #link("https://github.com/leanprover/lean4/issues/2042")[\#2042].
  To fix proofs affected by this change, use `unfold f` or `simp (config := { unfoldPartialApp := true }) [f]`.
- By default, `simp` will no longer try to use Decidable instances to rewrite terms. In particular, not all decidable goals will be closed by `simp`, and the `decide` tactic may be useful in such cases. The `decide` simp configuration option can be used to locally restore the old `simp` behavior, as in `simp (config := {decide := true})`; this includes using Decidable instances to verify side goals such as numeric inequalities.
- Many bug fixes:

  - #link("https://github.com/leanprover/lean4/pull/2778")[Add left/right actions to term tree coercion elaborator and make \`^\`\` a right action]
  - #link("https://github.com/leanprover/lean4/pull/2790")[Fix for \#2775, don't catch max recursion depth errors]
  - #link("https://github.com/leanprover/lean4/issues/2552")[Reduction of `Decidable` instances very slow when using `cases` tactic]
  - #link("https://github.com/leanprover/lean4/issues/1926")[`simp` not rewriting in binder]
  - #link("https://github.com/leanprover/lean4/issues/2669")[`simp` unfolding `let` even with `zeta := false` option]
  - #link("https://github.com/leanprover/lean4/issues/2281")[`simp` (with beta/zeta disabled) and discrimination trees]
  - #link("https://github.com/leanprover/lean4/issues/2711")[unknown free variable introduced by `rw ... at h`]
  - #link("https://github.com/leanprover/lean4/issues/2685")[`dsimp` doesn't use `rfl` theorems which consist of an unapplied constant]
  - #link("https://github.com/leanprover/lean4/issues/2514")[`dsimp` does not close reflexive equality goals if they are wrapped in metadata]
  - #link("https://github.com/leanprover/lean4/issues/2729")[`rw [h]` uses `h` from the environment in preference to `h` from the local context]
  - #link("https://github.com/leanprover/lean4/issues/2361")[missing `withAssignableSyntheticOpaque` for `assumption` tactic]
  - #link("https://github.com/leanprover/lean4/issues/2178")[ignoring default value for field warning]
- #link("https://github.com/leanprover/lean4/pull/2648")[Cancel outstanding tasks on document edit in the language server].
- #link("https://github.com/leanprover/lean4/pull/2688")[Remove unnecessary `%` operations in `Fin.mod` and `Fin.div`]
- #link("https://github.com/leanprover/lean4/pull/2774")[Avoid `DecidableEq` in `Array.mem`]
- #link("https://github.com/leanprover/lean4/issues/1926")[Ensure `USize.size` unifies with `?m + 1`]
- #link("https://github.com/leanprover/lean4/pull/2721")[Improve compatibility with emacs eglot client]

*Lake:*

- #link("https://github.com/leanprover/lean4/pull/2770")[Sensible defaults for `lake new MyProject math`]
- Changed `postUpdate?` configuration option to a `post_update` declaration. See the `post_update` syntax docstring for more information on the new syntax.
- #link("https://github.com/leanprover/lean4/pull/2680")[A manifest is automatically created on workspace load if one does not exists.].
- The `:=` syntax for configuration declarations (i.e., `package`, `lean_lib`, and `lean_exe`) has been deprecated. For example, `package foo := {...}` is deprecated.
- #link("https://github.com/leanprover/lean4/pull/2709")[support for overriding package URLs via `LAKE_PKG_URL_MAP`]
- Moved the default build directory (e.g., `build`), default packages directory (e.g., `lake-packages`), and the compiled configuration (e.g., `lakefile.olean`) into a new dedicated directory for Lake outputs, `.lake`. The cloud release build archives are also stored here, fixing #link("https://github.com/leanprover/lean4/issues/2713")[\#2713].
- Update manifest format to version 7 (see #link("https://github.com/leanprover/lean4/pull/2801")[lean4\#2801] for details on the changes).
- Deprecate the `manifestFile` field of a package configuration.
- There is now a more rigorous check on `lakefile.olean` compatibility (see #link("https://github.com/leanprover/lean4/pull/2842")[\#2842] for more details).
