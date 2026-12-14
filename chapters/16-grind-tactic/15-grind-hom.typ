#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "16.15. Homomorphism Annotations")

#metadata(none) <grind-hom>

The `grind` tactic can be extended to a new domain by defining a mapping from the new domain to one for which there already exists a dedicated solver. This extension consists of a _homomorphism_: a structure-preserving translation from the new domain to the existing domain. In other words, `grind` can be made to reason about some new type `T` using an existing solver for `U` by defining a mapping `T.toU` from `T` to `U` that satisfies certain properties. Lean includes homomorphism rewrite rules for `Fin`, `BitVec`, `UInt8`–`UInt64`, `USize`, `Int8`–`Int64`, and `ISize` that rewrite them to #cross-link("/chapters/16-grind-tactic/09-cutsat.typ")[the `lia` solver's] domain. Additionally, the inequality relations and byte-index bounds of `String.Pos` are mapped, allowing `grind` to reason about string positions. Homomorphism rewriting is controlled by the `hom` flag to `grind`, and it is enabled by default.

To use the feature at all, the mapping should be injective with respect to equality. That is, given `x` and `y` of type `T`, it should be the case that `x = y` is logically equivalent to `x.toU = y.toU`. Adding the `grind hom` attribute to a suitable injectivity theorem activates the mapping feature.

To be useful, the mapping should translate operations of interest on `T` into operations in `U` that are supported by `grind`'s solvers. The `grind hom` attribute can be added to the following kinds of theorems:

- To translate `f` into `g`, it should be the case that `(f x y).toU = g x.toU y.toU`.
- Ordering relations can be translated by showing that `x ≤ y ↔ x.toU ≤ y.toU` and `x < y ↔ x.toU < y.toU`.
- Numeric literals can be translated by providing a theorem that translates them into a function into `U`. This is done by adding the `grind hom` attribute to a theorem of the form `(OfNat.ofNat n : T).toU = h n`.
- Conditionals can be translated by providing a theorem that shows that `(if p then x else y).toU = if p then x.toU else y.toU`.

As a last resort, fallback rules can be provided that are applied after other rules have failed to rewrite a term. These are typically used for rules that would otherwise overlap others.

Additional facts about the range of the mapping can be provided by tagging lemmas with `grind hom_pred`. This is typically used to restrict the range, such as by asserting that the target of `Fin.val` is less than the `Fin`'s bound. These lemmas are instantiated when the constants that they mention are used in terms that are not themselves rewritten by `grind hom` rules.

Homomorphism lemmas are applied prior to adding statements to the shared “whiteboard,” rather than repeatedly while the solvers run. This can be much more efficient. Because the mapping is injective, _disequality_ of terms in the new type implies disequality in the solver's domain, so `grind`'s strategy of negating statements to derive a contradiction can be applied directly even without having a bijection. Because they run only very early in the process, homomorphism lemmas are applied without a discharger. This means that they do not permit conditional rewrites that require further proving (though rewrites can still be made conditional on an instance-implicit hypothesis, and propositional hypotheses are permitted when they are fully determined by the left-hand side).

Homomorphism rules are declared using three attributes: `grind hom`, `grind hom fallback`, and `grind hom_pred`. These attributes respectively register homomorphism rules, fallback rules to be tried when the other `grind hom` rules don't apply, and facts about the range of the mapping.

Homomorphism Rules

The `hom` modifier marks a theorem as a homomorphism rule for `grind`.

Homomorphism rules translate terms from a source domain into a target domain that has a
dedicated solver. A collection of homomorphism rules encodes an algebra homomorphism
`h : A → B`: each rule states how `h` commutes with a source-domain operation, as in
`h (f x y) = g (h x) (h y)`. Example: injecting bitvector operations into integer
arithmetic using `BitVec.toNat`:

```
@[grind hom] theorem toNat_add (x y : BitVec w) :
    (x + y).toNat = (x.toNat + y.toNat) % 2^w
```

The rules must be unconditional equations (or `Iff`s). They are applied to fixpoint
outside the E-graph, and only the final result is internalized.

Fallback Homomorphism Rules

