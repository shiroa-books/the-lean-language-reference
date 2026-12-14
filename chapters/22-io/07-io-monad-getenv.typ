#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "22.7. Environment Variables")

#metadata(none) <io-monad-getenv>

Returns the value of the environment variable `var`, or `none` if it is not present in the
environment.
