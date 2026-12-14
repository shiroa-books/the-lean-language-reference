#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "28.1. Lean Export Format")

#metadata(none) <export-format>

This section describes version 3.1.0 of the export format. The export is #link("https://github.com/ndjson/ndjson-spec")[newline-delimited JSON]: there is one object per line, and objects do not themselves contain newline characters. An exported `.ndjson` file will begin with an initial metadata object which includes version info for the exporter, Lean, and export format:

```
{
  "meta": {
    "exporter": {
      "name": string,
      "version": string
    },
    "lean": {
      "githash": string,
      "version": string
    },
    "format": {
      "version": string
    }
  }
}
```

The metadata object is followed by a sequence of primitives with integer tags (`Name`, `Level`, or `Expr`) and declarations (axiom, definition, theorem, opaque, quot, inductive including constructor and recursor), where related elements of an inductive or mutual inductive declaration (the inductive specifications, constructors, and recursors) are grouped together.

The export format contains information that is redundant and would likely be ignored or only validated by a full external checker (such as the types of recursors). These are included for the benefit of other tools that want all constants with their types (e.g. dependency analysis tools).

The construction of these elements is as described below. Line breaks are included for readability; note that the NDJSON format requires these JSON objects to be rendered without any line breaks.

== Indices

The export format uses explicit indices to refer to names, levels, and expressions. Each kind of object occupies its own table, and indices may be reused between tables. Within a table, each index is unique. The spec uses the following types to describe natural numbers that refer to entries in the table:

/ `NameIdx`: An index into the name table, bound by `"in"`. Index 0 refers to the anonymous name and is predefined.
/ `LevelIdx`: An index into the level table, bound by `"il"`. Index 0 refers to level 0 and is predefined.
/ `ExprIdx`: An index into the expression table, bound by `"ie"`. There are no predefined values.
/ `NameIdxDef`: A `NameIdx` defined by this line
/ `LevelIdxDef`: A `LevelIdx` defined by this line
/ `ExprIdxDef`: A `ExprIdx` defined by this line

If an index is defined more than once, the kernel should reject the code. Every definition of an index must precede all uses; if an undefined index is encountered, the kernel should reject the code.

Other integer fields represent integer values. They may be de Bruijn indices (`"bvar"`), numeric name components (`"i"`), field indices (`"idx"`), definition heights (`"regular"`), constructor positions (`"cidx"`), or counts (`"numParams"`, `"numIndices"`, `"numNested"`, `"numFields"`, `"numMotives"`, `"numMinors"`, `"nfields"`). Natural number literals are encoded as JSON string literals instead of JSON numbers to reduce the risk of parsers truncating values at limits such as $2^(53)$.

== Names

Names have two formats that correspond to the constructors of `Lean.Name`. Index 0 is predefined to refer to `Lean.Name.anonymous`.

```
{
  "str": {
    "pre": NameIdx,
    "str": string
  },
  "in": NameIdxDef
}
```

```
{
  "num": {
    "pre": NameIdx,
    "i": integer
  },
  "in": NameIdxDef
}
```

== Levels

Universe levels have four formats that correspond to the constructors of `Lean.Level`. Index 0 is predefined to refer to `Lean.Level.zero` and is not otherwise represented.

```
{
  "succ": LevelIdx,
  "il": LevelIdxDef
}
```

```
{
  "max": [LevelIdx, LevelIdx],
  "il": LevelIdxDef
}
```

```
{
  "imax": [LevelIdx, LevelIdx],
  "il": LevelIdxDef
}
```

```
{
  "param": NameIdx,
  "il": LevelIdxDef
}
```

== Expressions

Each constructor of `Lean.Expr` that may occur in elaborated code has a corresponding JSON representation. Free variables and metavariables do not appear in the export. There are no predefined expressions.

```
{
  "bvar": integer,
  "ie": ExprIdxDef
}
```

```
{
  "sort": LevelIdx,
  "ie": ExprIdxDef
}
```

```
{
  "const": {
    "name": NameIdx,
    "us": Array<LevelIdx>
  },
  "ie": ExprIdxDef
}
```

```
{
  "app": {
    "fn": ExprIdx,
    "arg": ExprIdx
  },
  "ie": ExprIdxDef
}
```

```
{
  "lam": {
    "name": NameIdx,
    "type": ExprIdx,
    "body": ExprIdx,
    "binderInfo": "default" | "implicit" | "strictImplicit" | "instImplicit"
  },
  "ie": ExprIdxDef
}
```

