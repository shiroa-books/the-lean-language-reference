#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "3.7. Formatted Output")

#metadata(none) <format-repr>

The `Repr` type class is used to provide a standard representation for data that can be parsed and evaluated to obtain an equivalent value. This is not a strict correctness criterion: for some types, especially those with embedded propositions, it is impossible to achieve. However, the output produced by a `Repr` instance should be as close as possible to something that can be parsed and evaluated.

In addition to being machine-readable, this representation should be convenient for humans to understand—in particular, lines should not be too long, and nested values should be indented. This is achieved through a two-step process:

+ The `Repr` instance produces an intermediate document of type `Std.Format`, which compactly represents a _set_ of strings that differ with respect to the placement of newlines and indentation.
+ A rendering process selects the “best” representative from the set, according to criteria such as a desired maximum line length.

In particular, `Std.Format` can be built compositionally, so `Repr` instances don't need to take the surrounding indentation context into account.

== Format <format>

A `Format`#footnote[The API described here is an adaptation of Wadler's () It has been modified to be efficient in a strict language and with support for additional features such as metadata tags.] is a compact representation of a set of strings. The most important `Format` operations are:

/ Strings: A `String` can be made into a `Format` using the `text` constructor. This constructor is registered as a #cross-link("/chapters/11-coercions.typ")[coercion] from `String` to `Format`, so it is often unnecessary to invoke it explicitly. `text str` represents the singleton set that contains only `str`. If the string contains newline characters (`'\n'`), then they are unconditionally inserted as newlines into the resulting output, regardless of groups. They are, however, indented according to the current indentation level.
/ Appending: Two `Format`s can be appended using the `++` operator from the `Append Format` instance.
/ Groups and Newlines: The constructor `line` represents the set that contains both `"\n" ++ indent` and `" "`, where `indent` is a string with enough spaces to indent the line correctly. Imperatively, it can be thought of as a newline that will be “flattened” to a space if there is sufficient room on the current line. Newlines occur in _groups_: the nearest enclosing application of the `group` operator determines which group the newline belongs to. By default, either all `line`s in a group represent `"\n"` or all represent `" "`; groups may also be configured to fill lines, in which case the minimal number of `line`s in the group represent `"\n"`. Uses of `line` that do not belong to a group always represent `"\n"`.
/ Indentation: When a newline is inserted, the output is also indented. `nest n` increases the indentation of a document by `n` spaces. This is not sufficient to represent all Lean syntax, which sometimes requires that columns align exactly. `align` is a document that ensures that the output string is at the current indentation level, inserting just spaces if possible, or a newline followed by spaces if needed.
/ Tagging: Lean's interactive features require the ability to associate output with the underlying values that they represent. This allows Lean development environments to present elaborated terms when hovering over terms proof states or error messages, for example. Documents can be _tagged_ with a `Nat` value `n` using `tag n`; these `Nat`s should be mapped to the underlying value in a side table.

Widths and Newlines

```lean
open Std Format
```

The helper `parenSeq` creates a parenthesized sequence, with grouping and indentation to make it responsive to different output widths.

```lean
def parenSeq (xs : List Format) : Format :=
  group <|
    nest 2 (text "(" ++ line ++ joinSep xs line) ++
    line ++
    ")"
```

This document represents a parenthesized sequence of numbers:

```lean
def lst : Format := parenSeq nums
where nums := [1, 2, 3, 4, 5].map (text s!"{·}")
```

Rendering it with the default line width of 120 characters places the entire sequence on one line:

```lean
#eval IO.println lst.pretty
```

#lean-output("info")[
```text
( 1 2 3 4 5 )
```
]

Because all the `line`s belong to the same `group`, they will either all be rendered as spaces or all be rendered as newlines. If only 9 characters are available, all of the `line`s in `lst` become newlines:

```lean
#eval IO.println (lst.pretty (width := 9))
```

#lean-output("info")[
```text
(
  1
  2
  3
  4
  5
)
```
]

