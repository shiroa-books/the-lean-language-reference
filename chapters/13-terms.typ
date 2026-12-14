#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "13. Terms", is-chapter: true)

#metadata(none) <terms>

_Terms_ are the principal means of writing mathematics and programs in Lean. The elaborator translates them to Lean's minimal core language, which is then checked by the kernel and compiled for execution. The syntax of terms is #cross-link("/chapters/25-language-extension/04-syntax-ext.typ")[arbitrarily extensible]; this chapter documents the term syntax that Lean provides out-of-the-box.
