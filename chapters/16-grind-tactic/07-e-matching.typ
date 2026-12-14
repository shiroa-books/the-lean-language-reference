#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.7. E‑matching")

#metadata(none) <e-matching>

_E-matching_ is a procedure for efficiently instantiating quantified theorem statements with ground terms. It is widely employed in SMT solvers, and `grind` uses it to instantiate theorems efficiently. It is especially effective when combined with congruence closure, enabling `grind` to discover non-obvious consequences of equalities and annotated theorems automatically.

E-matching adds new facts to the metaphorical whiteboard, based on an index of theorems. When the whiteboard contains terms that match the index, the E-matching engine instantiates the corresponding theorems, and the resulting terms can feed further rounds of congruence closure, constraint propagation, and theory-specific solvers. Each fact added to the whiteboard by E-matching is referred to as an _instance_. Annotating theorems for E-matching, thus adding them to the index, is essential for enabling `grind` to make effective use of a library.

In addition to user-specified theorems, `grind` uses automatically generated equations for `match`-expressions as E-matching theorems. Behind the scenes, the elaborator generates auxiliary functions that implement pattern matches, along with equational theorems that specify their behavior. Using these equations with E-matching enables `grind` to reduce these instances of pattern matching.

== Patterns <e-matching-patterns>

The E-matching index is a table of _patterns_. When a term matches one of the patterns in the table, `grind` attempts to instantiate and apply the corresponding theorem, giving rise to further facts and equalities. Selecting appropriate patterns is an important part of using `grind` effectively: if the patterns are too restrictive, then useful theorems may not be applied; if they are too general, performance may suffer.

E-matching Patterns

Consider the following functions and theorems:

```lean
def f (a : Nat) : Nat :=
  a + 1

def g (a : Nat) : Nat :=
  a - 1

@[grind =]
theorem gf (x : Nat) : g (f x) = x := by
  simp [f, g]
```

The theorem `gf` asserts that `g (f x) = x` for all natural numbers `x`. The attribute `grind =` instructs `grind` to use the left-hand side of the equation, `g (f x)`, as a pattern for heuristic instantiation via E-matching.

This proof goal does not include an instance of `g (f x)`, but `grind` is nonetheless able to solve it:

```lean
example {a b} (h : f b = a) : g a = b := by
  grind
```

Although `g a` is not an instance of the pattern `g (f x)`, it becomes one modulo the equation `f b = a`. By substituting `a` with `f b` in `g a`, we obtain the term `g (f b)`, which matches the pattern `g (f x)` with the assignment `x := b`. Thus, the theorem `gf` is instantiated with `x := b`, and the new equality `g (f b) = b` is asserted. `grind` then uses congruence closure to derive the implied equality `g a = g (f b)` and completes the proof.

The `grind_pattern` command can be used to manually select an E-matching pattern for a theorem. Enabling the option `trace.grind.ematch.instance` causes `grind` print a trace message for each theorem instance it generates, which can be helpful when determining E-matching patterns.

E-matching Pattern Selection

Associates a theorem with one or more patterns. When multiple patterns are provided in a single `grind_pattern` command, _all_ of them must match a term before `grind` will attempt to instantiate the theorem.

The optional `where` clause specifies constraints that must be satisfied before `grind` attempts to instantiate the theorem. Each constraint has the form `variable =/= value`, preventing instantiation when the pattern variable would be assigned the specified value. This is useful to avoid unbounded or excessive instantiations with problematic terms.

Selecting Patterns

The `grind =` attribute uses the left side of the equality as the E-matching pattern for `gf`:

```lean
def f (a : Nat) : Nat :=
  a + 1

def g (a : Nat) : Nat :=
  a - 1

@[grind =]
theorem gf (x : Nat) : g (f x) = x := by
  simp [f, g]
```

For example, the pattern `g (f x)` is too restrictive in the following case: the theorem `gf` will not be instantiated because the goal does not even contain the function symbol `g`.

In this example, `grind` fails because the pattern is too restrictive: the goal does not contain the function symbol `g`.

```lean
example (h₁ : f b = a) (h₂ : f c = a) : b = c := by
  grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
b a c : Nat
h₁ : f b = a
h₂ : f c = a
h : ¬b = c
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
    [prop] b = c
  [eqc] Equivalence classes
    [eqc] {a, f b, f c}
```
]

Using just `f x` as the pattern allows `grind` to solve the goal automatically:

```lean
grind_pattern gf => f x

example {a b c} (h₁ : f b = a) (h₂ : f c = a) : b = c := by
  grind
```

