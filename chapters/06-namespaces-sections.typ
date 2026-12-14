#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "6. Namespaces and Sections", is-chapter: true)

#metadata(none) <namespaces-sections>

Names are organized into hierarchical _namespaces_, which are collections of names. Namespaces are the primary means of organizing APIs in Lean: they provide an ontology of operations, grouping related items. Additionally, while this is not done by giving them names in the namespace, the effects of features such as #cross-link("/chapters/25-language-extension.typ")[syntax extensions], instances, and attributes can be attached to a namespace.

Sorting operations into namespaces organizes libraries conceptually, from a global perspective. Any given Lean file will, however, typically not use all names equally. Sections provide a means of ordering a local view of the globally-available collection of names, as well as a way to precisely control the scope of compiler options along with language extensions, instances, and attributes. They also allow parameters shared by many declarations to be declared centrally and propagated as needed using the `variable` command.
