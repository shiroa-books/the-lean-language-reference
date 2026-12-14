#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16. The  grind  tactic", is-chapter: true)

#metadata(none) <grind-tactic>

Tutorials

- Using `grind` for Ordered Maps

The `grind` tactic uses techniques inspired by modern SMT solvers to automatically construct proofs. It produces proofs by incrementally collecting sets of facts, deriving new facts from the existing ones using a set of cooperating techniques. Behind the scenes, all proofs are by contradiction, so there is no operational distinction between the expected conclusion and the premises; `grind` always attempts to derive a contradiction.

Picture a virtual whiteboard. Every time `grind` discovers a new equality, inequality, or Boolean literal it writes that fact on the board, merges equivalent terms into buckets, and invites each engine to read from—and add back to—the shared whiteboard. In particular, because all true propositions are equal to `True` and all false propositions are equal to `False`, `grind` tracks a set of known facts as part of tracking equivalence classes.

The cooperating engines are:

- congruence closure,
- constraint propagation,
- E‑matching,
- guided #cross-link("/chapters/16-grind-tactic/06-grind-split.typ")[case analysis], and
- a suite of satellite theory solvers, including both #cross-link("/chapters/16-grind-tactic/09-cutsat.typ")[linear integer arithmetic] and #cross-link("/chapters/16-grind-tactic/10-grind-ring.typ")[commutative rings].

Like other tactics, `grind` produces ordinary Lean proof terms for every fact it adds. Lean’s standard library is already annotated with `@[grind]` attributes, so common lemmas are discovered automatically.

`grind` is *not* designed for goals whose search space explodes combinatorially—think large‑`n` pigeonhole instances, graph‑coloring reductions, high‑order N‑queens boards, or a 200‑variable Sudoku encoded as Boolean constraints. Such encodings require thousands (or millions) of case‑splits that overwhelm `grind`’s branching search. For bit‑level or pure Boolean combinatorial problems, use `bv_decide`.  The `bv_decide` tactic calls a state‑of‑the‑art SAT solver (e.g. CaDiCaL or Kissat) and then returns a compact, machine‑checkable certificate. All heavy search happens outside Lean; the certificate is replayed and verified inside Lean, so trust is preserved (verification time scales with certificate size).

Congruence Closure

This proof succeeds instantly using congruence closure, which discovers sets of equal terms.

```lean
example (a b c : Nat) (h₁ : a = b) (h₂ : b = c) :
    a = c := by
  grind
```

Algebraic Reasoning

This proof uses `grind`'s commutative ring solver.

```lean
example [CommRing α] [NoNatZeroDivisors α] (a b c : α) :
    a + b + c = 3 →
    a ^ 2 + b ^ 2 + c ^ 2 = 5 →
    a ^ 3 + b ^ 3 + c ^ 3 = 7 →
    a ^ 4 + b ^ 4 = 9 - c ^ 4 := by
  grind
```

Finite-Field Reasoning

Arithmetic operations on `Fin` overflow, wrapping around to `0` when the result would be outside the bound. `grind` can use this fact to prove theorems such as this:

```lean
example (x y : Fin 11) :
    x ^ 2 * y = 1 →
    x * y ^ 2 = y →
    y * x = 1 := by
  grind
```

Linear Integer Arithmetic with Case Analysis

```lean
example (x y : Int) :
    27 ≤ 11 * x + 13 * y →
    11 * x + 13 * y ≤ 45 →
    -10 ≤ 7 * x - 9 * y →
    7 * x - 9 * y ≤ 4 →
    False := by
  grind
```