Enabling `trace.grind.ematch.instance` makes it possible to see the equalities found by E-matching:

```lean
example (h₁ : f b = a) (h₂ : f c = a) : b = c := by
  set_option trace.grind.ematch.instance true in
  grind
```

#lean-output("info")[
```text
[grind.ematch.instance] gf: g (f c) = c
[grind.ematch.instance] gf: g (f b) = b
```
]

After E-matching, the proof succeeds because congruence closure equates `g (f c)` with `g (f b)`, because both `f b` and `f c` are equal to `a`. Thus, `b` and `c` must be in the same equivalence class.

When multiple patterns are specified together, all of them must match in the current context before `grind` attempts to instantiate the theorem. This is referred to as a _multi-pattern_. This is useful for lemmas such as transitivity rules, where multiple premises must be simultaneously present for the rule to apply. A single theorem may be associated with multiple separate patterns by using multiple invocations of `grind_pattern` or the `@[grind _=_]` attribute. If _any_ of these separate patterns match, the theorem will be instantiated.

Multi-Patterns

`R` is a transitive binary relation over `Int`:

```lean
opaque R : Int → Int → Prop
axiom Rtrans {x y z : Int} : R x y → R y z → R x z
```

To use the fact that `R` is transitive, `grind` must already be able to satisfy both premises. This is represented using a multi-pattern:

```lean
grind_pattern Rtrans => R x y, R y z

example {a b c d} : R a b → R b c → R c d → R a d := by
  grind
```

The multi-pattern `R x y, R y z` instructs `grind` to instantiate `Rtrans` only when both `R x y` and `R y z` are available in the context. In the example, `grind` applies `Rtrans` to derive `R a c` from `R a b` and `R b c`, and can then repeat the same reasoning to deduce `R a d` from `R a c` and `R c d`.

Pattern Constraints

Certain combinations of theorems can lead to unbounded instantiation, where E-matching repeatedly generates longer and longer terms. Consider theorems about `List.flatMap` and `List.reverse`. If `List.flatMap_def`, `List.flatMap_reverse`, and `List.reverse_flatMap` are all annotated with `@[grind =]`, then as soon as `List.flatMap_reverse` is instantiated, the following chain of instantiations occurs, creating progressively longer function compositions with `List.reverse`. This can be observed using the `#grind_lint` command:

```
attribute [local grind =] List.reverse_flatMap

set_option trace.grind.ematch.instance true in
#grind_lint inspect List.flatMap_reverse
```

The trace output shows the unbounded instantiation:

```
[grind.ematch.instance] List.flatMap_def: List.flatMap (List.reverse ∘ f) l = (List.map (List.reverse ∘ f) l).flatten
[grind.ematch.instance] List.flatMap_def: List.flatMap f l.reverse = (List.map f l.reverse).flatten
[grind.ematch.instance] List.flatMap_reverse: List.flatMap f l.reverse = (List.flatMap (List.reverse ∘ f) l).reverse
[grind.ematch.instance] List.reverse_flatMap: (List.flatMap (List.reverse ∘ f) l).reverse =
  List.flatMap (List.reverse ∘ List.reverse ∘ f) l.reverse
[grind.ematch.instance] List.flatMap_def: List.flatMap (List.reverse ∘ List.reverse ∘ f) l.reverse =
  (List.map (List.reverse ∘ List.reverse ∘ f) l.reverse).flatten
```

This pattern continues indefinitely, with each iteration adding another `List.reverse` to the composition. The `where` clause prevents this by excluding problematic instantiations:

```
grind_pattern reverse_flatMap => (l.flatMap f).reverse where
  f =/= List.reverse ∘ _
```

This instructs `grind` to use the pattern `(l.flatMap f).reverse`, but only when `f` is not a composition with `List.reverse`, preventing the unbounded chain of instantiations.

You can use `#grind_lint check` to look for problematic patterns, or `#grind_lint check in List` or `#grind_lint check in module Std.Data` to look in specific namespaces or modules.

The `grind` attribute automatically generates an E-matching pattern or multi-pattern using a heuristic, instead of using `grind_pattern` to explicitly specify a pattern. It includes a number of variants that select different heuristics. The `grind?` attribute displays an info message showing the pattern which was selected—this is very helpful for debugging!