This document contains three copies of `lst` in a further parenthesized sequence:

```lean
def lsts := parenSeq [lst, lst, lst]
```

At the default width, it remains on one line:

```lean
#eval IO.println lsts.pretty
```

#lean-output("info")[
```text
( ( 1 2 3 4 5 ) ( 1 2 3 4 5 ) ( 1 2 3 4 5 ) )
```
]

If only 20 characters are available, each occurrence of `lst` ends up on its own line. This is because converting the outer `group` to newlines is sufficient to keep the string within 20 columns:

```lean
#eval IO.println (lsts.pretty (width := 20))
```

#lean-output("info")[
```text
(
  ( 1 2 3 4 5 )
  ( 1 2 3 4 5 )
  ( 1 2 3 4 5 )
)
```
]

If only 10 characters are available, each number must be on its own line:

```lean
#eval IO.println (lsts.pretty (width := 10))
```

#lean-output("info")[
```text
(
  (
    1
    2
    3
    4
    5
  )
  (
    1
    2
    3
    4
    5
  )
  (
    1
    2
    3
    4
    5
  )
)
```
]

Grouping and Filling

```lean
open Std Format
```

The helper `parenSeq` creates a parenthesized sequence, with each element placed on a new line and indented:

```lean
def parenSeq (xs : List Format) : Format :=
  nest 2 (text "(" ++ line ++ joinSep xs line) ++
  line ++
  ")"
```

`nums` contains the numbers one through twenty, as a list of formats:

```lean
def nums : List Format :=
  Nat.fold 20 (init := []) fun i _ ys =>
    text s!"{20 - i}" :: ys
```

```lean
#eval nums
```

Because `parenSeq` does not introduce any groups, the resulting document is rendered on a single line:

```lean
#eval IO.println (pretty (parenSeq nums))
```

This can be fixed by grouping them. `grouped` does so with `group`, while `filled` does so with `fill`.

```lean
def grouped := group (parenSeq nums)
def filled := fill (parenSeq nums)
```

Both grouping operators cause uses of `line` to render as spaces. Given sufficient space, both render on a single line:

```lean
#eval IO.println (pretty grouped)
```

#lean-output("info")[
```text
( 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 )
```
]

```lean
#eval IO.println (pretty filled)
```

#lean-output("info")[
```text
( 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 )
```
]

However, difference become apparent when there is not sufficient space on a single line. Unless _all_ newlines in a `group` can be spaces, none can:

```lean
#eval IO.println (pretty (width := 30) grouped)
```

#lean-output("info")[
```text
(
  1
  2
  3
  4
  5
  6
  7
  8
  9
  10
  11
  12
  13
  14
  15
  16
  17
  18
  19
  20
)
```
]

Using `fill`, on the other hand, only inserts newlines as required to avoid being two wide:

```lean
#eval IO.println (pretty (width := 30) filled)
```

#lean-output("info")[
```text
( 1 2 3 4 5 6 7 8 9 10 11 12
  13 14 15 16 17 18 19 20 )
```
]

The behavior of `fill` can be seen clearly with longer sequences:

```lean
#eval IO.println <|
  pretty (width := 30) (fill (parenSeq (nums ++ nums ++ nums ++ nums)))
```

#lean-output("info")[
```text
( 1 2 3 4 5 6 7 8 9 10 11 12
  13 14 15 16 17 18 19 20 1 2
  3 4 5 6 7 8 9 10 11 12 13 14
  15 16 17 18 19 20 1 2 3 4 5
  6 7 8 9 10 11 12 13 14 15 16
  17 18 19 20 1 2 3 4 5 6 7 8
  9 10 11 12 13 14 15 16 17 18
  19 20 )
```
]

Newline Characters in Strings

Including a newline character in a string causes the rendering process to unconditionally insert a newline. These newlines do, however, respect the current indentation level.

The document `str` consists of an embedded string with two newlines:

```lean
open Std Format

def str : Format := text "abc\nxyz\n123"
```

