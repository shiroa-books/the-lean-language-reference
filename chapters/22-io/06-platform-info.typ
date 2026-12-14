#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "22.6. System and Platform Information")

#metadata(none) <platform-info>

The word size of the current platform, which may be 64 or 32 bits.

The LLVM target triple of the current platform. Empty if missing when Lean was compiled.

Is the current platform Windows?

Is the current platform macOS?

Is the current platform #link("https://emscripten.org/")[Emscripten]?