Patterns are subexpressions of theorem statements. A subexpression is _indexable_ if it has an indexable constant as its head, and it is said to _cover_ one of the theorem's arguments if it fixes the argument's value. Indexable constants are all constants other than `Eq`, `HEq`, `Iff`, `And`, `Or`, and `Not`. The set of arguments that are covered by a pattern or multi-pattern is referred to as its _coverage_. Some constants are lower priority than others; in particular, the arithmetic operators `HAdd.hAdd`, `HSub.hSub`, `HMul.hMul`, `Dvd.dvd`, `HDiv.hDiv`, and `HMod.hMod` have low priority. An indexable subexpression is _minimal_ if there is no smaller indexable subexpression whose head constant has at least as high priority.

Grind Patterns

When the `grind` attribute is added to a definition, it causes `grind` to unfold that definition to its body whenever it is encountered. When using the module system, if the body of the definition is not visible (e.g. via `@[expose]`), then the `grind` attribute is ignored.

The `grind` attribute automatically generates an E-matching pattern for a theorem, using a strategy determined by the provided modifier. If no modifier is provided, then `grind` suggests suitable modifiers, displaying the resulting patterns.

The `grind!` attribute automatically generates an E-matching pattern for a theorem, using a strategy determined by the provided modifier. It additionally enforces the condition that the selected pattern(s) should be minimal indexable subexpressions.

The `grind?` displays the pattern that was generated.

The `grind!?` attribute is equivalent to `grind!`, except it displays the resulting pattern for inspection.

Without any modifier, `@[grind]` traverses the conclusion and then the hypotheses from left to right, adding patterns as they increase the coverage, stopping when all arguments are covered. This default strategy can be explicitly requested using the `.` modifier. In addition to using the default strategy, the attribute checks which other strategies could be applied, and displays all of the resulting patterns.

Default Pattern

The `.` modifier instructs `grind` to select a multi-pattern by traversing the conclusion of the
theorem, and then the hypotheses from left to right. We say this is the default modifier.
Each time it encounters a subexpression which covers an argument which was not
previously covered, it adds that subexpression as a pattern, until all arguments have been covered.
If `grind!` is used, then only minimal indexable subexpressions are considered.

Equality Rewrites

The `=` modifier instructs `grind` to check that the conclusion of the theorem is an equality,
and then uses the left-hand side of the equality as a pattern. This may fail if not all of the arguments appear
in the left-hand side.

Backward Equality Rewrites

The `=_` modifier instructs `grind` to check that the conclusion of the theorem is an equality,
and then uses the right-hand side of the equality as a pattern. This may fail if not all of the arguments appear
in the right-hand side.

Bidirectional Equality Rewrites

The `_=_` modifier acts like a macro which expands to `=` and `=_`.  It adds two patterns,
allowing the equality theorem to trigger in either direction.

Forward Reasoning

The `→` modifier instructs `grind` to select a multi-pattern from the hypotheses of the theorem.
In other words, `grind` will use the theorem for forwards reasoning.
To generate a pattern, it traverses the hypotheses of the theorem from left to right.
Each time it encounters a subexpression which covers an argument which was not
previously covered, it adds that subexpression as a pattern, until all arguments have been covered.
If `grind!` is used, then only minimal indexable subexpressions are considered.

Backward Reasoning

The `←` modifier instructs `grind` to select a multi-pattern from the conclusion of theorem.
In other words, `grind` will use the theorem for backwards reasoning.
This may fail if not all of the arguments to the theorem appear in the conclusion.
Each time it encounters a subexpression which covers an argument which was not
previously covered, it adds that subexpression as a pattern, until all arguments have been covered.
If `grind!` is used, then only minimal indexable subexpressions are considered.

It is important to inspect the patterns generated by the `@[grind]` attribute to ensure that they match the correct parts of the lemma. If the pattern is too strict, the lemma will not be applied in situations where it would be relevant, leading to less automation. If it is too general, then performance will suffer as the lemma is tried in many situations where it is not helpful.

There are also three less commonly used modifiers for lemmas:

Left-to-Right Traversal

The `⇒` modifier instructs `grind` to select a multi-pattern by traversing all the hypotheses from
left to right, followed by the conclusion.
Each time it encounters a subexpression which covers an argument which was not
previously covered, it adds that subexpression as a pattern, until all arguments have been covered.
If `grind!` is used, then only minimal indexable subexpressions are considered.

Right-to-Left Traversal

The `⇐` modifier instructs `grind` to select a multi-pattern by traversing the conclusion, and then
all the hypotheses from right to left.
Each time it encounters a subexpression which covers an argument which was not
previously covered, it adds that subexpression as a pattern, until all arguments have been covered.
If `grind!` is used, then only minimal indexable subexpressions are considered.

Backward Reasoning on Equality