Printing the string both with and without grouping results in the newlines being used:

```lean
#eval IO.println str.pretty
```

#lean-output("info")[
```text
abc
xyz
123
```
]

```lean
#eval IO.println (group str).pretty
```

#lean-output("info")[
```text
abc
xyz
123
```
]

Because the string does not terminate with a newline, the last line of the first string is on the same line as the first line of the second string:

```lean
#eval IO.println (str ++ str).pretty
```

#lean-output("info")[
```text
abc
xyz
123abc
xyz
123
```
]

Increasing the indentation level, however, causes all three lines of the string to begin at the same column:

```lean
#eval IO.println (text "It is:" ++ indentD str).pretty
```

#lean-output("info")[
```text
It is:
  abc
  xyz
  123
```
]

```lean
#eval IO.println (nest 8 <| text "It is:" ++ align true ++ str).pretty
```

#lean-output("info")[
```text
It is:  abc
        xyz
        123
```
]

=== Documents <format-api>

A representation of a set of strings, in which the placement of newlines and indentation differ.

Given a specific line width, specified in columns, the string that uses the fewest lines can be
selected.

The pretty-printing algorithm is based on Wadler's paper
#link("https://homepages.inf.ed.ac.uk/wadler/papers/prettier/prettier.pdf")[_A Prettier Printer_].

```lean
Std.Format.nil : Std.Format
```

```lean
Std.Format.line : Std.Format
```

```lean
Std.Format.align (force : Bool) : Std.Format
```

```lean
Std.Format.text : String → Std.Format
```

```lean
Std.Format.nest (indent : Int) (f : Std.Format) : Std.Format
```

```lean
Std.Format.append : Std.Format → Std.Format → Std.Format
```

```lean
Std.Format.group :
  Std.Format →
    (behavior :
        optParam Std.Format.FlattenBehavior
          Std.Format.FlattenBehavior.allOrNone) →
      Std.Format
```

```lean
Std.Format.tag : Nat → Std.Format → Std.Format
```

Determines how groups should have linebreaks inserted when the text would overfill its remaining
space.

- `allOrNone` will make a linebreak on every `Format.line` in the group or none of them.

  ```lean
  [1,
   2,
   3]
  ```
- `fill` will only make linebreaks on as few `Format.line`s as possible:

  ```lean
  [1, 2,
   3]
  ```

```lean
Std.Format.FlattenBehavior.allOrNone :
  Std.Format.FlattenBehavior
```

```lean
Std.Format.FlattenBehavior.fill : Std.Format.FlattenBehavior
```

Creates a group in which as few `Format.line`s as possible are rendered as newlines.

This is an alias for `Format.group`, with `FlattenBehavior` set to `fill`.

=== Empty Documents <format-empty>

The empty string does not have a single unique representative in `Std.Format`. All of the following represent the empty string:

- `.nil`
- `.text ""`
- `.text "" ++ .nil`
- `.nil ++ .text ""`

Use `Std.Format.isEmpty` to check whether a document contains zero characters, and `Std.Format.isNil` to specifically check whether it is the constructor `Std.Format.nil`.

Checks whether the given format contains no characters.

Checks whether a `Format` is the constructor `Format.nil`.

This does not check whether the resulting rendered strings are always empty. To do that, use
`Format.isEmpty`.

=== Sequences <format-join>

The operators in this section are useful when there is some kind of repeated content, such as the elements of a list. This is typically done by including `line` in their separator parameters, using a #link(<format-brackets>)[bracketing operator]

Concatenates a list of `Format`s with `++`.

Intercalates the given list with the given `sep` format.

The list items are formatting using `ToFormat.format`.

Concatenates the given list after prepending `pre` to each element.

The list items are formatting using `ToFormat.format`.

Concatenates the given list after appending the given suffix to each element.

The list items are formatting using `ToFormat.format`.

=== Indentation <format-indent>

These operators make it easier to achieve a consistent indentation style on top of `Std.Format.nest`.

