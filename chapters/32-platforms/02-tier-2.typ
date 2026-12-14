#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Tier 2")

Tier 2 platforms are those for which Lean is cross-compiled but not tested by our CI. Binary releases are available for these platforms.

Releases may be silently broken due to the lack of automated testing. Issue reports and fixes are welcome.

The Tier 2 platforms are:

- `x86-64` macOS 14+