The `hom fallback` modifier marks a homomorphism rule that is tried only when no other
`[grind hom]` rule applies to the term. It is meant for rules whose left-hand side matches
every application of an injection, such as the bridge `x.toInt = x.toBitVec.toInt` between
the two images of `Int64`: as an ordinary rule it would take precedence over the direct
rules like `Int64.toInt_add`, since the rewriter applies the first matching rule.

Homomorphism Predicates

The `hom_pred` modifier marks a theorem as a homomorphism predicate for `grind`.

Homomorphism predicates are facts that `grind` instantiates eagerly for the terms it
internalizes. The conclusion of the theorem must contain an application `f a₁ … aₙ`
whose trailing arguments are exactly the theorem's explicit parameters; the head
symbol `f` becomes the trigger. Whenever `grind` internalizes a term with head `f`,
the theorem is instantiated with the term's trailing arguments, and the resulting
fact is asserted. Typical uses are range facts for injection functions, and
translations of relations into a target domain. Examples:

```
@[grind hom_pred] theorem BitVec.toNat_range (x : BitVec w) : x.toNat < 2^w
@[grind hom_pred] theorem UInt8.le_iff (a b : UInt8) : a ≤ b ↔ a.toBitVec ≤ b.toBitVec
```

The first theorem is triggered by terms of the form `BitVec.toNat x`, and the second
one by `a ≤ b` applications. `grind` uses the types of `a` and `b` to discard
irrelevant instantiations.

When debugging, homomorphism rewrites can be observed by setting `trace.grind.hom` or `trace.grind.hom.pred` to `true`.

```lean
false
```

```lean
false
```

Very Small Integers

Tiny numbers (that is, whole numbers from zero to three) can be represented using a four-constructor inductive type:

```lean
inductive Tiny where
  | zero
  | one
  | two
  | three
```

```lean
namespace Tiny
```

A few instances allow numeric literals to be used for `Tiny`:

```lean
instance : Zero Tiny where
  zero := .zero

instance : One Tiny where
  one := .one

instance : OfNat Tiny 2 where
  ofNat := .two

instance : OfNat Tiny 3 where
  ofNat := .three
```

They can be converted to and from `Nat`:

```lean
def toNat : Tiny → Nat
  | .zero => 0
  | .one => 1
  | .two => 2
  | .three => 3

def ofNat : (n : Nat) → n < 4 → Tiny
  | 0, _ => 0
  | 1, _ => 1
  | 2, _ => 2
  | 3, _ => 3
```

And they can be compared with each other:

```lean
instance : LE Tiny where
  le x y := x.toNat ≤ y.toNat

instance : LT Tiny where
  lt x y := x.toNat < y.toNat
```

`Tiny.toNat` is an injective mapping:

```lean
@[grind hom]
theorem eq_iff_toNat_eq (x y : Tiny) : x = y ↔ x.toNat = y.toNat := by
  cases x <;> cases y <;> simp [toNat]
```

Similarly, because the `LE Tiny` and `LT Tiny` instances are defined in terms of those for `Nat`, they are logically equivalent:

```lean
@[grind hom]
theorem le_iff_toNat_le (x y : Tiny) : x ≤ y ↔ x.toNat ≤ y.toNat := by
  rfl
@[grind hom]
theorem lt_iff_toNat_lt (x y : Tiny) : x < y ↔ x.toNat < y.toNat := by
  rfl
```

Whenever a `Tiny` number is converted to a `Nat`, the resulting number is less than four. Adding a `grind hom_pred` attribute to the proof causes `grind` to include this knowledge when `Tiny.toNat` is used in a term that is added to the “whiteboard” but not rewritten by a `grind hom` rule:

```lean
@[grind hom_pred]
theorem toNat_lt_4 (x : Tiny) : x.toNat < 4 := by
  cases x <;> simp [toNat]
```

A finite type like `Tiny` must decide the meaning of operations that go outside its bounds. In this case, `Tiny.succ` and the addition operator are defined such that they truncate; modular arithmetic would be another valid implementation.

```lean
def succ (x : Tiny) : Tiny :=
  match x with
  | .zero => .one
  | .one => .two
  | .two => .three
  | .three => .three

instance : Add Tiny where
  add
  | .zero, y => y
  | .one, y => y.succ
  | .two, y => y.succ.succ
  | .three, y => y.succ.succ.succ
```