Increases the indentation level by the default amount.

The default indentation level, which is two spaces.

Insert a newline and then `f`, all nested by the default indent amount.

=== Brackets and Parentheses <format-brackets>

These operators make it easier to achieve a consistent parenthesization style.

Creates a format `l ++ f ++ r` with a flattening group, nesting the contents by the length of `l`.

The group's `FlattenBehavior` is `allOrNone`; for `fill` use `Std.Format.bracketFill`.

Creates the format `"[" ++ f ++ "]"` with a flattening group, nesting by one space.

`sbracket` is short for “square bracket”.

Creates the format `"(" ++ f ++ ")"` with a flattening group, nesting by one space.

Creates a format `l ++ f ++ r` with a flattening group, nesting the contents by the length of `l`.

The group's `FlattenBehavior` is `fill`; for `allOrNone` use `Std.Format.bracket`.

=== Rendering <format-render>

The `ToString Std.Format` instance invokes `Std.Format.pretty` with its default arguments.

There are two ways to render a document:

- Use `pretty` to construct a `String`. The entire string must be constructed up front before any can be sent to a user.
- Use `prettyM` to incrementally emit the `String`, using effects in some `Monad`. As soon as each line is rendered, it is emitted. This is suitable for streaming output.

Renders a `Format` to a string.

- `width`: the total width
- `indent`: the initial indentation to use for wrapped lines
  (subsequent wrapping may increase the indentation)
- `column`: begin the first line wrap `column` characters earlier than usual
  (this is useful when the output String will be printed starting at `column`)

The default width of the targeted output, which is 120 columns.

Renders a `Format` using effects in the monad `m`, using the methods of `MonadPrettyFormat`.

Each line is emitted as soon as it is rendered, rather than waiting for the entire document to be
rendered.

- `w`: the total width
- `indent`: the initial indentation to use for wrapped lines (subsequent wrapping may increase the
  indentation)

A monad that can be used to incrementally render `Format` objects.

```lean
Std.Format.MonadPrettyFormat.mk
```

Emits the string `s`.

Emits a newline followed by `indent` columns of indentation.

Gets the current column at which the next string will be emitted.

Starts a region tagged with `tag`.

Exits the scope of `count` opened tags.

=== The `ToFormat` Class

The `Std.ToFormat` class is used to provide a standard means to format a value, with no expectation that this formatting be valid Lean syntax. These instances are used in error messages and by some of the #link(<format-join>)[sequence concatenation operators].

Specifies a “user-facing” way to convert from the type `α` to a `Format` object. There is no
expectation that the resulting string is valid code.

The `Repr` class is similar, but the expectation is that instances produce valid Lean code.

```lean
Std.ToFormat.mk.{u}
```

Converts a value to a `Format` object, with no expectation that the resulting string is valid
code.

== `Repr` <repr>

A `Repr` instance describes how to represent a value as a `Std.Format`. Because they should emit valid Lean syntax, these instances need to take precedence into account. Inserting the maximal number of parentheses would work, but it makes it more difficult for humans to read the resulting output.

The standard way of turning values of some type into `Format`.

When rendered this `Format` should be as close as possible to something that can be parsed as the
input value.

```lean
Repr.mk.{u}
```

Turn a value of type `α` into a `Format` at a given precedence. The precedence value can be used
to avoid parentheses if they are not necessary.

Turns `a` into a `Format` using its `Repr` instance. The precedence level is initially set to 0.

Turns `a` into a `String` using its `Repr` instance, rendering the `Format` at the default width of
120 columns.

The precedence level is initially set to 0.

Maximal Parentheses

The type `NatOrInt` can contain a `Nat` or an `Int`:

```lean
inductive NatOrInt where
  | nat : Nat → NatOrInt
  | int : Int → NatOrInt
```

This `Repr NatOrInt` instance ensures that the output is valid Lean syntax by inserting many parentheses:

