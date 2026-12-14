#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "21.7. Characters")

#metadata(none) <char>

Characters are represented by the type `Char`, which may be any Unicode #link("http://www.unicode.org/glossary/#unicode_scalar_value")[scalar value]. While #cross-link("/chapters/21-basic-types/08-string.typ")[strings] are UTF-8-encoded arrays of bytes, characters are represented by full 32-bit values. Lean provides special #link(<char-syntax>)[syntax] for character literals.

== Logical Model <char-model>

From the perspective of Lean's logic, characters consist of a 32-bit unsigned integer paired with a proof that it is a valid Unicode scalar value.

Characters are Unicode #link("http://www.unicode.org/glossary/#unicode_scalar_value")[scalar values].

```lean
Char.mk
```

The underlying Unicode scalar value as a `UInt32`.

The value must be a legal scalar value.

== Run-Time Representation <char-runtime>

As a #cross-link("/chapters/04-type-system/04-inductive-types.typ")[trivial wrapper], characters are represented identically to `UInt32`. In particular, characters are represented as 32-bit immediate values in monomorphic contexts. In other words, a field of a constructor or structure of type `Char` does not require indirection to access. In polymorphic contexts, characters are boxed.

== Syntax <char-syntax>

Character literals consist of a single character or an escape sequence enclosed in single quotes (`'`, Unicode `'APOSTROPHE' (U+0027)`). Between these single quotes, the character literal may contain character other that `'`, including newlines, which are included literally (with the caveat that all newlines in a Lean source file are interpreted as `'\n'`, regardless of file encoding and platform). Special characters may be escaped with a backslash, so `'\''` is a character literal that contains a single quote. The following forms of escape sequences are accepted:

/ `\r`, `\n`, `\t`, `\\`, `\"`, `\'`: These escape sequences have the usual meaning, mapping to `CR`, `LF`, tab, backslash, double quote, and single quote, respectively.
/ `\xNN`: When `NN` is a sequence of two hexadecimal digits, this escape denotes the character whose Unicode code point is indicated by the two-digit hexadecimal code.
/ `\uNNNN`: When `NN` is a sequence of two hexadecimal digits, this escape denotes the character whose Unicode code point is indicated by the four-digit hexadecimal code.

== API Reference <char-api>

=== Conversions

Converts a `Nat` into a `Char`. If the `Nat` does not encode a valid Unicode scalar value, `'\0'` is
returned instead.

The character's Unicode code point as a `Nat`.

True for natural numbers that are valid #link("https://www.unicode.org/glossary/#unicode_scalar_value")[Unicode scalar
values].

Converts an 8-bit unsigned integer into a character.

The integer's value is interpreted as a Unicode code point.

Converts a character into a `UInt8` that contains its code point.

If the code point is larger than 255, it is truncated (reduced modulo 256).

There are two ways to convert a character to a string. `Char.toString` converts a character to a singleton string that consists of only that character, while `Char.quote` converts the character to a string representation of the corresponding character literal.

Constructs a singleton string that contains only the provided character.

Examples:

- `'L'.toString = "L"`
- `'"'.toString = "\""`

Quotes the character to its representation as a character literal, surrounded by single quotes and
escaped as necessary.

Examples:

- `'L'.quote = "'L'"`
- `'"'.quote = "'\\\"'"`

From Characters to Strings

`Char.toString` produces a string that contains only the character in question:

```lean
#eval 'e'.toString
```

#lean-output("info")[
```text
"e"
```
]

```lean
#eval '\x65'.toString
```

#lean-output("info")[
```text
"e"
```
]

```lean
#eval '"'.toString
```

#lean-output("info")[
```text
"\""
```
]

`Char.quote` produces a string that contains a character literal, suitably escaped:

```lean
#eval 'e'.quote
```

#lean-output("info")[
```text
"'e'"
```
]

```lean
#eval '\x65'.quote
```

#lean-output("info")[
```text
"'e'"
```
]

```lean
#eval '"'.quote
```

#lean-output("info")[
```text
"'\\\"'"
```
]

=== Character Classes <char-api-classes>

Returns `true` if the character is an ASCII letter.

The ASCII letters are the following: `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz`.

Returns `true` if the character is an ASCII letter or digit.

The ASCII letters are the following: `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz`.
The ASCII digits are the following: `0123456789`.

Returns `true` if the character is an ASCII digit.

The ASCII digits are the following: `0123456789`.

Returns `true` if the character is a lowercase ASCII letter.

The lowercase ASCII letters are the following: `abcdefghijklmnopqrstuvwxyz`.

Returns `true` if the character is a uppercase ASCII letter.

The uppercase ASCII letters are the following: `ABCDEFGHIJKLMNOPQRSTUVWXYZ`.

Returns `true` if the character is a space `(' ', U+0020)`, a tab `('\t', U+0009)`, a carriage
return `('\r', U+000D)`, or a newline `('\n', U+000A)`.

=== Case Conversion

Converts a lowercase ASCII letter to the corresponding uppercase letter. Letters outside the ASCII
alphabet are returned unchanged.

The lowercase ASCII letters are the following: `abcdefghijklmnopqrstuvwxyz`.

Converts an uppercase ASCII letter to the corresponding lowercase letter. Letters outside the ASCII
alphabet are returned unchanged.

The uppercase ASCII letters are the following: `ABCDEFGHIJKLMNOPQRSTUVWXYZ`.

=== Comparisons

One character is less than or equal to another if its code point is less than or equal to the
other's.

One character is less than another if its code point is strictly less than the other's.

=== Unicode

Returns the number of bytes required to encode this `Char` in UTF-8.
