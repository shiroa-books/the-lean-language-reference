#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "2.4. Elaboration Results")

#metadata(none) <elaboration-results>

Lean's core type theory does not include pattern matching or recursive definitions. Instead, it provides low-level recursors that can be used to implement both case distinction and primitive recursion. Thus, the elaborator must translate definitions that use pattern matching and recursion into definitions that use recursors.#footnote[More details on the elaboration of recursive definitions is available in the #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[dedicated section] on the topic.] This translation is additionally a proof that the function terminates for all potential arguments, because all functions that can be translated to recursors also terminate.

The translation to recursors happens in two phases: during term elaboration, uses of pattern matching are replaced by appeals to _auxiliary matching functions_ (also referred to as _matcher functions_) that implement the particular case distinction that occurs in the code. These auxiliary functions are themselves defined using recursors, though they do not make use of the recursors' ability to actually implement recursive behavior.#footnote[They use variants of the `casesOn` construction that is described in the #cross-link("/chapters/04-type-system/04-inductive-types.typ")[section on recursors and elaboration], specialized to reduce code size.] The term elaborator thus returns core-language terms in which pattern matching has been replaced with the use of special functions that implement case distinction, but these terms may still contain recursive occurrences of the function being defined. A definition that still includes recursion, but has otherwise been elaborated to the core language, is called a pre-definition. To see auxiliary pattern matching functions in Lean's output, set the option `pp.match` to `false`.

```lean
true
```

The pre-definition is then sent to the compiler and to the kernel. The compiler receives the pre-definition as-is, with recursion intact. The version sent to the kernel, on the other hand, undergoes a second transformation that replaces explicit recursion with #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[uses of recursors], #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[well-founded recursion], or #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[partial fixpoint recursion]. This split is for three reasons:

- The compiler can compile #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[`partial` functions] that the kernel treats as opaque constants for the purposes of reasoning.
- The compiler can also compile #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[`unsafe` functions] that bypass the kernel entirely.
- Translation to recursors does not necessarily preserve the cost model expected by programmers, in particular laziness vs strictness, but compiled code must have predictable performance. The other strategies used to justify recursive definitions result in internal terms that are even further from the program as it was written.

The compiler stores an intermediate representation in an environment extension.

For straightforwardly structurally recursive functions, the translation will use the type's recursor. These functions tend to be relatively efficient when run in the kernel, their defining equations hold definitionally, and they are easy to understand. Functions that use other patterns of recursion that cannot be captured by the type's recursor are translated using well-founded recursion, which is structural recursion on a proof that some measure decreases at each recursive call, or using #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[partial fixpoints], which logically capture at least part of a function's specification by appealing to domain-theoretic constructions. Lean can automatically derive many of these termination proofs, but some require manual proofs. Well-founded recursion is more flexible, but the resulting functions are often slower to execute in the kernel due to the proof terms that show that a measure decreases, and their defining equations may hold only propositionally. To provide a uniform interface to functions defined via structural and well-founded recursion and to check its own correctness, the elaborator proves equational lemmas that relate the function to its original definition. In the function's namespace, `eq_unfold` relates the function directly to its definition, `eq_def` relates it to the definition after instantiating implicit parameters, and $N$ lemmas `eq_N` relate each case of its pattern-matching to the corresponding right-hand side, including sufficient assumptions to indicate that earlier branches were not taken.

Equational Lemmas

Given the definition of `thirdOfFive`:

```lean
def thirdOfFive : List α → Option α
  | [_, _, x, _, _] => some x
  | _ => none
```

equational lemmas are generated that relate `thirdOfFive` to its definition.

`thirdOfFive.eq_unfold` states that it can be unfolded to its original definition when no arguments are provided:

```lean
thirdOfFive.eq_unfold.{u_1} :
  @thirdOfFive.{u_1} = fun {α : Type u_1} x =>
    match x with
    | [head, head_1, x, head_2, head_3] => some x
    | x => none
```

