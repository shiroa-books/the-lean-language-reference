#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.5. Constraint Propagation")

#metadata(none) <grind-propagation>

Constraint propagation works on the `True` and `False` buckets of the whiteboard. Whenever a term is added to one of those buckets, `grind` fires dozens of small _forward rules_ that derive further information from its logical consequences:

/ Boolean connectives: The truth tables of the Boolean connectives can be used to derive further true and false facts. For example:
  
  - If `A` is `True`, then `A ∨ B` becomes `True`.
  - If `A ∧ B` is `True`, then both `A` and `B` become `True`.
  - If `A ∧ B` is `False`, at least one of `A`, `B` becomes `False`.
/ Inductive Types: If terms formed by applications of two different constructors of the same inductive type (e.g. `none` and `some`) are placed in the same equivalence class, a contradiction is derived. If two terms formed by applications of the same constructor are placed in the same equivalence class, then their arguments are also made equal.
/ Projections: From `h : (x, y) = (x', y')` we derive `x = x'` and `y = y'`.
/ Casts: Any term `cast h a : β` is equated with `a : α` immediately (using heterogeneous equality).
/ Reduction: Definitional reduction is propagated, so `(a, b).1` is equated with `a`.

Below is a _representative slice_ of the propagators that demonstrates their overall style. Each follows the same skeleton.

+ It inspect the truth value of sub‑expressions.
+ If further facts can be derived, it either equates terms (connecting them on the metaphorical whiteboard) using (`pushEq`), or it indicates truth values using (`pushEqTrue` / `pushEqFalse`). These steps produce proof terms using internal helper lemmas such as `Grind.and_eq_of_eq_true_left`.
+ If a contradiction arises, the goal is closed using (`closeGoal`).

_Upward propagation_ derives facts about a term from facts about sub-terms, while _downward propagation_ derives facts about sub-terms from facts about a term.

```lean
/-- Propagate equalities *upwards* for conjunctions. -/
builtin_grind_propagator propagateAndUp ↑And := fun e => do
  let_expr And a b := e | return ()
  if (← isEqTrue a) then
    -- a = True  ⇒  (a ∧ b) = b
    pushEq e b <|
      mkApp3 (mkConst ``Grind.and_eq_of_eq_true_left)
        a b (← mkEqTrueProof a)
  else if (← isEqTrue b) then
    -- b = True  ⇒  (a ∧ b) = a
    pushEq e a <|
      mkApp3 (mkConst ``Grind.and_eq_of_eq_true_right)
        a b (← mkEqTrueProof b)
  else if (← isEqFalse a) then
    -- a = False  ⇒  (a ∧ b) = False
    pushEqFalse e <|
      mkApp3 (mkConst ``Grind.and_eq_of_eq_false_left)
        a b (← mkEqFalseProof a)
  else if (← isEqFalse b) then
    -- b = False  ⇒  (a ∧ b) = False
    pushEqFalse e <|
      mkApp3 (mkConst ``Grind.and_eq_of_eq_false_right)
        a b (← mkEqFalseProof b)

/--
Truth flows *down* when the whole `And` is proven `True`.
-/
builtin_grind_propagator propagateAndDown ↓And :=
  fun e => do
  if (← isEqTrue e) then
    let_expr And a b := e | return ()
    let h ← mkEqTrueProof e
    -- (a ∧ b) = True  ⇒  a = True
    pushEqTrue a <| mkApp3
      (mkConst ``Grind.eq_true_of_and_eq_true_left) a b h
    -- (a ∧ b) = True  ⇒  b = True
    pushEqTrue b <| mkApp3
      (mkConst ``Grind.eq_true_of_and_eq_true_right) a b h
```

Other frequently‑triggered propagators follow the same pattern:

#table(
  columns: 3,
  table.header([Propagator], [Handles], [Notes]),
  [`propagateOrUp` / `propagateOrDown`],
  [`A ∨ B`],
  [Uses the truth table for disjunction to derive further truth values],
  [`propagateNotUp` / `propagateNotDown`],
  [`¬ A`],
  [Ensures that `¬ A` and `A` have opposite truth values],
  [`propagateEqUp` / `propagateEqDown`],
  [`a = b`],
  [Bridges Booleans, detects constructor clash],
  [`propagateIte` / `propagateDIte`],
  [`ite` / `dite`],
  [Equates the term with the chosen branch once the condition's truth value is known],
  [`propagateEtaStruct`],
  [Values of structures tagged `[grind ext]`],
  [Generates η‑expansion `a = ⟨a.1, …⟩`],
)

Many specialized variants for `Bool` mirror these rules exactly (e.g. `propagateBoolAndUp`).

== Propagation‑Only Examples

These goals are closed *purely* by constraint propagation—no case splits, no theory solvers:

```lean
-- Boolean connective: a && !a is always false.
example (a : Bool) : (a && !a) = false := by
  grind

-- Conditional (ite):
-- once the condition is true, ite picks the 'then' branch.
example (c : Bool) (t e : Nat) (h : c = true) :
    (if c then t else e) = t := by
  grind

-- Negation propagates truth downwards.
example (a : Bool) (h : (!a) = true) : a = false := by
  grind
```

These snippets run instantly because the relevant propagators (`propagateBoolAndUp`, `propagateIte`, `propagateBoolNotDown`) fire as soon as the hypotheses are internalized. Setting the option `trace.grind.eqc` to `true` causes `grind` to print a line every time two equivalence classes merge, which is handy for seeing propagation in action.

The set of propagation rules is expanded and refined over time, so the InfoView will show increasingly rich `True` and `False` buckets. The full equivalence classes are displayed in _only when `grind` fails in verbose mode_, and only for the first subgoal that it could not close—use this output to inspect missing facts and understand why the subgoal remains open. Enable the `verbose` flag to display the equivalence classes.

Identifying Missing Facts

In this example, `grind` fails:

```lean
example :
    x = y ∧ y = z →
    w = x ∨ w = v →
    w = z := by
  grind +verbose
```

Because `grind` is used with the `verbose` flag, the resulting error message includes the identified equivalence classes along with the true and false propositions:

#lean-output("error")[
```text
`grind` failed
case grind
α : Sort u_1
x y z w v : α
left : x = y
right : y = z
h_1 : w = x ∨ w = v
h_2 : ¬w = z
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
    [prop] w = x ∨ w = v
    [prop] w = v
  [eqc] False propositions
    [prop] w = x
    [prop] w = z
  [eqc] Equivalence classes
    [eqc] {x, y, z}
    [eqc] {w, v}
```
]

Both `x = y` and `y = z` were discovered by constraint propagation from the `x = y ∧ y = z` premise. In this proof, `grind` performed a case split on `w = x ∨ w = v`. In the second branch, it could not place `w` and `z` in the same equivalence class.
