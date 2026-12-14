#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "7.1. Modifiers")

#metadata(none) <declaration-modifiers>

Declarations accept a consistent set of _modifiers_, all of which are optional. Modifiers change some aspect of the declaration's interpretation; for example, they can add documentation or change its scope. The order of modifiers is fixed, but not every kind of declaration accepts every kind of modifier.

Declaration Modifiers

Modifiers consist of the following, in order, all of which are optional:

+ a documentation comment,
+ a list of attributes,
+ namespace control, specifying whether the resulting name is private or protected,
+ the `noncomputable` keyword, which exempts a definition from compilation,
+ the `unsafe` keyword, and
+ a recursion modifier `partial` or `nonrec`, which disable termination proofs or disallow recursion entirely.

_Documentation comments_ are used to provide in-source API documentation for the declaration that they modify. Documentation comments are not, in fact comments: it is a syntax error to put a documentation comment in a position where it is not processed as documentation. They also occur in positions where some kind of text is required, but string escaping would be onerous, such as the desired messages on the `#guard_msgs` command.

Documentation Comments

Documentation comments are like ordinary block comments, but they begin with the sequence `/--` rather than `/-`; just like ordinary comments, they are terminated with `-/`.

Attributes are an extensible collection of modifiers that associate additional information with declarations. They are described in a #cross-link("/chapters/09-attributes.typ")[dedicated section].

If a declaration is marked `private`, then it is not accessible outside the module in which it is defined. If it is `protected`, then opening its namespace does not bring it into scope.

Functions marked `noncomputable` are not compiled and cannot be executed. Functions must be noncomputable if they use noncomputable reasoning principles such as the axiom of choice or excluded middle to produce data that is relevant to the answer that they return, or if they use features of Lean that are exempted from code generation for efficiency reasons, such as recursors. Noncomputable functions are very useful for specification and reasoning, even if they cannot be compiled and executed.

The `unsafe` marker exempts a definition from kernel checking and enables it to access features that may undermine Lean's guarantees. It should be used with great care, and only with a thorough understanding of Lean's internals.
