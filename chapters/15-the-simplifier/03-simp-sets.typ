#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "15.3. Simp sets")

#metadata(none) <simp-sets>

A collection of rules used by the simplifier is called a _simp set_. A simp set is specified in terms of modifications from a _default simp set_. These modifications can include adding rules, removing rules, or adding a set of rules. The `only` modifier to the `simp` tactic causes it to start with an empty simp set, rather than the default one. Rules are added to the default simp set using the `simp` attribute.

Registering `simp` Lemmas

The `simp` attribute adds a declaration to the default simp set. If the declaration is a definition, the definition is marked for unfolding; if it is a theorem, then the theorem is registered as a rewrite rule.

_Custom simp sets_ are created with `registerSimpAttr`, which must be run during initialization by placing it in an `initialize` block. As a side effect, it creates a new attribute with the same interface as `simp` that adds rules to the custom simp set. The returned value is a `SimpExtension`, which can be used to programmatically access the contents of the custom simp set. The `simp` tactics can be instructed to use the new simp set by including its attribute name in the rule list.

Registers the given name as a custom simp set. Applying the name as an attribute to a name adds it
to the simp set, and using the name as a parameter to the `simp` tactic causes `simp` to use the
included lemmas.

Custom simp sets must be registered during #link("https://lean-lang.org/doc/reference/4.37.0-rc2/find/?domain=Verso.Genre.Manual.section&name=initialization")[initialization].

The description should be a short, singular noun phrase that describes the contents of the custom
simp set.

The environment extension that contains a simp set, returned by `Lean.Meta.registerSimpAttr`.

Use the simp set's attribute or `Lean.Meta.addSimpTheorem` to add theorems to the simp set. Use
`Lean.Meta.SimpExtension.getTheorems` to get the contents.
