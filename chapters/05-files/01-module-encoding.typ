#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "5.1. Encoding and Representation")

#metadata(none) <module-encoding>

Lean source files are Unicode text files encoded in UTF-8.  Lines may end either with newline characters (`"\n"`, Unicode `'LINE FEED (LF)' (U+000A)`) or with a form feed and newline sequence (`"\r\n"`, Unicode `'CARRIAGE RETURN (CR)' (U+000D)` followed by `'LINE FEED (LF)' (U+000A)`). However, Lean normalizes line endings when parsing or comparing files, so all files are compared as if all their line endings are `"\n"`.
