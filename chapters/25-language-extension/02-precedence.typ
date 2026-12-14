#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "25.2. Precedence")

#metadata(none) <precedence>

Infix operators, notations, and other syntactic extensions to Lean make use of explicit precedence annotations. While precedences in Lean can technically be any natural number, by convention they range from 10 to 1024, respectively denoted `min` and `max`. Function application has the highest precedence.

Parser Precedences

Most operator precedences consist of explicit numbers. The named precedence levels denote the outer edges of the range, close to the minimum or maximum, and are typically used by more involved syntax extensions.

Precedences may also be denoted as sums or differences of precedences; these are typically used to assign precedences that are relative to one of the named precedences.

The maximum precedence is used to parse terms that occur in a function position. Operators should typically not use this level, because it can interfere with users' expectation that function application binds more tightly than any other operator, but it is useful in more involved syntax extensions to indicate how other constructs interact with function application.

Argument precedence is one less than the maximum precedence. This level is useful for defining syntax that should be treated as an argument to a function, such as `fun` or `do`.

Lead precedence is less than argument precedence, and should be used for custom syntax that should not occur as a function argument, such as `let`.

The minimum precedence can be used to ensure that an operator binds less tightly than all other operators.
