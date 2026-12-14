#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "25.4. Defining New Syntax")

#metadata(none) <syntax-ext>

Lean's uniform representation of syntax is very general and flexible. This means that extensions to Lean's parser do not require extensions to the representation of parsed syntax.

== Syntax Model <syntax-data>

Lean's parser produces a concrete syntax tree, of type `Lean.Syntax`. `Lean.Syntax` is an inductive type that represents all of Lean's syntax, including commands, terms, tactics, and any custom extensions. All of these are represented by a few basic building blocks:

/ Atoms: Atoms are the fundamental terminals of the grammar, including literals (such as those for characters and numbers), parentheses, operators, and keywords.
/ Identifiers: Identifiers represent names, such as `x`, `Nat`, or `Nat.add`. Identifier syntax includes a list of pre-resolved names that the identifier might refer to.
/ Nodes: Nodes represent the parsing of nonterminals. Nodes contain a _syntax kind_, which identifies the syntax rule that the node results from, along with an array of child `Syntax` values.
/ Missing Syntax: When the parser encounters an error, it returns a partial result, so Lean can provide some feedback about partially-written programs or programs that contain mistakes. Partial results contain one or more instances of missing syntax.

Atoms and identifiers are collectively referred to as _tokens_.

Lean syntax trees.

Syntax trees are used pervasively throughout Lean: they are produced by the parser, transformed by
the macro expander, and elaborated. They are also produced by the delaborator and presented to
users.

```lean
Lean.Syntax.missing : Lean.Syntax
```

```lean
Lean.Syntax.node (info : Lean.SourceInfo)
  (kind : Lean.SyntaxNodeKind) (args : Array Lean.Syntax) :
  Lean.Syntax
```

```lean
Lean.Syntax.atom (info : Lean.SourceInfo) (val : String) :
  Lean.Syntax
```

```lean
Lean.Syntax.ident (info : Lean.SourceInfo)
  (rawVal : Substring.Raw) (val : Lean.Name)
  (preresolved : List Lean.Syntax.Preresolved) : Lean.Syntax
```

A possible binding of an identifier in the context in which it was quoted.

Identifiers in quotations may refer to either global declarations or to namespaces that are in scope
at the site of the quotation. These are saved in the `Syntax.ident` constructor and are part of the
implementation of hygienic macros.

```lean
Lean.Syntax.Preresolved.namespace (ns : Lean.Name) :
  Lean.Syntax.Preresolved
```

```lean
Lean.Syntax.Preresolved.decl (n : Lean.Name)
  (fields : List String) : Lean.Syntax.Preresolved
```

== Syntax Node Kinds

Syntax node kinds typically identify the parser that produced the node. This is one place where the names given to operators or notations (or their automatically-generated internal names) occur. While only nodes contain a field that identifies their kind, identifiers have the kind `identKind` by convention, while atoms have their internal string as their kind by convention. Lean's parser wraps each keyword atom `KW` in a singleton node whose kind is #raw("`token.KW"). The kind of a syntax value can be extracted using `Syntax.getKind`.

Specifies the interpretation of a `Syntax.node` value. An abbreviation for `Name`.

Node kinds may be any name, and do not need to refer to declarations in the environment.
Conventionally, however, a node's kind corresponds to the `Parser` or `ParserDesc` declaration that
produces it. There are also a number of built-in node kinds that are used by the parsing
infrastructure, such as `nullKind` and `choiceKind`; these do not correspond to parser declarations.

Checks whether syntax has the given kind or pseudo-kind.

“Pseudo-kinds” are kinds that are assigned by convention to non-`Syntax.node` values:
`identKind` for `Syntax.ident`, #raw("`missing") for `Syntax.missing`, and the atom's string literal
for atoms.

Gets the kind of a `Syntax.node` value, or the pseudo-kind of any other `Syntax` value.

“Pseudo-kinds” are kinds that are assigned by convention to non-`Syntax.node` values:
`identKind` for `Syntax.ident`, #raw("`missing") for `Syntax.missing`, and the atom's string literal
for atoms.

Changes the kind at the root of a `Syntax.node` to `k`.

Returns all other `Syntax` values unchanged.

== Token and Literal Kinds

A number of named kinds are associated with the basic tokens produced by the parser. Typically, single-token syntax productions consist of a `node` that contains a single `atom`; the kind saved in the node allows the value to be recognized. Atoms for literals are not interpreted by the parser: string atoms include their leading and trailing double-quote characters along with any escape sequences contained within, and hexadecimal numerals are saved as a string that begins with `"0x"`. #link(<typed-syntax-helpers>)[Helpers] such as `Lean.TSyntax.getString` are provided to perform this decoding on demand.