Natural numbers do not exhibit truncating addition, so it seems natural to require that the result of the addition does not truncate prior to mapping it to natural number addition. However, this results in an error:

```lean
@[grind hom]
theorem toNat_add_lt_4_eq_add (x y : Tiny)
    (h : x.toNat + y.toNat < 4) :
    (x + y).toNat = x.toNat + y.toNat := by
  cases x <;> cases y <;> simp [toNat] at h <;> rfl
```

#lean-output("error")[
```text
invalid `[grind hom]` theorem, `toNat_add_lt_4_eq_add` is conditional: hypothesis
  x.toNat + y.toNat < 4
is not determined by the left-hand side and would have to be discharged when the rule is applied. Homomorphism rules must be unconditional; use E-matching attributes such as `[grind =]` or `[grind →]` for conditional theorems
```
]

This is because conditional rewrites are disallowed; the homomorphism feature is used too early in `grind` to support them.

Instead, addition of tiny numbers can be mapped to truncating addition of natural numbers:

```lean
@[grind hom]
theorem toNat_add_eq_add (x y : Tiny) :
    (x + y).toNat = min (x.toNat + y.toNat) 3 := by
  cases x <;> cases y <;> rfl
```

Given these definitions, we might expect the following example to succeed, but it does not:

```lean
example : (2 : Tiny) + (1 : Tiny) = (3 : Tiny) := by grind +verbose
```

Examining `grind`'s output, the problem is that it does not successfully register the contradiction that arises from the fact that `(2 : Tiny) + (1 : Tiny) = (3 : Tiny)` is negated. This is because the rewriting process does not rewrite literals like `2` (that is, `OfNat.ofNat (α := Tiny) 2`), which are left alone:

#lean-output("error")[
```text
`grind` failed
case grind.1
h : ¬2 + 1 = 3
h_1 : toNat 1 + toNat 2 ≤ 3
⊢ False
[grind] Goal diagnostics
  [facts] Asserted facts
  [eqc] True propositions
  [eqc] False propositions
  [eqc] Equivalence classes
  [cases] Case analyses
  [ematch] E-matching patterns
  [cutsat] Assignment satisfying linear constraints
  [assoc] Operator `min`

[grind] Diagnostics
```
]

Setting `trace.grind.hom` to `true` demonstrates the rewriting performed by the homomorphism lemmas, as well as the added `grind hom_pred` facts:

```lean
set_option trace.grind.hom true in
example : (2 : Tiny) + (1 : Tiny) = (3 : Tiny) := by grind
```

#lean-output("info")[
```text
[grind.hom] ¬2 + 1 = 3
    ===>
    ¬min (toNat 2 + toNat 1) 3 = toNat 3
[grind.hom.pred] toNat 1 < 4
[grind.hom.pred] toNat 2 < 4
[grind.hom.pred] toNat 3 < 4
```
]

This can be fixed by providing rules for each supported literal:

```lean
@[grind hom]
theorem toNat_zero_eq_zero : (0 : Tiny).toNat = 0 := by simp [toNat]
@[grind hom]
theorem toNat_one_eq_one : (1 : Tiny).toNat = 1 := by simp [toNat]
@[grind hom]
theorem toNat_two_eq_two : (2 : Tiny).toNat = 2 := by simp [toNat]
@[grind hom]
theorem toNat_three_eq_three : (3 : Tiny).toNat = 3 := by simp [toNat]
```

After this, the proof is successful, as is one that exercises the truncation behavior of addition:

```lean
example : (2 : Tiny) + (1 : Tiny) = (3 : Tiny) := by grind

example : (3 : Tiny) + (3 : Tiny) = (3 : Tiny) := by grind
```

Enabling `trace.grind.hom` reveals that the `grind hom_pred` rule no longer fires, because all subterms of type `Tiny` are now rewritten:

```lean
set_option trace.grind.hom true in
example : (2 : Tiny) + (1 : Tiny) = (3 : Tiny) := by grind
```

#lean-output("info")[
```text
[grind.hom] ¬2 + 1 = 3
    ===>
    ¬min 3 3 = 3
```
]

Difference Lists

Difference lists, in which lists are represented as functions, provide an associative append operator. Reasoning about them as lists using `grind hom` is very appealing; however, the default representation as a function doesn't have the right injectivity property:

