#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Lean 4.5.0 (2024-02-01)")

#metadata(none) <release-v4-5-0>

- Modify the lexical syntax of string literals to have string gaps, which are escape sequences of the form `"\" newline whitespace*`.
  These have the interpretation of an empty string and allow a string to flow across multiple lines without introducing additional whitespace.
  The following is equivalent to `"this is a string"`.

  ```
  "this is \
     a string"
  ```

  #link("https://github.com/leanprover/lean4/pull/2821")[PR \#2821] and #link("https://github.com/leanprover/lean4/issues/2838")[RFC \#2838].
- Add raw string literal syntax. For example, `r"\n"` is equivalent to `"\\n"`, with no escape processing.
  To include double quote characters in a raw string one can add sufficiently many `#` characters before and after
  the bounding `"`s, as in `r#"the "the" is in quotes"#` for `"the \"the\" is in quotes"`.
  #link("https://github.com/leanprover/lean4/pull/2929")[PR \#2929] and #link("https://github.com/leanprover/lean4/issues/1422")[issue \#1422].
- The low-level `termination_by'` clause is no longer supported.

  Migration guide: Use `termination_by` instead, e.g.:

  ```
  -termination_by' measure (fun ⟨i, _⟩ => as.size - i)
  +termination_by i _ => as.size - i
  ```

  If the well-founded relation you want to use is not the one that the
  `WellFoundedRelation` type class would infer for your termination argument,
  you can use `WellFounded.wrap` from the std library to explicitly give one:

  ```
  -termination_by' ⟨r, hwf⟩
  +termination_by x => hwf.wrap x
  ```
- Support snippet edits in LSP `TextEdit`s. See `Lean.Lsp.SnippetString` for more details.
- Deprecations and changes in the widget API.

  - `Widget.UserWidgetDefinition` is deprecated in favour of `Widget.Module`. The annotation `@[widget]` is deprecated in favour of `@[widget_module]`. To migrate a definition of type `UserWidgetDefinition`, remove the `name` field and replace the type with `Widget.Module`. Removing the `name` results in a title bar no longer being drawn above your panel widget. To add it back, draw it as part of the component using `<details open=true><summary class='mv2 pointer'>{name}</summary>{rest_of_widget}</details>`. See an example migration #link("https://github.com/leanprover/std4/pull/475/files#diff-857376079661a0c28a53b7ff84701afabbdf529836a6944d106c5294f0e68109R43-R83")[here].
  - The new command `show_panel_widgets` allows displaying always-on and locally-on panel widgets.
  - `RpcEncodable` widget props can now be stored in the infotree.
  - See #link("https://github.com/leanprover/lean4/issues/2963")[RFC 2963] for more details and motivation.
- If no usable lexicographic order can be found automatically for a termination proof, explain why.
  See #link("https://github.com/leanprover/lean4/pull/2960")[feat: GuessLex: if no measure is found, explain why].
- Option to print #link("https://github.com/leanprover/lean4/pull/3012")[inferred termination argument].
  With `set_option showInferredTerminationBy true` you will get messages like

  ```
  Inferred termination argument:
  termination_by
  ackermann n m => (sizeOf n, sizeOf m)
  ```

  for automatically generated `termination_by` clauses.
- More detailed error messages for #link("https://github.com/leanprover/lean4/pull/2949")[invalid mutual blocks].
- #link("https://github.com/leanprover/lean4/pull/2923")[Multiple] #link("https://github.com/leanprover/lean4/pull/2969")[improvements] to the output of `simp?` and `simp_all?`.
- Tactics with `withLocation *` #link("https://github.com/leanprover/lean4/pull/2917")[no longer fail] if they close the main goal.
- Implementation of a `test_extern` command for writing tests for `@[extern]` and `@[implemented_by]` functions.
  Usage is

  ```
  import Lean.Util.TestExtern

  test_extern Nat.add 17 37
  ```

  The head symbol must be the constant with the `@[extern]` or `@[implemented_by]` attribute. The return type must have a `DecidableEq` instance.

Bug fixes for
#link("https://github.com/leanprover/lean4/issues/2853")[\#2853], #link("https://github.com/leanprover/lean4/issues/2953")[\#2953], #link("https://github.com/leanprover/lean4/issues/2966")[\#2966],
#link("https://github.com/leanprover/lean4/issues/2971")[\#2971], #link("https://github.com/leanprover/lean4/issues/2990")[\#2990], #link("https://github.com/leanprover/lean4/issues/3094")[\#3094].

Bug fix for #link("https://github.com/leanprover/lean4/pull/3043")[eager evaluation of default value] in `Option.getD`.
Avoid #link("https://github.com/leanprover/lean4/pull/3071")[panic in `leanPosToLspPos`] when file source is unavailable.
Improve #link("https://github.com/leanprover/lean4/pull/2972")[short-circuiting behavior] for `List.all` and `List.any`.

Several Lake bug fixes: #link("https://github.com/leanprover/lean4/issues/3036")[\#3036], #link("https://github.com/leanprover/lean4/issues/3064")[\#3064], #link("https://github.com/leanprover/lean4/issues/3069")[\#3069].
