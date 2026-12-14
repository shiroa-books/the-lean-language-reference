#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "26.1. Lake")

#metadata(none) <lake>

Lake is the standard Lean build tool. It is responsible for:

- Configuring builds and building Lean code
- Fetching and building external dependencies
- Integrating with #link("https://reservoir.lean-lang.org/")[Reservoir], the Lean package server
- Running tests, linters, and other development workflows

Lake is extensible. It provides a rich API that can be used to define incremental build tasks for software artifacts that are not written in Lean, to automate administrative tasks, and to integrate with external workflows. For build configurations that do not need these features, Lake provides a declarative configuration language that can be written either in TOML or as a Lean file.

This section describes Lake's #link(<lake-builds>)[builds], #link(<lake-cache>)[cache], #link(<lake-workflows>)[workflows], #link(<lake-cli>)[command-line interface], #link(<lake-config>)[configuration files], and #link(<lake-api>)[internal API]. They all share a set of concepts and terminology.

== Concepts and Terminology <lake-vocab>

A _package_ is the basic unit of Lean code distribution. A single package may contain multiple libraries or executable programs. A package consist of a directory that contains a package configuration file together with source code. Packages may _require_ other packages, in which case those packages' code (more specifically, their targets) are made available. Required packages are referred to as _dependencies_. The _direct dependencies_ of a package are those that it requires, and the _transitive dependencies_ are the direct dependencies of a package together with their transitive dependencies. Packages may either be obtained from #link("https://reservoir.lean-lang.org/")[Reservoir], the Lean package repository, or from a manually-specified location. _Git dependencies_ are specified by a Git repository URL along with a revision (branch, tag, or hash) and must be cloned locally prior to build, while local _path dependencies_ are specified by a path relative to the package's directory.

A _workspace_ is a directory on disk that contains a working copy of a package's source code and the source code of all transitive dependencies that are not specified as local paths. The package for which the workspace was created is the _root package_. The workspace also contains any built artifacts for the package, enabling incremental builds. Dependencies and artifacts do not need to be present for a directory to be considered a workspace; commands such as `update` and `build` produce them if they are missing. Lake is typically used in a workspace.#footnote[`init` and `new`, which create workspaces, are exceptions.] Workspaces typically have the following layout:

- `lean-toolchain`: The toolchain file.
- `lakefile.toml` or `lakefile.lean`: The package configuration file for the root package.
- `lake-manifest.json`: The root package's manifest.
- `.lake/`: Intermediate state managed by Lake, such as built artifacts and dependency source code.

  - `.lake/lakefile.olean`: The root package's configuration, cached.
  - `.lake/packages/`: The workspace's _package directory_, which contains copies of all non-local transitive dependencies of the root package, with their built artifacts in their own `.lake` directories.
  - `.lake/build/`: The _build directory_, which contains built artifacts for the root package:

    - `.lake/build/bin`: The package's _binary directory_, which contains built executables.
    - `.lake/build/lib`: The package's _library directory_, which contains built libraries and `.olean` files.
    - `.lake/build/ir`: The package's intermediate result directory, which contains generated intermediate artifacts, primarily C code.

Workspace Layout

```
open Illuminate in
  let txt (s : String) (size : Float := 10) : Diagram SVG :=
    .text s { fontSize := size, anchor := TextAnchor.start }
  let bold (s : String) (size : Float := 11) : Diagram SVG :=
    .text s { fontSize := size, bold := true, anchor := TextAnchor.start }
  let mono (s : String) (size : Float := 10) : Diagram SVG :=
    .text s { fontSize := size, fontFamily := "monospace", anchor := TextAnchor.start }
  let items (ss : List String) (size : Float := 10) : Diagram SVG :=
    Diagram.vsep 3 (ss.map fun s => txt s size) (align := .left)
  let borderedBox (title : String) (content : Diagram SVG)
      (titleSize : Float := 11) (pad : Float := 8) : Diagram SVG :=
    Diagram.vsep 4 [bold title titleSize, content] (align := .left)
      |>.pad pad |>.frame (padding := 2) (cornerRadius := 4)

  let toolchain := mono "lean-toolchain"
  let rootPkg := borderedBox "Root package" <|
    items [
      "Package configuration file (lakefile.lean)",
      "Libraries",
      "Executables",
      "Manifest (lake-manifest.json)"
    ]
  let depItems := items ["Package configuration file", "Libraries", "Executables", "Artifacts"] 8
  let dep1 := borderedBox "Dependency 1" depItems 9 6
  let dep2 := borderedBox "Dependency 2" depItems 9 6
  let dots : Diagram SVG := .text "⋯" { fontSize := 14 }
  let packages := borderedBox "Packages" <|
    Diagram.vsep 8 [Diagram.hsep 12 [dep1, dep2], dots] (align := .left)
  let artifacts := borderedBox "Artifacts" <|
    items ["Built libraries", "Built executables"]
  let lakeDir := borderedBox "Lake Directory (.lake)" <|
    Diagram.vsep 10 [packages, artifacts] (align := .left)
  borderedBox "Workspace" <|
    Diagram.vsep 10 [toolchain, rootPkg, lakeDir] (align := .left)
```

A _package configuration_ file specifies the dependencies, settings, and targets of a package. Packages can specify configuration options that apply to all their contained targets. They can be written in two formats:

- The #link(<lake-config-toml>)[TOML format] (`lakefile.toml`) is used for fully declarative package configurations.
- The #link(<lake-config-lean>)[Lean format] (`lakefile.lean`) additionally supports the use of Lean code to configure the package in ways not supported by the declarative options.

A _manifest_ tracks the specific versions of other packages that are used in a package. Together, a manifest and a package configuration file specify a unique set of transitive dependencies for the package. Before building, Lake synchronizes the local copy of each dependency with the version specified in the manifest. If no manifest is available, Lake fetches the latest matching versions of each dependency and creates a manifest. It is an error if the package names listed in the manifest do not match those used by the package; the manifest must be updated using `update` prior to building. Manifests should be considered part of the package's code and should normally be checked into source control.

A _target_ represents an output that can be requested by a user. A persistent build output, such as object code, an executable binary, or an `.olean` file, is called an _artifact_. In the process of producing an artifact, Lake may need to produce further artifacts; for example, compiling a Lean program into an executable requires that it and its dependencies be compiled to object files, which are themselves produced from C source files, which result from elaborating Lean source files and producing `.olean` files. Each link in this chain is a target, and Lake arranges for each to be built in turn. At the start of the chain are the _initial targets_:

- _Packages_ are units of Lean code that are distributed as a unit.
- _Libraries_ are collections of Lean modules, organized hierarchically under one or more _module roots_.
- _Executables_ consist of a _single_ module that defines `main`.
- _External libraries_ are non-Lean *static* libraries that will be linked to the binaries of the package and its dependents, including both their shared libraries and executables.
- _Custom targets_ contain arbitrary code to run a build, written using Lake's internal API.

In addition to their Lean code, packages, libraries, and executables contain configuration settings that affect subsequent build steps. Packages may specify a set of _default targets_. Default targets are the initial targets in the package that are to be built in contexts where a package is specified but specific targets are not.

The _log_ contains information produced during a build. Logs are saved so they can be replayed during incremental builds. Messages in the log have four levels, ordered by severity:

+ _Trace messages_ contain internal build details that are often specific to the machine on which the build is running, including the specific invocations of Lean and other tools that are passed to the shell.
+ _Informational messages_ contain general informational output that is not expected to indicate a problem with the code, such as the results of a `#eval` command.
+ _Warnings_ indicate potential problems, such as unused variable bindings.
+ _Errors_ explain why parsing and elaboration could not complete.

By default, trace messages are hidden and the others are shown. The threshold can be adjusted using the `--log-level` option, the `--verbose` flag, or the `--quiet` flag.

=== Package Overrides <package-overrides>

Together, the package configuration and manifest describe the exact manner by which Lake expects to acquire dependencies. Usually, this involves making a local copy of a remote Git repository over the network. Lake terminates with an error if the remote repository cannot be accessed. Because the sources of dependencies are predictable, builds are reproducible across systems; packages are retrieved in the same way from the same sources on all machines.

Nonetheless, there are situations where it is infeasible to acquire package dependencies the same way the original developers did. For example, some companies require that all dependencies are audited prior to use, and not everyone always has access to the Internet while working. In these situations, it is necessary to acquire packages in some other way.

Lake's _package overrides_ allow a package dependency to be redirected from one source to another without modifying any package configurations or manifests. They do not allow packages to be added to or removed from the workspace. All transitive dependencies in the workspace respect the redirection. The package overrides file is a JSON file that contains an alternate list of package entries. These entries will take precedence over those in the package's manifest. This file can be provided to Lake either via the `--packages` option or by placing it at a fixed path within the Lake workspace: `.lake/package-overrides.json`.

The syntax of package entries in the package overrides file mirrors that of the manifest. Thus, it is possible to copy an entry from a manifest into a package overrides file (and vice versa). One way to determine the necessary syntax for a package entry is to add a temporary dependency to a package configuration that matches the desired configuration, run `update` to generate a manifest with that dependency, and then copy the entry from the manifest into the package overrides file.

Making Remote Dependencies Local

Consider a use case where programs are being developed in a restricted environment without network access (e.g., for security reasons). The team wishes to compile a small tool written in Lean that depends on the #link("https://reservoir.lean-lang.org/@leanprover/Cli")[`@leanprover/Cli`] library to provide a simple command-line interface. That tool's manifest thus looks something like this:

```
{
  "version": "1.3.0",
  "packagesDir": ".lake/packages",
  "packages": [{
    "url": "https://github.com/leanprover/lean4-cli",
    "type": "git",
    "subDir": null,
    "scope": "leanprover",
    "rev": "0000000000000000000000000000000000000000",
    "name": "Cli",
    "manifestFile": "lake-manifest.json",
    "inputRev": null,
    "inherited": false,
    "configFile": "lakefile.toml"
  }],
  "name": "myTool",
  "lakeDir": ".lake",
  "fixedToolchain": false
}
```

This manifest would instruct Lake to download the `Cli` package from the indicated GitHub URL when building this tool. However, the restricted environment does not have network access, so the build will fail unless Lake uses a local copy instead. This can be done with the following package overrides file:

```
{
  "version": "1.3.0",
  "packages": [{
    "type": "path",
    "dir": "/etc/lean-packages/Cli",
    "name": "Cli",
    "manifestFile": "lake-manifest.json",
    "inherited": false,
    "configFile": "lakefile.toml"
  }]
}
```

With this, Lake will instead resolve the `Cli` dependency to the local package located at the path `/etc/lean-packages/Cli`.

== Builds <lake-builds>

Producing a desired artifact, such as a `.olean` file or an executable binary, is called a _build_. Builds are triggered by the `build` command or by other commands that require an artifact to be present, such as `exe`. A build consists of the following steps:

/ Configuring the package: If package configuration file is newer than the cached configuration file `lakefile.olean`, then the package configuration is re-elaborated. This also occurs when the cached file is missing or when the `--reconfigure` or `-R` flag is provided. Changes to options using `-K` do not trigger re-elaboration of the configuration file; `-R` is necessary in these cases.
/ Computing dependencies: The set of artifacts that are required to produce the desired output are determined, along with the targets and facets that produce them. This process is recursive, and the result is a _graph_ of dependencies. The dependencies in this graph are distinct from those declared for a package: packages depend on other packages, while build targets depend on other build targets, which may be in the same package or in a different one. One facet of a given target may depend on other facets of the same target. Lake automatically analyzes the imports of Lean modules to discover their dependencies, and the `extraDepTargets` field can be used to add additional dependencies to a target.
/ Replaying traces: Rather than rebuilding everything in the dependency graph from scratch, Lake uses saved _trace files_ to determine which artifacts require building. During a build, Lake records which source files or other artifacts were used to produce each artifact, saving a hash of each input; these _traces_ are saved in the build directory.#footnote[More specifically, each artifact's trace file contains a Merkle tree hash mixture of its inputs' hashes.] If the inputs are all unmodified, then the corresponding artifact is not rebuilt. Trace files additionally record the log from each build task; these outputs are replayed as if the artifact had been built anew. Reusing prior build products when possible is called an _incremental build_.
/ Building artifacts: When all unmodified dependencies in the dependency graph have been replayed from their trace files, Lake proceeds to build each artifact. This involves running the appropriate build tool on the input files and saving the artifact and its trace file, as specified in the corresponding facet.

Lake uses two separate hash algorithms. Text files are hashed after normalizing newlines, so that files that differ only by platform-specific newline conventions are hashed identically. Other files are hashed without any normalization.

Along with the trace files, Lean caches input hashes. Whenever an artifact is built, its hash is saved in a separate file that can be re-read instead of computing the hash from scratch. This is a performance optimization. This feature can be disabled, causing all hashes to be recomputed from their inputs, using the `--rehash` command-line option.

During a build, the following directories are provided to the underlying build tools:

- The _source directory_ contains Lean source code that is available for import.
- The _library directories_ contain `.olean` files along with the shared and static libraries that are available for linking; it normally consists of the root package's library directory (found in `.lake/build/lib`), the library directories for the other packages in the workspace, the library directory for the current Lean toolchain, and the system library directory.
- The _Lake home_ is the directory in which Lake is installed, including binaries, source code, and libraries. The libraries in the Lake home are needed to elaborate Lake configuration files, which have access to the full power of Lean.

=== Facets <lake-facets>

A _facet_ describes the production of a target from another. Conceptually, any target may have facets. However, executables, external libraries, and custom targets provide only a single implicit facet. Packages, libraries, and modules have multiple facets that can be requested by name when invoking `build` to select the corresponding target.

When no facet is explicitly requested, but an initial target is designated, `build` produces the initial target's _default facet_. Each type of initial target has a corresponding default facet (e.g. producing an executable binary from an executable target or building a package's default targets); other facets may be explicitly requested in the package configuration or via Lake's #link(<lake-cli>)[command-line interface]. Lake's internal API may be used to write custom facets.

The facets available for packages are:

/ `extraDep`: The default facets of the package's extra dependency targets, specified in the `extraDepTargets` field.
/ `deps`: The package's direct dependencies.
/ `transDeps`: The package's transitive dependencies, topologically sorted.
/ `defaultModules`: The Lean modules of the package's default targets: every module of each default library, and the root module of each default executable together with the modules it transitively imports from the workspace. Other default targets, such as #link(<lake-config-custom-target>)[custom targets], are not included.
/ `optCache`: A package's optional cached build: either a build archive (e.g., from Reservoir or GitHub) or an artifact cache from the package's `downloadCacheService`. Returns `true` if the cache was fetched, or `false` otherwise. Never causes the build to fail.
/ `cache`: A package's cached build: either a build archive (e.g., from Reservoir or GitHub) or an artifact cache from the package's `downloadCacheService`. Will cause the whole build to fail if the cache cannot be fetched.
/ `optArtifactCache`: A package's optional artifact cache from its `downloadCacheService`. Building this facet downloads the package's mappings from the cache service so that Lake can download its artifacts as needed. Returns `true` if the mappings were fetched, or `false` otherwise. Never causes the build to fail.
/ `artifactCache`: A package's artifact cache from its `downloadCacheService`. Building this facet downloads the package's mappings from the cache service so that Lake can download its artifacts as needed. Will cause the whole build to fail if the cache cannot be fetched.
/ `optBarrel`: A package's optional cached build archive from Reservoir. Returns `true` if the archive was fetched, or `false` otherwise. Never causes the build to fail.
/ `barrel`: A package's cached build archive from Reservoir. Will cause the whole build to fail if the archive cannot be fetched.
/ `optRelease`: A package's optional build archive from a GitHub release. Returns `true` if the archive was fetched, or `false` otherwise. Never causes the build to fail.
/ `release`: A package's build archive from a GitHub release. Will cause the whole build to fail if the archive cannot be fetched.

