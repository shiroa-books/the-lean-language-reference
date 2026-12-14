#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "24.1. JSON")

#metadata(none) <json>

The `Json` datatype represents #link("https://www.json.org/json-en.html")[JSON] values. To use the type and related functionality, import `Lean.Data.Json`.

A #link("https://www.json.org/json-en.html")[JSON] value.

```lean
Lean.Json.null : Json
```

```lean
Lean.Json.bool (b : Bool) : Json
```

```lean
Lean.Json.num (n : JsonNumber) : Json
```

```lean
Lean.Json.str (s : String) : Json
```

```lean
Lean.Json.arr (elems : Array Json) : Json
```

```lean
Lean.Json.obj
  (kvPairs : Std.TreeMap.Raw String Json compare) : Json
```

JSON can express arbitrary precision rational numbers. We store these as `JsonNumber`s: a mantissa and a negative exponent. Beware that if decoded in JavaScript, these numbers may #link("https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON#lossless_number_serialization")[lose precision].

A decimal number represented as `mantissa * 10^-exponent`.

```lean
Lean.JsonNumber.mk
```

To parse JSON text into a `Json` value, use `Json.parse`. Note that `Json.parse` is not necessarily robust against adversarial inputs. For example, a number with a large exponent, such as `1e100000`, occupies eight bytes of input but parses to a value that takes up about 41 kilobytes of memory.

Parses a JSON value, surrounded by optional whitespace. Objects with duplicate keys are rejected.

In the other direction, there are two ways to render `Json` values as text. To optimize for compact representation, invoke `Json.compress`. Alternatively, to produce human-readable output, call `Json.render` or `Json.pretty`.

== Literal Syntax

In addition to using the `Json` constructors directly, JSON values can be written in standard notation following the `json%` keyword.

JSON Terms

One may optionally omit quotes on object keys in `json%` literals (similarly to #link("https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Working_with_objects#using_object_initializers")[JavaScript object literals]). A `$()` delimiter can be used to interpolate any value with a `FromJson` instance (including `Json` values).

Using a JSON Literal

JSON literals support interpolation of values using `$` to escape to Lean syntax. Keys that are valid Lean identifiers do not require double quotes:

```lean
variable (j : Json)

#check json% {
  "a": 1,
  "b": [2, 3],
  c: null,
  d: $(j)
}
```

#lean-output("info")[
```text
Json.mkObj [("a", Json.num 1), ("b", Json.arr #[Json.num 2, Json.num 3]), ("c", Json.null), ("d", toJson j)] : Json
```
]

The complete grammar of JSON literals is as follows.

JSON Literals

JSON Field Names

== Serialization

Serialization of Lean values to JSON, and deserialization from JSON, is supported through the `ToJson` and `FromJson` type classes. Import `Lean.Data.Json.FromToJson` to use this functionality.

JSON representations of many Lean types can be derived automatically. The default encoding is documented on `ToJson` (below).

Serializing a Structure to JSON

This structure is serialized to a JSON object that contains one key per field:

```lean
structure Foo where
  x : Bool := true
  y : String := "abc"
  z? : Option Nat := some 1
deriving ToJson, FromJson

#eval toJson { : Foo }
```

#lean-output("info")[
```text
{"z": 1, "y": "abc", "x": true}
```
]

Because `Foo.z?` is an `Option` field whose name ends with a question mark, it is elided when its value is `none`:

```lean
#eval toJson { z? := none : Foo }
```

#lean-output("info")[
```text
{"y": "abc", "x": true}
```
]

Types that can be encoded as JSON.

Use `deriving ToJson`
to #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=deriving-instances")[automatically generate] an instance.
The following encoding strategy is employed by auto-generated instances:

- Basic types corresponding to JSON values are encoded as these values.

  - `Bool` is encoded as `true`/`false`.
  - `String`s are encoded as JSON strings.
  - Numeric types are encoded as JSON numbers, with the exception of:

    - `UInt64` and `USize`
      which are encoded as JSON strings.
      This is because, although JSON numbers proper have unbounded range,
      in JavaScript they are parsed as #link("https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Number")[Number]s
      and these can only represent integers up to \$2^{53} - 1\$ safely;
      so a roundtrip through JavaScript would result in truncation on these types.
      (We use these types in the JavaScript-based Lean infoview.)
    - Special `Float`s which are encoded as JSON strings:
      `"NaN"`/`"Infinity"`/`"-Infinity"`.
- `Unit` is encoded as `{}` (empty JSON object).
- `Array`s and `List`s are encoded as JSON arrays.
- `Option.none` is encoded as `null`,
  whereas  `some a` has the same encoding as `a`.
  Note that this implies `Option (Option α)` does not roundtrip,
  since `none` and `some none` both become `null`.
- General `structure`s are encoded as JSON objects in the obvious way.

  - `Option` fields whose names end with `?` have special support:
    the question mark is omitted from the JSON field name,
    and such a field is omitted from the JSON object when its value is `none`
    (as opposed to being encoded as `{ "someField": null }`).
- General `inductive` types are encoded on a per-constructor basis.

  - An argument-free constructor is encoded as its name (a JSON string).
  - A constructor with named arguments only is encoded as the JSON object
    `{ "ctorName": { "arg1": argVal1, ..., "argN": argValN } }`.
  - A constructor with one unnamed argument is encoded as the JSON object
    `{ "ctorName": argVal }`.
  - A constructor with more than one unnamed argument is encoded as the JSON object
    `{ "ctorName": [argVal1, ..., argValN] }`.
- Certain other types have special handling: see the instances below.

```lean
Lean.ToJson.mk.{u}
```

Types that can be decoded from JSON.

Use `deriving FromJson`
to #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=deriving-instances")[automatically generate] an instance.
See `ToJson`
for details of auto-generated instances.

```lean
Lean.FromJson.mk.{u}
```

Many helper functions are available for writing custom JSON encoders and decoders.

For creating JSON values, we have among others `Json.mkObj`, `Json.setObjVal!`, and `Json.setObjValAs!`.

For decoding JSON, the following can be useful: `Json.isNull`, `Json.getStr?`, `Json.getNat?`, `Json.getInt?`, `Json.getBool?`,  `Json.getArr?`, `Json.getArrVal?`, `Json.getObjVal?`, `Json.getObjValD`, `Json.getObjValAs?`.
