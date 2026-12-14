#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "22.2. Control Structures")

#metadata(none) <io-monad-control>

Normally, programs written in `IO` use #cross-link("/chapters/19-monads-and-do.typ")[the same control structures as those written in other monads]. There is one specific `IO` helper.

Iterates an `IO` action. Starting with an initial state, the action is applied repeatedly until it
returns a final value in `Sum.inr`. Each time it returns `Sum.inl`, the returned value is treated as
a new state.
