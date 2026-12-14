#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "5.6. Module System Errors and Patterns")

The following list contains common errors one might encounter when using the module system and especially porting existing files to the module system:

/ Unknown constant errors: Check whether a private definition is being accessed in the public scope. If so, the problem can be solved by making the current declaration private as well, or by placing the reference into the private scope using the `private` modifier on a field or `by` for a proof.
/ Definitional equality errors, especially after porting: Failures of expected definitional equalities are usually due to a missing `expose` attribute on a definition or alternatively, if imported, an `import all`. Prefer the former if anyone outside your library might feasibly require the same access. The error message should list non-exposed definitions that could not be unfolded. This may also appear as a kernel error when a tactic directly emits proof terms that reference specific declarations without going through the elaborator, such as for proof by reflection. In this case, there is no readily available trace for debugging; consider using `@[expose]`‍` ``section`s generously on the closure of relevant modules.

== Recipe for Porting Existing Files

To gain the benefits of the module system, source files must be made into modules. Start by enabling the module system throughout all files with minimal breaking changes:

+ Prefix all files with `module`.
+ Make all existing imports `public` unless they will be used only in proofs.

- Add `import all` when errors that mention references to private data occur.
- Add `public meta import` when errors that mention “must be `meta`” occur. The `public` may be omitted when defining local-only metaprograms.

+ Prefix the remainder of the file with `@[expose] public section` or, for programming-focused files, with `public section`. The latter should be used for programs that will be run but not reasoned about.

After an initial build under the module system succeeds, the dependencies between modules can be iteratively minimized. In particular, removing uses of `public` and `@[expose]` will help avoid unnecessary rebuilds.