```
{
  "forallE": {
    "name": NameIdx,
    "type": ExprIdx,
    "body": ExprIdx,
    "binderInfo": "default" | "implicit" | "strictImplicit" | "instImplicit"
  },
  "ie": ExprIdxDef
}
```

```
{
  "letE": {
    "name": NameIdx,
    "type": ExprIdx,
    "value": ExprIdx,
    "body": ExprIdx,
    "nondep": boolean
  },
  "ie": ExprIdxDef
}
```

```
{
  "proj": {
    "typeName": NameIdx,
    "idx": integer,
    "struct": ExprIdx
  },
  "ie": ExprIdxDef
}
```

```
{
  "natVal": string,
  "ie": ExprIdxDef
}
```

```
{
  "strVal": string,
  "ie": ExprIdxDef
}
```

```
{
  "mdata": {
    "expr": ExprIdx,
    "data": object
  },
  "ie": ExprIdxDef
}
```

By default, metadata is stripped prior to export. The `--export-mdata` flag causes it to be included; when they are present, `"data"` is an object whose values are strings formatted by `repr`.

== Declarations

Each kind of declaration in the core type theory has a corresponding JSON representation. Sometimes, multiple kinds of Lean declarations elaborate to the same underlying representation; one example of this is #cross-link("/chapters/04-type-system/04-inductive-types.typ")[structures] and #cross-link("/chapters/04-type-system/04-inductive-types.typ")[inductive types]. In this case, there is only a single representation.

=== Axioms

```
{
  "axiom": {
    "name": NameIdx,
    "levelParams": Array<NameIdx>,
    "type": ExprIdx,
    "isUnsafe": boolean
  }
}
```

=== Definitions

```
{
  "def": {
    "name": NameIdx,
    "levelParams": Array<NameIdx>,
    "type": ExprIdx,
    "value": ExprIdx,
    "hints": "opaque" | "abbrev" | {"regular": integer},
    "safety": "unsafe" | "safe" | "partial",
    "all": Array<NameIdx>
  }
}
```

=== Opaques

```
{
  "opaque": {
    "name": NameIdx,
    "levelParams": Array<NameIdx>,
    "type": ExprIdx,
    "value": ExprIdx,
    "isUnsafe": boolean,
    "all": Array<NameIdx>
  }
}
```

=== Theorems

```
{
  "thm": {
    "name": NameIdx,
    "levelParams": Array<NameIdx>,
    "type": ExprIdx,
    "value": ExprIdx,
    "all": Array<NameIdx>
  }
}
```

=== Quotients

The official Lean kernel uses the fieldless constructor `Lean.Declaration.quotDecl` as the input to declare the quotient declarations. It then adds the four declarations that make up the quotient package to the environment. The export format includes the data of these generated declarations for convenience.

```
{
  "quot": {
    "name": NameIdx,
    "levelParams": Array<NameIdx>,
    "type": ExprIdx,
    "kind": "type" | "ctor" | "lift" | "ind"
  }
}
```

=== Inductive Declaration:

The official Lean kernel expects a `Lean.Declaration.inductDecl`, which contains a (mutual) group of inductive declarations with their constructors. From that the kernel derives the recursors and informational fields like `isRec`, `isReflexive` or `cidx`. The export format includes the data of these generated declarations for convenience. ι-reductions are specified by `RecursorRule` entries. Independent kernels may either trust the included derived recursor information or regenerate and check it for extra assurance.

```
{
  "inductive": {
    "types": Array<InductiveVal>,
    "ctors": Array<ConstructorVal>,
    "recs": Array<RecursorVal>
  }
}
```

```
{
  "name": NameIdx,
  "levelParams": Array<NameIdx>,
  "type": ExprIdx,
  "numParams": integer,
  "numIndices": integer,
  "all": Array<NameIdx>,
  "ctors": Array<NameIdx>,
  "numNested": integer,
  "isRec": boolean,
  "isUnsafe": boolean,
  "isReflexive": boolean
}
```

```
{
  "name": NameIdx,
  "levelParams": Array<NameIdx>,
  "type": ExprIdx,
  "induct": NameIdx,
  "cidx": integer,
  "numParams": integer,
  "numFields": integer,
  "isUnsafe": boolean
}
```

```
{
  "name": NameIdx,
  "levelParams": Array<NameIdx>,
  "type": ExprIdx,
  "all": Array<NameIdx>,
  "numParams": integer,
  "numIndices": integer,
  "numMotives": integer,
  "numMinors": integer,
  "rules": Array<RecursorRule>,
  "k": boolean,
  "isUnsafe": boolean
}
```

```
{
  "ctor": NameIdx,
  "nfields": integer,
  "rhs": ExprIdx
}
```
