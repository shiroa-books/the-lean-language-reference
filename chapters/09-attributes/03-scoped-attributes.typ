#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "9.3. Scoped Attributes")

#metadata(none) <scoped-attributes>

Many attributes can be applied in a particular scope. This determines whether the attribute's effect is visible only in the current section scope, in namespaces that open the current namespace, or everywhere. These scope indications are also used to control #cross-link("/chapters/25-language-extension/04-syntax-ext.typ")[syntax extensions] and #cross-link("/chapters/10-type-classes/02-instance-declarations.typ")[type class instances]. Each attribute is responsible for defining precisely what these terms mean for its particular effect.

Attribute Scopes

Globally-scoped declarations (the default) are in effect whenever the module in which they're established is transitively imported. They are indicated by the absence of another scope modifier.

Locally-scoped declarations are in effect only for the extent of the section scope in which they are established.

Scoped declarations are in effect whenever the namespace in which they are established is opened.