```lean
instance : Repr NatOrInt where
  reprPrec x _ :=
    .nestD <| .group <|
      match x with
      | .nat n =>
          .text "(" ++ "NatOrInt.nat" ++ .line ++ "(" ++ repr n ++ "))"
      | .int i =>
          .text "(" ++ "NatOrInt.int" ++ .line ++ "(" ++ repr i ++ "))"
```

Whether it contains a `Nat`, a non-negative `Int`, or a negative `Int`, the result can be parsed:

```lean
open NatOrInt in
#eval do
  IO.println <| repr <| nat 3
  IO.println <| repr <| int 5
  IO.println <| repr <| int (-5)
```

#lean-output("info")[
```text
(NatOrInt.nat (3))
(NatOrInt.int (5))
(NatOrInt.int (-5))
```
]

However, `(NatOrInt.nat (3))` is not particularly idiomatic Lean, and redundant parentheses can make it difficult to read large expressions.

The method `Repr.reprPrec` has the following signature:

```lean
Repr.reprPrec.{u} {α : Type u} [Repr α] : α → Nat → Std.Format
```

The first explicit parameter is the value to be represented, while the second is the precedence of the context in which it occurs. This precedence can be used to decide whether to insert parentheses: if the precedence of the syntax being produced by the instance is greater than that of its context, parentheses are necessary.

=== How To Write a `Repr` Instance <repr-instance-howto>

Lean can produce an appropriate `Repr` instance for most types automatically using #cross-link("/chapters/10-type-classes/04-deriving-instances.typ")[instance deriving]. In some cases, however, it's necessary to write an instance by hand:

- Some libraries provide functions as the primary instance to a type, rather than its constructors; in these cases, the `Repr` instance should represent a call to these functions. For example, `Std.HashSet.ofList` is used in the `Repr (HashSet α)` instance.
- Some inductive types include well-formedness proofs. Because programs can't inspect proofs, they cannot be rendered directly. This is a common reason why a type would have an interface other than its constructors.
- Types with special syntax, such as `List`, should use this syntax in their `Repr` instances.
- The derived `Repr` instance for structures uses structure instance notation. A hand-written instance can use the constructor's name explicitly or use anonymous constructor syntax.

When writing a custom `Repr` instance, please follow these conventions:

/ Precedence: Check precedence, adding parentheses as needed, and pass the correct precedence to the `reprPrec` instances of embedded data. Each instance is responsible for surrounding itself in parentheses if needed; instances should generally not parenthesize recursive calls to `reprPrec`.
  
  Function application has the maximum precedence, `max_prec`. The helpers `Repr.addAppParen` and `reprArg` respectively insert parentheses around applications when needed and pass the appropriate precedence to function arguments.
/ Fully-Qualified Names: A `Repr` instance does have access to the set of open namespaces in a given position. All names of constants in the environment should be fully qualified to remove ambiguity.
/ Default Nesting: Nested data should be indented using `nestD` to ensure consistent indentation across instances.
/ Grouping and Line Breaks: The output of every `Repr` instance that includes line breaks should be surrounded in a `group`. Furthermore, if the resulting code contains notional expressions that are nested, a `group` should be inserted around each nested level. Line breaks should usually be inserted in the following positions:
  
  - Between a constructor and each of its arguments
  - After `:=`
  - After `,`
  - Between the opening and closing braces of structure instance notation and its contents
  - After, but not before, an infix operator
/ Parentheses and Brackets: Parentheses and brackets should be inserted using `Std.Format.bracket` or its specializations `Std.Format.paren` for parentheses and `Std.Format.sbracket` for square brackets. These operators align the contents of the parenthesized or bracketed expression in the same way that Lean's do. Trailing parentheses and brackets should not be placed on their own line, but rather stay with their contents.

Adds parentheses to `f` if the precedence `prec` from the context is at least that of function
application.

Together with `reprArg`, this can be used to correctly parenthesize function application
syntax.

Turns `a` into a `Format` using its `Repr` instance, with the precedence level set to that of
function application.

