#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "9. Attributes", is-chapter: true)

#metadata(none) <attributes>

_Attributes_ are an extensible set of compile-time annotations on declarations. They can be added as a #cross-link("/chapters/07-definitions/01-declaration-modifiers.typ")[declaration modifier] or using the `attribute` command.

Attributes can associate information with declarations in compile-time tables (including custom simp sets, macros, and instances), impose additional requirements on definitions (e.g. rejecting them if their type is not a type class), or generate additional code. As with macros and custom elaborators for terms, commands, and tactics, the syntax category `attr` of attributes is designed to be extended, and there is a table that maps each extension to a compile-time program that interprets it.

Attributes are applied as _attribute instances_ that pair a scope indicator with an attribute. These may occur either in attributes as declaration modifiers or the stand-alone `attribute` command.

Attribute Instances

An `attrKind` is the optional #cross-link("/chapters/09-attributes/03-scoped-attributes.typ")[attribute scope] keywords `local` or `scoped`. These control the visibility of the attribute's effects. The attribute itself is anything from the extensible syntax category `attr`.

The attribute system is very powerful: attributes can associate arbitrary information with declarations and generate any number of helpers. This imposes some design trade-offs: storing this information takes space, and retrieving it takes time. As a result, some attributes can only be applied to a declaration in the module where the declaration is defined. This allows lookups to be much faster in large projects, because they don't need to examine data for all modules. Each attribute determines how to store its own metadata and what the appropriate tradeoff between flexibility and performance is for a given use case.
