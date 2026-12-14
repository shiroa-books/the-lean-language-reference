#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "20. Basic Propositions", is-chapter: true)

#metadata(none) <basic-props>

With the exception of implication and universal quantification, logical connectives and quantifiers are implemented as inductive types in the `Prop` universe. In some sense, the connectives described in this chapter are not special—they could be implemented by any user. However, these basic connectives are used pervasively in the standard library and built-in proof automation tools.
