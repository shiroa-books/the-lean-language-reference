#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "22.1. Logical Model")

Conceptually, Lean distinguishes evaluation or reduction of terms from _execution_ of side effects. Term reduction is specified by rules such as β and δ, which may occur anywhere at any time. Side effects, which must be executed in the correct order, are abstractly described in Lean's logic. When programs are run, the Lean runtime system is responsible for actually carrying out the described effects.

The type `IO α` is a description of a process that, by performing side effects, should either return a value of type `α` or throw an error. It can be thought of as a state monad in which the state is the entire world. Just as a value of type `StateM Nat Bool` computes a `Bool` while having the ability to mutate a natural number, a value of type `IO Bool` computes a `Bool` while potentially changing the world. Error handling is accomplished by layering an appropriate exception monad transformer on top of this.

Because the entire world can't be represented in memory, the actual implementation uses an abstract token that stands for its state. The Lean runtime system is responsible for providing the initial token when the program is run, and each primitive action accepts a token that represents the world and returns another when finished. This ensures that effects occur in the proper order, and it clearly separates the execution of side effects from the reduction semantics of Lean terms.

Non-termination via general recursion is treated separately from the effects described by `IO`. Programs that may not terminate due to infinite loops must be defined as #cross-link("/chapters/07-definitions/06-recursive-definitions.typ")[`partial`] functions. From the logical perspective, they are treated as arbitrary constants; `IO` is not needed.

A very important property of `IO` is that there is no way for values to “escape”. Without using one of a few clearly-marked unsafe operators, programs have no way to extract a pure `Nat` from an `IO Nat`. This ensures that the correct ordering of side effects is preserved, and it ensures that programs that have side effects are clearly marked as such.

== The `IO`, `EIO` and `BaseIO` Monads <io-monad>

There are two monads that are typically used for programs that interact with the real world:

- Actions in `IO` may throw exceptions of type `IO.Error` or modify the world.
- Actions in `BaseIO` can't throw exceptions, but they can modify the world.

The distinction makes it possible to tell whether exceptions are possible by looking at an action's type signature. `BaseIO` actions are automatically promoted to `IO` as necessary.

An `IO` monad that cannot throw exceptions.

A monad that supports arbitrary side effects and throwing exceptions of type `IO.Error`.

`IO` is an instance of `EIO`, in which the type of errors is a parameter. In particular, `IO` is defined as `EIO IO.Error`. In some circumstances, such as bindings to non-Lean libraries, it can be convenient to use `EIO` with a custom error type, which ensures that errors are handled at the boundaries between these and other `IO` actions.

A monad that can have side effects on the external world or throw exceptions of type `ε`.

`BaseIO` is a version of this monad that cannot throw exceptions. `IO` sets the exception type to
`IO.Error`.

Creates an IO action that will invoke `fn` if and when it is executed, returning the result.

Runs a `BaseIO` action, which cannot throw an exception, as an `IO` action.

This function is usually used implicitly via #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=lifting-monads")[automatic monadic
lifting] rather than being called explicitly.

Runs a `BaseIO` action, which cannot throw an exception, in any other `EIO` monad.

This function is usually used implicitly via #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=lifting-monads")[automatic monadic
lifting] rather being than called explicitly.

Converts an `EIO ε` action that might throw an exception of type `ε` into an exception-free `BaseIO`
action that returns an `Except` value.

Converts an `EIO ε` action into an `IO` action by translating any exceptions that it throws into
`IO.Error`s using `f`.

Converts an `EIO ε` action that might throw an exception of type `ε` into an exception-free `IO`
action that returns an `Except` value.

Runs an `IO` action in some other `EIO` monad, using `f` to translate `IO` exceptions.

== Errors and Error Handling in `IO` <io-monad-errors>

Error handling in the `IO` monad uses the same facilities as any other exception monad. In particular, throwing and catching exceptions uses the methods of the `MonadExceptOf` type class. The exceptions thrown in `IO` have the type `IO.Error`. The constructors of this type represent the low-level errors that occur on most operating systems, such as files not existing. The most-used constructor is `userError`, which covers all other cases and includes a string that describes the problem.