```lean
namespace NotInj
def DList α := List α → List α
def DList.toList (xs : DList α) : List α := xs []

theorem DList.not_toList_inj :
    (∀ (α : Type) (xs ys : DList α), xs = ys ↔ xs.toList = ys.toList) →
    False := by
  intro h
  let l1 : DList Nat := fun xs => 1 :: 2 :: xs
  let l2 : DList Nat := fun _ => [1, 2]
  have : l1 ≠ l2 := by
    intro h
    have := congrFun h [3]
    simp [l1, l2] at this
  have toList_eq : l1.toList = l2.toList := rfl
  have := h Nat l1 l2 |>.mpr toList_eq
  contradiction

end NotInj
```

In other words, Lean's function type includes functions that aren't really difference lists. To use `grind hom` with difference lists, they need more structure to rule out these counterexamples:

```lean
@[ext]
structure DList α where
  appendTail : List α → List α
  wf : ∀ xs, appendTail xs = appendTail [] ++ xs

def DList.toList (xs : DList α) : List α :=
  xs.appendTail []
```

This additional well-formedness property rules out the invalid cases:

```lean
theorem DList.ext_toList (xs ys : DList α) (h : xs.toList = ys.toList) :
    xs = ys := by
  have : xs.appendTail = ys.appendTail := by
    funext zs
    rw [xs.wf, ys.wf]
    exact congrArg (· ++ zs) h
  cases xs; cases ys; simp_all

@[grind hom]
theorem DList.toList_inj (xs ys : DList α) :
    xs = ys ↔ xs.toList = ys.toList := by
  constructor
  . intro h; rw [h]
  . apply DList.ext_toList
```

The difference list operators can now be translated to list operators:

```lean
def DList.nil : DList α where
  appendTail xs := xs
  wf := by simp

@[grind hom]
theorem DList.nil_toList : (.nil : DList α).toList = [] := by
  simp_all [nil, toList]

def DList.cons (x : α) (xs : DList α) : DList α where
  appendTail ys := x :: xs.appendTail ys
  wf ys := by
    simp only [List.cons_append, List.cons.injEq, true_and]
    apply xs.wf

@[grind hom]
theorem DList.cons_toList :
    (DList.cons x xs).toList = x :: xs.toList := by
  simp [cons, toList]

instance : Append (DList α) where
  append xs ys := {
    appendTail := xs.appendTail ∘ ys.appendTail
    wf zs := by
      have := xs.wf
      have := ys.wf
      grind
  }

@[grind hom]
theorem DList.append_toList {xs ys : DList α} :
    (xs ++ ys).toList = xs.toList ++ ys.toList := by
  apply xs.wf
```

Now, `grind` can reason about properties of difference lists, as well as conversions between difference lists and ordinary lists:

```lean
variable (a b c : DList Nat)

example : (a ++ b) ++ c = a ++ (b ++ c) := by grind

example : a ++ .nil = a := by grind

example : .nil ++ a = a := by grind

example (h₁ : a.toList = [1,2]) (h₂ : b.toList = [3]) :
    (a ++ b).toList = [1,2,3] := by grind

example (h : a.toList = []) : a = .nil := by grind
```

Even more powerfully, additional `List` lemmas can be used explicitly to reason about difference lists:

```lean
example (h : a ++ b = a ++ c) : b = c := by
  grind [List.append_cancel_left]

example (h : a ++ c = b ++ c) : a = b := by
  grind [List.append_cancel_right]

example (h : a ++ b = .nil) : a = .nil := by
  grind [List.append_eq_nil_iff]
```

Times of Day

A time can be represented by hours and minutes:

```lean
structure Time where
  hour : Fin 24
  minute : Fin 60
```

```lean
namespace Time
```

Each time can be represented as the number of minutes since midnight. This representation is not unique, because more than a day's worth of minutes wrap around to a time in the next day.

```lean
def toMinutes (t : Time) : Nat :=
  t.hour.val * 60 + t.minute.val

def ofMinutes (n : Nat) : Time where
  hour := ⟨n / 60 % 24, by grind⟩
  minute := ⟨n % 60, by grind⟩
```

While it's not particularly sensible to add two points in time, it's perfectly reasonable to add minutes to a time, yielding a later time.

