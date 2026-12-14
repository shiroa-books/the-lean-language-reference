#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "2.1. Parsing")

#metadata(none) <parser>

Lean's parser is a recursive-descent parser that uses dynamic tables based on Pratt parsing to resolve operator precedence and associativity. When grammars are unambiguous, the parser does not need to backtrack; in the case of ambiguous grammars, a memoization table similar to that used in Packrat parsing avoids exponential blowup. Parsers are highly extensible: users may define new syntax in any command, and that syntax becomes available in the next command. The open namespaces in the current section scope also influence which parsing rules are used, because parser extensions may be set to be active only when a given namespace is open.

When ambiguity is encountered, the longest matching parse is selected. If there is no unique longest match, then both matching parses are saved in the syntax tree in a choice node to be resolved later by the elaborator. When the parser fails, it returns a `Syntax.missing` node, allowing for error recovery.

When successful, the parser saves sufficient information to reconstruct the original source file. Unsuccessful parses may miss some information for the regions of the file that cannot be parsed. The `SourceInfo` record type records information about the origin of a piece of syntax, including its source location and the surrounding whitespace. Based on the `SourceInfo` field, there are three relationships that `Syntax` can have to a source file:

- `SourceInfo.original` indicates that the syntax value was produced directly by the parser.
- `SourceInfo.synthetic` indicates that the syntax value was produced programmatically, e.g. by the macro expander. Synthetic syntax may nonetheless be marked _canonical_, in which case the Lean user interface treats it as if the user had written it. Synthetic syntax is annotated with positions in the original file, but does not include leading or trailing whitespace.
- `SourceInfo.none` indicates no relationship to a file.

The parser maintains a token table that tracks the reserved words that are currently part of the language. Defining new syntax or opening namespaces can cause a formerly-valid identifier to become a keyword.

Each production in Lean's grammar is named. The name of a production is called its _kind_. These syntax kinds are important, because they are the key used to look up the interpretation of the syntax in the elaborator's tables.

Syntax extensions are described in more detail in #cross-link("/chapters/25-language-extension.typ")[a dedicated chapter].
