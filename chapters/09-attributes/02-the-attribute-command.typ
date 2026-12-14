#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "9.2. The  attribute  Command")

The `attribute` command can be used to modify a declaration's attributes. Some example uses include:

- registering a pre-existing declaration as an instance in the local scope by adding `instance`,
- marking a pre-existing theorem as a simp lemma or an extensionality lemma, using `simp` or `ext`, and
- temporarily removing a simp lemma from the default simp set.

Attribute Modification

The `attribute` command adds or removes attributes from an existing declaration. The identifier is the name whose attributes are being modified.

In addition to attribute instances that add an attribute to an existing declaration, some attributes can be removed; this is called _erasing_ the attribute. Attributes can be erased by preceding their name with `-`. Not all attributes support erasure, however.

Erasing Attributes

Attributes are erased by preceding their name with a `-`.
