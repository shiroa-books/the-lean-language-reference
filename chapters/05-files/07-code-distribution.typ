#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "5.7. Packages, Libraries, and Targets")

#metadata(none) <code-distribution>

Lean modules are organized into _packages_, which are units of code distribution. A package may contain multiple libraries or executables.

Code in a package that is intended for use by other Lean packages is organized into libraries. Code that is intended to be compiled and run as independent programs is organized into executables. Packages, libraries, and executables are described in detail in the section on #cross-link("/chapters/26-build-tools-and-distribution/01-lake.typ")[Lake, the standard Lean build tool].