```lean
def addMinutes (t : Time) (n : Nat) : Time :=
  ofMinutes (t.toMinutes + n)
```

One time is less than another if it occurs earlier in the day.

```lean
instance : LT Time where
  lt a b := a.toMinutes < b.toMinutes
```

Using `grind hom`, these operators can be mapped directly to the natural numbers.

```lean
@[grind hom]
theorem eq_iff_toMinutes_eq (a b : Time) :
    a = b ↔ a.toMinutes = b.toMinutes := by
  constructor
  · intro h; rw [h]
  · obtain ⟨⟨h₁, _⟩, ⟨m₁, _⟩⟩ := a
    obtain ⟨⟨h₂, _⟩, ⟨m₂, _⟩⟩ := b
    simp only [toMinutes, mk.injEq, Fin.mk.injEq]
    grind

@[grind hom]
theorem lt_iff_toMinutes_lt (a b : Time) :
    a < b ↔ a.toMinutes < b.toMinutes := by
  rfl

@[grind hom]
theorem toMinutes_addMinutes (t : Time) (n : Nat) :
    (t.addMinutes n).toMinutes =
      (t.toMinutes + n) % 1440 := by
  have := t.hour.isLt
  have := t.minute.isLt
  simp only [addMinutes, ofMinutes, toMinutes]
  grind
```

However, there is no rule that relates facts about the fields of `Time` to minute counts. This leads to failures when using `grind` to reason about the fields:

```lean
example (a b : Time) (h : a.hour < b.hour) : a < b := by
  grind
```

One way around this is to use the defining equation of `toMinutes` as a `grind hom` rule. Using this rule causes _all_ applications of `toMinutes` to be rewritten in terms of the time's field values.

```lean
theorem toMinutes_eq (t : Time) :
    t.toMinutes = t.hour.val * 60 + t.minute.val := by
  rfl

attribute [local grind hom] toMinutes_eq in
example (a b : Time) (h : a.hour < b.hour) : a < b := by
  grind
```

Unfortunately, this rule is applied in situations where one of the more specific rules would have been better. It's a useful fallback, but it is not the best choice when the other rules could have been used. In particular, it takes precedence over `toMinutes_addMinutes`, which causes this proof to fail:

```lean
attribute [local grind hom] toMinutes_eq in
set_option trace.grind.hom true in
example (t : Time) (h : t.hour < 23) :
    t < t.addMinutes 60 := by
  grind
```

#lean-output("info")[
```text
[grind.hom.pred] ↑t.hour < 24
[grind.hom] t.hour < 23
    ===>
    ↑t.hour ≤ 22
[grind.hom.pred] ↑t.minute < 60
[grind.hom.pred] ↑(t.addMinutes 60).hour < 24
[grind.hom.pred] ↑(t.addMinutes 60).minute < 60
[grind.hom] t < t.addMinutes 60
    ===>
    60 * ↑t.hour + ↑t.minute + 1 ≤ 60 * ↑(t.addMinutes 60).hour + ↑(t.addMinutes 60).minute
```
]

The solution is to add `toMinutes_eq` as a fallback rule:

```lean
attribute [grind hom fallback] toMinutes_eq
```

```lean
set_option trace.grind.hom true in
example (t : Time) (h : t.hour < 23) :
    t < t.addMinutes 60 := by
  grind
```

#lean-output("info")[
```text
[grind.hom.pred] ↑t.hour < 24
[grind.hom] t.hour < 23
    ===>
    ↑t.hour ≤ 22
[grind.hom.pred] ↑t.minute < 60
[grind.hom] t < t.addMinutes 60
    ===>
    60 * ↑t.hour + ↑t.minute + 1 ≤ (60 * ↑t.hour + ↑t.minute + 60) % 1440
```
]

With the fallback in place, all of these proofs succeed:

```lean
example (t : Time) : t.addMinutes 1440 = t := by
  grind

example (t : Time) (m n : Nat) :
    (t.addMinutes m).addMinutes n =
      t.addMinutes (m + n) := by
  grind

example (t : Time) (h : t.hour = 23) (h' : t.minute = 59) :
    t.addMinutes 1 = ⟨0, 0⟩ := by
  grind
```