The pseudo-kind assigned to identifiers: #raw("`ident").

The name #raw("`ident") is not actually used as a kind for `Syntax.node` values. It is used by
convention as the kind of `Syntax.ident` values.

#raw("`str") is the node kind of string literals like `"foo"`.

#raw("`interpolatedStrKind") is the node kind of an interpolated string literal like `"value = {x}"`
in `s!"value = {x}"`.

#raw("`interpolatedStrLitKind") is the node kind of interpolated string literal
fragments like `"value = {` and `}"` in `s!"value = {x}"`.

#raw("`char") is the node kind of character literals like `'A'`.

#raw("`num") is the node kind of number literals like `42` and `0xa1`

#raw("`scientific") is the node kind of floating point literals like `1.23e-3`.

#raw("`name") is the node kind of name literals like #raw("`foo").

#raw("`fieldIdx") is the node kind of projection indices like the `2` in `x.2`.

== Internal Kinds

The #raw("`group") kind is used for nodes that result from `Lean.Parser.group`. This avoids confusion
with the null kind when used inside `optional`.

#raw("`null") is the “fallback” kind, used when no other kind applies. Null nodes result from
repetition operators, and empty null nodes represent the failure of an optional parse.

The null kind is used for raw list parsers like `many`.

The #raw("`choice") kind is used to represent ambiguous parse results.

The parser prioritizes longer matches over shorter ones, but there is not always a unique longest
match. All the parse results are saved, and the determination of which to use is deferred
until typing information is available.

#raw("`hygieneInfo") is the node kind of the `Lean.Parser.hygieneInfo` parser, which produces an
“invisible token” that captures the hygiene information at the current point without parsing
anything.

They can be used to generate identifiers (with `Lean.HygieneInfo.mkIdent`) as if they were
introduced in a macro's input, rather than by its implementation.

== Source Positions <source-info>

Atoms, identifiers, and nodes optionally contain source information that tracks their correspondence with the original file. The parser saves source information for all tokens, but not for nodes; position information for parsed nodes is reconstructed from their first and last tokens. Not all `Syntax` data results from the parser: it may be the result of macro expansion, in which case it typically contains a mix of generated and parsed syntax, or it may be the result of delaborating an internal term to display it to a user. In these use cases, nodes may themselves contain source information.

Source information comes in two varieties:

/ Original: Original source information comes from the parser. In addition to the original source location, it also contains leading and trailing whitespace that was skipped by the parser, which allows the original string to be reconstructed. This whitespace is saved as offsets into the string representation of the original source code (that is, as `Substring`) to avoid having to allocate copies of substrings.
/ Synthetic: Synthetic source information comes from metaprograms (including macros) or from Lean's internals. Because there is no original string to be reconstructed, it does not save leading and trailing whitespace. Synthetic source positions are used to provide accurate feedback even when terms have been automatically transformed, as well as to track the correspondence between elaborated expressions and their presentation in Lean's output. A synthetic position may be marked _canonical_, in which case some operations that would ordinarily ignore synthetic positions will treat it as if it were not.

Source information that relates syntax to the context that it came from.

The primary purpose of `SourceInfo` is to relate the output of the parser and the macro expander to
the original source file. When produced by the parser, `Syntax.node` does not carry source info; the
parser associates it only with atoms and identifiers. If a `Syntax.node` is introduced by a
quotation, then it has synthetic source info that both associates it with an original reference
position and indicates that the original atoms in it may not originate from the Lean file under
elaboration.

Source info is also used to relate Lean's output to the internal data that it represents; this is
the basis for many interactive features. When used this way, it can occur on `Syntax.node` as well.

```lean
Lean.SourceInfo.original (leading : Substring.Raw)
  (pos : String.Pos.Raw) (trailing : Substring.Raw)
  (endPos : String.Pos.Raw) : Lean.SourceInfo
```

```lean
Lean.SourceInfo.synthetic (pos endPos : String.Pos.Raw)
  (canonical : Bool := false) : Lean.SourceInfo
```

```lean
Lean.SourceInfo.none : Lean.SourceInfo
```

== Inspecting Syntax

There are three primary ways to inspect `Syntax` values:

/ The `Repr` Instance: The `Repr Syntax` instance produces a very detailed representation of syntax in terms of the constructors of the `Syntax` type.
/ The `ToString` Instance: The `ToString Syntax` instance produces a compact view, representing certain syntax kinds with particular conventions that can make it easier to read at a glance. This instance suppresses source position information.
/ The Pretty Printer: Lean's pretty printer attempts to render the syntax as it would look in a source file, but fails if the nesting structure of the syntax doesn't match the expected shape.