Together with `Repr.addAppParen`, this can be used to correctly parenthesize function application
syntax.

Inductive Types with Constructors

The inductive type `N.NatOrInt` can contain a `Nat` or an `Int`:

```lean
namespace N

inductive NatOrInt where
  | nat : Nat → NatOrInt
  | int : Int → NatOrInt
```

The `Repr NatOrInt` instance adheres to the conventions:

- The right-hand side is a function application, so it uses `Repr.addAppParen` to add parentheses if necessary.
- Parentheses are wrapped around the entire body with no additional `line`s.
- The entire function application is grouped, and it is nested the default amount.
- The function is separated from its parameters by a use of `line`; this newline will usually be a space because the `Repr Nat` and `Repr Int` instances are unlikely to produce long output.
- Recursive calls to `reprPrec` pass `max_prec` because they are in function parameter positions, and function application has the highest precedence.

```lean
instance : Repr NatOrInt where
  reprPrec
    | .nat n =>
      Repr.addAppParen <|
        .group <| .nestD <|
          "N.NatOrInt.nat" ++ .line ++ reprPrec n max_prec
    | .int i =>
      Repr.addAppParen <|
        .group <| .nestD <|
          "N.NatOrInt.int" ++ .line ++ reprPrec i max_prec
```

```lean
#eval IO.println (repr (NatOrInt.nat 5))
```

#lean-output("info")[
```text
N.NatOrInt.nat 5
```
]

```lean
#eval IO.println (repr (NatOrInt.int 5))
```

#lean-output("info")[
```text
N.NatOrInt.int 5
```
]

```lean
#eval IO.println (repr (NatOrInt.int (-5)))
```

#lean-output("info")[
```text
N.NatOrInt.int (-5)
```
]

```lean
#eval IO.println (repr (some (NatOrInt.int (-5))))
```

#lean-output("info")[
```text
some (N.NatOrInt.int (-5))
```
]

```lean
#eval IO.println (repr <| (List.range 10).map (NatOrInt.nat))
```

#lean-output("info")[
```text
[N.NatOrInt.nat 0,
 N.NatOrInt.nat 1,
 N.NatOrInt.nat 2,
 N.NatOrInt.nat 3,
 N.NatOrInt.nat 4,
 N.NatOrInt.nat 5,
 N.NatOrInt.nat 6,
 N.NatOrInt.nat 7,
 N.NatOrInt.nat 8,
 N.NatOrInt.nat 9]
```
]

```lean
#eval IO.println <|
  Std.Format.pretty (width := 3) <|
    repr <| (List.range 10).map NatOrInt.nat
```

#lean-output("info")[
```text
[N.NatOrInt.nat
   0,
 N.NatOrInt.nat
   1,
 N.NatOrInt.nat
   2,
 N.NatOrInt.nat
   3,
 N.NatOrInt.nat
   4,
 N.NatOrInt.nat
   5,
 N.NatOrInt.nat
   6,
 N.NatOrInt.nat
   7,
 N.NatOrInt.nat
   8,
 N.NatOrInt.nat
   9]
```
]

Infix Syntax

This example demonstrates the use of precedences to encode a left-associative pretty printer. The type `AddExpr` represents expressions with constants and addition:

```lean
inductive AddExpr where
  | nat : Nat → AddExpr
  | add : AddExpr → AddExpr → AddExpr
```

The `OfNat` and `Add` instances provide a more convenient syntax for `AddExpr`:

```lean
instance : OfNat AddExpr n where
  ofNat := .nat n

instance : Add AddExpr where
  add := .add
```

The `Repr AddExpr` instance should insert only the necessary parentheses. Lean's addition operator is left-associative, with precedence 65, so the recursive call to the left uses precedence 64 and the operator itself is parenthesized if the current context has precedence greater than or equal to 65:

