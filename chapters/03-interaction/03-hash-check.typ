#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "3.3. Checking Types")

#metadata(none) <hash-check>

Checking Types

`#check` can be used to elaborate a term and check its type.

If the provided term is an identifier that is the name of a global constant, then `#check` prints its signature. Otherwise, the term is elaborated as a Lean term and its type is printed.

Elaboration of the term in `#check` does not require that the term is fully elaborated; it may contain metavariables. If the term as written _could_ have a type, elaboration succeeds. If a required instance could never be synthesized, then elaboration fails; synthesis problems that are due to metavariables do not block elaboration.

`#check` and Underdetermined Types

In this example, the type of the list's elements is not determined, so the type contains a metavariable:

```lean
#check fun x => [x]
```

#lean-output("info")[
```text
fun x => [x] : ?m.4 → List ?m.4
```
]

In this example, both the type of the terms being added and the result type of the addition are unknown, because `HAdd` allows terms of different types to be added. Behind the scenes, a metavariable represents the unknown `HAdd` instance.

```lean
#check fun x => x + x
```

#lean-output("info")[
```text
fun x => x + x : (x : ?m.7) → ?m.8 x
```
]

Testing Type Errors

This variant of `#check` elaborates the term using the same process as `#check`. If elaboration succeeds, it is an error; if it fails, there is no error. The partially-elaborated term and any type information that was discovered are added to the message log.

Checking for Type Errors

Attempting to add a string to a natural number fails, as expected:

```lean
#check_failure "one" + 1
```

#lean-output("info")[
```text
failed to synthesize instance of type class
  HAdd String Nat ?m.5

Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.
```
]

Nonetheless, a partially-elaborated term is available:

#lean-output("info")[
```text
"one" + 1 : ?m.5
```
]