Representing Syntax as Constructors

The `Repr` instance's representation of syntax can be inspected by quoting it in the context of `#eval`, which can run actions in the command elaboration monad `CommandElabM`. To reduce the size of the example output, the helper `removeSourceInfo` is used to remove source information prior to display.

```lean
partial def removeSourceInfo : Syntax → Syntax
  | .atom _ str => .atom .none str
  | .ident _ str x pre => .ident .none str x pre
  | .node _ k children => .node .none k (children.map removeSourceInfo)
  | .missing => .missing
```

```lean
#eval do
  let stx ← `(2 + $(⟨.missing⟩))
  logInfo (repr (removeSourceInfo stx.raw))
```

#lean-output("info")[
```text
Lean.Syntax.node
  (Lean.SourceInfo.none)
  `«term_+_»
  #[Lean.Syntax.node (Lean.SourceInfo.none) `num #[Lean.Syntax.atom (Lean.SourceInfo.none) "2"],
    Lean.Syntax.atom (Lean.SourceInfo.none) "+", Lean.Syntax.missing]
```
]

In the second example, macro scopes inserted by quotation are visible on the call to `List.length`.

```lean
#eval do
  let stx ← `(List.length ["Rose", "Daffodil", "Lily"])
  logInfo (repr (removeSourceInfo stx.raw))
```

The contents of the pre-resolved identifier `List.length` are visible here:

#lean-output("info")[
```text
Lean.Syntax.node
  (Lean.SourceInfo.none)
  `Lean.Parser.Term.app
  #[Lean.Syntax.ident
      (Lean.SourceInfo.none)
      "List.length".toRawSubstring
      (Lean.Name.mkNum (Lean.Name.mkStr (Lean.Name.mkStr (Lean.Name.mkNum `List.length.«_@».Manual.NotationsMacros.SyntaxDef 1704743902) "_hygCtx") "_hyg") 2)
      [Lean.Syntax.Preresolved.decl `List.length []],
    Lean.Syntax.node
      (Lean.SourceInfo.none)
      `null
      #[Lean.Syntax.node
          (Lean.SourceInfo.none)
          `«term[_]»
          #[Lean.Syntax.atom (Lean.SourceInfo.none) "[",
            Lean.Syntax.node
              (Lean.SourceInfo.none)
              `null
              #[Lean.Syntax.node (Lean.SourceInfo.none) `str #[Lean.Syntax.atom (Lean.SourceInfo.none) "\"Rose\""],
                Lean.Syntax.atom (Lean.SourceInfo.none) ",",
                Lean.Syntax.node (Lean.SourceInfo.none) `str #[Lean.Syntax.atom (Lean.SourceInfo.none) "\"Daffodil\""],
                Lean.Syntax.atom (Lean.SourceInfo.none) ",",
                Lean.Syntax.node (Lean.SourceInfo.none) `str #[Lean.Syntax.atom (Lean.SourceInfo.none) "\"Lily\""]],
            Lean.Syntax.atom (Lean.SourceInfo.none) "]"]]]
```
]

The `ToString` instance represents the constructors of `Syntax` as follows:

- The `ident` constructor is represented as the underlying name. Source information and pre-resolved names are not shown.
- The `atom` constructor is represented as a string.
- The `missing` constructor is represented by `<missing>`.
- The representation of the `node` constructor depends on the kind. If the kind is #raw("`null"), then the node is represented by its child nodes order in square brackets. Otherwise, the node is represented by its kind followed by its child nodes, both surrounded by parentheses.

Syntax as Strings

The string representation of syntax can be inspected by quoting it in the context of `#eval`, which can run actions in the command elaboration monad `CommandElabM`.

```lean
#eval do
  let stx ← `(2 + $(⟨.missing⟩))
  logInfo (toString stx)
```

#lean-output("info")[
```text
(«term_+_» (num "2") "+" <missing>)
```
]

In the second example, macro scopes inserted by quotation are visible on the call to `List.length`.

```lean
#eval do
  let stx ← `(List.length ["Rose", "Daffodil", "Lily"])
  logInfo (toString stx)
```

#lean-output("info")[
```text
(Term.app
 `List.length._@.Manual.NotationsMacros.SyntaxDef.3168789510._hygCtx._hyg.2
 [(«term[_]» "[" [(str "\"Rose\"") "," (str "\"Daffodil\"") "," (str "\"Lily\"")] "]")])