The facets available for libraries are:

/ `elabArts`: The library's elaboration artifacts (`*.olean` and `*.ilean` files).
/ `irArts` (default): Both the library's elaboration artifacts and the library's code-generation artifacts (`*.ir`, `*.ir.sig`, and `*.c` files).
/ `leanArts`: The artifacts that the Lean compiler produces for the library (alias of `irArts`).
/ `static`: The static library produced by the C compiler from the `leanArts` (that is, a `*.a` file).
/ `static.export`: The static library produced by the C compiler from the `leanArts` (that is, a `*.a` file), with exported symbols.
/ `shared`: The shared library produced by the C compiler from the `leanArts` (that is, a `*.so`, `*.dll`, or `*.dylib` file, depending on the platform).
/ `extraDep`: A Lean library's `extraDepTargets` and those of its package.

Executables have a single `exe` facet that consists of the executable binary.

The facets available for modules are:

/ `lean`: The module's Lean source file.
/ `elabArts`: The module's elaboration artifacts (`*.olean` and `*.ilean` files).
/ `irArts` (default): Both the module's elaboration artifacts and the module's code-generation artifacts (`*.ir`, `*.ir.sig`, and `*.c` files).
/ `leanArts`: The artifacts that the Lean compiler produces for the module (alias of `irArts`).
/ `deps`: The module's dependencies (e.g., imports or shared libraries).
/ `depHash`: A hash of a module's build dependencies (e.g., imports, source, plugins).
/ `depTrace`: A Lake build trace data structure (i.e., composite hash and modification time) of a module's build dependencies (e.g., imports, source, plugins).
/ `olean`: The module's `.olean` file.
/ `ilean`: The module's `.ilean` file, which is metadata used by the Lean language server.
/ `header`: The parsed module header of the module's source file.
/ `input`: The module's processed Lean source file. Combines tracing the file with parsing its header.
/ `imports`: The immediate imports of the Lean module, but not the full set of transitive imports.
/ `precompileImports`: The transitive imports of the Lean module, compiled to object code.
/ `transImports`: The transitive imports of the Lean module, as `.olean` files.
/ `allImports`: Both the immediate and transitive imports of the Lean module.
/ `setup`: All of a module's dependencies: transitive local imports and shared libraries to be loaded with `--load-dynlib`. Returns the list of shared libraries to load along with their search path.
/ `ir`: The `.ir` file produced for modules that use the #cross-link("/chapters/05-files/03-module-structure.typ")[module system].
/ `ir.sig`: The `.ir.sig` file produced for modules that use the #cross-link("/chapters/05-files/03-module-structure.typ")[module system].
/ `c`: The C file produced by the Lean compiler.
/ `bc`: LLVM bitcode file, produced by the Lean compiler.
/ `c.o`: The compiled object file, produced from the C file. On Windows, this is equivalent to `.c.o.noexport`, while it is equivalent to `.c.o.export` on other platforms.
/ `c.o.export`: The compiled object file, produced from the C file, with Lean symbols exported.
/ `c.o.noexport`: The compiled object file, produced from the C file, without Lean symbols exported.
/ `bc.o`: The compiled object file, produced from the LLVM bitcode file.
/ `o`: The compiled object file for the configured backend.
/ `dynlib`: A shared library (e.g., for the Lean option `--load-dynlib`).
/ `ltar`: A compressed archive (produced via `leantar`) of the module's build artifacts.
/ `linkInfoExport`: A structured representation of the linker arguments, static objects, and dynamic libraries needed to link a module and its dependencies. Objects have Lean symbols exported.
/ `linkInfoNoExport`: A structured representation of the linker arguments, static objects, and dynamic libraries needed to link a module and its dependencies. Objects do not Lean symbols exported.

== Caching Builds <lake-cache>

Builds of large packages can consume significant time. Compounding this, switching between local development branches can cause Lake to rebuild the same code many times. To address these problems, Lake provides a number of ways to _cache_ builds for later reuse. Lake's #link(<lake-cache-local>)[local artifact cache] enables reuse of builds when switching between branches and across multiple local copies of the same package. The #link(<lake-cache-remote>)[remote artifact cache] expands this to sharing artifact caches across machines. However, it requires the package developers to own cloud storage. As an alternative for developers without cloud storage but already using GitHub, #link(<lake-github>)[release builds] provide a low-setup way to ship complete builds to users.

=== Artifact Caches <lake-cache-local>

*This is an experimental feature that is still undergoing development.*

Lake supports a _local artifact cache_ that stores individual build products, tracking the complete set of inputs that contributed to their final value. Each toolchain has its own cache because intermediate build products are not compatible between toolchain versions. However, a toolchain's cache is shared between all local workspaces that use it, so common dependencies don't need to be rebuilt. If two separate workspaces with the same toolchain depend on the same package, then they can share each others' build products.

Because it is an experimental feature, the local cache is disabled by default. It is only enabled when the `LAKE_ARTIFACT_CACHE` environment variable is set to `true` or when the `enableArtifactCache` field is set to `true` in the #link(<lake-config>)[configuration file].

=== Remote Artifact Caches <lake-cache-remote>

Build products can be retrieved from remote cache servers and placed into the local cache. This makes it possible to completely avoid local builds. The `cache get` command is used to download artifacts into the local cache.

Compared to #link(<lake-github>)[GitHub release builds], the remote artifact cache is much more fine-grained. It tracks build products at the level of individual source files, `.olean` files, and object code, rather than at the level of entire packages.

==== Mappings

When passed the `-o` option, `build` tracks the inputs used to generate each build product. These are stored to a _mappings file_ in JSON lines format, where each line of the file must be a valid JSON object. A mappings file tracks a single package within a build, and includes all intermediate and final build products from the package that are part of the build.

By default, `build` saves the workspace's root package's mappings. The `--package` option selects a different package in the workspace, such as a dependency, saving its mappings instead. The tracked build products include those that were already up to date and not regenerated, but not the package's targets that the build did not cover. The `cache put` command uploads the build products in the mappings file from the local cache to the remote cache.

==== Cache Services <lake-cache-services>

A _cache service_ is a named remote server that supplies both build artifacts and mappings. A service named `"reservoir"` that provides cached data from Reservoir is always available. Additional cache services can be defined in the system's Lake configuration file and in packages. The `--service` option selects a named cache service when using one of #link(<lake-cli-cache>)[Lake's cache commands].

Defining a cache service in a package enables package authors to provide pre-built artifacts to users. Services defined in the system's configuration file can support both reading with `cache get` and writing with `cache put`, while services defined in packages are read-only.

The available cache services can be queried using `cache services`. If there are duplicate names, cache service names passed to `--service` are resolved by consulting the following sources in order:

+ the name `"reservoir"` always points to Reservoir
+ the #link(<lake-system-config>)[system Lake configuration file]
+ the root package's Lake configuration file
+ direct dependencies, with later `require` statements taking precedence
+ transitive dependencies, in increasing depth order, with later dependencies taking precedence over earlier dependencies

Running `cache get` with the `--service` option causes Lake to fetch both the mappings file and the build artifacts that the service provides. The `--mappings-only` flag causes it to fetch only the mappings file and record that the artifacts it describes are available from the service. If `build` discovers that a desired artifact is available on a service but not present, it downloads it when it is needed. To use an S3-based service instead of Reservoir, a `cache get` command should specify the following options:

- `--service` to specify the service name (optional if `cache.defaultService` is set or if `--package` is provided for a package that configures a download cache service)
- `--scope` for the cache's scope, which the service provider should advertise to users when the cache service uses scopes
- optionally `--mappings-only`, which delays the download of artifacts until they are required for a build
- optionally `--package`, to fetch mappings and artifacts for a package other than the root package.

===== Service Kinds <lake-cache-service-kinds>

There are two kinds of remote cache services: those that implement the S3 endpoint protocol, and those that implement Reservoir's API. Both store build artifacts, indexed by their content hashes, as well as mappings. The `cache put` command only supports uploading to S3-style cache services. The kind of a service is specified in the `kind` field in a package or system configuration file.

S3-style cache services require #link("https://docs.aws.amazon.com/AmazonS3/latest/API/Welcome.html")[S3-compatible] buckets with two endpoints: one for artifacts, and one for mappings associated with each Git revision. Both endpoints may point at the same bucket. Lake fetches artifacts directly from the artifact endpoint, requesting files based on their content hashes. Mappings are fetched from the revision endpoint according to the Git revision. When uploading to S3-style cache services with `cache put`, the contents of `LAKE_CACHE_KEY` are used for authentication over the #link("https://docs.aws.amazon.com/AmazonS3/latest/API/sig-v4-authenticating-requests.html")[AWS Signature Version 4 protocol].

The layout of an S3 endpoint depends on its `hasPackageScopes` field. If `true`, which is the default, the configured scope is used as a directory prefix. If an S3 endpoint has artifact endpoint `ARTS` and scope `SCOPE`, then an artifact with hash `HASH` would be requested from `ARTS/SCOPE/HASH.art`. Likewise, if the revision endpoint is `REVS` then the mappings for `COMMIT` would be requested from `REVS/SCOPE/COMMIT.jsonl`. If the `--repo` option is provided instead of `--scope`, then mappings are stored in a directory that additionally encodes the platform and toolchain. If `hasPackageScopes` is `false`, then the cache service only contains artifacts and mappings for a single package and does not accept a scope. Its artifacts are requested from `ARTS/HASH.art`, and its mappings are stored in a directory that encodes the platform and toolchain. Unlike multi-package S3 services, these single-package services may be used for a package's download cache service, which is set in the `downloadCacheService` field.

Reservoir itself is a Reservoir-style cache service. Organizations that need to carefully audit available packages or that for policy reasons cannot connect to Reservoir itself may implement their own. This requires implementing a compatible HTTP API.

===== Download Cache Services <lake-cache-download-services>

Each package may declare a _download cache service_, which is a cache service that is used by default as a source of build artifacts for the package. When the workspace contains a dependency with a download cache service, Lake automatically fetches mappings from the service prior to building the package for the first time. Once it has the mappings, Lake downloads available artifacts as it needs them. Additionally, `cache get` uses a configured download cache service as the default cache for a package. If a package has both `preferReleaseBuild` set to `true` and a configured download cache, the GitHub release build takes priority.

=== GitHub Release Builds <lake-github>

Lake supports uploading and downloading the complete set of build artifacts (i.e., the archived build directory) to/from the GitHub releases of packages. This enables end users to fetch pre-built artifacts from the cloud without needed to rebuild the package from source themselves. The `LAKE_NO_CACHE` environment variable can be used to disable this feature.

==== Downloading

To download artifacts, one should configure the package options `releaseRepo` and `buildArchive` to point to the GitHub repository hosting the release and the correct artifact name within it (if the defaults are not sufficient). Then, set `preferReleaseBuild := true` to tell Lake to fetch and unpack it as an extra package dependency.