```lean
protected def AddExpr.reprPrec : AddExpr → Nat → Std.Format
  | .nat n, p  =>
    Repr.reprPrec n p
  | .add e1 e2, p =>
    let out : Std.Format :=
      .nestD <| .group <|
        AddExpr.reprPrec e1 64 ++ " " ++ "+" ++ .line ++
        AddExpr.reprPrec e2 65
    if p ≥ 65 then out.paren else out

instance : Repr AddExpr := ⟨AddExpr.reprPrec⟩
```

Regardless of the input's parenthesization, this instance inserts only the necessary parentheses:

```lean
#eval IO.println (repr (((2 + 3) + 4) : AddExpr))
```

#lean-output("info")[
```text
2 + 3 + 4
```
]

```lean
#eval IO.println (repr ((2 + 3 + 4) : AddExpr))
```

#lean-output("info")[
```text
2 + 3 + 4
```
]

```lean
#eval IO.println (repr ((2 + (3 + 4)) : AddExpr))
```

#lean-output("info")[
```text
2 + (3 + 4)
```
]

```lean
#eval IO.println (repr ([2 + (3 + 4), (2 + 3) + 4] : List AddExpr))
```

#lean-output("info")[
```text
[2 + (3 + 4), 2 + 3 + 4]
```
]

The uses of `group`, `nestD`, and `line` in the implementation lead to the expected newlines and indentation in a narrow context:

```lean
#eval ([2 + (3 + 4), (2 + 3) + 4] : List AddExpr)
  |> repr
  |>.pretty (width := 0)
  |> IO.println
```

#lean-output("info")[
```text
[2 +
   (3 +
      4),
 2 +
     3 +
   4]
```
]

=== Atomic Types <repratom>

When the elements of a list are sufficiently small, it can be both difficult to read and wasteful of space to render the list with one element per line. To improve readability, `List` has two `Repr` instances: one that uses `Std.Format.bracket` for its contents, and one that uses `Std.Format.bracketFill`. The latter is defined after the former and is thus selected when possible; however, it requires an instance of the empty type class `ReprAtom`.

If the `Repr` instance for a type never generates spaces or newlines, then it should have a `ReprAtom` instance. Lean has `ReprAtom` instances for types such as `String`, `UInt8`, `Nat`, `Char`, and `Bool`.

Auxiliary class for marking types that should be considered atomic by `Repr` methods.
We use it at `Repr (List α)` to decide whether `bracketFill` should be used or not.

```lean
ReprAtom.mk.{u}
```

Atomic Types and `Repr`

All constructors of the inductive type `ABC` are without parameters:

```lean
inductive ABC where
  | a
  | b
  | c
deriving Repr
```

The derived `Repr ABC` instance is used to display lists:

```lean
def abc : List ABC := [.a, .b, .c]

def abcs : List ABC := abc ++ abc ++ abc

#eval IO.println ((repr abcs).pretty (width := 14))
```

Because of the narrow width, line breaks are inserted:

#lean-output("info")[
```text
[ABC.a,
 ABC.b,
 ABC.c,
 ABC.a,
 ABC.b,
 ABC.c,
 ABC.a,
 ABC.b,
 ABC.c]
```
]

However, converting the list to a `List Nat` leads to a differently-formatted result.

```lean
def ABC.toNat : ABC → Nat
  | .a => 0
  | .b => 1
  | .c => 2

#eval IO.print ((repr (abcs.map ABC.toNat)).pretty (width := 14))
```

There are far fewer line breaks:

#lean-output("info")[
```text
[0, 1, 2, 0,
 1, 2, 0, 1,
 2]
```
]

This is because of the existence of a `ReprAtom Nat` instance. Adding one for `ABC` leads to similar behavior:

```lean
instance : ReprAtom ABC := ⟨⟩

#eval IO.println ((repr abcs).pretty (width := 14))
```

#lean-output("info")[
```text
[ABC.a, ABC.b,
 ABC.c, ABC.a,
 ABC.b, ABC.c,
 ABC.a, ABC.b,
 ABC.c]
```
]