The `←=` modifier is unlike the other `grind` modifiers, and it used specifically for
backwards reasoning on equality. When a theorem's conclusion is an equality proposition and it
is annotated with `@[grind ←=]`, grind `will` instantiate it whenever the corresponding disequality
is assumed—this is a consequence of the fact that grind performs all proofs by contradiction.
Ordinarily, the grind attribute does not consider the `=` symbol when generating patterns.

The `@[grind ←=]` Attribute

When attempting to prove that `a⁻¹ = b`, `grind` uses `inv_eq` due to the `@[grind ←=]` annotation.

```lean
@[grind ←=]
theorem inv_eq [One α] [Mul α] [Inv α] {a b : α}
    (w : a * b = 1) : a⁻¹ = b :=
  sorry
```

Function-Valued Congruence Closure

The `funCC` modifier marks global functions that support *function-valued congruence closure*.
Given an application `f a₁ a₂ … aₙ`, when `funCC := true`,
`grind` generates and tracks equalities for all partial applications:

- `f a₁`
- `f a₁ a₂`
- `…`
- `f a₁ a₂ … aₙ`

Some additional modifiers can be used to add other kinds of lemmas to the index. This includes extensionality theorems, injectivity theorems for functions, and a shortcut to add all constructors of an inductively defined predicate to the index.

Extensionality

The `ext` modifier marks extensionality theorems for use by `grind`.
For example, the standard library marks `funext` with this attribute.

Whenever `grind` encounters a disequality `a ≠ b`, it attempts to apply any
available extensionality theorems whose matches the type of `a` and `b`.

In addition, adding `@[grind ext]` to a structure registers a its extensionality theorem.

The `@[grind ext]` Attribute

`Point` is a structure with two fields:

```lean
structure Point where
  x : Int
  y : Int
```

By default, `grind` can solve goals like this one, because definitional equality includes η-equivalence for product types:

```lean
example (p : Point) : p = ⟨p.x, p.y⟩ := by grind
```

However, it can't solve goals like this one that require an appeal to propositional equalities:

```lean
example (p : Point) (a : Int) : a = p.x → p = ⟨a, p.y⟩ := by grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
p : Point
a : Int
h : a = p.x
h_1 : ¬p = { x := a, y := p.y }
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] False propositions
  [eqc] Equivalence classes
```
]

This kind of goal may come up when proving theorems like the fact that swapping the fields of a point twice is the identity:

```lean
def Point.swap (p : Point) : Point := ⟨p.y, p.x⟩
```

```lean
theorem swap_swap_eq_id : Point.swap ∘ Point.swap = id := by
  unfold Point.swap
  grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
h : ¬((fun p => { x := p.y, y := p.x }) ∘ fun p => { x := p.y, y := p.x }) = id
w : Point
h_1 : ¬{ x := w.x, y := w.y } = id w
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
  [eqc] Equivalence classes
  [cases] Case analyses
  [ematch] E-matching patterns

[grind] Diagnostics
```
]

Adding the `@[grind ext]` attribute to `Point` enables `grind` to solve both the original example and prove this theorem:

```lean
attribute [grind ext] Point

example (p : Point) (a : Int) : a = p.x → p = ⟨a, p.y⟩ := by
  grind

theorem swap_swap_eq_id' : Point.swap ∘ Point.swap = id := by
  unfold Point.swap
  grind
```

Injectivity

The `inj` modifier marks injectivity theorems for use by `grind`.
The conclusion of the theorem must be of the form `Function.Injective f`
where the term `f` contains at least one constant symbol.

Injectivity Patterns

This function `double` doubles its argument:

```lean
def double (x : Nat) : Nat := x + x
```

By default, `grind` cannot prove the following theorem:

```lean
theorem A {n k : Nat} :
    double (n + 5) = double (k - 3) →
    n + 8 = k := by
  grind
```

However, `double` is injective, and this fact can be registered for `grind` using the `grind inj` attribute:

```lean
@[grind inj]
theorem double_inj : Function.Injective double := by
  simp only [double, Function.Injective]
  grind
```

This injectivity lemma suffices to prove the theorem:

```lean
theorem B {n k : Nat} :
    double (n + 5) = double (k - 3) →
    n + 8 = k := by
  grind
```

Constructor Patterns

The `intro` modifier instructs `grind` to use the constructors (introduction rules)
of an inductive predicate as E-matching theorems.Example:

```lean
inductive Even : Nat → Prop where
| zero : Even 0
| add2 : Even x → Even (x + 2)

attribute [grind intro] Even
example (h : Even x) : Even (x + 6) := by grind
example : Even 0 := by grind
```