```
]

Pretty printing syntax is typically most useful when including it in a message to a user. Normally, Lean automatically invokes the pretty printer when necessary. However, `ppTerm` can be explicitly invoked if needed.

Pretty-Printed Syntax

The string representation of syntax can be inspected by quoting it in the context of `#eval`, which can run actions in the command elaboration monad `CommandElabM`. Because new syntax declarations also equip the pretty printer with instructions for displaying them, the pretty printer requires a configuration object. This context can be constructed with a helper:

```lean
def getPPContext : CommandElabM PPContext := do
  return {
    env := (← getEnv),
    opts := (← getOptions),
    currNamespace := (← getCurrNamespace),
    openDecls := (← getOpenDecls)
  }
```

```lean
#eval show CommandElabM Unit from do
  let stx ← `(2 + 5)
  let fmt ← ppTerm (← getPPContext) stx
  logInfo fmt
```

#lean-output("info")[
```text
2 + 5
```
]

In the second example, the macro scopes inserted on `List.length` by quotation cause it to be displayed with a dagger (`✝`).

```lean
#eval do
  let stx ← `(List.length ["Rose", "Daffodil", "Lily"])
  let fmt ← ppTerm (← getPPContext) stx
  logInfo fmt
```

#lean-output("info")[
```text
List.length✝ ["Rose", "Daffodil", "Lily"]
```
]

Pretty printing wraps lines and inserts indentation automatically. A coercion typically converts the pretty printer's output to the type expected by `logInfo`, using a default layout width. The width can be controlled by explicitly calling `pretty` with a named argument.

