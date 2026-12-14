#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "24.2. HTML")

#metadata(none) <html>

The `Html` type represents HTML content. It is accessed by importing `Lean.Data.Html.Basic`.

HTML content, which may be either a single node or a sequence of sibling nodes.

This type is optimized for convenient authoring of HTML documents.
It is not formally related to
the #link("https://html.spec.whatwg.org/dev/dom.html")[HTML DOM representation].
It is analogous to React's #link("https://react.dev/reference/react/Fragment")[Fragment].

```lean
Lean.Html.element (tag : String)
  (attrs : Array (String × String)) (children : Html) : Html
```

```lean
Lean.Html.text : String → Html
```

```lean
Lean.Html.raw : String → Html
```

```lean
Lean.Html.seq : Array Html → Html
```

Because this inductive type includes a sequence constructor, its values are multi-rooted HTML _forests_ rather than single-rooted trees. This is convenient for grouping content, as in `Html.seq #[.text "Paragraph.", .element "br" #[] .empty]`, but also introduces redundancy. The empty HTML forest, for example, is denoted by `Html.seq #[]`, by `Html.seq #[Html.seq #[]]`, and by infinitely many other expressions. To counter this, `Html.isEmpty` recognizes any input that renders to the empty string, not just the simplest one. In general, functions that consume `Html` should handle all possible forms of their input.

Whether this HTML is rendered as the empty string.

Furthermore, to improve representation efficiency, functions that produce `Html` may simplify it on a best-effort basis. For example, `Html.append` merges `Html.seq` nodes.

Appends two HTML forests.

Smart constructors such as `Html.ofCollection`, `Html.ofArray`, and `Html.ofList` also simplify in this way, so they should be preferred over `Html.seq`.

Merges a collection of HTML values by appending them.

Like `seq (ForIn.toArray hs)`, but may produce a more compact representation.

Merges an array of HTML values by appending them.

Like `seq`, but may produce a more compact representation.

Merges a list of HTML values by appending them.

Like `seq hs.toArray`, but may produce a more compact representation.

== Rendering

The `render` function, defined in the `Lean.Data.Html.Printer` module, turns HTML values into strings that can be parsed by browsers.

Renders into a string to be consumed by browsers.
The input's structure is respected as much as possible:

- No whitespace is added or removed.
- Tag names are not escaped.

The output uses #link("https://html.spec.whatwg.org/dev/syntax.html")[HTML5 syntax].
It is not compatible with #link("https://html.spec.whatwg.org/dev/xhtml.html")[XML syntax for HTML].

*Details of the output syntax*

We make the following XML-compatible choices:

- Void elements with `isEmpty` children are rendered as self-closing tags.

  - Void elements with non-`isEmpty` children are rendered like normal elements.
    Such elements are forbidden by the HTML spec.
- Attribute values are always double-quoted.

And the following incompatible choices:

- Attributes with empty values are #link("https://www.w3.org/TR/xhtml1/#h-4.5")[minimized].

== Literal Syntax

HTML literal notation can be accessed by importing `Lean.Data.Html`. These literals are written inside `html%{}` delimiters, and #cross-link("/chapters/25-language-extension/06-elaborators.typ")[elaborate] to `Html` values.

HTML Terms

An HTML Literal

This HTML literal results in data of type `Html`:

```lean
#eval html%{Hello, <b>world</b>!}
```

The text before and after the `b` element is represented by `Html.text` nodes:

#lean-output("info")[
```text
seq #[text "Hello, ", element "b" #[] (text "world"), text "!"]
```
]

HTML content is a sequence of zero or more content items.

HTML Content Item

HTML Attribute

Besides standard HTML features, the grammar above includes interpolations written with curly braces. An interpolation is a hole in the syntax that is filled with a Lean term of the appropriate type, much like #cross-link("/chapters/21-basic-types/08-string.typ")[string interpolation]. Interpolations may occur in the following positions:

/ Content: - A single value `html : Html` is interpolated with `html%{<tag>{html}</tag>}`. Because there is a coercion from `String` to `Html` that creates a `text` node, strings may also be interpolated using this syntax.
  - Multiple values, given as an array `htmls : Array Html` or any collection `htmls' : ρ` with a `ForIn Id ρ Html` instance, are interpolated with `html%{<tag>{...htmls}{...htmls'}</tag>}`.
/ Attributes: - A single attribute `attr : String × String` is interpolated with `html%{<tag {attr} />}`.
  - Multiple attributes, given as an array `attrs : Array (String × String)` or any collection `attrs' : σ` with a `ForIn Id σ (String × String)` instance, are interpolated with `html%{<tag {...attrs} {...attrs'} />}`.
/ Attribute values: An attribute value `val : String` is interpolated with `html%{<tag attr-name={val} />}`.

#link("https://html.spec.whatwg.org/dev/syntax.html#character-references")[HTML character references] in text and in double-quoted attribute values are decoded to the Unicode characters they represent.

Character References in HTML Literals

HTML literals support character references:

```lean
#eval html%{&lt;}
```

#lean-output("info")[
```text
text "<"
```
]

Numeric character references, in both decimal and hexadecimal, are also supported:

```lean
#eval html%{&#8594; Both! &#x2190;}
```

#lean-output("info")[
```text
text "→ Both! ←"
```
]

Unknown named character references are rejected:

```lean
#eval html%{&nonExistentChar;}
```

#lean-output("error")[
```text
Invalid HTML named character reference `&nonExistentChar;`
```
]