Lake will only fetch release builds as part of its standard build process if the package wanting it is a dependency (as the root package is expected to modified and thus not often compatible with this scheme). However, should one wish to fetch a release for a root package (e.g., after cloning the release's source but before editing), one can manually do so via `lake build :release`.

Lake internally uses `curl` to download the release and `tar` to unpack it, so the end user must have both tools installed in order to use this feature. If Lake fails to fetch a release for any reason, it will move on to building from the source. This mechanism is not technically limited to GitHub: any Git host that uses the same URL scheme works as well.

==== Uploading

To upload a built package as an artifact to a GitHub release, Lake provides the `upload` command as a convenient shorthand. This command uses `tar` to pack the package's build directory into an archive and uses `gh release upload` to attach it to a pre-existing GitHub release for the specified tag. Thus, in order to use it, the package uploader (but not the downloader) needs to have `gh`, the GitHub CLI, installed and in `PATH`.

== Development Workflows <lake-workflows>

The process of developing formalized mathematics or software involves more than just writing code and building it. Testing, linting, and other fixed procedures that are carried out regularly are referred to as _development workflows_. Lake provides direct support for testing and linting, through the `test` and `lint` commands, which use the #link(<test-lint-drivers>)[test and lint drivers] configured on the package. Lean also provides built-in linters. They, along with the #cross-link("/chapters/27-linters/02-linting-workflows.typ")[linting workflows] that `lint` provides for them, are described in the chapter on #cross-link("/chapters/27-linters.typ")[linters and code quality]. For other workflows, Lake provides #link(<lake-scripts>)[scripts], which are programs that can use the #link(<lake-api>)[Lake API] to perform arbitrary tasks. Scripts are defined in the #link(<lake-config-lean>)[Lean configuration format] and run through the `script run` CLI.

=== Test and Lint Drivers <test-lint-drivers>

A _test driver_ runs the tests for a package. It can be an executable target, a Lake script, or a library. Lake itself isn't a test framework: the `test` command just locates the configured target, builds it, and (for executables and scripts) runs it. Library drivers are exercised purely by elaboration, so they aren't run as a separate step. Assertions, test discovery, and reporting are up to the target itself, whether that's a third-party testing library or hand-written checks.

For executables and scripts, Lake treats a nonzero exit code as a test failure. For libraries, any elaboration error counts as a test failure, including failures of `#guard`-style commands.

A _lint driver_ is similar, but it's run by `lint` and checks the package for stylistic issues and other problems that aren't _errors_ but indicate likely problems. Lint drivers can only be executables or scripts, not libraries.

==== Configuring a Test Driver <lake-test-driver-config>

In a `lakefile.toml`, set `testDriver` to the name of an executable target, library target, or script defined in the same configuration:

Test Driver (`lakefile.toml`)

```
name = "my-package"
testDriver = "my-package-tests"

[[lean_exe]]
name = "my-package-tests"
root = "Tests"
```

In a `lakefile.lean`, either set the `testDriver` field on the `package` declaration (as above), or tag a script, executable, or library declaration with the `test_driver` attribute. The attribute form is often convenient because it places the marker next to the target.

Test Driver (`lakefile.lean`)

```lean
import Lake
open Lake DSL

package «my-package» where
  testDriver := "my-package-tests"

lean_exe «my-package-tests» where
  root := `Tests
```

Only one declaration per package can be tagged with `test_driver`. It is an error to use both the `test_driver` attribute and a non-empty `testDriver` field in the same Lake configuration file.

A test driver may also be a target in a package dependency that is transitively required. To use a target from another package, use `<pkg>/<name>` as the value of `testDriver`, where `<pkg>` is the name of the package in which the target is found..

==== Running Tests <lake-test-running>

The `test` command runs the configured driver for the root package only. Test drivers for dependencies are not run.

If the test driver is an executable or a script, Lake passes the arguments from `testDriverArgs` first, then anything after `--` on the command line. For example,

```
lake test -- --filter Foo --verbose
```

passes `--filter Foo --verbose` to the driver after whatever `testDriverArgs` is already configured. Lake builds executable drivers before running them.

If the test driver is a library, arguments are not accepted. Lake reports an error if `testDriverArgs` is non-empty or if any arguments follow `--`. To run the tests, the library is just elaborated.

`check-test` terminates with exit code 0 (that is, successfully) if a test driver is configured for the root package. It doesn't check that the named target actually exists.

==== Lint Drivers <lake-lint-drivers>

Lint drivers are configured and run similarly to #link(<lake-test-driver-config>)[test drivers]. The Lake configuration file specifies a target that serves as the lint driver, and `lint` runs it. This target must be an executable or a script; unlike test drivers, lint drivers may not be libraries.

In a TOML-format Lake configuration file, the package-level field `lintDriver` specifies the name of the lint driver target.

Lint Driver (`lakefile.toml`)

This minimal `lakefile.toml` configures a lint driver:

```
name = "my-package"
lintDriver = "my-package-lint"

[[lean_exe]]
name = "my-package-lint"
root = "Lint"
```

In a `lakefile.lean`, either set the `lintDriver` field on the `package` declaration, or tag a script or executable declaration with the `lint_driver` attribute. The attribute form is often convenient because it places the marker next to the target.

Lint Driver (`lakefile.lean`)

```lean
import Lake
open Lake DSL

package «my-package» where
  lintDriver := "my-package-lint"

lean_exe «my-package-lint» where
  root := `Lint
```

Only one declaration per package can be tagged with `lint_driver`. It is an error to use both the `lint_driver` attribute and a non-empty `lintDriver` field in the same Lake configuration file.

A lint driver in a dependency package can be referenced with the same `<pkg>/<name>` syntax used for test drivers.

`lint` runs the configured driver, passing `lintDriverArgs` first, then anything after `--` on the command line:

```
lake lint -- --warnings-as-errors
```

Lake also has a separate _builtin linter_ that runs Lean's #cross-link("/chapters/27-linters/02-linting-workflows.typ")[own linters] on Lean modules directly, independent of any configured driver. Builtin linting is enabled by the `--builtin-lint` and related flags (see `lint`), or by setting `builtinLint` to `true` in the package configuration. The section on #cross-link("/chapters/27-linters/02-linting-workflows.typ")[running `lake lint`] describes how to select which linters are run. When builtin linting is active, positional `MODULE` arguments before `--` select which modules to lint, and they are _not_ passed to the configured driver. So `lake lint Mathlib` triggers builtin linting on `Mathlib`, whereas `lake lint -- Mathlib` passes `Mathlib` to the driver. The two mechanisms are independent and can run together: when both apply, Lake runs the builtin linter first and then the driver.

`check-lint` exits with code 0 (that is, successfully) if a lint driver is configured for the root package or if `builtinLint` is set to `true` in its configuration.

=== Scripts <lake-scripts>

Lake package configuration files may include _Lake scripts_, which are embedded programs that can be executed from the command line. Scripts are intended to be used for project-specific tasks that are not already well-served by Lake's other features. While ordinary executable programs are run in the `IO` monad, scripts are run in `ScriptM`, which extends `IO` with information about the workspace. Because they are Lean definitions, Lake scripts can only be defined in the Lean configuration format.

== Command-Line Interface <lake-cli>

Lake's command-line interface is structured into a series of subcommands. All of the subcommands share the ability to be configured by certain environment variables and global command-line options. Each subcommand should be understood as a utility in its own right, with its own required argument syntax and documentation.

Some of Lake's commands delegate to other command-line utilities that are not included in a Lean distribution. These utilities must be available on the `PATH` in order to use the corresponding features:

- `git` is required in order to access Git dependencies.
- `tar` is required to create or extract cloud build archives, and `curl` is required to fetch them.
- `gh` is required to upload build artifacts to GitHub releases.
- `samply` is required to record CPU profiles, together with `curl` and `gzip`.

Lean distributions include a C compiler toolchain.

=== Environment Variables <lake-environment>

When invoking the Lean compiler or other tools, Lake sets or modifies a number of environment variables. These values are system-dependent. Invoking `env` without any arguments displays the environment variables and their values. Otherwise, the provided command is invoked in Lake's environment.

The following variables are set, overriding previous values:

#table(
  columns: 2,
  [`LAKE`],
  [The detected Lake executable],
  [`LAKE_HOME`],
  [The detected Lake home],
  [`LEAN_SYSROOT`],
  [The detected Lean toolchain directory],
  [`LEAN_AR`],
  [The detected Lean `ar` binary],
  [`LEAN_CC`],
  [The detected C compiler (if not using the bundled one)],
)

The following variables are augmented with additional information:

#table(
  columns: 2,
  [`LEAN_PATH`],
  [Lake's and the workspace's Lean library directories are added.],
  [`LEAN_SRC_PATH`],
  [Lake's and the workspace's source directories are added.],
  [`PATH`],
  [Lean's, Lake's, and the workspace's binary directories are added. On Windows, Lean's and the workspace's library directories are also added.],
  [`DYLD_LIBRARY_PATH`],
  [On macOS, Lean's and the workspace's library directories are added.],
  [`LD_LIBRARY_PATH`],
  [On platforms other than Windows and macOS, Lean's and the workspace's library directories are added.],
)

Lake itself can be configured with the following environment variables:

#table(
  columns: 2,
  [`ELAN_HOME`],
  [The location of the #cross-link("/chapters/26-build-tools-and-distribution/02-elan.typ")[Elan] installation, which is used for #link(<automatic-toolchain-updates>)[automatic toolchain updates].],
  [`ELAN`],
  [The location of the `elan` binary, which is used for #link(<automatic-toolchain-updates>)[automatic toolchain updates]. If it is not set, an occurrence of `elan` must exist on the `PATH`.],
  [`LAKE_HOME`],
  [The location of the Lake installation. This environment variable is only consulted when Lake is unable to determine its installation path from the location of the `lake` executable that's currently running.],
  [`LEAN_SYSROOT`],
  [The location of the Lean installation, used to find the Lean compiler, the standard library, and other bundled tools. Lake first checks whether its binary is colocated with a Lean install, using that installation if so. If not, or if `LAKE_OVERRIDE_LEAN` is true, then Lake consults `LEAN_SYSROOT`. If this is not set, Lake consults the `LEAN` environment variable to find the Lean compiler, and attempts to find the Lean installation relative to the compiler. If `LEAN` is set but empty, Lake considers Lean to be disabled. If `LEAN_SYSROOT` and `LEAN` are unset, the first occurrence of `lean` on the `PATH` is used to find the installation.],
  [`LEAN_CC` and `LEAN_AR`],
  [If `LEAN_CC` and/or `LEAN_AR` is set, its value is used as the C compiler or `ar` command when building libraries. If not, Lake will fall back to the bundled tool in the Lean installation. If the bundled tool is not found, the value of `CC` or `AR`, followed by a `cc` or `ar` on the `PATH`, are used.],
  [`LAKE_NO_CACHE`],
  [If true, Lake does not use cached builds from #link("https://reservoir.lean-lang.org/")[Reservoir] or #link(<lake-github>)[GitHub]. This environment variable can be overridden using the `--try-cache` command-line option.],
  [`LAKE_ARTIFACT_CACHE`],
  [If true, Lake uses the artifact cache. This is an experimental feature.],
  [`LAKE_CACHE_KEY`],
  [Defines an authentication key for the #link(<lake-cache-remote>)[remote artifact cache]. This key is always used for `cache put`, regardless of the selected cache service.],
  [`LAKE_CACHE_ARTIFACT_ENDPOINT`],
  [The base URL for the #link(<lake-cache-remote>)[remote artifact cache] used for artifact uploads. If set, then `LAKE_CACHE_REVISION_ENDPOINT` must also be set. This environment variable is deprecated; instead, use `--service` to select a cache service.],
  [`LAKE_CACHE_REVISION_ENDPOINT`],
  [The base URL for the #link(<lake-cache-remote>)[remote artifact cache] used to upload the input/output mappings for each artifact. If set, then `LAKE_CACHE_ARTIFACT_ENDPOINT` must also be set. This environment variable is deprecated; instead, use `--service` to select a cache service.],
  [`LAKE_CONFIG`],
  [The path to the #link(<lake-system-config>)[system Lake configuration file]. Defaults to `.lake/config.toml` in the user's home directory.],
  [`LAKE_CACHE_DIR`],
  [The directory of the local artifact cache. If it is set to the empty string, the system cache is disabled. If it is not set, a shared per-toolchain directory in the Elan directory is used.],
  [`LAKE_RESTORE_ARTIFACTS`],
  [If true, artifacts are copied from the Lake artifact cache to the build directory instead of being used in place. If possible, the files are hard linked instead.],
  [`LAKE_PKG_URL_MAP`],
  [If set, its value should be a JSON object that maps package names to Git URLs. These URLs override the URL of any dependency with that name, including transitive dependencies.],
)

Lake considers an environment variable to be true when its value is `y`, `yes`, `t`, `true`, `on`, or `1`, compared case-insensitively. It considers a variable to be false when its value is `n`, `no`, `f`, `false`, `off`, or `0`, compared case-insensitively. If the variable is unset, or its value is neither true nor false, a default value is used.

=== Options

Lake's command-line interface provides a number of global options as well as subcommands that perform important tasks. Single-character flags cannot be combined; `-HR` is not equivalent to `-H -R`.

/ `--version`: Lake outputs its version and exits without doing anything else.
/ `--help` or `-h`: Lake outputs its version along with usage information and exits without doing anything else. Subcommands may be used with `--help`, in which case usage information for the subcommand is output.
/ `--dir` or `-d`: Use the provided directory as location of the package instead of the current working directory. This is not always equivalent to changing to the directory first, because the version of `lake` indicated by the current directory's toolchain file will be used, rather than that of `DIR`.
/ `--file` or `-f`: Use the specified package configuration file instead of the default.
/ `--old`: Only rebuild modified modules, ignoring transitive dependencies. Modules that import the modified module will not be rebuilt. In order to accomplish this, file modification times are used instead of hashes to determine whether a module has changed.
/ `--rehash` or `-H`: Ignore cached file hashes, recomputing them. Lake uses hashes of dependencies to determine whether to rebuild an artifact. These hashes are cached on disk whenever a module is built. To save time during builds, these cached hashes are used instead of recomputing each hash unless `--rehash` is specified.
/ `--allow-empty`: Accept builds that produce no output when no default targets are configured.
/ `--update`: Update dependencies after the package configuration is loaded but prior to performing other tasks, such as a build. This is equivalent to running `lake update` before the selected command, but it may be faster due to not having to load the configuration twice.
/ `--packages`: Uses the specified package overrides file. Can be specified multiple times to add more overrides (with later overrides taking precedence). The complete set of package overrides will also include those from `.lake/package-overrides.json` (if any). However, the ones provided by this option take precedence.
/ `--reconfigure` or `-R`: Normally, the package configuration file is elaborated when a package is first configured, with the result cached to a `.olean` file that is used for future invocations until the package configuration Providing this flag causes the configuration file to be re-elaborated.
/ `--keep-toolchain`: By default, Lake attempts to update the local workspace's toolchain file. Providing this flag disables #link(<automatic-toolchain-updates>)[automatic toolchain updates].
/ `--no-build`: Lake exits immediately if a build target is not up-to-date, returning a non-zero exit code.
/ `--fail-fast`: After the first required build job fails, Lake stops scheduling new build jobs. Jobs that are already running are allowed to finish.
/ `--no-cache`: Instead of using available cloud build caches, build all packages locally. Build caches are not downloaded.
/ `--try-cache`: attempt to download build caches for supported packages

=== Controlling Output

These options provide allow control over the log that is produced while building. In addition to showing or hiding messages, a build can be made to fail when warnings or even information is emitted; this can be used to enforce a style guide that disallows output during builds.

/ `--quiet`, `-q`: Hides informational logs and the progress indicator.
/ `--verbose`, `-v`: Shows trace logs (typically command invocations) and built targets.
/ `--ansi`, `--no-ansi`: Enables or disables the use of #link("https://en.wikipedia.org/wiki/ANSI_escape_code")[ANSI escape codes] that add colors and animations to Lake's output.
/ `--log-level`: Sets the minimum level of logs to be shown when builds succeed. `LV` may be `trace`, `info`, `warning`, or `error`, compared case-insensitively. When a build fails, all levels are shown. The default log level is `info`.
/ `--fail-level`: Sets the threshold at which a message in the log causes a build to be considered a failure. If a message is emitted to the log with a level that is greater than or equal to the threshold, the build fails. `LV` may be `trace`, `info`, `warning`, or `error`, compared case-insensitively; it is `error` by default.
/ `--iofail`: Causes builds to fail if any I/O or other info is logged. This is equivalent to `--fail-level=info`.
/ `--wfail`: Causes builds to fail if any warnings are logged. This is equivalent to `--fail-level=warning`.

=== Automatic Toolchain Updates <automatic-toolchain-updates>

The `update` command checks for changes to dependencies, fetching their sources and updating the manifest accordingly. By default, `update` also attempts to update the root package's toolchain file when a new version of a dependency specifies an updated toolchain. This behavior can be disabled with the `--keep-toolchain` flag.

If multiple dependencies specify newer toolchains, Lake selects the newest compatible toolchain, if it exists. To determine the newest compatible toolchain, Lake parses the toolchain listed in the packages' `lean-toolchain` files into four categories:

- Releases, which are compared by version number (e.g., `v4.4.0` \< `v4.8.0` and `v4.6.0-rc1` \< `v4.6.0`)
- Nightly builds, which are compared by date (e.g., `nightly-2024-01-10` \< `nightly-2024-10-01`)
- Builds from pull requests to the Lean compiler, which are incomparable
- Other versions, which are also incomparable

Toolchain versions from multiple categories are incomparable. If there is not a single newest toolchain, Lake will print a warning and continue updating without changing the toolchain.

If Lake does find a new toolchain, then it updates the workspace's `lean-toolchain` file accordingly and restarts the `update` using the new toolchain's Lake. If #cross-link("/chapters/26-build-tools-and-distribution/02-elan.typ")[Elan] is detected, it will spawn the new Lake process via `elan run` with the same arguments Lake was initially run with. If Elan is missing, it will prompt the user to restart Lake manually and exit with a special error code (namely, `4`). The Elan executable used by Lake can be configured using the `ELAN` environment variable.

=== Creating Packages

Running `new` creates an initial Lean package in a new directory. This command is equivalent to creating a directory named `name` and then running `init`

Running `init` creates an initial Lean package in the current directory. The package's contents are based on a template, with the names of the package, its targets, and their module roots derived from the name of the current directory.

The `template` may be:

/ `std` (default): Creates a package that contains a library and an executable.
/ `exe`: Creates a package that contains only an executable.
/ `lib`: Creates a package that contains only a library.
/ `math`: Creates a package that contains a library that depends on #link("https://github.com/leanprover-community/mathlib4")[Mathlib].

The `language` selects the file format used for the package configuration file and may be `lean` or `toml` (the default).

=== Building and Running

Builds the specified facets of the specified targets.

Each of the `targets` is specified by a string of the form:

`[[@]package[/]][target|[+]module][:facet]`

The optional `@` and `+` markers can be used to disambiguate packages and modules from file paths as well as executables, and libraries, which are specified by name as `target`. If not provided, `package` defaults to the workspace's root package. If the same target name exists in multiple packages in the workspace, then the first occurrence of the target name found in a topological sort of the package dependency graph is selected. Module targets may also be specified by their filename, with an optional facet after a colon.

The available facets depend on whether a package, library, executable, or module is to be built. They are listed in #link(<lake-facets>)[the section on facets].

When using the #link(<lake-cache-local>)[local artifact cache], the `-o` option saves a mappings file that tracks the inputs and outputs of each step in the build. The mappings file describes the targets from one package that are included in the build, restricted to the root package by default. Targets that were already up to date are included in the mappings file. The `--package` option causes the named package's targets to be written to the mappings file instead of the root package's targets, which makes it possible to upload build outputs for a dependency. Targets that are not part of the build are not tracked. This mappings file can be used with `cache get` and `cache put` to interact with a remote cache. The mappings file is in JSON Lines format, with one valid JSON object per line, and its filename extension is conventionally `.jsonl`.

Target and Facet Specifications

#table(
  columns: 2,
  table.header([`a`], [The default facet(s) of target `a`]),
  [`@a`],
  [The default targets of package `a`],
  [`+A`],
  [The compilation artifacts of module `A` (because the default facet of modules is `irArts`)],
  [`@a/b`],
  [The default facet of target `b` of package `a`],
  [`@a/+A:c`],
  [The C file compiled from module `A` of package `a`],
  [`:foo`],
  [The root package's facet `foo`],
  [`A/B/C.lean:o`],
  [The compiled object code for the module in the file `A/B/C.lean`],
)

Exits with code 0 if the workspace's root package has any default targets configured. Errors (with exit code 1) otherwise.

`check-build` does *not* verify that the configured default targets are valid. It merely verifies that at least one is specified.

Builds a set of targets, reporting progress on standard error and outputting the results on standard out. Target results are output in the same order they are listed and end with a newline. If `--json` is set, results are formatted as JSON. Otherwise, they are printed as raw strings.

Targets which do not have output configured will be printed as an empty string or `null`. For executable targets, the output is the path to the built executable.

Targets are specified using the same syntax as in `build`.

Looks for the executable target `exe-target` in the workspace, builds it if it is out of date, and then runs it with the given `args` in Lake's environment.

See `build` for the syntax of target specifications and `env` for a description of how the environment is set up.

If no package is specified, deletes the build directories of every package in the workspace. Otherwise, it just deletes those of the specified `packages`.

When `cmd` is provided, it is executed in #link(<lake-environment>)[the Lake environment] with arguments `args`.

If `cmd` is not provided, Lake prints the environment in which it runs tools. This environment is system-specific.

Builds the imports of the given `file` and then runs `lean` on it using the workspace's root package's additional Lean arguments and the given `args`, in that order. The `lean` process is executed in #link(<lake-environment>)[Lake's environment].

=== Module Imports

Checks the current project for unused imports by analyzing generated `.olean` files to deduce required imports, ensuring that every import contributes some constant or other elaboration dependency.

If a `module` is specified, then it and all files that are transitively reachable from it are checked. Otherwise, the package's default targets are checked.

Source files can contain special comments to control the behavior of `shake`:

/ `module -- shake: keep-downstream`: Preserves this module in all downstream modules.
/ `module -- shake: keep-all`: Preserves all existing imports in this module.
/ `import X -- shake: keep`: Preserves this specific import.

The `options` may be:

/ `--force`: Skip the `lake build --no-build` sanity check
/ `--keep-implied`: Preserve imports implied by other imports
/ `--keep-prefix`: Prefer parent module imports over specific submodules
/ `--keep-public`: Preserve all `public` imports for API stability
/ `--add-public`: Add new imports as `public` if they were in the original public closure
/ `--add-downstream <MODULE>`: Add the module as an `import` to every checked module that does not reach it yet, except where that would create an import cycle
/ `--add-public-downstream <MODULE>`: Like `--add-downstream`, but add the module as a `public import` wherever it is not reached through public imports yet. As these are passed on to importing modules, this adds far fewer imports. Only one of these two options can be used, once
/ `--explain`: Show which constants require each import
/ `--fix`: Apply suggested fixes directly to source files
/ `--gh-style`: Output in GitHub problem matcher format

=== Challenges and External Checkers <lake-comparator>

Lake supports invoking #cross-link("/chapters/29-validating-proofs/04-validating-comparator.typ")[`comparator`] and #cross-link("/chapters/29-validating-proofs/03-validating-lean4checker.typ")[`lean4checker`] as part of #cross-link("/chapters/29-validating-proofs.typ")[performing extra validation on proofs]. This should only be necessary in high-risk scenarios, such as proof marketplaces, high-reward competitions, or when dealing with potentially unaligned AI systems.

Judges a solution against a _challenge_: a trusted configuration that states which theorems must be proved and which axioms are permitted. `comparator` establishes that every named theorem in the solution proves the same statement as the challenge, that the solution uses only permitted axioms, and that it is accepted by Lean's kernel as well as by every configured external kernel.

The current Lake workspace is considered to be the _solution_ project: it should satisfy the specification provided by the challenge. The solution is considered untrusted input. Its configuration is evaluated, and its code built and exported, inside a #link("https://github.com/containers/bubblewrap")[`bubblewrap`] sandbox, and its `.olean` files are kept out of Lake's own address space. Because it uses Linux-specific features, the sandbox is available only on Linux. The sandbox executable name is determined by the `COMPARATOR_BWRAP` environment variable, defaulting to `bwrap` if this is not set. The executable is resolved via the `PATH`. The export is produced by the toolchain's own `leanexport` executable, so the export format matches the compiler that produced the `.olean` files.

The challenge author writes the #link(<lake-comparator-config>)[configuration file] in JSON format and distributes it with the challenge. By default, the configuration is read from `comparator.json` in the current directory. The `--config` option specifies a different file.

The `--paranoid` flag adds every external checker that is distributed with Lean: `leanchecker-paranoid`, `lean4lean`, `nanoda`, `con-leche`, and `con-ron`. The solution must be accepted by each of these external checkers, in addition to the configured external kernels and Lean's kernel.

Rather than building and exporting the challenge and solution modules, `comparator` can judge exports in the NDJSON format produced by `leanexport`. The `--challenge-from-export` option provides the challenge's export, and `--solution-from-export` provides the solution's. Lake judges a provided export as-is, without relating it to the corresponding module in the workspace. When both `--challenge-from-export` and `--solution-from-export` are provided, the workspace does not need to contain a manifest. Some reasons to use exports include:

- Building exports on a virtual machine provides additional isolation.
- Exports can be built by a third party, such as one who has the computational resources to generate them for a very large proof.
- Exports may be generated by some means other than `build`.

The `--inadvisably-no-sandbox` flag runs the build, the export, and the checkers directly, without `bubblewrap`. While this makes it possible to run `comparator` on platforms other than Linux, the untrusted project's code then runs with all of the invoking user's permissions, so the result is not trustworthy. It is intended only for experts who provide isolation by other means.

The `--json` flag replaces the human-readable output after each step with a single JSON report that is printed to standard output once the judgment is complete. The report records the outcome of each step (dependency resolution, builds, exports, statement comparison, axiom checks, and the replay of the solution by each kernel) along with the challenge configuration that was used and the overall judgment.

The exit code distinguishes an accepted solution (`0`) and a rejected one (`1`) from an environment in which the judgment could not run at all (`2`).

This command is a frontend to the #link("https://github.com/leanprover/comparator")[`comparator`] proof-checking pipeline; #cross-link("/chapters/29-validating-proofs/04-validating-comparator.typ")[the section on validating proofs] describes the security model and the assumptions that remain.

`check` builds the root package's default targets, exports them, and replays the result through Lean's kernel. It then reports the axioms that the checked code uses, and fails if any of them is not one of the #cross-link("/chapters/08-axioms/04-standard-axioms.typ")[standard axioms].

Like `comparator`, it treats the workspace as untrusted input: it runs in the same #link(<lake-comparator-sandbox>)[sandbox] and it requires the project to have a manifest. The sandbox requires Linux. Unlike `comparator`, it does not use a special #link(<lake-comparator-config>)[configuration file]. Just as with `comparator`, the `--paranoid` flag requires that all the external checkers distributed with Lean accept the project, and `--inadvisably-no-sandbox` disables the sandbox. Only expert users who are providing isolation by some other means should disable the sandbox.

The `--from-export` option checks an existing `leanexport` export instead of building and exporting the project, and then no manifest is needed. This establishes only that the checkers accept the export, and says nothing about the project in the workspace.

The `--json` flag replaces the human-readable output after each step with a single JSON report that is printed to standard output once the check is complete. The report records the outcome of each step (dependency resolution, the build, the axiom check, and the replay of the export by each kernel) along with the overall judgment.

The exit code is `0` when every checker accepts the project and only standard axioms are used, `1` when a checker rejects it, a non-standard axiom is used, or a build fails, and `2` when the check could not run at all.

==== Requirements <lake-comparator-requirements>

`comparator` establishes that each theorem in the #link(<lake-comparator-config>)[configuration] has the same statement in the challenge and the solution, that its proof in the solution uses only the permitted axioms, and that the proof is accepted by Lean's kernel. When the `--paranoid` option is provided or when the `external_kernels` field is set in the configuration, it also ensures that external kernels accept the proof. `comparator` is only able to provide these guarantees under the following assumptions:

+ Everything (transitively) imported by the challenge file is trusted. If the challenge relies on an incorrect definition or an incorrect problem statement, then an accepted proof is not very useful.
+ The Lake configuration file `lakefile.toml` or `lakefile.lean`, along with the manifest file `lake-manifest.json` and all the dependencies they require, is trusted.
+ The build starts from a clean state. There is no pre-existing `.lake` directory.
+ `bubblewrap` is available for #link(<lake-comparator-sandbox>)[sandboxing] the build of the solution. Building code that was written by a malicious actor is potentially dangerous. `bubblewrap` is only available on Linux systems; as a result, `comparator` can only be safely used on Linux.
+ `comparator` is not running as a privileged user.
+ The kernels used to check the proof do not have a soundness issue that causes them all to accept an incorrect proof. Some of the #cross-link("/chapters/28-external-kernels.typ")[kernels] that are included with Lean were independently implemented, and `con-leche` has a machine-checked proof that everything it accepts has a model in set theory; using them guards against both programming errors and unknown logical issues.
+ The solution file does not make use of unknown exploits against other software or hardware on the machine on which verification is performed.

==== Configuration <lake-comparator-config>

The challenge configuration is a JSON file that contains an object with the following keys:

/ `challenge_module` (required): The name of the challenge module.
/ `solution_module` (required): The name of the solution module to be checked.
/ `theorem_names` (required): An array of theorem names. These theorems should be complete in the solution, but `sorry` in the challenge.
/ `permitted_axioms` (required): An array of axiom names that are permitted in the solution.
/ `definition_names`: An array of names of definitions that should be filled out in the solution. In the challenge, these definitions may bind parameters, but they must have `sorry` as their entire body. In the solution, a use of `sorry` would result in a use of `sorryAx`, which should not be a permitted axiom.
/ `external_kernels`: An object in which each key names an external checker. The value associated with the key is the command to be run, and must be a non-empty array of strings. The first element in the array is the executable (found via `PATH`), and the remaining elements are its arguments.
  
  Each checker runs in the sandbox with one further argument appended to its command. A checker whose name contains `noda` receives the path to a generated `nanoda`-style configuration file that specifies the export file and the permitted axioms, while every other checker receives the path to a file that contains the solution's export. A checker signals acceptance by exiting successfully, and the solution must be accepted by every configured checker in addition to Lean's kernel.
/ `enable_nanoda`: A Boolean for which `true` is equivalent to an `external_kernels` entry that maps `"nanoda"` to `["nanoda_bin"]`. It may be `true` only when `external_kernels` is empty or omitted.

==== Sandbox <lake-comparator-sandbox>

Unless `--inadvisably-no-sandbox` is specified, both `comparator` and `check` use `bubblewrap` to restrict the untrusted code's access to files and the network:

- The root filesystem is read-only, so the code may use tools and libraries as usual but not modify the system.
- Home directories are hidden, so none of the invoking user's files, credentials, or caches are readable.
- Writes are confined to the project's `.lake` directory.
- Only dependency resolution has network access, which it needs to fetch `git` dependencies. The build, the export, and any external checkers run without a network.

Because home directories are hidden, dependencies that can be fetched only with the user's own credentials are unavailable inside the sandbox.

=== Development Tools

Lake includes support for specifying standard development tools and workflows. On the command line, these tools can be invoked using the appropriate `lake` subcommands.

==== Tests and Linters

Test the workspace's root package using its configured test driver.

A test driver that is an executable will be built and then run with the package configuration's `testDriverArgs` plus the CLI `args`. A test driver that is a Lake script is run with the same arguments as an executable test driver. A library test driver will just be built; it is expected that tests are implemented such that failures cause the build to fail via elaboration-time errors.

By default, lint the workspace's root package using its configured lint driver. If `builtinLint` is set to `true` in the package configuration, builtin lints also run.

Positional `module` arguments narrow only the builtin lints; if omitted, the workspace's default target roots are used. The lint driver is invoked with `lintDriverArgs` from the package config plus any arguments after `--`; the `module` list is not passed to it.

Builtin linting builds the targeted modules with the requested linter options enabled. It is triggered by `--builtin-lint`, `--builtin-only`, `--linters`, or `--lint-only`, as well as by setting `builtinLint` to `true` in the package configuration. By contrast, running the lint driver does not automatically trigger a build of anything but the lint driver itself.

The set of environment linters to be run on a declaration is determined by the linter options that were in effect when that declaration was built, whether they were set by `set_option` in the source or on the command line. Both `--linters` and `--lint-only` override those options for the lint build.

The `options` may be:

/ `--builtin-lint`: Run builtin environment and text linters.
/ `--builtin-only`: Run only builtin linters, skipping the lint driver.
/ `--linters` `<spec>`: Override linter options for the lint build. The `<spec>` is a comma-separated list of linter option names, each optionally prefixed with `-` to disable it. A name that begins with `.` is shorthand for the `linter.` prefix, so that `.foo` means `linter.foo`, as in `--linters=.foo,-linter.bar`. This option may be repeated; for a given linter, later entries override earlier ones.
/ `--lint-only` `<spec>`: Like `--linters`, but report only the linters that `<spec>` positively enables, suppressing every other linter, including default-on linters that are not named. `linter.all` and linter sets are expanded. Switching between `--linters` and `--lint-only` replaces the prior spec.
/ `--record-exceptions`: Record each linter warning as a `set_option <linter> false in` exception by editing the offending source files in place, silencing the warning for that declaration. This implies `--builtin-lint`.

A lint driver can be configured by either setting the `lintDriver` package configuration option or by tagging a script or executable with the `@[lint_driver]` attribute. A definition in a dependency can be used as a lint driver by using the `<pkg>/<name>` syntax for the `lintDriver` configuration option.

A script lint driver will be run with the package configuration's `lintDriverArgs` plus the CLI `args`. An executable lint driver will be built and then run like a script.

Check if there is a properly configured test driver

Exits with code 0 if the workspace's root package has a properly configured lint driver. Errors (with code 1) otherwise.

Does NOT verify that the configured test driver actually exists in the package or its dependencies. It merely verifies that one is specified.

This is useful for distinguishing between failing tests and incorrectly configured packages.

Check if there is a properly configured lint driver

Exits with code 0 if the workspace's root package has a properly configured lint driver. Errors (with code 1) otherwise.

Does NOT verify that the configured lint driver actually exists in the package or its dependencies. It merely verifies that one is specified.

This is useful for distinguishing between failing lints and incorrectly configured packages.

==== Profiling

Builds the executable target `exe-target` and runs it under the `samply` profiler. The resulting profile is post-processed to resolve addresses and the internal C symbol names generated by the Lean compiler (referred to as _mangled_ names), replacing them with their original names in the source code. This profile is saved as a Firefox Profiler JSON file, and `samply` serves it using #link("https://profiler.firefox.com/from-file/")[the Firefox Profiler].

See `build` for the syntax of target specifications.

Arguments after `--` are forwarded verbatim to `samply record`. When a second `--` is present, it separates samply's own flags from the arguments that are passed to the profiled executable. `samply record --help` describes samply's flags.

The `options` may be:

/ `-o` `file`: Writes the profile to `file` instead of `./profile-demangled.json.gz`.
/ `--raw`: Saves the raw profile to `./profile-raw.json.gz`, without demangling or serving it.
/ `--no-serve`: Writes the output file and exits, without serving it.

==== Scripts

Lists the available #link(<lake-scripts>)[scripts] in the workspace.

This command runs the `script` of the workspace (or the specified `package`), passing `args` to it.

A bare `run` command will run the default script(s) of the root package(with no arguments).

Prints the documentation comment for `script`.

==== Language Server

Runs the Lean language server in the workspace's root project with the package configuration's `moreServerArgs` field and `args`.

This command is typically invoked by editors or other tooling, rather than manually.

=== Dependency Management

Updates the Lake package manifest (i.e., `lake-manifest.json`), downloading and upgrading packages as needed. For each new (transitive) Git dependency, the appropriate commit is cloned into a subdirectory of the workspace's package directory. No copy is made of local dependencies.

If a set of packages `packages` is specified, then these dependencies are upgraded to the latest version compatible with the package's configuration (or removed if removed from the configuration). If there are dependencies on multiple versions of the same package, an arbitrary version is selected.

A bare `update` will upgrade all dependencies.

=== Packaging and Distribution

Packs the root package's `buildDir` into a `tar.gz` archive using `tar` and then uploads the asset to the pre-existing #link("https://github.com")[GitHub] release `tag` using #link("https://cli.github.com/")[`gh`]. Other hosts are not yet supported.

==== Cached Cloud Builds

*These commands are still experimental.* They are likely change in future versions of Lake based on user feedback. Packages that use Reservoir cloud build archives should enable the `platformIndependent` setting.

Packs the root package's build directory into a gzipped tar archive using `tar`. If a path for the archive is not specified, the archive in the package's Lake directory (`.lake`) and named according to its `buildArchive` setting. This command does not build any artifacts: it only archives what is present. Users should ensure that the desired artifacts are present before running this command.

Unpacks the contents of the gzipped tar archive `archive.tgz` into the root package's build directory. If `archive.tgz` is not specified, the package's `buildArchive` setting is used to determine a filename, and the file is expected in package's Lake directory (`.lake`).

=== Local Caches <lake-cli-cache>

`cache get`, `cache put`, and `cache add` are used to interact with remote cache servers. These commands are *experimental*, and are only useful if the #link(<lake-cache-local>)[local cache] is enabled.

These commands can be configured to use a cache scope, which is a server-specific identifier for a set of build outputs for a package. On Reservoir, scopes are currently identical with GitHub repositories, but may include toolchain and platform information in the future. Other remote caches may use any scope scheme that they want. Cache scopes are specified using the `--scope` option. Cache scopes are not identical to the scopes used to require packages from Reservoir.

Downloads build outputs for packages in the workspace from a remote cache service to the local Lake artifact cache. The cache service used can be specified via the `--service` option. Otherwise, Lake will use the system default, or, if none is configured, Reservoir. See `cache services` for more information on how to configure services.

The cache service used can be specified via the `--service` option. Otherwise, Lake will use the system default, or, if none is configured, Reservoir. The service may be any of the following:

- `reservoir`
- a service #link(<lake-config-cache-services>)[provided by a dependency]
- a service configured through the #link(<lake-system-config>)[Lake system configuration] (see `cache services` for details).

By default, Lake will use Reservoir to download outputs for each package in the root's dependency tree in order. Non-Reservoir dependencies will be skipped. If an input-to-outputs `mappings` file, a `remote-scope`, or a `github-repo` is provided, Lake will instead download build outputs for the root package. In either case, `--package` restricts the download to the outputs of the named package.

For Reservoir, setting `--repo` will cause Lake to look up outputs for the package by a repository name, rather than the package's. This can be used to download outputs for a fork of the Reservoir package (if such artifacts are available). The `--platform` and `--toolchain` options can be used to download artifacts for a different platform/toolchain configuration than Lake detects. For a custom endpoint, the full prefix Lake uses can be set via `--scope`.

If `--rev` is not set, Lake uses the package's current revision to look up artifacts. Lake will download the artifacts for the most recent commit with available mappings. It will backtrack up to `--max-revs`, which defaults to 100. If set to 0, Lake will search the repository's whole history, or as far back as Git will allow.

By default, Lake will download both the input-to-output mappings and the output artifacts for packages. Using `--mappings-only` will cause Lake to only download the mappings and delay downloading artifacts until they are needed. Using `--force-download` will redownload existing files.

While downloading, Lake will continue on when a download for an artifact fails or if the download process for a whole package fails. However, it will report this and exit with a nonzero status code in such cases.

Uploads the input-to-outputs mappings contained in the specified file along with the corresponding output artifacts to a remote cache. By default, the outputs are uploaded for the root package. The option `--package` specifies a different package in the workspace. Together with the `--package` option of `build`, this makes it possible to upload the build outputs of a dependency.

The cache service used can be specified via the `--service` option. If not specified, Lake will use the system default, or error if none is configured. See `cache services` for more information on how to configure services.

Files are uploaded using the AWS Signature Version 4 authentication protocol via `curl`. Thus, the service should generally be an S3-compatible bucket. The authentication key is set via the `LAKE_CACHE_KEY` environment variable.

Since Lake does not currently use cryptographically secure hashes for artifacts and outputs, uploads to the cache are prefixed with a scope to avoid clashes. The scope is controlled by the following options:

#table(
  columns: 2,
  [`--scope``=``<remote-scope>`],
  [Uses the provided scope `<remote-scope>` verbatim],
  [`--repo``=``<github-repo>`],
  [Uses the repository, toolchain, and platform as a scope],
  [`--toolchain``=``<name>`],
  [With `--repo`, sets the toolchain],
  [`--platform``=``<target-triple>`],
  [With `--repo`, sets the platform],
)

With `--repo`, Lake will produce a scope by augmenting the repository with toolchain and platform information as it deems necessary. With `--scope`, Lake will use the specified scope verbatim.

Artifacts are uploaded to the artifact endpoint with a file name derived from their Lake content hash (and prefixed by the repository or scope). The mappings file is uploaded to the revision endpoint with a file name derived from the package's current Git revision (and prefixed by the full scope). As such, the command will warn if the work tree currently has changes.

Reads a list of input-to-output mappings from the provided file and adds them to the local Lake cache. Mappings already in the cache are overwritten unless `--no-overwrite` is specified. The mappings are added for the root package unless `--package` is specified.

If `--service` is provided, the output artifacts can then be fetched lazily from that service during a Lake build. The service may be any of the following:

- `reservoir`
- a service #link(<lake-config-cache-services>)[provided by a dependency]
- a service configured through the #link(<lake-system-config>)[Lake system configuration] (see `cache services` for details).

Since Lake does not currently use cryptographically secure hashes for artifacts and outputs, artifacts in a cache service are prefixed with a scope to avoid clashes. For Reservoir, this scope can either be a package (set via `--scope`) or a repository (set via `--repo`). For S3 services, both options are synonymous.

Deletes the configured Lake artifact cache directory. If a workspace configuration exists, this will delete the cache directory it uses. Otherwise, it will delete the default Lake cache directory for the system.

Prints the name of each configured remote cache service (one per line). Services may be #link(<lake-config-cache-services>)[added by the package configuration or by dependencies]. They can also be added by modifying the #link(<lake-system-config>)[system Lake configuration file], which is usually located at `~/.lake/config.toml` but can be set via the `LAKE_CONFIG` environment variable.

The configuration of the system cache could look something like the following:

```
cache.defaultService = "my-s3"
cache.defaultUploadService = "my-s3"

[[cache.service]]
name = "my-s3"
kind = "s3"
artifactEndpoint = "https://my-s3.com/a0"
revisionEndpoint = "https://my-s3.com/r0"
```

If no `cache.defaultService` is configured, Lake will use Reservoir by default.

Creates `staging-directory` and copies the `mappings` file to it. After this, it copies all artifacts described within the mappings file from the cache to the staging directory. Artifacts already in the staging directory are not overwritten unless `--force-overwrite` is specified. It is an error if any of the artifacts described cannot be found in the cache.

Copies the mappings and artifacts stored in `staging-directory` (e.g., via `cache stage`) back into the cache.

Reads the mappings file located at `outputs.jsonl` within the staging directory and writes the mappings to the Lake cache. Then, it copies the described artifacts from the staging directory into the cache. Mappings and artifacts already in the cache are not overwritten unless `--force-overwrite` is specified.

Uploads the mappings and artifacts stored in `staging-directory` (e.g., via `cache stage`) to a remote service. This works like `cache put`, except that the outputs are taken from the staging directory rather than from the Lake artifact cache.

This command does not configure the workspace, so it does not execute arbitrary user code. As a result, the package's platform and toolchain settings are not detected automatically for `--repo`, and they must be specified with `--platform` and `--toolchain` if they are needed.

The Git revision that the outputs correspond to must be specified with `--rev`.

=== Configuration Files

Translates the loaded package's configuration into another of Lake's supported configuration languages (i.e., either `lean` or `toml`). The produced file is written to `out-file` or, if not provided, the path of the configuration file with the new language's extension. If the output file already exists, Lake will error.

Translation is lossy. It does not preserve comments or formatting and non-declarative configuration is discarded.

== System Configuration <lake-system-config>

Lake's system configuration file specifies configuration values that are applied in all workspaces. By default, it is loaded from `~/.lake/config.toml`, but this path can be overridden by setting the `LAKE_CONFIG` environment variable. If the file does not exist, default values are used.

The system configuration file is used to configure the #link(<lake-cache-remote>)[Lake artifact cache]. It is loaded before any package configuration, and its settings take precedence over those declared by packages.

The cache service used by `cache get` if `--service` is not provided. It must refer to a service defined in this file. If unset, the default is Reservoir.

The cache service used by `cache put` if `--service` is not provided. It must refer to a service defined in this file. If unset, `cache put` requires a `--service` option.

Cache services are specified using the same format as in a TOML-format #link(<lake-config-cache-services>)[package configuration file]. Cache services defined in the system configuration file may be used for uploads with `cache put`.

System Cache Configuration

This system configuration file specifies a cache service named `my-service`. The custom cache service is set to be the default for both `cache get` and `cache put`. Use `--service reservoir` to select Reservoir's cache. Reservoir does not support `cache put`.

```
cache.defaultService = "my-service"
cache.defaultUploadService = "my-service"

[[cache.service]]
name = "my-service"
kind = "s3"
artifactEndpoint = "https://my-service.example.com/a0"
revisionEndpoint = "https://my-service.example.com/r0"
```

== Package Configuration File Format <lake-config>

Lake offers two formats for package configuration files:

/ TOML: The TOML configuration format is fully declarative. Projects that don't include custom targets, facets, or scripts can use the TOML format. Because TOML parsers are available for a wide variety of languages, using this format facilitates integration with tools that are not written in Lean.
/ Lean: The Lean configuration format is more flexible and allows for custom targets, facets, and scripts. It features an embedded domain-specific language for describing the declarative subset of configuration options that is available from the TOML format. Additionally, the Lake API can be used to express build configurations that are outside of the possibilities of the declarative options.

The command `translate-config` can be used to automatically convert between the two formats.

Both formats are processed similarly by Lake, which extracts the package configuration from the configuration file in the form of internal structure types. When the package is configured, the resulting data structures are written to `lakefile.olean` in the build directory.

=== Declarative TOML Format <lake-config-toml>

TOML#footnote[#link("https://toml.io/en/")[_Tom's Obvious Minimal Language_] is a standardized format for configuration files.] configuration files describe the most-used, declarative subset of Lake package configuration files. TOML files denote _tables_, which map keys to values. Values may consist of strings, numbers, arrays of values, or further tables. Because TOML allows considerable flexibility in file structure, this reference documents the values that are expected rather than the specific syntax used to produce them.

The contents of `lakefile.toml` should denote a TOML table that describes a Lean package. This configuration consists of both scalar fields that describe the entire package, as well as the following fields that contain arrays of further tables:

- `require`
- `lean_lib`
- `lean_exe`

Fields that are not part of the configuration tables described here are presently ignored. To reduce the risk of typos, this is likely to change in the future. Field names not used by Lake should not be used to store metadata to be processed by other tools.

==== Package Configuration

The top-level contents of `lakefile.toml` specify the options that apply to the package itself, including metadata such as the name and version, the locations of the files in the workspace, and compiler flags to be used for all targets. The only mandatory field is `name`, which declares the package's name.

A `Package`'s declarative configuration.

These options describe the package. They are used by #link("https://reservoir.lean-lang.org/")[Reservoir] to index and display packages. If a field is left out, Reservoir may use information from the package's GitHub repository to fill in details.

The package's name.

These options control the top-level directory layout of the package and its build directory. Further paths specified by libraries, executables, and targets within the package are relative to these directories.

These options configure how code is built and run in the package. Libraries, executables, and other targets within a package can further add to parts of this configuration.

The CLI commands `test` and `lint` use definitions configured by the workspace's root package to perform testing and linting. The code that is run to perform tests and linting is referred to as the test or lint driver. In Lean configuration files, these can be specified by applying the `@[test_driver]` or `@[lint_driver]` attributes to a Lake script or an executable or library target. In both Lean and TOML configuration files, they can also be configured by setting these options. A target or script `TGT` from a dependency `PKG` can be specified as a test or lint driver using the string `"PKG/TGT"` Setting `builtinLint` to `true` causes `lint` to also run #cross-link("/chapters/27-linters/02-linting-workflows.typ")[Lean's built-in linters], and `checks` lists the modules that provide #cross-link("/chapters/27-linters/03-implementing-linters.typ")[package code quality checks].

These options define a cloud release for the package, as described in the section on #link(<lake-github>)[GitHub release builds].

The names of the package's targets to build by default
(i.e., on a bare `lake build` of the package).

*For internal use.* Whether this package is Lean itself.

An `Array` of target names to build whenever the package is used.

Whether to compile each of the package's module into a native shared library
that is loaded whenever the module is imported. This speeds up evaluation of
metaprograms and enables the interpreter to run functions marked `@[extern]`.

Defaults to `false`.

Additional arguments to pass to the Lean language server
(i.e., `lean --server`) launched by `lake serve`, both for this package and
also for any packages browsed from this one in the same session.

The directory containing the package's Lean source files.
Defaults to the package's directory.

(This will be passed to `lean` as the `-R` option.)

The directory to which Lake should output the package's build results.
Defaults to `defaultBuildDir` (i.e., `.lake/build`).

The build subdirectory to which Lake should output the package's
binary Lean libraries (e.g., `.olean`, `.ilean` files).
Defaults to  `defaultLeanLibDir` (i.e., `lib`).

The build subdirectory to which Lake should output the package's
native libraries (e.g., `.a`, `.so`, `.dll` files).
Defaults to `defaultNativeLibDir` (i.e., `lib`).

The build subdirectory to which Lake should output the package's binary executable.
Defaults to `defaultBinDir` (i.e., `bin`).

The build subdirectory to which Lake should output
the package's intermediary results (e.g., `.c` and `.o` files).
Defaults to `defaultIrDir` (i.e., `ir`).

The URL of the GitHub repository to upload and download releases of this package.
If `none` (the default), for downloads, Lake uses the URL the package was download
from (if it is a dependency) and for uploads, uses `gh`'s default.

A custom name for the build archive for the GitHub cloud release.
If `none` (the default), Lake defaults to `{(pkg-)name}-{System.Platform.target}.tar.gz`.

Whether to prefer downloading a prebuilt release (from GitHub) rather than
building this package from the source when this package is used as a dependency.

A cache service hosting build caches for this package.

If set, `lake cache get` will use this service by default when fetching build caches for this
package. When this package is a dependency, Lake will automatically try to fetch output mappings
from this service before building the package's targets. If successful, artifacts will then be
downloaded from the service on demand during the build.

*Note:* The specified service must be configured with `hasPackageScopes = false`.

The name of the script, executable, or library by `lake test` when
this package is the workspace root. To point to a definition in another
package, use the syntax `<pkg>/<def>`.

A script driver will be run by `lake test` with the arguments
configured in `testDriverArgs`  followed by any specified on the CLI
(e.g., via  `lake lint -- <args>...`). An executable driver will be built
and then run like a script. A library will just be built.

Arguments to pass to the package's test driver.
These arguments will come before those passed on the command line via
`lake test -- <args>...`.

The name of the script or executable used by `lake lint` when this package
is the workspace root. To point to a definition in another package, use the
syntax `<pkg>/<def>`.

A script driver will be run by `lake lint` with the arguments
configured in `lintDriverArgs` followed by any specified on the CLI
(e.g., via  `lake lint -- <args>...`). An executable driver will be built
and then run like a script.

Arguments to pass to the package's linter.
These arguments will come before those passed on the command line via
`lake lint -- <args>...`.

The package version. Versions have the form:

```
v!"<major>.<minor>.<patch>[-<specialDescr>]"
```

A version with a `-` suffix is considered a "prerelease".

Lake suggest the following guidelines for incrementing versions:

- *Major version increment* _(e.g., v1.3.0 → v2.0.0)_
  Indicates significant breaking changes in the package.
  Package users are not expected to update to the new version
  without manual intervention.
- *Minor version increment* _(e.g., v1.3.0 → v1.4.0)_
  Denotes notable changes that are expected to be
  generally backwards compatible.
  Package users are expected to update to this version automatically
  and should be able to fix any breakages and/or warnings easily.
- *Patch version increment* _(e.g., v1.3.0 → v1.3.1)_
  Reserved for bug fixes and small touchups.
  Package users are expected to update automatically and should not expect
  significant breakage, except in the edge case of users relying on the
  behavior of patched bugs.

*Note that backwards-incompatible changes may occur at any version increment.*
The is because the current nature of Lean (e.g., transitive imports,
rich metaprogramming, reducibility in proofs), makes it infeasible to
define a completely stable interface for a package.
Instead, the different version levels indicate a change's intended significance
and how difficult migration is expected to be.

Versions of form the `0.x.x` are considered development versions prior to
first official release. Like prerelease, they are not expected to closely
follow the above guidelines.

Packages without a defined version default to `0.0.0`.

Git tags of this package's repository that should be treated as versions.
Package indices (e.g., Reservoir) can make use of this information to determine
the Git revisions corresponding to released versions.

Defaults to tags that are "version-like".
That is, start with a `v` followed by a digit.

A short description for the package (e.g., for Reservoir).

Custom keywords associated with the package.
Reservoir can make use of a package's keywords to group related packages
together and make it easier for users to discover them.

Good keywords include the domain (e.g., `math`, `software-verification`,
`devtool`), specific subtopics (e.g., `topology`,  `cryptology`), and
significant implementation details (e.g., `dsl`, `ffi`, `cli`).
For instance, Lake's keywords could be `devtool`, `cli`, `dsl`,
`package-manager`, and `build-system`.

A URL to information about the package.

Reservoir will already include a link to the package's GitHub repository
(if the package is sourced from there). Thus, users are advised to specify
something else for this (if anything).

The package's license (if one).
Should be a valid #link("https://spdx.github.io/spdx-spec/v3.0/annexes/SPDX-license-expressions/")[SPDX License Expression].

Reservoir requires that packages uses an OSI-approved license to be
included in its index, and currently only supports single identifier
SPDX expressions. For, a list of OSI-approved SPDX license identifiers,
see the #link("https://spdx.org/licenses/")[SPDX LIcense List].

Files containing licensing information for the package.

These should be the license files that users are expected to include when
distributing package sources, which may be more then one file for some licenses.
For example, the Apache 2.0 license requires the reproduction of a `NOTICE`
file along with the license (if such a file exists).

Defaults to `#["LICENSE"]`.

The path to the package's README.

A README should be a Markdown file containing an overview of the package.
Reservoir displays the rendered HTML of this file on a package's page.
A nonstandard location can be used to provide a different README for Reservoir
and GitHub.

Defaults to `README.md`.

Whether Reservoir should include the package in its index.
When set to `false`, Reservoir will not add the package to its index
and will remove it if it was already there (when Reservoir is next updated).

Whether to enables Lake's local, offline artifact cache for the package.

Artifacts (i.e., build products) of packages will be shared across
local copies by storing them in a cache associated with the Lean toolchain.
This can significantly reduce initial build times and disk space usage when
working with multiple copies of large projects or large dependencies.

As a caveat, build targets which support the artifact cache will not be stored
in their usual location within the build directory. Thus, projects with custom build
scripts that rely on specific location of artifacts may wish to disable this feature.

If `none` (the default), this will fallback to (in order):

- The `LAKE_ARTIFACT_CACHE` environment variable (if set).
- The workspace root's `enableArtifactCache` configuration (if set and this package is a dependency).
- *Lake's default*: The package can use artifacts from the cache, but cannot write to it.

Whether, when the local artifact cache is enabled, Lake should copy all cached
artifacts into the build directory. This ensures the build results are available
to external consumers who expect them in the build directory.

If `none` (the default), this will fallback to (in order):

- The `LAKE_RESTORE_ARTIFACTS` environment variable (if set).
- The workspace root's `restoreAllArtifacts` configuration (if set and this package is a dependency).
- *Lake's default*: `false`.

Whether native libraries (of this package) should be prefixed with `lib` on Windows.

Unlike Unix, Windows does not require native libraries to start with `lib` and,
by convention, they usually do not. However, for consistent naming across all platforms,
users may wish to enable this.

Defaults to `false`.

Whether downstream packages can `import all` modules of this package.

If enabled, downstream users will be able to access the `private` internals of modules,
including definition bodies not marked as `@[expose]`.
This may also, in the future, prevent compiler optimization which rely on `private`
definitions being inaccessible outside their own package.

Defaults to `false`.

Whether to run Lake's built-in linter on the package.

- `true` — Always run built-in lints. When a lint driver is also configured,
  built-in lints run before the driver.
- `false` — Never run built-in lints by default. `lake check-lint` will exit
  with a nonzero code if no lint driver is configured either.
- `none` (default) — Currently equivalent to `false`. In a future release, `none`
  will run built-in lints when no lint driver is configured (i.e., act like `true`
  as a fallback).

Additional modules imported for each environment
used in running code quality checks.

Whether this package is expected to function only on a single toolchain
(the package's toolchain).

This informs Lake's toolchain update procedure (in `lake update`) to prioritize
this package's toolchain. It also avoids the need to separate input-to-output mappings
for this package by toolchain version in the Lake cache.

Defaults to `false`.

The directory to which Lake should download remote dependencies.
Defaults to `defaultPackagesDir` (i.e., `.lake/packages`).

The mode in which the modules should be built (e.g., `debug`, `release`).
Defaults to `release`.

An `Array` of additional options to pass to both the Lean language server
(i.e., `lean --server`) launched by `lake serve` and to `lean` when compiling
a module's Lean source files.

Additional arguments to pass to `lean`
when compiling a module's Lean source files.

Additional arguments to pass to `lean`
when compiling a module's Lean source files.

Unlike `moreLeanArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLeanArgs`.

Additional arguments to pass to `leanc`
when compiling a module's C source files generated by `lean`.

Lake already passes some flags based on the `buildType`,
but you can change this by, for example, adding `-O0` and `-UNDEBUG`.

Additional options to pass to the Lean language server
(i.e., `lean --server`) launched by `lake serve`.

Additional arguments to pass to `leanc`
when compiling a module's C source files generated by `lean`.

Unlike `moreLeancArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLeancArgs`.

Additional target objects to use when linking (both static and shared).
These will come _after_ the paths of native facets.

Additional target libraries to pass to `leanc` when linking
(e.g., for shared libraries or binary executables).
These will come _after_ the paths of other link objects.

Additional arguments to pass to `leanc` when linking (e.g., for shared
libraries or binary executables). These will come _after_ the paths of
the linked objects.

Additional arguments to pass to `leanc` when linking (e.g., for shared
libraries or binary executables). These will come _after_ the paths of
the linked objects.

Unlike `moreLinkArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLinkArgs`.

Asserts whether Lake should assume Lean modules are platform-independent.

- If `false`, Lake will add `System.Platform.target` to the module traces
  within the code unit (e.g., package or library). This will force Lean code
  to be re-elaborated on different platforms.
- If `true`, Lake will exclude platform-dependent elements
  (e.g., precompiled modules, external libraries) from a module's trace,
  preventing re-elaboration on different platforms. Note that this will not
  effect  modules outside the code unit in question. For example, a
  platform-independent package which depends on a platform-dependent library
  will still be platform-dependent.
- If `none`, Lake will construct traces as natural. That is, it will include
  platform-dependent artifacts in the trace if they module depends on them,
  but otherwise not force modules to be platform-dependent.

There is no check  for correctness here, so a configuration can lie
and Lake will not catch it. Defaults to `none`.

Whether to compile the imports of modules into native shared libraries that
are loaded when the module is built. This speeds up evaluation of metaprograms
and enables the interpreter to run functions marked `@[extern]`.

Defaults to `false`.

Whether this package or library should be considered designed for use with the module system.

If enabled, Lake emits a warning whenever a module imports a module of this code unit without
itself using the module system (i.e., without a `module` header). This applies both to downstream
consumers and to non-module files within the same package, signalling that the code unit's API
expects the visibility and elaboration semantics of the module system.

Importers can opt out of the warning by setting `allowNonModules := true` on their own package or
library.

Defaults to `false`.

Whether this package or library permits non-module-system files without warning.

By default, when a non-module-system file in this code unit imports a module from a code unit that
has set `requiresModuleSystem` (which may include this one itself), Lake emits a warning. Setting
this to `true` suppresses those warnings, declaring that the code unit is knowingly mixing
non-module-system files with module-system dependencies.

Defaults to `false`.

Minimal TOML Package Configuration

The minimal TOML configuration for a Lean package sets only the package's name, using the default values for all other fields. This package contains no targets, so there is no code to be built.

```
name = "example-package"
```

Library TOML Package Configuration

The minimal TOML configuration for a Lean package sets the package's name and defines a library target. This library is named `Sorting`, and its modules are expected under the `Sorting.*` hierarchy.

```
name = "example-package"
defaultTargets = ["Sorting"]

[[lean_lib]]
name = "Sorting"
```

==== Dependencies

Dependencies are specified in the `[[require]]` field array of a package configuration, which specifies both the name and the source of each package. There are three kinds of sources:

- #link("https://reservoir.lean-lang.org/")[Reservoir], or an alternative package registry
- Git repositories, which may be local paths or URLs
- Local paths

A `Dependency` of a package.
It specifies a package which another package depends on.
This encodes the information contained in the `require` DSL syntax.

The `path` and `git` fields specify an explicit source for a dependency. If neither are provided, then the dependency is fetched from #link("https://reservoir.lean-lang.org/")[Reservoir], or an alternative registry if one has been configured. The `scope` field is required when fetching a package from Reservoir.

A dependency on the local filesystem, specified by its path.

A dependency in a Git repository, specified either by its URL as a string or by a table with the keys:

- `url`: the repository URL
- `subDir`: the subdirectory of the Git repository that contains the package's source code

For Git or Reservoir dependencies, this field specifies the Git revision, which may be a branch name, a tag name, or a specific hash. On Reservoir, the `version` field takes precedence over this field.

A dependency source, specified as a self-contained table, which is used when neither the `git` nor the `path` key is present. The key `type` should be either the string `"git"` or the string `"path"`. If the type is `"path"`, then there must be a further key `"path"` whose value is a string that provides the location of the package on disk. If the type is `"git"`, then the following keys should be present:

- `url`: the repository URL
- `rev`: the Git revision, which may be a branch name, a tag name, or a specific hash (optional)
- `subDir`: the subdirectory of the Git repository that contains the package's source code

The target version of the dependency.

The package name of the dependency.
This name must match the one declared in its configuration file,
as that name is used to index its target data types. For this reason,
the package name must also be unique across packages in the dependency graph.

An additional qualifier used to distinguish packages of the same
name in a Lake registry. On Reservoir, this is the package owner.

Requiring Packages from Reservoir

The package `example` can be required from Reservoir using this TOML configuration:

```
[[require]]
name = "example"
version = "≥2.12.0"
scope = "exampleDev"
```

Requiring Packages from Git

The package `example` can be required from a Git repository using this TOML configuration:

```
[[require]]
name = "example"
git = "https://git.example.com/example.git"
rev = "main"
version = "≥2.12.0"
```

In particular, the package will be checked out from the `main` branch, and the version number specified in the package's configuration should be at least `2.12.0`.

Requiring Packages from a Git tag

The package `example` can be required from the tag `v2.12` in a Git repository using this TOML configuration:

```
[[require]]
name = "example"
git = "https://git.example.com/example.git"
rev = "v2.12"
```

The version number specified in the package's configuration is not used.

Requiring Reservoir Packages from a Git tag

The package `example`, found using Reservoir, can be required from the tag `v2.12` in its Git repository using this TOML configuration:

```
[[require]]
name = "example"
rev = "v2.12"
scope = "exampleDev"
```

The version number specified in the package's configuration is not used.

Requiring Packages from Paths

The package `example` can be required from the local path `../example` using this TOML configuration:

```
[[require]]
name = "example"
path = "../example"
```

Dependencies on local paths are useful when developing multiple packages in a single repository, or when testing whether a change to a dependency fixes a bug in a downstream package.

Sources as Tables

The information about the package source can be written in an explicit table.

```
[[require]]
name = "example"
source = {type = "git", url = "https://example.com/example.git"}
```

==== Library Targets

Library targets are expected in the `lean_lib` array of tables.

A Lean library's declarative configuration.

The library's name, which is typically the same as its single module root.

The subdirectory of the package's source directory containing the library's
Lean source files. Defaults simply to said `srcDir`.

(This will be passed to `lean` as the `-R` option.)

The root module(s) of the library.
Submodules of these roots (e.g., `Lib.Foo` of `Lib`) are considered
part of the library.
Defaults to a single root of the target's name.

The name of the library artifact.
Used as a base for the file names of its static and dynamic binaries.
Defaults to the mangled name of the target.

Whether static and shared binaries of this library should be prefixed with `lib` on Windows.

Unlike Unix, Windows does not require native libraries to start with `lib` and,
by convention, they usually do not. However, for consistent naming across all platforms,
users may wish to enable this.

Defaults to `false`.

An `Array` of targets to build before the executable's modules.

*Deprecated. Use `needs` instead.*
An `Array` of target names to build before the library's modules.

Whether to compile the library into a native shared library that is loaded
whenever one of its modules is imported by a module outside the library.
This speeds up evaluation of metaprograms and enables the interpreter to run
functions marked `@[extern]`.

Defaults to `false`.

Whether to compile each of the library's modules into a native shared library
that is loaded whenever the module is imported. This speeds up evaluation of
metaprograms and enables the interpreter to run functions marked `@[extern]`.

This implies `precompileImports` and `precompileLibrary`.

Defaults to `false`.

An `Array` of library facets to build on a bare `lake build` of the library.
For example, `#[LeanLib.sharedFacet]` will build the shared library facet.

Whether downstream packages can `import all` modules of this library.

If enabled, downstream users will be able to access the `private` internals of modules,
including definition bodies not marked as `@[expose]`.
This may also, in the future, prevent compiler optimization which rely on `private`
definitions being inaccessible outside their own package.

Defaults to `false`.

The mode in which the modules should be built (e.g., `debug`, `release`).
Defaults to `release`.

An `Array` of additional options to pass to both the Lean language server
(i.e., `lean --server`) launched by `lake serve` and to `lean` when compiling
a module's Lean source files.

Additional arguments to pass to `lean`
when compiling a module's Lean source files.

Additional arguments to pass to `lean`
when compiling a module's Lean source files.

Unlike `moreLeanArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLeanArgs`.

Additional arguments to pass to `leanc`
when compiling a module's C source files generated by `lean`.

Lake already passes some flags based on the `buildType`,
but you can change this by, for example, adding `-O0` and `-UNDEBUG`.

Additional options to pass to the Lean language server
(i.e., `lean --server`) launched by `lake serve`.

Additional arguments to pass to `leanc`
when compiling a module's C source files generated by `lean`.

Unlike `moreLeancArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLeancArgs`.

Additional target objects to use when linking (both static and shared).
These will come _after_ the paths of native facets.

Additional target libraries to pass to `leanc` when linking
(e.g., for shared libraries or binary executables).
These will come _after_ the paths of other link objects.

Additional arguments to pass to `leanc` when linking (e.g., for shared
libraries or binary executables). These will come _after_ the paths of
the linked objects.

Additional arguments to pass to `leanc` when linking (e.g., for shared
libraries or binary executables). These will come _after_ the paths of
the linked objects.

Unlike `moreLinkArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLinkArgs`.

Asserts whether Lake should assume Lean modules are platform-independent.

- If `false`, Lake will add `System.Platform.target` to the module traces
  within the code unit (e.g., package or library). This will force Lean code
  to be re-elaborated on different platforms.
- If `true`, Lake will exclude platform-dependent elements
  (e.g., precompiled modules, external libraries) from a module's trace,
  preventing re-elaboration on different platforms. Note that this will not
  effect  modules outside the code unit in question. For example, a
  platform-independent package which depends on a platform-dependent library
  will still be platform-dependent.
- If `none`, Lake will construct traces as natural. That is, it will include
  platform-dependent artifacts in the trace if they module depends on them,
  but otherwise not force modules to be platform-dependent.

There is no check  for correctness here, so a configuration can lie
and Lake will not catch it. Defaults to `none`.

Whether to compile the imports of modules into native shared libraries that
are loaded when the module is built. This speeds up evaluation of metaprograms
and enables the interpreter to run functions marked `@[extern]`.

Defaults to `false`.

Whether this package or library should be considered designed for use with the module system.

If enabled, Lake emits a warning whenever a module imports a module of this code unit without
itself using the module system (i.e., without a `module` header). This applies both to downstream
consumers and to non-module files within the same package, signalling that the code unit's API
expects the visibility and elaboration semantics of the module system.

Importers can opt out of the warning by setting `allowNonModules := true` on their own package or
library.

Defaults to `false`.

Whether this package or library permits non-module-system files without warning.

By default, when a non-module-system file in this code unit imports a module from a code unit that
has set `requiresModuleSystem` (which may include this one itself), Lake emits a warning. Setting
this to `true` suppresses those warnings, declaring that the code unit is knowingly mixing
non-module-system files with module-system dependencies.

Defaults to `false`.

Minimal Library Target

This library declaration supplies only a name:

```
[[lean_lib]]
name = "TacticTools"
```

The library's source is located in the package's default source directory, in the module hierarchy rooted at `TacticTools`.

Configured Library Target

This library declaration supplies more options:

```
[[lean_lib]]
name = "TacticTools"
srcDir = "src"
precompileModules = true
```

The library's source is located in the directory `src`, in the module hierarchy rooted at `TacticTools`. If its modules are accessed at elaboration time, they will be compiled to native code and linked in, rather than run in the interpreter.

==== Executable Targets

A Lean executable's declarative configuration.

The executable's name.

The subdirectory of the package's source directory containing the executable's
Lean source file. Defaults simply to said `srcDir`.

(This will be passed to `lean` as the `-R` option.)

The root module of the binary executable.
Should include a `main` definition that will serve
as the entry point of the program.

The root is built by recursively building its
local imports (i.e., fellow modules of the workspace).

Defaults to the name of the target.

The name of the binary executable.
Defaults to the target name with any `.` replaced with a `-`.

An `Array` of targets to build before the executable's modules.

*Deprecated. Use `needs` instead.*
An `Array` of target names to build before the executable's modules.

Enables the executable to interpret Lean files (e.g., via
`Lean.Elab.runFrontend`) by exposing symbols within the  executable
to the Lean interpreter.

Implementation-wise, on Windows, the Lean shared libraries are linked
to the executable and, on other systems, the executable is linked with
`-rdynamic`. This increases the size of the binary on Linux and, on Windows,
requires `libInit_shared.dll` and `libleanshared.dll` to  be co-located
with the executable or part of `PATH` (e.g., via `lake exe`). Thus, this
feature should only be enabled when necessary.

Defaults to `false`.

The mode in which the modules should be built (e.g., `debug`, `release`).
Defaults to `release`.

An `Array` of additional options to pass to both the Lean language server
(i.e., `lean --server`) launched by `lake serve` and to `lean` when compiling
a module's Lean source files.

Additional arguments to pass to `lean`
when compiling a module's Lean source files.

Additional arguments to pass to `lean`
when compiling a module's Lean source files.

Unlike `moreLeanArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLeanArgs`.

Additional arguments to pass to `leanc`
when compiling a module's C source files generated by `lean`.

Lake already passes some flags based on the `buildType`,
but you can change this by, for example, adding `-O0` and `-UNDEBUG`.

Additional options to pass to the Lean language server
(i.e., `lean --server`) launched by `lake serve`.

Additional arguments to pass to `leanc`
when compiling a module's C source files generated by `lean`.

Unlike `moreLeancArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLeancArgs`.

Additional target objects to use when linking (both static and shared).
These will come _after_ the paths of native facets.

Additional target libraries to pass to `leanc` when linking
(e.g., for shared libraries or binary executables).
These will come _after_ the paths of other link objects.

Additional arguments to pass to `leanc` when linking (e.g., for shared
libraries or binary executables). These will come _after_ the paths of
the linked objects.

Additional arguments to pass to `leanc` when linking (e.g., for shared
libraries or binary executables). These will come _after_ the paths of
the linked objects.

Unlike `moreLinkArgs`, these arguments do not affect the trace
of the build result, so they can be changed without triggering a rebuild.
They come _before_ `moreLinkArgs`.

Asserts whether Lake should assume Lean modules are platform-independent.

- If `false`, Lake will add `System.Platform.target` to the module traces
  within the code unit (e.g., package or library). This will force Lean code
  to be re-elaborated on different platforms.
- If `true`, Lake will exclude platform-dependent elements
  (e.g., precompiled modules, external libraries) from a module's trace,
  preventing re-elaboration on different platforms. Note that this will not
  effect  modules outside the code unit in question. For example, a
  platform-independent package which depends on a platform-dependent library
  will still be platform-dependent.
- If `none`, Lake will construct traces as natural. That is, it will include
  platform-dependent artifacts in the trace if they module depends on them,
  but otherwise not force modules to be platform-dependent.

There is no check  for correctness here, so a configuration can lie
and Lake will not catch it. Defaults to `none`.

Whether to compile the imports of modules into native shared libraries that
are loaded when the module is built. This speeds up evaluation of metaprograms
and enables the interpreter to run functions marked `@[extern]`.

Defaults to `false`.

Whether this package or library should be considered designed for use with the module system.

If enabled, Lake emits a warning whenever a module imports a module of this code unit without
itself using the module system (i.e., without a `module` header). This applies both to downstream
consumers and to non-module files within the same package, signalling that the code unit's API
expects the visibility and elaboration semantics of the module system.

Importers can opt out of the warning by setting `allowNonModules := true` on their own package or
library.

Defaults to `false`.

Whether this package or library permits non-module-system files without warning.

By default, when a non-module-system file in this code unit imports a module from a code unit that
has set `requiresModuleSystem` (which may include this one itself), Lake emits a warning. Setting
this to `true` suppresses those warnings, declaring that the code unit is knowingly mixing
non-module-system files with module-system dependencies.

Defaults to `false`.

Minimal Executable Target

This executable declaration supplies only a name:

```
[[lean_exe]]
name = "trustworthytool"
```

The executable's `main` function is expected in a module named `trustworthytool.lean` in the package's default source file path. The resulting executable is named `trustworthytool`.

Configured Executable Target

The name `trustworthy-tool` is not a valid Lean name due to the dash (`-`). To use this name for an executable target, an explicit module root must be supplied. Even though `trustworthy-tool` is a perfectly acceptable name for an executable, the target also specifies that the result of compilation and linking should be named `tt`.

```
[[lean_exe]]
name = "trustworthy-tool"
root = "TrustworthyTool"
exeName = "tt"
```

The executable's `main` function is expected in a module named `TrustworthyTool.lean` in the package's default source file path.

==== Cache Services <lake-config-cache-services>

Cache services for a package are declared by adding entries to the `[[cache_service]]` table array. Each entry in the array defines a remote cache service that is accessible both in the current workspace and in downstream packages. This service can be used to provide cached build artifacts to users. Unlike cache services that are defined in the #link(<lake-system-config>)[Lake system configuration file], they are read-only; package developers who provide cache services to users should define the services in their Lake system configuration file to enable #link(<lake-cache-remote>)[pushing].

The service's name, as passed to `--service`. Required.

For S3 cache services, this field's value is always `"s3"`. Use `"reservoir"` for Reservoir-style cache services' `kind` field. This field is required.

The base URL from which build artifacts are downloaded. Required.

The base URL from which each Git commit's mappings are downloaded. Required.

Whether the service locates artifacts and revisions under different per-package scopes.

The service's name, as passed to `--service`. Required.

For Reservoir-style cache services, this field's value is always `"reservoir"`. Use `"s3"` for S3 cache services' `kind` field. This field is required.

The base URL of the service's Reservoir-compatible API. Required.

Package Cache Services

This package declares two cache services: an S3 service named `my-s3` and a Reservoir service named `my-reservoir`.

```
name = "example-package"

[[cache_service]]
name = "my-s3"
kind = "s3"
artifactEndpoint = "https://my-s3.example.com/a0"
revisionEndpoint = "https://my-s3.example.com/r0"

[[cache_service]]
name = "my-reservoir"
kind = "reservoir"
apiEndpoint = "https://reservoir.example.com/api/v1"
```

In a workspace that contains this package, `cache services` lists both services, marked `(from example-package)`. A user downloads from the S3 service with `cache get` by passing `--service` `my-s3` together with the scope that the package's maintainers publish.

=== Lean Format <lake-config-lean>

The Lean format for Lake package configuration files provides a domain-specific language for the declarative features that are supported in the TOML format. Additionally, it provides the ability to write Lean code to implement any necessary build logic that is not expressible declaratively. The Lean configuration file is named `lakefile.lean`.

Because the Lean format is a Lean source file, it can be edited using all the features of the Lean language server. Additionally, Lean's metaprogramming framework allows elaboration-time side effects to be used to implement features such as configuration steps that are conditional on the current platform. However, a consequence of the Lean configuration format being a Lean file is that it is not feasible to process such files using tools that are not themselves written in Lean.

==== Declarative Fields

The declarative subset of the Lean configuration format uses sequences of declaration fields to specify configuration options.

Declarative Fields

A field assignment in a declarative configuration.

==== Packages

Package Configuration

There can only be one `package` declaration per Lake configuration file. The defined package configuration will be available for reference as `_package`.

Post-Update Hooks

Declare a post-`lake update` hook for the package.
Runs the monadic action is after a successful `lake update` execution
in this package or one of its downstream dependents.

*Example*

This feature enables Mathlib to synchronize the Lean toolchain and run
`cache get` after a `lake update`:

```
lean_exe cache
post_update pkg do
  let wsToolchainFile := (← getRootPackage).dir / "lean-toolchain"
  let mathlibToolchain ← IO.FS.readFile <| pkg.dir / "lean-toolchain"
  IO.FS.writeFile wsToolchainFile mathlibToolchain
  let exeFile ← runBuild cache.fetch
  let exitCode ← env exeFile.toString #["get"]
  if exitCode ≠ 0 then
    error s!"{pkg.name}: failed to fetch cache"
```

==== Dependencies

Dependencies are specified using the `require` declaration.

Requiring Packages

The `@` clause specifies a package version, which is used when requiring a package from #link("https://reservoir.lean-lang.org/")[Reservoir]. The version may either be a string that specifies the version declared in the package's `version` field, or a specific Git revision. Git revisions may be branch names, tag names, or commit hashes.

The optional `Lake.DSL.fromClause` specifies a package source other than Reservoir, which may be either a Git repository or a local path.

The `with` clause specifies a `NameMap String` of Lake options that will be used to configure the dependency. This is equivalent to passing `-K` options to `build` when building the dependency on the command line.

Package Sources

Specifies a specific source from which to draw the package dependency.
Dependencies that are downloaded from a remote source or copied from a
relative path will be placed into the workspace's `packagesDir`.

*Path Dependencies*

```
from [copy] <path>
```

Lake locates the package at a fixed `path` relative to the requiring
package's directory. With `copy`, the package will be loaded from a local
workspace copy rather than being loaded directly from the source.

*Git Dependencies*

```
from git <url> [@ <rev>] [/ <subDir>]
```

Lake clones the Git repository available at the specified fixed Git `url`,
and checks out the specified revision `rev`. The revision can be a commit hash,
branch, or tag. If none is provided, Lake defaults to `master`. After checkout,
Lake loads the package located in `subDir` (or the repository root if no
subdirectory is specified).

==== Targets

Targets are typically added to the set of default targets by applying the `default_target` attribute, rather than by explicitly listing them.

Specifying Default Targets

Marks a target as a default, to be built when no other target is specified.

===== Libraries

Library Targets

To define a library in which all configurable fields have their default values, use `lean_lib` with no further fields.

The default configuration can be modified by providing the new values.

The fields of `lean_lib` are those of the `LeanLibConfig` structure.

A Lean library's declarative configuration.

```lean
Lake.LeanLibConfig.mk
```

The subdirectory of the package's source directory containing the library's
Lean source files. Defaults simply to said `srcDir`.

(This will be passed to `lean` as the `-R` option.)

The root module(s) of the library.
Submodules of these roots (e.g., `Lib.Foo` of `Lib`) are considered
part of the library.
Defaults to a single root of the target's name.

An `Array` of module `Glob`s to build for the library.
Defaults to a `Glob.one` of each of the library's  `roots`.

Submodule globs build every source file within their directory.
Local imports of glob'ed files (i.e., fellow modules of the workspace) are
also recursively built.

The name of the library artifact.
Used as a base for the file names of its static and dynamic binaries.
Defaults to the mangled name of the target.

Whether static and shared binaries of this library should be prefixed with `lib` on Windows.

Unlike Unix, Windows does not require native libraries to start with `lib` and,
by convention, they usually do not. However, for consistent naming across all platforms,
users may wish to enable this.

Defaults to `false`.

An `Array` of targets to build before the executable's modules.

*Deprecated. Use `needs` instead.*
An `Array` of target names to build before the library's modules.

Whether to compile the library into a native shared library that is loaded
whenever one of its modules is imported by a module outside the library.
This speeds up evaluation of metaprograms and enables the interpreter to run
functions marked `@[extern]`.

Defaults to `false`.

Whether to compile each of the library's modules into a native shared library
that is loaded whenever the module is imported. This speeds up evaluation of
metaprograms and enables the interpreter to run functions marked `@[extern]`.

This implies `precompileImports` and `precompileLibrary`.

Defaults to `false`.

An `Array` of library facets to build on a bare `lake build` of the library.
For example, `#[LeanLib.sharedFacet]` will build the shared library facet.

The module facets to build and combine into the library's static
and shared libraries. If `shouldExport` is true, the module facets should
export any symbols a user may expect to lookup in the library. For example,
the Lean interpreter will use exported symbols in linked libraries.

Defaults to a singleton of `Module.oExportFacet` (if `shouldExport`) or
`Module.oFacet`. That is, the  object files compiled from the Lean sources,
potentially with exported Lean symbols.

Whether downstream packages can `import all` modules of this library.

If enabled, downstream users will be able to access the `private` internals of modules,
including definition bodies not marked as `@[expose]`.
This may also, in the future, prevent compiler optimization which rely on `private`
definitions being inaccessible outside their own package.

Defaults to `false`.

===== Executables

Executable Targets

To define an executable in which all configurable fields have their default values, use `lean_exe` with no further fields.

The default configuration can be modified by providing the new values.

The fields of `lean_exe` are those of the `LeanExeConfig` structure.

A Lean executable's declarative configuration.

```lean
Lake.LeanExeConfig.mk
```

The subdirectory of the package's source directory containing the executable's
Lean source file. Defaults simply to said `srcDir`.

(This will be passed to `lean` as the `-R` option.)

The root module of the binary executable.
Should include a `main` definition that will serve
as the entry point of the program.

The root is built by recursively building its
local imports (i.e., fellow modules of the workspace).

Defaults to the name of the target.

The name of the binary executable.
Defaults to the target name with any `.` replaced with a `-`.

An `Array` of targets to build before the executable's modules.

*Deprecated. Use `needs` instead.*
An `Array` of target names to build before the executable's modules.

Enables the executable to interpret Lean files (e.g., via
`Lean.Elab.runFrontend`) by exposing symbols within the  executable
to the Lean interpreter.

Implementation-wise, on Windows, the Lean shared libraries are linked
to the executable and, on other systems, the executable is linked with
`-rdynamic`. This increases the size of the binary on Linux and, on Windows,
requires `libInit_shared.dll` and `libleanshared.dll` to  be co-located
with the executable or part of `PATH` (e.g., via `lake exe`). Thus, this
feature should only be enabled when necessary.

Defaults to `false`.

The module facets to build and combine into the executable.
If `shouldExport` is true, the module facets should export any symbols
a user may expect to lookup in the executable. For example, the Lean
interpreter will use exported symbols in the executable. Thus, `shouldExport`
will be `true` if `supportInterpreter := true`.

Defaults to a singleton of `Module.oExportFacet` (if `shouldExport`) or
`Module.oFacet`. That is, the  object file compiled from the Lean source,
potentially with exported Lean symbols.

===== External Libraries

Because external libraries may be written in any language and require arbitrary build steps, they are defined as programs written in the `FetchM` monad that produce a `Job`. External library targets should produce a build job that carries out the build and then returns the location of the resulting static library. For the external library to link properly when `precompileImports` or `precompileModules` is on, the static library produced by an `extern_lib` target must follow the platform's naming conventions for libraries (i.e., be named `foo.a` on Windows or `libfoo.a` on Unix-like systems). The utility function `Lake.nameToStaticLib` converts a library name into its proper file name for current platform.

External Library Targets

Define a new external library target for the package. Has one form:

```
extern_lib «target-name» (pkg : NPackage _package.name) :=
  /- build term of type `FetchM (Job FilePath)` -/
```

The `pkg` parameter (and its type specifier) is optional.
It is of type `NPackage _package.name` to provably demonstrate the package
provided is the package in which the target is defined.

The term should build the external library's *static* library.

===== Custom Targets <lake-config-custom-target>

Custom targets may be used to define any incrementally-built artifact whatsoever, using the Lake API.

Custom Targets

Define a new external library target for the package. Has one form:

```
extern_lib «target-name» (pkg : NPackage _package.name) :=
  /- build term of type `FetchM (Job FilePath)` -/
```

The `pkg` parameter (and its type specifier) is optional.
It is of type `NPackage _package.name` to provably demonstrate the package
provided is the package in which the target is defined.

The term should build the external library's *static* library.

===== Custom Facets

Custom facets allow additional artifacts to be incrementally built from a module, library, or package.

Custom Package Facets

Package facets allow the production of an artifact or set of artifacts from a whole package. The Lake API makes it possible to query a package for its libraries; thus, one common use for a package facet is to build a given facet of each library.

Define a new package facet. Has one form:

```
package_facet «facet-name» (pkg : Package) : α :=
  /- build term of type `FetchM (Job α)` -/
```

The `pkg` parameter (and its type specifier) is optional.

Custom Library Facets

Library facets allow the production of an artifact or set of artifacts from a library. The Lake API makes it possible to query a library for its modules; thus, one common use for a library facet is to build a given facet of each module.

Define a new library facet. Has one form:

```
library_facet «facet-name» (lib : LeanLib) : α :=
  /- build term of type `FetchM (Job α)` -/
```

The `lib` parameter (and its type specifier) is optional.

Custom Module Facets

Module facets allow the production of an artifact or set of artifacts from a module, typically by invoking a command-line tool.

Define a new module facet. Has one form:

```
module_facet «facet-name» (mod : Module) : α :=
  /- build term of type `FetchM (Job α)` -/
```

The `mod` parameter (and its type specifier) is optional.

==== Configuration Value Types

Lake equivalent of CMake's
#link("https://stackoverflow.com/a/59314670")[`CMAKE_BUILD_TYPE`].

```lean
Lake.BuildType.debug : Lake.BuildType
```

```lean
Lake.BuildType.relWithDebInfo : Lake.BuildType
```

```lean
Lake.BuildType.minSizeRel : Lake.BuildType
```

```lean
Lake.BuildType.release : Lake.BuildType
```

In Lake's DSL, _globs_ are patterns that match sets of module names. There is a coercion from names to globs that match the name in question, and there are two postfix operators for constructing further globs.

Glob Syntax

The glob pattern `N.*` matches `N` or any submodule for which `N` is a prefix.

The glob pattern `N.+` matches any submodule for which `N` is a strict prefix, but not `N` itself.

Whitespace is not permitted between the name and `.*` or `.+`.

A specification of a set of module names.

```lean
Lake.Glob.one : Lean.Name → Lake.Glob
```

```lean
Lake.Glob.submodules : Lean.Name → Lake.Glob
```

```lean
Lake.Glob.andSubmodules : Lean.Name → Lake.Glob
```

An option that is used by Lean as if it was passed using `-D`.

```lean
Lean.LeanOption.mk
```

The option's name.

The option's value.

Compiler backend with which to compile Lean.

```lean
Lake.Backend.c : Lake.Backend
```

```lean
Lake.Backend.llvm : Lake.Backend
```

```lean
Lake.Backend.default : Lake.Backend
```

==== Cache Services

Cache services are declared using the `cache_service` declaration. The declaration's body should be one of three smart constructors, `downloadService`, `downloadArtsService`, or `reservoirService`.

Cache Service Declarations

Define a cache service for the package.

```
cache_service «service-name» :=
  /- term of type `CacheService` -/
```

Constructs a `CacheService` to download artifacts and/or outputs from an S3 endpoint.

Constructs a `CacheService` to download just artifacts from an S3 endpoint.

Constructs a `CacheService` for a Reservoir endpoint.

==== Scripts

Lake scripts are used to automate tasks that require access to a package configuration but do not participate in incremental builds of artifacts from code. Scripts run in the `ScriptM` monad, which is `IO` with an additional reader monad transformer that provides access to the package configuration. In particular, a script should have the type `List String → ScriptM UInt32`. Workspace information in scripts is primarily accessed via the `MonadWorkspace ScriptM` instance.

Script Declarations

Define a new Lake script for the package.

*Example*

```lean
/-- Display a greeting -/
script «script-name» (args) do
  if h : 0 < args.length then
    IO.println s!"Hello, {args[0]'h}!"
  else
    IO.println "Hello, world!"
  return 0
```

The type of a `Script`'s monad.

It is an `IO` monad equipped information about the Lake configuration.

Default Scripts

Marks a Lake script as the package's default.

==== Utilities

The Current Directory

A macro that expands to the path of package's directory
during the Lakefile's elaboration.

Configuration Options

A macro that expands to the specified configuration option (or `none`,
if the option has not been set) during the Lakefile's elaboration.

Configuration arguments are set either via the Lake CLI (by the `-K` option)
or via the `with` clause in a `require` statement.

Compile-Time Conditionals

The `meta if` command has two forms:

```
meta if <c:term> then <a:command>
meta if <c:term> then <a:command> else <b:command>
```

It expands to the command `a` if the term `c` evaluates to true
(at elaboration time). Otherwise, it expands to command `b` (if an `else`
clause is provided).

One can use this command to specify, for example, external library targets
only available on specific platforms:

```
meta if System.Platform.isWindows then
extern_lib winOnlyLib := ...
else meta if System.Platform.isOSX then
extern_lib macOnlyLib := ...
else meta if System.Platform.isLinux then
extern_lib linuxOnlyLib := ...
```

Command Sequences

The `do` command syntax groups multiple similarly indented commands together.
The group can then be passed to another command that usually only accepts a
single command (e.g., `meta if`).

Compile-Time Side Effects

Executes a term of type `IO α` at elaboration-time
and produces an expression corresponding to the result via `ToExpr α`.

== Script API Reference <lake-api>

In addition to ordinary `IO` effects, Lake scripts have access to the Lake environment (which provides information about the current toolchain, such as the location of the Lean compiler) and the current workspace. This access is provided in `ScriptM`.

The type of a `Script`'s monad.

It is an `IO` monad equipped information about the Lake configuration.

=== Accessing the Environment

Monads that provide access to information about the current Lake environment (such as the locations of Lean, Lake, and other tools) have `MonadLakeEnv` instances. This is true for all of the monads in the Lake API, including `ScriptM`.

A monad equipped with a (read-only) detected environment for Lake.

Gets the current Lake environment.

Returns the `LAKE_NO_CACHE`/`--no-cache` Lake configuration.

Returns whether the `LAKE_NO_CACHE`/`--no-cache` Lake configuration is *NOT* set.

Returns the `LAKE_PACKAGE_URL_MAP` for the Lake environment. Empty if none.

Returns the name of Elan toolchain for the Lake environment. Empty if none.

==== Search Path Helpers

Returns the detected `LEAN_PATH` value of the Lake environment.

Returns the detected `LEAN_SRC_PATH` value of the Lake environment.

Returns the detected `sharedLibPathEnvVar` value of the Lake environment.

==== Elan Install Helpers

Returns the detected Elan installation (if one).

Returns the root directory of the detected Elan installation (i.e., `ELAN_HOME`).

Returns the path of the `elan` binary in the detected Elan installation.

==== Lean Install Helpers

Returns the detected Lean installation.

Returns the root directory of the detected Lean installation.

Returns the Lean source directory of the detected Lean installation.

Returns the Lean library directory of the detected Lean installation.

Returns the C include directory of the detected Lean installation.

Returns the system library directory of the detected Lean installation.

Returns the path of the `lean` binary in the detected Lean installation.

Returns the path of the `leanc` binary in the detected Lean installation.

Returns the path of the primary core shared library
(i.e., `libleanshared`) in the detected Lean installation.

Get the path of the `ar` binary in the detected Lean installation.

Get the path of C compiler in the detected Lean installation.

Get the optional `LEAN_CC` compiler override of the detected Lean installation.

==== Lake Install Helpers

Get the detected Lake installation.

Get the root directory of the detected Lake installation (e.g., `LAKE_HOME`).

Get the source directory of the detected Lake installation.

Get the Lean library directory of the detected Lake installation.

Get the path of the `lake` binary in the detected Lake installation.

=== Accessing the Workspace

Monads that provide access to information about the current Lake workspace have `MonadWorkspace` instances. In particular, there are instances for `ScriptM` and `LakeM`.

A monad equipped with a (read-only) Lake `Workspace`.

```lean
Lake.MonadWorkspace.mk.{u}
```

Gets the current Lake workspace.

Returns the root package of the context's workspace.

Returns the first package in the workspace (if any) that has been assigned the `name`.

This can be used to find the package corresponding to a user-provided name. If the package's unique
identifier is already available, use `findPackageByKey?`instead.

Returns the unique package in the workspace (if any) that is identified by  `keyName`.

Locate the named, buildable, importable, local module in the workspace.

Try to find a Lean executable in the workspace with the given name.

Try to find a Lean library in the workspace with the given name.

Try to find an external library in the workspace with the given name.

Returns the paths added to `LEAN_PATH` by the context's workspace.

Returns the paths added to `LEAN_SRC_PATH` by the context's workspace.

Returns the paths added to the shared library path by the context's workspace.

Returns the augmented `LEAN_PATH` set by the context's workspace.

Returns the augmented `LEAN_SRC_PATH` set by the context's workspace.

Returns the augmented shared library path set by the context's workspace.

Returns the augmented environment variables set by the context's workspace.