```lean
#eval do
  let flowers := #["Rose", "Daffodil", "Lily"]
  let manyFlowers := flowers ++ flowers ++ flowers
  let stx ← `(List.length [$(manyFlowers.map (quote (k := `term))),*])
  let fmt ← ppTerm (← getPPContext) stx
  logInfo (fmt.pretty (width := 40))
```

#lean-output("info")[
```text
List.length✝
  ["Rose", "Daffodil", "Lily", "Rose",
    "Daffodil", "Lily", "Rose",
    "Daffodil", "Lily"]
```
]

== Typed Syntax <typed-syntax>

Syntax may additionally be annotated with a type that specifies which syntax category it belongs to.  The `TSyntax` structure contains a type-level list of syntax categories along with a syntax tree. The list of syntax categories typically contains precisely one element, in which case the list structure itself is not shown.

Typed syntax, which tracks the potential kinds of the `Syntax` it contains.

While syntax quotations produce or expect `TSyntax` values of the correct kinds, this is not
otherwise enforced; it can easily be circumvented by direct use of the constructor.

```lean
Lean.TSyntax.mk
```

The underlying `Syntax` value.

`SyntaxNodeKinds` is a set of `SyntaxNodeKind`, implemented as a list.

Singleton `SyntaxNodeKinds` are extremely common. They are written as name literals, rather than as
lists; list syntax is required only for empty or non-singleton sets of kinds.

Quasiquotations prevent the substitution of typed syntax that does not come from the correct syntactic category. For many of Lean's built-in syntactic categories, there is a set of coercions that appropriately wrap one kind of syntax for another category, such as a coercion from the syntax of string literals to the syntax of terms. Additionally, many helper functions that are only valid on some syntactic categories are defined for the appropriate typed syntax only.

The constructor of `TSyntax` is public, and nothing prevents users from constructing values that break internal invariants. The use of `TSyntax` should be seen as a way to reduce common mistakes, rather than rule them out entirely.

In addition to `TSyntax`, there are types that represent arrays of syntax, with or without separators. These correspond to  repeated elements in syntax declarations or antiquotations. `TSyntaxArray ks` is an abbreviation for `Array (TSyntax ks)`, while `TSepArray ks sep` is a structure; this means that generalized field notation can be used to apply array functions to `TSyntaxArray` but not `TSepArray`. There is a coercion between `TSepArray ks` and `TSyntaxArray ks`, as well as explicit conversion functions. This conversion inserts or removes separator elements from the underlying array, and takes time linear in the number of elements.

An array of syntaxes of kind `ks`.

Converts a `TSyntaxArray` to an `Array Syntax`, without reallocation.

An array of syntax elements that alternate with the given separator. Each syntax element has a kind
drawn from `ks`.

Separator arrays result from repetition operators such as `,*`.
#link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=coercions")[Coercions] to and from `Array (TSyntax ks)` insert or remove
separators as required. The untyped equivalent is `Lean.Syntax.SepArray`.

```lean
Lean.Syntax.TSepArray.mk
```

The array of elements and separators, ordered like
`#[el1, sep1, el2, sep2, el3]`.

Extracts the non-separator elements of a separated array.

The array of elements and separators, ordered like
`#[el1, sep1, el2, sep2, el3]`.

Constructs a typed separated array from elements by adding suitable separators.
The provided array should not include the separators.

Like `Syntax.SepArray.ofElems` but for typed syntax.

Adds an element to the end of a separated array, adding a separator as needed.

== Aliases

A number of aliases are provided for commonly-used typed syntax varieties. These aliases allow code to be written at a higher level of abstraction.

Syntax that represents a Lean term.

Syntax that represents a command.

Syntax that represents a universe level.

Syntax that represents a tactic.

Syntax that represents a precedence (e.g. for an operator).

Syntax that represents a priority (e.g. for an instance declaration).

Syntax that represents an identifier.

Syntax that represents a string literal.

Syntax that represents a character literal.

Syntax that represents a quoted name literal that begins with a back-tick.

Syntax that represents a numeric literal.

Syntax that represents a scientific numeric literal that may have decimal and exponential parts.

Syntax that represents macro hygiene info.

== Helpers for Constructing Syntax <syntax-construction-helpers>

Creates an identifier from a name. The resulting identifier has no source position.

Creates an identifier with its position copied from `src`.

To refer to a specific constant without a risk of variable capture, use `mkCIdentFrom` instead.

Creates an identifier with its position copied from the syntax returned by `getRef`.

To refer to a specific constant without a risk of variable capture, use `mkCIdentFromRef` instead.

Creates an identifier that refers to a constant `c`. The identifier has no source position.

This variant of `mkIdent` makes sure that the identifier cannot accidentally be captured.

Creates an identifier referring to a constant `c`. The identifier's position is copied from `src`.

This variant of `mkIdentFrom` makes sure that the identifier cannot accidentally be captured.

Creates an identifier referring to a constant `c`. The identifier's position is copied from the
syntax returned by `getRef`.

This variant of `mkIdentFrom` makes sure that the identifier cannot accidentally be captured.

Creates syntax representing a Lean term application, but avoids degenerate empty applications.

Creates syntax representing a Lean constant application, but avoids degenerate empty applications.

Creates a literal of the given kind. It is the caller's responsibility to ensure that the provided
literal is a valid atom for the provided kind.

If `info` is provided, then the literal's source information is copied from it.

Creates literal syntax for the given character.

If `info` is provided, then the literal's source information is copied from it.

Creates literal syntax for the given string.

If `info` is provided, then the literal's source information is copied from it.

Creates literal syntax for a number, which is provided as a string. The caller must ensure that the
string is a valid token for the `num` token parser.

If `info` is provided, then the literal's source information is copied from it.

Creates literal syntax for a natural number.

If `info` is provided, then the literal's source information is copied from it.

Creates literal syntax for a number in scientific notation. The caller must ensure that the provided
string is a valid scientific notation literal.

If `info` is provided, then the literal's source information is copied from it.

Creates literal syntax for a name. The caller must ensure that the provided string is a valid name
literal.

If `info` is provided, then the literal's source information is copied from it.

Creates an optional node.

Optional nodes consist of null nodes that contain either zero or one element.

Creates a group node, as if it were parsed by `Lean.Parser.group`.

Creates a hole (`_`). The hole's position is copied from `ref`.

=== Quoting Data <quote-class>

The `Quote` class allows values to be converted into typed syntax that represents them. For example, `quote 5` represents #raw("⟨.node .none `num #[.atom .none \"5\"]⟩"). The class is parameterized over syntax kinds; this allows the same value to be represented appropriately at different kinds. Instance resolution for `Quote` takes typed syntax coercions into account. The syntax kind's default value is #raw("`term").

There is no guarantee that the result of `Quote.quote` will successfully elaborate. Generally speaking, the resulting syntax contains quoted versions of all explicit arguments and omits implicit arguments.

Converts a runtime value into surface syntax that denotes it.

Instances do not need to guarantee that the resulting syntax will always re-elaborate into an
equivalent value. For example, the syntax may omit implicit arguments that can usually be found
automatically.

```lean
Lean.Quote.mk
```

Returns syntax for the given value.

When defining instances of `Quote`, use `mkCIdent` and `mkCApp` to avoid variable capture in the generated syntax.

Defining `Quote` Instances

To quote a tree of type `Tree`, `mkCIdent` and `mkCApp` are used to ensure that local bindings with similar names cannot interfere. Using double backticks ensures that the constructor names don't contain typos and are correctly resolved.

```lean
inductive Tree (α : Type u) : Type u where
  | leaf
  | branch (left : Tree α) (val : α) (right : Tree α)

instance [Quote α] : Quote (Tree α) where
  quote := quoteTree
where
  quoteTree
    | .leaf =>
      mkCIdent ``Tree.leaf
    | .branch l v r =>
      mkCApp ``Tree.branch #[quoteTree l, quote v, quoteTree r]
```

== Decoding Typed Syntax <typed-syntax-helpers>

For literals, Lean's parser produces a singleton node that contains an `atom`. The inner atom contains a string with source information, while the node's kind specifies how the atom is to be interpreted. This may involve decoding string escape sequences or interpreting base-16 numeric literals. The helpers in this section perform the correct interpretation.

Extracts the parsed name from the syntax of an identifier.

Returns `Name.anonymous` if the syntax is malformed.

Decodes a quoted name literal, returning the name.

Returns `Lean.Name.anonymous` if the syntax is malformed.

Interprets a numeric literal as a natural number.

Returns `0` if the syntax is malformed.

Extracts the components of a scientific numeric literal.

Returns a triple `(n, sign, e) : Nat × Bool × Nat`; the number's value is given by:

```lean
if sign then n * 10 ^ (-e) else n * 10 ^ e
```

Returns `(0, false, 0)` if the syntax is malformed.

Decodes a string literal, removing quotation marks and unescaping escaped characters.

Returns `""` if the syntax is malformed.

Decodes a character literal.

Returns `(default : Char)` if the syntax is malformed.

Decodes macro hygiene information.

== Syntax Categories <syntax-categories>

Lean's parser contains a table of _syntax categories_, which correspond to nonterminals in a context-free grammar. Some of the most important categories are terms, commands, universe levels, priorities, precedences, and the categories that represent tokens such as literals. Typically, each syntax kind corresponds to a category. New categories can be declared using `declare_syntax_cat`.

Declaring Syntactic Categories

Declares a new syntactic category.

The leading identifier behavior is an advanced feature that usually does not need to be modified. It controls the behavior of the parser when it encounters an identifier, and can sometimes cause the identifier to be treated as a non-reserved keyword instead. This is used to avoid turning the name of every #cross-link("/chapters/14-tactics.typ")[tactic] into a reserved keyword.

Specifies how the parsing table lookup function behaves for identifiers.

The function `Lean.Parser.prattParser` uses two tables: one each for leading and trailing parsers.
These tables map tokens to parsers. Because keyword tokens are distinct from identifier tokens,
keywords and identifiers cannot be confused, even when they are syntactically identical.
Specifying an alternative leading identifier behavior allows greater flexibility and makes it
possible to avoid reserved keywords in some situations.

When the leading token is syntactically an identifier, the current syntax category's
`LeadingIdentBehavior` specifies how the parsing table lookup function behaves, and allows
controlled “punning” between identifiers and keywords. This feature is used to avoid creating a
reserved symbol for each built-in tactic (e.g., `apply` or `assumption`). As a result, tactic names
can be used as identifiers.

```lean
Lean.Parser.LeadingIdentBehavior.default :
  Lean.Parser.LeadingIdentBehavior
```

```lean
Lean.Parser.LeadingIdentBehavior.symbol :
  Lean.Parser.LeadingIdentBehavior
```

```lean
Lean.Parser.LeadingIdentBehavior.both :
  Lean.Parser.LeadingIdentBehavior
```

== Syntax Rules <syntax-rules>

Each syntax category is associated with a set of _syntax rules_, which correspond to productions in a context-free grammar. Syntax rules can be defined using the `syntax` command.

Syntax Rules

As with operator and notation declarations, the contents of the documentation comments are shown to users while they interact with the new syntax. Attributes may be added to invoke compile-time metaprograms on the resulting definition.

Syntax rules interact with section scopes in the same manner as attributes, operators, and notations. By default, syntax rules are available to the parser in any module that transitively imports the one in which they are established, but they may be declared `scoped` or `local` to restrict their availability either to contexts in which the current namespace has been opened or to the current section scope, respectively.

When multiple syntax rules for a category can match the current input, the local longest-match rule is used to select one of them. Like notations and operators, if there is a tie for the longest match then the declared priorities are used to determine which parse result applies. If this still does not resolve the ambiguity, then all the results that tied are saved. The elaborator is expected to attempt all of them, succeeding when exactly one can be elaborated.

The syntax rule's precedence, written immediately after the `syntax` keyword, restricts the parser to use this new syntax only when the precedence context is at least the provided value.  Just as with operators and notations, syntax rules may be manually provided with a name; if they are not, an otherwise-unused name is generated. Whether provided or generated, this name is used as the syntax kind in the resulting `node`.

The body of a syntax declaration is even more flexible than that of a notation. String literals specify atoms to match. Subterms may be drawn from any syntax category, rather than just terms, and they may be optional or repeated, with or without interleaved comma separators. Identifiers in syntax rules indicate syntax categories, rather than naming subterms as they do in notations.

Finally, the syntax rule specifies which syntax category it extends. It is an error to declare a syntax rule in a nonexistent category.

Syntax Specifiers

The syntactic category `stx` is the grammar of specifiers that may occur in the body of a `syntax` command.

String literals are parsed as atoms (including both keywords such as `if`, `#eval`, or `where`):

Leading and trailing spaces in the strings do not affect parsing, but they cause Lean to insert spaces in the corresponding position when displaying the syntax in proof states and error messages. Ordinarily, valid identifiers occurring as atoms in syntax rules become reserved keywords. Preceding a string literal with an ampersand (`&`) suppresses this behavior:

Identifiers specify the syntactic category expected in a given position, and may optionally provide a precedence:

The `*` modifier is the Kleene star, matching zero or more repetitions of the preceding syntax. It can also be written using `many`.

The `+` modifier matches one or more repetitions of the preceding syntax. It can also be written using `many1`.

The `?` modifier makes a subterm optional, and matches zero or one, but not more, repetitions of the preceding syntax. It can also be written as `optional`.

The `,*` modifier matches zero or more repetitions of the preceding syntax with interleaved commas. It can also be written using `sepBy`.

The `,+` modifier matches one or more repetitions of the preceding syntax with interleaved commas. It can also be written using `sepBy1`.

The `,*,?` modifier matches zero or more repetitions of the preceding syntax with interleaved commas, allowing an optional trailing comma after the final repetition. It can also be written using `sepBy` with the `allowTrailingSep` modifier.

The `,+,?` modifier matches one or more repetitions of the preceding syntax with interleaved commas, allowing an optional trailing comma after the final repetition. It can also be written using `sepBy1` with the `allowTrailingSep` modifier.

The `<|>` operator, which can be written `orelse`, matches either syntax. However, if the first branch consumes any tokens, then it is committed to, and failures will not be backtracked:

The `!` operator matches the complement of its argument. If its argument fails, then it succeeds, resetting the parsing state.

Syntax specifiers may be grouped using parentheses.

Repetitions may be defined using `many` and `many1`. The latter requires at least one instance of the repeated syntax.

Repetitions with separators may be defined using `sepBy` and `sepBy1`, which respectively match zero or more occurrences and one or more occurrences, separated by some other syntax. They come in three varieties:

- The two-parameter version uses the atom provided in the string literal to parse the separators, and does not allow trailing separators.
- The three-parameter version uses the third parameter to parse the separators, using the atom for pretty-printing.
- The four-parameter version optionally allows the separator to occur an extra time at the end of the sequence. The fourth argument must always literally be the keyword `allowTrailingSep`.

Parsing Matched Parentheses and Brackets

A language that consists of matched parentheses and brackets can be defined using syntax rules. The first step is to declare a new syntax category:

```lean
declare_syntax_cat balanced
```

Next, rules can be added for parentheses and square brackets. To rule out empty strings, the base cases consist of empty pairs.

```lean
syntax "(" ")" : balanced
syntax "[" "]" : balanced
syntax "(" balanced ")" : balanced
syntax "[" balanced "]" : balanced
syntax balanced balanced : balanced
```

In order to invoke Lean's parser on these rules, there must also be an embedding from the new syntax category into one that may already be parsed:

```lean
syntax (name := termBalanced) "balanced " balanced : term
```

These terms cannot be elaborated, but reaching an elaboration error indicates that parsing succeeded:

```lean
/--
error: elaboration function for `termBalanced` has not been implemented
  balanced ()
-/
#guard_msgs in
example := balanced ()

/--
error: elaboration function for `termBalanced` has not been implemented
  balanced []
-/
#guard_msgs in
example := balanced []

/--
error: elaboration function for `termBalanced` has not been implemented
  balanced [[]()([])]
-/
#guard_msgs in
example := balanced [[] () ([])]
```

Similarly, parsing fails when they are mismatched:

```
example := balanced [() (]]
```

#lean-output("error")[
```text
<example>:1:25-1:26: unexpected token ']'; expected ')' or balanced
```
]

Parsing Comma-Separated Repetitions

A variant of list literals that requires double square brackets and allows a trailing comma can be added with the following syntax:

```lean
syntax "[[" term,*,? "]]" : term
```

Adding a macro that describes how to translate it into an ordinary list literal allows it to be used in tests.

```lean
macro_rules
  | `(term|[[$e:term,*]]) => `([$e,*])
```

```lean
#eval [["Dandelion", "Thistle",]]
```

#lean-output("info")[
```text
["Dandelion", "Thistle"]
```
]

== Indentation <syntax-indentation>

Internally, the parser maintains a saved source position. Syntax rules may include instructions that interact with these saved positions, causing parsing to fail when a condition is not met. Indentation-sensitive constructs, such as `do`, save a source position, parse their constituent parts while taking this saved position into account, and then restore the original position.

In particular, Indentation-sensitvity is specified by combining `withPosition` or `withPositionAfterLinebreak`, which save the source position at the start of parsing some other syntax, with `colGt`, `colGe`, and `colEq`, which compare the current column with the column from the most recently-saved position. `lineEq` can also be used to ensure that two positions are on the same line in the source file.

`withPosition(p)` runs `p` while setting the "saved position" to the current position.
This has no effect on its own, but various other parsers access this position to achieve some
composite effect:

- `colGt`, `colGe`, `colEq` compare the column of the saved position to the current position,
  used to implement Python-style indentation sensitive blocks
- `lineEq` ensures that the current position is still on the same line as the saved position,
  used to implement composite tokens

The saved position is only available in the read-only state, which is why this is a scoping parser:
after the `withPosition(..)` block the saved position will be restored to its original value.

This parser has the same arity as `p` - it just forwards the results of `p`.

`withoutPosition(p)` runs `p` without the saved position, meaning that position-checking
parsers like `colGt` will have no effect. This is usually used by bracketing constructs like
`(...)` so that the user can locally override whitespace sensitivity.

This parser has the same arity as `p` - it just forwards the results of `p`.

The `colGt` parser requires that the next token starts a strictly greater column than the saved
position (see `withPosition`). This can be used for whitespace sensitive syntax for the arguments
to a tactic, to ensure that the following tactic is not interpreted as an argument.

```
example (x : False) : False := by
  revert x
  exact id
```

Here, the `revert` tactic is followed by a list of `colGt ident`, because otherwise it would
interpret `exact` as an identifier and try to revert a variable named `exact`.

This parser has arity 0 - it does not capture anything.

The `colGe` parser requires that the next token starts from at least the column of the saved
position (see `withPosition`), but allows it to be more indented.
This can be used for whitespace sensitive syntax to ensure that a block does not go outside a
certain indentation scope. For example it is used in the lean grammar for `else if`, to ensure
that the `else` is not less indented than the `if` it matches with.

This parser has arity 0 - it does not capture anything.

The `colEq` parser ensures that the next token starts at exactly the column of the saved
position (see `withPosition`). This can be used to do whitespace sensitive syntax like
a `by` block or `do` block, where all the lines have to line up.

This parser has arity 0 - it does not capture anything.

The `lineEq` parser requires that the current token is on the same line as the saved position
(see `withPosition`). This can be used to ensure that composite tokens are not "broken up" across
different lines. For example, `else if` is parsed using `lineEq` to ensure that the two tokens
are on the same line.

This parser has arity 0 - it does not capture anything.

Aligned Columns

This syntax for saving notes takes a bulleted list of items, each of which must be aligned at the same column.

```lean
syntax "note " ppLine withPosition((colEq "◦ " str ppLine)+) : term
```

There is no elaborator or macro associated with this syntax, but the following example is accepted by the parser:

```lean
#check
  note
    ◦ "One"
    ◦ "Two"
```

#lean-output("error")[
```text
elaboration function for `«termNote__◦__»` has not been implemented
  note
    ◦ "One"
    ◦ "Two"
```
]

The syntax does not require that the list is indented with respect to the opening token, which would require an extra `withPosition` and a `colGt`.

```lean
#check
  note
◦ "One"
◦ "Two"
```

#lean-output("error")[
```text
elaboration function for `«termNote__◦__»` has not been implemented
  note
    ◦ "One"
    ◦ "Two"
```
]

The following examples are not syntactically valid because the columns of the bullet points do not match.

```
#check
  note
    ◦ "One"
   ◦ "Two"
```

#lean-output("error")[
```text
<example>:4:3-4:4: expected end of input
```
]

```
#check
  note
   ◦ "One"
     ◦ "Two"
```

#lean-output("error")[
```text
<example>:4:5-4:6: expected end of input
```
]