Whitespace in HTML content is governed by the following rules:

- Whitespace that contains a newline (U+000A or U+000D), and is not surrounded by text on both sides, is removed.
- Other consecutive whitespace is collapsed into a single space (U+0020).

Whitespace in HTML Literals

This HTML syntax contains whitespace inside text and between tags:

```lean
#eval html%{
  <ul>
    <li>Item  1</li>
    <li>Item
    2</li>
    <li>Item <b>3</b></li>
  </ul>
}
```

In the resulting data, most of the whitespace has been removed. The remaining whitespace is normalized to single spaces:

#lean-output("info")[
```text
element "ul" #[]
  (seq
    #[element "li" #[] (text "Item 1"), element "li" #[] (text "Item 2"),
      element "li" #[] (seq #[text "Item ", element "b" #[] (text "3")])])
```
]

The first list item has been normalized to `"Item 1"`, with only a single space. Because the first item's whitespace does not contain a newline, it has been collapsed. The second list item has been normalized to `"Item 2"`, in which the newline and indentation have been collapsed to a single space because they have text on both sides. The space at the end of `"Item "` has been retained in the third item because it does not contain a newline; collapsing it to a single space did not change it. All other whitespace has been eliminated.

There is no special parser support for HTML elements such as `pre`, `script`, and `style`. Whitespace inside `pre` is normalized according to the same rules as anywhere else. To avoid normalization, interpolate a string with the desired whitespace.

Similarly, a `script` or `style` element that contains a `<` character parses as if an element is being opened. Likewise, the brace characters `{` and `}` are interpolation syntax and cannot be written directly in a text node. Interpolating a string, which creates a `Html.text` value, is not sufficient to correctly include JavaScript and CSS content because `Html.text` is rendered with escaping. In particular, `<` characters are rendered as `&lt;` in the HTML output, which would be invalid JavaScript. Instead, use an interpolation of `Html.raw` to include JavaScript and CSS content.

Preformatted Text in HTML Literals

The whitespace in this `pre` element is normalized:

```lean
#eval html%{<pre>
def f (x : Nat) :=
  x + 1
</pre>}
```

#lean-output("info")[
```text
element "pre" #[] (text "def f (x : Nat) := x + 1")
```
]

An interpolated string retains its whitespace:

```lean
#eval html%{<pre>{"def f (x : Nat) :=\n  x + 1"}</pre>}
```

#lean-output("info")[
```text
element "pre" #[] (text "def f (x : Nat) :=\n  x + 1")
```
]

Scripts in HTML Literals

The `<` in this script is parsed as the start of a tag:

```lean
#eval html%{<script>if (a < b) f();</script>}
```

#lean-output("error")[
```text
unexpected character ' '; expected tag name
```
]

Character references are decoded, but the resulting text is escaped again when rendered:

```lean
#eval html%{<script>if (a &lt; b) f();</script>}.render
```

Browsers don't decode character references in scripts, so this JavaScript is invalid:

#lean-output("info")[
```text
"<script>if (a &lt; b) f();</script>"
```
]

Interpolating `Html.raw` includes the script verbatim:

```lean
#eval html%{<script>{Html.raw "if (a < b) { f(); }"}</script>}.render
```

#lean-output("info")[
```text
"<script>if (a < b) { f(); }</script>"
```
]

=== Custom elaborators

The HTML syntax is designed to support elaboration into custom types besides the `Html` type. It is implemented in `Lean.Data.Html.Syntax` as a collection of `Parser`s. The top-level parser is `Syntax.content`. No #cross-link("/chapters/25-language-extension/04-syntax-ext.typ")[syntax category] is declared.

Elaboration is facilitated by _view_ functions that provide convenient descriptions of the parsed syntax. For instance, the `Syntax.Content.view` function describes a `Syntax.Content` node as a sequence of items. (`Syntax.Content` is an alias for `TSyntax Syntax.contentKind`.)

The `html%{}` literal elaborator in `Lean.Data.Html.Elab` is a useful example of how to use views.

Returns the sequence of items in an HTML `content` node.

Runs of text interspersed with comments are merged into a single item.
This is because their text must be processed together into a single output
(see `TextCommentsView.getText`).

```lean
Lean.Html.Syntax.ContentItemView.element
  (stx : Syntax.Element) : Syntax.ContentItemView
```

```lean
Lean.Html.Syntax.ContentItemView.textComments
  (stx : Syntax.TextCommentsView) : Syntax.ContentItemView
```

```lean
Lean.Html.Syntax.ContentItemView.interp (isMany : Bool)
  (stx : Syntax.Interp isMany) : Syntax.ContentItemView
```

Views implement details of whitespace handling and character reference decoding, simplifying elaborator implementations.

They operate at one level of depth: a view describes the current syntax node, but the arguments to its constructors are again ordinary `Lean.TSyntax`, as opposed to being themselves described by nested views. For instance, the argument to `Syntax.ContentItemView.element` is `Syntax.Element` (an alias for `TSyntax Syntax.elementKind`), not `Syntax.ElementView`. An elaborator based on views progressively invokes view functions whenever it needs to inspect more syntax.

=== Adherence to WhatWG Specification

The HTML syntax is optimized for authoring HTML content within Lean, rather than parsing existing HTML documents. As such, it is not guaranteed to comply with the #link("https://html.spec.whatwg.org/multipage/syntax.html")[WhatWG specification]. That said, it tries to match the specification in most cases; known departures from the specification are documented on the relevant parser.