Here `attribute [grind intro] Even` acts like a macro that expands to
`attribute [grind] Even.zero` and `attribute [grind] Even.add2`.
This is especially convenient for inductive predicates with many constructors.

Patterns for Constructors

The predicate `Decreasing` states that each of the values in a list of integers is less than the one before, and the function `decreasing` checks this property, returning a `Bool`.

```lean
inductive Decreasing : List Int → Prop
  | nil : Decreasing []
  | singleton : Decreasing [x]
  | cons : Decreasing (x :: xs) → y > x → Decreasing (y :: x :: xs)

def decreasing : List Int → Bool
  | [] | [_] => true
  | y :: x :: xs => y > x && decreasing (x :: xs)
```

The function is correct if it returns `true` exactly when `Decreasing` holds for its argument. Attempting to prove this fact using a combination of `fun_induction` and `grind` fails immediately, with none of the three cases proven:

```lean
def decreasingCorrect : decreasing xs = Decreasing xs := by
  fun_induction decreasing <;> grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
h : True = ¬Decreasing []
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
```
]

#lean-output("error")[
```text
`grind` failed
case grind
head : Int
h : True = ¬Decreasing [head]
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
```
]

#lean-output("error")[
```text
`grind` failed
case grind.1
y x : Int
xs : List Int
ih1 : (decreasing (x :: xs) = true) = Decreasing (x :: xs)
h : (-1 * y + x + 1 ≤ 0 ∧ decreasing (x :: xs) = true) = ¬Decreasing (y :: x :: xs)
left : -1 * y + x + 1 ≤ 0
left_1 : decreasing (x :: xs) = true
right_1 : ¬Decreasing (y :: x :: xs)
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
  [eqc] Equivalence classes
  [cases] Case analyses
  [cutsat] Assignment satisfying linear constraints
```
]

Adding the `grind intro` attribute to `Decreasing` results in E-matching patterns being added for each of the three constructors, after which `grind` can prove the first two goals, and requires only a case analysis of a hypothesis to prove the final goal:

```lean
attribute [grind intro] Decreasing

def decreasingCorrect' : decreasing xs = Decreasing xs := by
  fun_induction decreasing <;> try grind
  case case3 y x xs ih =>
    apply propext
    constructor
    . grind
    . intro
      | .cons hDec hLt =>
        grind
```

Adding `grind cases` to `Decreasing` enables this case analysis automatically, resulting in a fully automatic proof:

```lean
attribute [grind cases] Decreasing

def decreasingCorrect'' : decreasing xs = Decreasing xs := by
  fun_induction decreasing <;> grind
```

Unfolding During Preprocessing

The `unfold` modifier instructs `grind` to unfold the given definition during the preprocessing step.
Example:

```lean
@[grind unfold] def h (x : Nat) := 2 * x
example : 6 ∣ 3*h x := by grind
```

Normalization Rules

The `norm` modifier instructs `grind` to use a theorem as a normalization rule. That is,
the theorem is applied during the preprocessing step.
This feature is meant for advanced users who understand how the preprocessor and `grind`'s search
procedure interact with each other.
New users can still benefit from this feature by restricting its use to theorems that completely
eliminate a symbol from the goal. Example:

```
theorem max_def : max n m = if n ≤ m then m else n
```

For a negative example, consider:

```
opaque f : Int → Int → Int → Int
theorem fax1 : f x 0 1 = 1 := sorry
theorem fax2 : f 1 x 1 = 1 := sorry
attribute [grind norm] fax1
attribute [grind =] fax2

example (h : c = 1) : f c 0 c = 1 := by
  grind -- fails
```

In this example, `fax1` is a normalization rule, but it is not applicable to the input goal since
`f c 0 c` is not an instance of `f x 0 1`. However, `f c 0 c` matches the pattern `f 1 x 1` modulo
the equality `c = 1`. Thus, `grind` instantiates `fax2` with `x := 0`, producing the equality
`f 1 0 1 = 1`, which the normalizer simplifies to `True`. As a result, nothing useful is learned.
In the future, we plan to include linters to automatically detect issues like these.
Example:

```lean
opaque f : Nat → Nat
opaque g : Nat → Nat

@[grind norm] axiom fax : f x = x + 2
@[grind norm ←] axiom fg : f x = g x

example : f x ≥ 2 := by grind
example : f x ≥ g x := by grind
example : f x + g x ≥ 4 := by grind
```