`thirdOfFive.eq_def` states that it matches its definition when applied to arguments:

```lean
thirdOfFive.eq_def.{u_1} {α : Type u_1} :
  ∀ (x : List α),
    thirdOfFive x =
      match x with
      | [head, head_1, x, head_2, head_3] => some x
      | x => none
```

`thirdOfFive.eq_1` shows that its first defining equation holds:

```lean
thirdOfFive.eq_1.{u} {α : Type u}
    (head head_1 x head_2 head_3 : α) :
  thirdOfFive [head, head_1, x, head_2, head_3] = some x
```

`thirdOfFive.eq_2` shows that its second defining equation holds:

```lean
thirdOfFive.eq_2.{u_1} {α : Type u_1} :
  ∀ (x : List α),
    (∀ (head head_1 x_1 head_2 head_3 : α),
      x = [head, head_1, x_1, head_2, head_3] → False) →
    thirdOfFive x = none
```

The final lemma `thirdOfFive.eq_2` includes a premise that the first branch could not have matched (that is, that the list does not have exactly five elements).

Recursive Equational Lemmas

Given the definition of `everyOther`:

```lean
def everyOther : List α → List α
  | [] => []
  | [x] => [x]
  | x :: _ :: xs => x :: everyOther xs
```

equational lemmas are generated that relate `everyOther`'s recursor-based implementation to its original recursive definition.

`everyOther.eq_unfold` states that `everyOther` with no arguments is equal to its unfolding:

```lean
everyOther.eq_unfold.{u} :
  @everyOther.{u} = fun {α} x =>
    match x with
    | [] => []
    | [x] => [x]
    | x :: _ :: xs => x :: everyOther xs
```

`everyOther.eq_def` states that a `everyOther` is equal to its definition when applied to arguments:

```lean
everyOther.eq_def.{u} {α : Type u} :
  ∀ (x : List α),
    everyOther x =
      match x with
      | [] => []
      | [x] => [x]
      | x :: _ :: xs => x :: everyOther xs
```

`everyOther.eq_1` demonstrates its first pattern:

```lean
everyOther.eq_1.{u} {α : Type u} : everyOther [] = ([] : List α)
```

`everyOther.eq_2` demonstrates its second pattern:

```lean
everyOther.eq_2.{u} {α : Type u} (x : α) : everyOther [x] = [x]
```

`everyOther.eq_3` demonstrates its final pattern:

```lean
everyOther.eq_3.{u} {α : Type u} (x y : α) (xs : List α) :
  everyOther (x :: y :: xs) = x :: everyOther xs
```

Because the patterns do not overlap, no assumptions about prior patterns not having matched are necessary for the equational lemmas.

After elaborating a module, having checked each addition to the environment with the kernel, the changes that the module made to the global environment (including extensions) are serialized to a `.olean` file. In these files, Lean terms and values are represented just as they are in memory; thus the file can be directly memory-mapped. All code paths that lead to Lean adding to the environment involve the new type or definition first being checked by the kernel. However, Lean is a very open, flexible system. To guard against the possibility of poorly-written metaprograms jumping through hoops to add unchecked values to the environment, a separate tool `lean4checker` can be used to validate that the entire environment in a `.olean` file satisfies the kernel.

In addition to the `.olean` file, the elaborator produces a `.ilean` file, which is an index used by the language server. This file contains information needed to work interactively with the module without fully loading it, such as the source positions of definitions. The contents of `.ilean` files are an implementation detail and may change at any release.

Finally, the compiler is invoked to translate the intermediate representation of functions stored in its environment extension into C code. A C file is produced for each Lean module; these are then compiled to native code using a bundled C compiler. If the `precompileModules` option is set in the build configuration, then this native code can be dynamically loaded and invoked by Lean; otherwise, an interpreter is used. For most workloads, the overhead of compilation is larger than the time saved by avoiding the interpreter, but some workloads can be sped up dramatically by pre-compiling tactics, language extensions, or other extensions to Lean.