Exceptions that may be thrown in the `IO` monad.

Many of the constructors of `IO.Error` correspond to POSIX error numbers. In these cases, the
documentation string lists POSIX standard error macros that correspond to the error. This list is
not necessarily exhaustive, and these constructor includes a field for the underlying error number.

```lean
IO.Error.alreadyExists (filename : Option String)
  (osCode : UInt32) (details : String) : IO.Error
```

```lean
IO.Error.otherError (osCode : UInt32) (details : String) :
  IO.Error
```

```lean
IO.Error.resourceBusy (osCode : UInt32) (details : String) :
  IO.Error
```

```lean
IO.Error.resourceVanished (osCode : UInt32)
  (details : String) : IO.Error
```

```lean
IO.Error.unsupportedOperation (osCode : UInt32)
  (details : String) : IO.Error
```

```lean
IO.Error.hardwareFault (osCode : UInt32)
  (details : String) : IO.Error
```

```lean
IO.Error.unsatisfiedConstraints (osCode : UInt32)
  (details : String) : IO.Error
```

```lean
IO.Error.illegalOperation (osCode : UInt32)
  (details : String) : IO.Error
```

```lean
IO.Error.protocolError (osCode : UInt32)
  (details : String) : IO.Error
```

```lean
IO.Error.timeExpired (osCode : UInt32) (details : String) :
  IO.Error
```

```lean
IO.Error.interrupted (filename : String) (osCode : UInt32)
  (details : String) : IO.Error
```

```lean
IO.Error.noFileOrDirectory (filename : String)
  (osCode : UInt32) (details : String) : IO.Error
```

```lean
IO.Error.invalidArgument (filename : Option String)
  (osCode : UInt32) (details : String) : IO.Error
```

```lean
IO.Error.permissionDenied (filename : Option String)
  (osCode : UInt32) (details : String) : IO.Error
```

```lean
IO.Error.resourceExhausted (filename : Option String)
  (osCode : UInt32) (details : String) : IO.Error
```

```lean
IO.Error.inappropriateType (filename : Option String)
  (osCode : UInt32) (details : String) : IO.Error
```

```lean
IO.Error.noSuchThing (filename : Option String)
  (osCode : UInt32) (details : String) : IO.Error
```

```lean
IO.Error.unexpectedEof : IO.Error
```

```lean
IO.Error.userError (msg : String) : IO.Error
```

Converts an `IO.Error` to a descriptive string.

`IO.Error.userError` is converted to its embedded message. The other constructors are converted in a
way that preserves structured information, such as error codes and filenames, that can help
diagnose the issue.

Converts an `Except ε` action into an `IO` action.

If the `Except ε` action throws an exception, then the exception type's `ToString` instance is used
to convert it into an `IO.Error`, which is thrown. Otherwise, the value is returned.

Handles any exception that might be thrown by an `EIO ε` action, transforming it into an
exception-free `BaseIO` action.

Constructs an `IO.Error` from a string.

`IO.Error` is the type of exceptions thrown by the `IO` monad.

Throwing and Catching Errors

This program repeatedly demands a password, using exceptions for control flow. The syntax used for exceptions is available in all exception monads, not just `IO`. When an incorrect password is provided, an exception is thrown, which is caught by the loop that repeats the password check. A correct password allows control to proceed past the check, terminating the loop, and any other exceptions are re-thrown.

```lean
def accessControl : IO Unit := do
  IO.println "What is the password?"
  let password ← (← IO.getStdin).getLine
  if password.trimAscii.copy != "secret" then
    throw (.userError "Incorrect password")
  else return

def repeatAccessControl : IO Unit := do
  repeat
    try
      accessControl
      break
    catch
      | .userError "Incorrect password" =>
        continue
      | other =>
        throw other

def main : IO Unit := do
  repeatAccessControl
  IO.println "Access granted!"
```

When run with this input:

```lean
publicinfo
secondtry
secret
```

the program emits:

```lean
What is the password?
What is the password?
What is the password?
Access granted!
```