The `grind` tactic can work with a source algebra that doesn't have a great deal of solving infrastructure (e.g. bitvectors) by “injecting” it into another algebra that has more solving infrastructure (like natural numbers or integers). #cross-link("/chapters/16-grind-tactic/15-grind-hom.typ")[Homomorphism rules] describe the injection from source to target, and how the injection commutes with other operations (like addition or multiplication in the case of bitvectors). Homomorphism predicates present additional facts that `grind` can use about the injection (like that a bitvector of length $n$ corresponds to a natural number less than $2^n$).

== Inspecting Patterns

The `grind?` attribute is a version of the `grind` attribute that additionally displays the generated pattern or multi-pattern. Patterns and multi-patterns are displayed as lists of subexpressions, each of which is a pattern; ordinary patterns are displayed as singleton lists. In these displayed patterns, the names of defined constants are printed as-is. When the theorem's parameters occur in the pattern, they are displayed using numbers rather than names. In particular, they are numbered from right to left, starting at 0; this representation is referred to as _de Bruijn indices_.

Inspecting Patterns

In order to use this proof that divisibility is transitive with `grind`, it requires E-matching patterns:

```lean
theorem div_trans {n k j : Nat} : n ∣ k → k ∣ j → n ∣ j := by
  intro ⟨d₁, p₁⟩ ⟨d₂, p₂⟩
  exact ⟨d₁ * d₂, by rw [p₂, p₁, Nat.mul_assoc]⟩
```

The right attribute to use is `@[grind →]`, because there should be a pattern for each premise. Using `@[grind? →]`, it is possible to see which patterns are generated:

```lean
attribute [grind? →] div_trans
```

There are two:

#lean-output("info")[
```text
div_trans: [@Dvd.dvd `[Nat] `[Nat.instDvd] #4 #3, @Dvd.dvd `[Nat] `[Nat.instDvd] #3 #2]
```
]

Arguments are numbered from right to left, so `#0` is the assumption that `k ∣ j`, while `#4` is `n`. Thus, these two patterns correspond to the terms `n ∣ k` and `k ∣ j`.

The rules for selecting patterns from subexpressions of the hypotheses and conclusion are subtle.

Forward Pattern Generation

```lean
axiom p : Nat → Nat
axiom q : Nat → Nat
```

```lean
@[grind!? →] theorem h₁ (w : p (q x) = 7) : p (x + 1) = q x := sorry
```

#lean-output("info")[
```text
h₁: [q #1]
```
]

The pattern is `q x`. Counting from the right, parameter `#0` is the premise `w` and parameter `#1` is the implicit parameter `x`.

Why did `@[grind! →]`? select `q #1`? The attribute `@[grind! →]` finds patterns by traversing the hypotheses (that is, parameters whose types are propositions) from left to right. In this case, there's only a single hypothesis: `p (q x) = 7`. The heuristic described above says that `grind!` will search for a minimal indexable subexpression which covers a previously uncovered parameter. There's just one uncovered parameter, namely `x`. The whole hypothesis `p (q x) = 7` can't be used because `grind` will not index on equality. The right-hand side `7` is not helpful, because it doesn't determine the value of `x`. `p (q x)` is not suitable because it is not minimal: it has `q x` inside of it, which is indexable (its head is the constant `q`), and it determines the value of `x`. The expression `q x` itself is minimal, because `x` is not indexable. Thus, `q x` is selected as the pattern.

Backward Pattern Generation

In this example, the `←` modifier indicates that the pattern should be found in the conclusion:

```lean
set_option trace.grind.debug.ematch.pattern true in
@[grind? ←] theorem h₂ (w : 7 = p (q x)) : p (x + 1) = q x := sorry
```

The left side of the equality is used because `Eq` is not indexable and `HAdd.hAdd` has lower priority than `p`.

#lean-output("info")[
```text
h₂: [p (#1 + 1)]
```
]

Bidirectional Equality Pattern Generation

In this example, two separate E-matching patterns are generated from the equality conclusion. One matches the left-hand side, and the other matches the right-hand side.

```lean
@[grind? _=_] theorem h₃ (w : 7 = p (q x)) : p (x + 1) = q x := sorry
```

#lean-output("info")[
```text
h₃: [q #1]
```
]

The entire left side of the equality is used instead of just `x + 1` because `HAdd.hAdd` has lower priority than `p`.

#lean-output("info")[
```text
h₃: [p (#1 + 1)]
```
]

Patterns from Conclusion and Hypotheses

Without any modifiers, `@[grind]` produces a multipattern by first checking the conclusion and then the premises:

```lean
@[grind? .] theorem h₄ (w : p x = q y) : p (x + 2) = 7 := sorry
```

