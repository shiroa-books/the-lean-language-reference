#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "15.2. Rewrite Rules")

#metadata(none) <simp-rewrites>

The simplifier has three kinds of rewrite rules:

/ Declarations to unfold: The simplifier will only unfold reducible definitions by default. However, a rewrite rule can be added for any semireducible or irreducible definition that causes the simplifier to unfold it as well. When the simplifier is running in definitional mode (`dsimp` and its variants), definition unfolding only replaces the defined name with its value; otherwise, it also uses the equational lemmas produced by the equation compiler.
/ Equational lemmas: The simplifier can treat equality proofs as rewrite rules, in which case the left side of the equality will be replaced with the right. These equational lemmas may have any number of parameters. The simplifier instantiates parameters to make the left side of the equality match the goal, and it performs a proof search to instantiate any additional parameters.
/ Simplification procedures: The simplifier supports simplification procedures, known as _simprocs_, that use Lean metaprogramming to perform rewrites that can't be efficiently specified using equations. Lean includes simprocs for the most important operations on built-in types.

Due to propositional extensionality, equational lemmas can rewrite propositions to simpler, logically equivalent propositions. When the simplifier rewrites a proof goal to `True`, it automatically closes it. As a special case of equational lemmas, propositions other than equality can be tagged as rewrite rules They are preprocessed into rules that rewrite the proposition to `True`.

Rewriting Propositions

When asked to simplify an equality of pairs:

```
α β : Type
w y : α
x z : β
⊢ (w, x) = (y, z)
```

`simp` yields a conjunction of equalities:

```
α β : Type
w y : α
x z : β
⊢ w = y ∧ x = z
```

The default simp set contains `Prod.mk.injEq`, which shows the equivalence of the two statements:

```lean
Prod.mk.injEq.{u, v} {α : Type u} {β : Type v} (fst : α) (snd : β) :
  ∀ (fst_1 : α) (snd_1 : β),
    ((fst, snd) = (fst_1, snd_1)) = (fst = fst_1 ∧ snd = snd_1)
```

In addition to rewrite rules, `simp` has a number of built-in reduction rules, #cross-link("/chapters/15-the-simplifier/06-simp-config.typ")[controlled by the `config` parameter]. Even when the simp set is empty, `simp` can replace `let`-bound variables with their values, reduce `match` expressions whose discriminants are constructor applications, reduce structure projections applied to constructors, or apply lambdas to their arguments.
