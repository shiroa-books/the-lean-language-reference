#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "3.4. Synthesizing Instances")

#metadata(none) <hash-synth>

Synthesizing Instances

The `#synth` command invokes Lean's type class resolution machinery and attempts to perform #cross-link("/chapters/10-type-classes/03-instance-synth.typ")[instance synthesis] to find an instance for the given type class. If it succeeds, then the resulting instance term is output.

Synthesizing a Type Class Instance

Lean uses type classes to overload operations like addition. The `+` operator is notation for a call to `HAdd.hAdd`, which is the single method in the `HAdd` type class. This example shows that Lean will let us add two integers, and the result will be an integer:

```lean
#synth HAdd Int Int Int
```

#lean-output("info")[
```text
instHAdd
```
]

By default, Lean does not show the implicit arguments in the output term. Instance arguments are implicit, however, which decreases the usefulness of this output for understanding instance synthesis. Setting the option `pp.explicit` to `true` causes Lean to display implicit arguments, including instances:

```lean
set_option pp.explicit true in
#synth HAdd Int Int Int
```

#lean-output("info")[
```text
@instHAdd Int Int.instAdd
```
]

Lean does not allow the addition of integers and strings, as demonstrated by this failure of type class instance synthesis:

```lean
#synth HAdd Int String String
```

#lean-output("error")[
```text
failed to synthesize
  HAdd Int String String

Hint: Additional diagnostic information may be available using the `set_option diagnostics true` command.
```
]