Here, argument `x` is `#2`, `y` is `#1`, and `w` is `#0`. The resulting multipattern contains the left-hand side of the equality, which is the only minimal indexable subexpression of the conclusion that covers an argument (namely `x`). It also contains `q y`, which is the only minimal indexable subexpression of the hypothesis `w` that covers an additional argument (namely `y`).

#lean-output("info")[
```text
h₄: [p (#2 + 2), q #1]
```
]

Failing Backward Pattern Generation

In this example, pattern generation fails because the theorem's conclusion doesn't mention the argument `y`.

```lean
@[grind? ←] theorem h₅ (w : p x = q y) : p (x + 2) = 7 := sorry
```

#lean-output("error")[
```text
`@[grind ←] theorem h₅` failed to find patterns in the theorem's conclusion, consider using different options or the `grind_pattern` command
```
]

Left-to-Right Generation

In this example, the pattern is generated by traversing the premises from left to right, followed by the conclusion:

```lean
@[grind? =>] theorem h₆
    (_ : q (y + 2) = q y)
    (_ : q (y + 1) = q y) :
    p (x + 2) = 7 :=
  sorry
```

In the patterns, `y` is argument `#3` and `x` is argument `#2`, because automatic implicit parameters are inserted from left to right and `y` occurs before `x` in the theorem statement. The premises are arguments `#1` and `#0`. In the resulting multipattern, `y` is covered by a subexpression of the first premise, and `z` is covered by a subexpression of the conclusion:

#lean-output("info")[
```text
h₆: [q (#3 + 2), p (#2 + 2)]
```
]

== Resource Limits <grind-limits>

E-matching can generate an unbounded number of theorem instances. For the sake of both efficiency and termination, `grind` limits the number of times that E-matching can run using two mechanisms:

/ Generations: Each term is assigned a _generation_, and terms produced by E-matching have a generation that is one greater than the maximal generation of all the terms used to instantiate the theorem. E-matching only considers terms whose generation is beneath a configurable threshold. The `gen` option to `grind` controls the generation threshold.
/ Round Limits: Each invocation of the E-matching engine is referred to as a _round_. Only a limited number of rounds of E-matching are performed. The `ematch` option to `grind` controls the round limit.

Too Many Instances

E-matching can generate too many theorem instances. Some patterns may even generate an unbounded number of instances.

In this example, `s_eq` is added to the index with the pattern `s x`:

```lean
def s (x : Nat) := 0

@[grind? =] theorem s_eq (x : Nat) : s x = s (x + 1) :=
  rfl
```

#lean-output("info")[
```text
s_eq: [s #0]
```
]

Attempting to use this theorem results in many facts about `s` applied to concrete values being generated. In particular, `s_eq` is instantiated with a new `Nat` in each of the five rounds. First, `grind` instantiates `s_eq` with `x := 0`, which generates the term `s 1`. This matches the pattern `s x`, and is thus used to instantiate `s_eq` with `x := 1`, which generates the term `s 2`, and so on until the round limit is reached.

```lean
example : s 0 > 0 := by
  grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
h : s 0 = 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
    [prop] s 0 = 0
    [prop] s 0 = s 1
    [prop] s 1 = s 2
    [prop] s 2 = s 3
    [prop] s 3 = s 4
    [prop] s 4 = s 5
  [eqc] Equivalence classes
  [ematch] E-matching patterns
    [thm] s_eq: [s #0]
  [cutsat] Assignment satisfying linear constraints
  [limits] Thresholds reached
    [limit] maximum number of E-matching rounds has been reached, threshold: `(ematch := 5)`

[grind] Diagnostics
```
]

Increasing the round limit to 20 causes E-matching to terminate due to the default generation limit of 8:

```lean
example : s 0 > 0 := by
  grind +verbose (ematch := 20)
```

#lean-output("error")[
```text
`grind` failed
case grind
h : s 0 = 0
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
    [prop] s 0 = 0
    [prop] s 0 = s 1
    [prop] s 1 = s 2
    [prop] s 2 = s 3
    [prop] s 3 = s 4
    [prop] s 4 = s 5
    [prop] s 5 = s 6
    [prop] s 6 = s 7
    [prop] s 7 = s 8
  [eqc] Equivalence classes
  [ematch] E-matching patterns
    [thm] s_eq: [s #0]
  [cutsat] Assignment satisfying linear constraints
  [limits] Thresholds reached
    [limit] maximum term generation has been reached, threshold: `(gen := 8)`

[grind] Diagnostics
```
]

Increasing E-matching Limits

`iota` returns the list of all numbers strictly less than its argument, and the theorem `iota_succ` describes its behavior on `Nat.succ`:

