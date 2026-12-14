#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "27.1. Linters and Warnings")

#metadata(none) <linters-editor>

When using Lean interactively, linters are run after each command is elaborated. Linters run on a separate thread, so their warnings may arrive after the command has been processed and elaboration has proceeded to the next command.

Linter warnings have a standardized format. Each ends with instructions for disabling the linter. For example, the unused variable linter issues a warning on this code:

```lean
example :=
  let y := 2
  "hello"
```

The warning explains that `linter.unusedVariables` can be used to disable it:

#lean-output("warning")[
```text
Variable name `y` is not explicitly referenced.

Hint: The binding can be removed (if unused) or named `_` (if used implicitly). Alternatively, prefix the name with `_` to silence this warning:
  [apply] _y

Note: This linter can be disabled with `set_option linter.unusedVariables false`
```
]

Setting the option as instructed disables the linter:

```lean
set_option linter.unusedVariables false in
example :=
  let y := 2
  "hello"
```

Linter options can be set in three scopes:

/ Command scope: Use `set_option``linter.x ...``in`` ...` to enable or disable a linter in single command.
/ Section scope: The `set_option` command can be used to enable or disable a linter for the remainder of the current section scope.
/ Package scope: Lean options, including linter options, can be set in the `leanOptions` field in a #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[Lake configuration file].

Linters are organized into _linter sets_. All the linters in a set may be enabled together with a single option. Linters may be a part of arbitrarily many linter sets, and they are enabled if any of their sets are enabled.

Whether a given linter is enabled is determined by multiple options. Even though every option has a default value, Lean still tracks whether they've been explicitly set. If the linter's own option has been set, then that value is used. If the linter's option has not been set, but `linter.all` has been, then its value is used. If neither the linter's own option nor `linter.all` has been set, then the linter is enabled if its default value is `true` or if any linter set that contains it has been explicitly enabled.

There are a few consequences of this prioritization. First, linter sets can only ever enable linters, not disable them. Setting a linter set's option to `false` has no effect. Second, setting `linter.all` to either `true` or `false` takes precedence over all linter sets. `linter.all` also takes precedence over a linter option's default value, but not over an explicit value.

```lean
false
```

```lean
false
```

```lean
false
```