```lean
def iota : Nat → List Nat
  | 0 => []
  | n + 1 => n :: iota n

@[grind =] theorem iota_succ : iota (n + 1) = n :: iota n :=
  rfl
```

The fact that `(iota 20).length > 10` can be proven by repeatedly instantiating `iota_succ` and `List.length_cons`. However, `grind` does not succeed:

```lean
example : (iota 20).length > 10 := by
  grind +verbose
```

#lean-output("error")[
```text
`grind` failed
case grind
h : (iota 20).length ≤ 10
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
    [prop] (iota 20).length ≤ 10
    [prop] iota 20 = 19 :: iota 19
    [prop] iota 19 = 18 :: iota 18
    [prop] (19 :: iota 19).length = (iota 19).length + 1
    [prop] iota 18 = 17 :: iota 17
    [prop] (18 :: iota 18).length = (iota 18).length + 1
    [prop] iota 17 = 16 :: iota 16
    [prop] (17 :: iota 17).length = (iota 17).length + 1
    [prop] iota 16 = 15 :: iota 15
    [prop] (16 :: iota 16).length = (iota 16).length + 1
  [eqc] True propositions
  [eqc] Equivalence classes
  [ematch] E-matching patterns
  [cutsat] Assignment satisfying linear constraints
  [ring] Ring `Lean.Grind.Ring.OfSemiring.Q Nat`
  [limits] Thresholds reached
    [limit] maximum number of E-matching rounds has been reached, threshold: `(ematch := 5)`

[grind] Diagnostics
```
]

Due to the limited number of E-matching rounds, the chain of instantiations is not completed. Increasing these limits allows `grind` to succeed:

```lean
example : (iota 20).length > 10 := by
  grind (gen := 20) (ematch := 20)
```

When the option `diagnostics` is set to `true`, `grind` displays the number of instances that it generates for each theorem. This is useful to detect theorems that contain patterns that are triggering too many instances. In this case, the diagnostics show that `iota_succ` is instantiated 12 times:

```lean
set_option diagnostics true in
set_option diagnostics.threshold 10 in
example : (iota 20).length > 10 := by
  grind (gen := 20) (ematch := 20)
```

#lean-output("info")[
```text
[grind] Diagnostics
  [ematch] E-matching Diagnostics
    [thm] Theorem Instance Count
      [thm] iota_succ ↦ 12
      [thm] List.length_cons ↦ 11
  [app] Applications
  [grind] Simplifier
    [simp] used theorems (max: 15, num: 2):
    [simp] tried theorems (max: 46, num: 1):
    use `set_option diagnostics.threshold <num>` to control threshold for reporting counters
```
]

By default, `grind` uses automatically generated equations for `match`-expressions as E-matching theorems. This can be disabled by setting the `matchEqs` flag to `false`.

E-matching and Pattern Matching

Enabling diagnostics shows that `grind` uses one of the equations of the auxiliary matching function during E-matching:

```lean
theorem gt1 (x y : Nat) :
    x = y + 1 →
    0 < match x with
        | 0 => 0
        | _ + 1 => 1 := by
  set_option diagnostics true in
  grind
```

#lean-output("info")[
```text
[grind] Diagnostics
  [ematch] E-matching Diagnostics
    [thm] Theorem Instance Count
      [thm] gt1.match_1.congr_eq_2 ↦ 1
  [app] Applications
```
]

The theorem has this type:

```lean
#check gt1.match_1.congr_eq_2
```

#lean-output("info")[
```text
gt1.match_1.congr_eq_2.{u_1} (motive : Nat → Sort u_1) (x✝ : Nat) (h_1 : Unit → motive 0)
  (h_2 : (n : Nat) → motive n.succ) (n✝ : Nat) (heq_1 : x✝ = n✝.succ) :
  (match x✝ with
    | 0 => h_1 ()
    | n.succ => h_2 n) ≍
    h_2 n✝
```
]

Disabling the use of matcher function equations causes the proof to fail:

```lean
example (x y : Nat)
    : x = y + 1 →
      0 < match x with
          | 0 => 0
          | _+1 => 1 := by
  grind +verbose -matchEqs
```

#lean-output("error")[
```text
`grind` failed
case grind.2
x y : Nat
h : x = y + 1
h_1 : (match x with
  | 0 => 0
  | n.succ => 1) =
  0
n : Nat
h_2 : x = n + 1
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] Equivalence classes
  [cases] Case analyses
  [cutsat] Assignment satisfying linear constraints
  [ring] Rings

[grind] Diagnostics
```
]

```lean
false
```
