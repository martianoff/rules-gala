# rules_gala

Bazel rules and a bzlmod extension for the [GALA](https://github.com/martianoff/gala_simple) language.

This module also functions as a Bazel module registry. It publishes `rules_gala` itself
and the other modules of the GALA ecosystem: `gala`, `gala_acp`, `gala_gazelle`,
`gala_team`, `gala_tui` and [`rules_lean`](https://github.com/martianoff/rules_lean)
(Bazel rules for Lean 4).

## Requirements

**Bazel 9 or newer**, declared as `bazel_compatibility` on the module so an
older Bazel fails with a clear message rather than a confusing one. That is
what rules_gala is developed and tested against.

It is also where the **repo contents cache** is on by default: a store of
*extracted* external repositories shared across workspaces. Before it,
`--repository_cache` cached only the downloaded archive, so every Bazel output
base unpacked its own copy of every external repo. Because Bazel keys the
output base on the *path* of the workspace, that means once per git worktree —
and the pinned Go SDK a GALA build needs is ~207 MB each time. A developer with
a handful of worktrees was paying gigabytes for one toolchain version.

The `--repo_contents_cache` flag does exist from Bazel 8.3, but there it
defaults to the empty string, and an empty string means *disabled* — so on 8.x
you get the saving only by passing the flag explicitly.

Use [Bazelisk](https://github.com/bazelbuild/bazelisk) and pin the version in a
`.bazelversion`; a directly installed `bazel` ignores that file.

## Setup

In your `MODULE.bazel`:

```starlark
bazel_dep(name = "rules_gala", version = "0.6.0")
bazel_dep(name = "gala", version = "0.93.2")

# Register the toolchain shipped by the `gala` language module.
register_toolchains("@gala//tools/toolchain:gala_toolchain")

# Optional: resolve GALA module deps from gala.mod.
gala = use_extension("@rules_gala//gala:extensions.bzl", "gala")
gala.from_file(gala_mod = "//:gala.mod")
```

In your `.bazelrc`:

```
common --registry=https://raw.githubusercontent.com/martianoff/rules-gala/main/
common --registry=https://bcr.bazel.build
```

The custom registry must come first so it wins for `rules_gala`.

## Rules

Load from `@rules_gala//gala:defs.bzl`:

| Rule                       | Purpose                                                                  |
|----------------------------|--------------------------------------------------------------------------|
| `gala_library`             | Build a GALA library (`go_library` under the hood).                      |
| `gala_binary`              | Build a GALA executable.                                                 |
| `gala_test`                | Test rule that auto-discovers `Test*` functions in `.gala` files.        |
| `gala_exec_test`           | Test rule that compares program stdout against a checked-in expected file. |
| `gala_unit_test`           | Wrap a `gala_binary` as a test (exit-code-only).                         |
| `gala_transpile`           | Transpile a single `.gala` file to `.go`.                                |
| `gala_transpile_package`   | Batch-transpile all `.gala` files in a package in one process.           |
| `gala_bootstrap_transpile` | Transpile with the bootstrap binary (stdlib use only).                   |

## Example

```starlark
load("@rules_gala//gala:defs.bzl", "gala_library", "gala_test")

gala_library(
    name = "mylib",
    srcs = ["mylib.gala"],
    importpath = "example.com/mylib",
    visibility = ["//visibility:public"],
)

gala_test(
    name = "mylib_test",
    srcs = ["mylib_test.gala"],
    deps = [":mylib"],
)
```

### Go dependencies

List a Go dependency in `deps` like any other. `gala_library`, `gala_binary` and
`gala_test` also pass `deps` to the transpile step, so the transpiler can load
the types of third-party Go modules (GALA 0.100.0 and newer reject code whose Go
types it can't load). [`e2e/go_deps`](e2e/go_deps) checks this with a real gala
release; run it by hand with `cd e2e/go_deps && bazel test //...`.

The transpiler also needs the types of the Go libraries you don't list:
cobra's `Command.Flags()` returns a `*pflag.FlagSet`, so
`cmd.Flags().GetString("x")` is a `Try[string]` only if it knows pflag too.
With a toolchain that sets `go_export_data` (see [Toolchain](#toolchain)), the
transpile step gets the compiler export data rules_go has already written for
every Go library reachable from `deps`, and for the standard library, so the
transpiler reads their types instead of type-checking them from source. List
cobra alone; pflag comes with it.

GALA packages are left out of that: their types come from their `.gala`
source. `gala_library`, `gala_binary` and `gala_test` mark the libraries they
create. A GALA package you wire by hand, with `gala_bootstrap_transpile` and a
`go_library`, must be marked too: embed a `gala_package_marker` in its
`go_library`, and give it the package's `.gala` sources.

```starlark
load("@rules_gala//gala:defs.bzl", "gala_bootstrap_transpile", "gala_package_marker")

gala_package_marker(
    name = "gala_package",
    gala_srcs = ["mypkg.gala"],
)

go_library(
    name = "mypkg",
    srcs = ["mypkg.gen.go", "helpers.go"],
    embed = [":gala_package"],
    importpath = "example.com/mypkg",
)
```

The transpiler reads a GALA dependency's `.gala` source through `gala.mod`,
and the source of the GALA packages that one depends on: a default argument or
an inferred type comes from there. So the transpile step lists the `.gala`
sources of every GALA package reachable from `deps` and `gala_deps` as inputs,
taken from the marks. A change to a dependency then changes the dependent's
action key, and a disk or remote cache does not serve a stale transpile.

### Packages reached through a dependency

List only the packages your GALA code imports. The generated Go can also name
types of packages your code reaches only through them: if `report` imports
`geo`, and `geo.Find` returns `Option[shape.Point]`, the Go for
`geo.Find(n).Map((p) => p.X)` is `func(p shape.Point) int`, which imports
`shape`. So every GALA rule makes each Go library reachable from its `deps` and
`gala_deps` a direct dependency of the Go code it generates, and Bazel's strict
dependency check accepts the import. Nothing extra is compiled: those libraries
are already built for your direct deps. [`e2e/strict_deps`](e2e/strict_deps)
checks this; run it by hand with `cd e2e/strict_deps && bazel test //...`.

## Toolchain

The rules resolve everything through `@rules_gala//gala:toolchain_type`. The `gala` language module ships an implementation backed by its in-repo transpiler binaries, stdlib filegroup, and test framework. To provide your own toolchain, instantiate `gala_toolchain` from `@rules_gala//gala:toolchain.bzl`:

```starlark
load("@rules_gala//gala:toolchain.bzl", "gala_toolchain")

gala_toolchain(
    name = "my_gala_toolchain_impl",
    gala_binary       = "//path/to:gala",
    gala_worker       = "//path/to:gala_worker",
    gala_bootstrap    = "//path/to:gala_bootstrap",
    test_runner       = "//path/to:gala_test_runner",
    test_gen          = "//path/to:gala_test_gen",
    all_gala_sources  = "//:all_gala_sources",
    go_mod            = "//:go.mod",
    # The transpiler takes --go-export and --go-stdlib-export (gala releases
    # after 0.101.0). Leave it unset for an older transpiler, which rejects
    # those flags.
    go_export_data    = True,
)

toolchain(
    name = "my_gala_toolchain",
    toolchain = ":my_gala_toolchain_impl",
    toolchain_type = "@rules_gala//gala:toolchain_type",
)
```

## galop

[galop](https://github.com/martianoff/galop) is a parser generator written in
GALA: it reads ANTLR `.g4` grammars and generates fast parsers. Its command
line mirrors ANTLR's `antlr4` tool. `@rules_gala//galop` wraps it in a
`galop_parser` rule that generates Go, whose outputs drop straight into a
`go_library`, or Rust, whose modules go into a `rust_library` or
`rust_binary` (see [Rust](#rust)).

### Setup

In your `MODULE.bazel`:

```starlark
bazel_dep(name = "rules_gala", version = "<version>")

galop = use_extension("@rules_gala//galop:extensions.bzl", "galop")
galop.toolchain(version = "0.19.0")
use_repo(galop, "galop_toolchains")
register_toolchains("@galop_toolchains//:all")
```

This registers prebuilt galop release binaries for the platforms galop
publishes: **linux-amd64, linux-arm64, darwin-amd64, darwin-arm64 and
windows-amd64** (galop 0.2.3 and later; earlier releases have no linux-arm64 or
darwin-amd64 binary). Only the binary for the exec platform actually used is
downloaded, and each is checked against the SHA-256 table in
[`galop/private/versions.bzl`](galop/private/versions.bzl). A platform the
chosen version has no binary for gets no toolchain, and `galop_parser` fails
toolchain resolution there; register your own toolchain there (see below).

`galop.toolchain` also takes `sha256 = {"darwin_arm64": ..., "linux_amd64":
..., "windows_amd64": ...}`, to use a galop release this rules_gala version
does not list yet (hashes from the release's `checksums-sha256.txt`), and
`base_url`, to fetch from a mirror laid out as `<base_url>/<version>/<asset>`.
If the root module calls `galop.toolchain`, its version wins; otherwise the
highest version requested by any module is used.

### Usage

```starlark
load("@rules_go//go:def.bzl", "go_library")
load("@rules_gala//galop:defs.bzl", "galop_parser")

galop_parser(
    name = "calc_parser",
    grammar = "Calc.g4",
    package = "calc",
)

go_library(
    name = "calc",
    srcs = [":calc_parser"],
    importpath = "example.com/calc",
)
```

The rule runs

```
galop -o <dir> -Xexact-output-dir -Dlanguage=<language> -Dflavor=<flavor> [-package <p>]
      [-D<k>=<v> ...] [galop_opts ...] [<token_vocab>] <grammar>
```

| Attribute    | Default       | Meaning                                                                                                  |
|--------------|---------------|----------------------------------------------------------------------------------------------------------|
| `grammar`    | (required)    | The `.g4` file. Its base name must equal the grammar name (`Calc.g4` → `grammar Calc;`), as galop enforces. |
| `kind`       | `"combined"`  | `combined` (`grammar T;`), `lexer` (`lexer grammar TLexer;`) or `parser` (`parser grammar TParser;`).      |
| `language`   | `"Go"`        | `-Dlanguage`: `Go` or `Rust` (galop 0.19.0 and later; see [Rust](#rust)).                                 |
| `package`    | `""`          | Go package of the generated code (`-package`); empty leaves galop's default. Rejected for Rust.         |
| `flavor`     | `"native"`    | `-Dflavor`: `native` or `antlr` (see [Flavors](#flavors)); Rust has only `native`.                       |
| `token_vocab`| `None`        | For `kind = "parser"`: the lexer grammar its `tokenVocab` option names. It goes on galop's command line before the grammar, and the target yields its lexer files too. |
| `defines`    | `{}`          | Extra `-D<key>=<value>` options. `language` and `flavor` are rejected: the rule sets them. `nativePackage` adds the antlr flavor's converter (see [Flavors](#flavors)). |
| `galop_opts` | `[]`          | Extra raw arguments (e.g. `["-Werror"]`), placed before the grammar.                                      |
| `imports`    | `[]`          | Other `.g4` / `.tokens` files the grammar imports or names in `tokenVocab`, declared as action inputs (galop 0.6.0 and later read `import`, 0.10.0 and later `tokenVocab`). For a lexer grammar named in `tokenVocab`, use `token_vocab`. |

`kind` exists because Bazel must declare a rule's output files before the
action runs, and which files galop writes depends on the kind of grammar,
which the rule cannot see without reading the file.

There is no `listener` or `visitor` attribute. The native flavor generates a
listener by default and a visitor with `-visitor`, both inside its
`_parser.go` (`_parser.rs` in Rust), so they add no files: pass `-visitor` or
`-no-listener` through `galop_opts`.

### Rust

With `language = "Rust"` (galop 0.19.0 and later), galop writes Rust modules
that need only `std` (edition 2021, Rust 1.70 and later): `<base>_lexer.rs`
and `<base>_parser.rs`, the parser reading the lexer as `super::<base>_lexer`.
rules_gala needs no Rust rules for this; build the modules with
[rules_rust](https://github.com/bazelbuild/rules_rust). They are written to a
directory named after the target, so the crate root declares them in an
inline module of that name:

```starlark
load("@rules_gala//galop:defs.bzl", "galop_parser")
load("@rules_rust//rust:defs.bzl", "rust_binary")

galop_parser(
    name = "calc_rs",
    grammar = "Calc.g4",
    language = "Rust",
    galop_opts = ["-visitor"],
)

rust_binary(
    name = "calc",
    srcs = [
        "main.rs",
        ":calc_rs",
    ],
    crate_root = "main.rs",
)
```

```rust
// main.rs
mod calc_rs {
    pub mod calc_lexer;
    pub mod calc_parser;
}

fn main() {
    let tree = calc_rs::calc_parser::parse_prog("1 + 2").unwrap();
    println!("{}", tree.to_string_tree());
}
```

Rust has only the `native` flavor, and `package` does not apply (a crate
places the modules where it declares them); the rule rejects `flavor =
"antlr"` and a `package`. A Rust parser grammar needs the `tokenVocab` option,
which names the lexer module it reads. Give that lexer grammar as
`token_vocab`, and the one target yields both modules, side by side:

```starlark
galop_parser(
    name = "calc_rs",
    grammar = "CalcParser.g4",  # parser grammar CalcParser; options { tokenVocab = CalcLexer; }
    kind = "parser",
    language = "Rust",
    token_vocab = "CalcLexer.g4",
)
```

`token_vocab` works the same way for Go.

### Flavors

galop's Go target writes one of two kinds of parser:

- **`native`** (the default): galop's own compact tokens and parse tree, with
  typed accessors per rule and no dependencies. Use it for new code.
- **`antlr`**: a parser that builds ANTLR's own context types, for code already
  written against ANTLR's trees, such as ANTLR listeners and visitors. It
  needs ANTLR's Go runtime and ANTLR's generated code in the same Go package,
  so put ANTLR's output and this target in the same `go_library`.

  With `defines = {"nativePackage": "<import path>"}` (galop 0.2.4 and later)
  the antlr flavor also writes `<base>_galop_native.go`, a converter from
  ANTLR's trees, error-recovered ones included, to the tree of a native-flavor
  target of the same grammar at that import path. Add that target's library
  to the antlr library's `deps`. The define is an error with the native
  flavor.

### Output files

The prefix is the grammar name lowercased; for a `parser` grammar a trailing
`Parser` is trimmed, for a `lexer` grammar a trailing `Lexer` (as in ANTLR's
Go target). The `native` flavor's files are named like ANTLR's; the `antlr`
flavor adds `_galop` so its files can sit next to ANTLR's. Files are written to
a directory named after the target.

| Grammar                      | `native`                          | `antlr`                                       |
|------------------------------|-----------------------------------|-----------------------------------------------|
| `grammar Calc;`              | `calc_parser.go`, `calc_lexer.go` | `calc_galop_parser.go`, `calc_galop_lexer.go` (+ `calc_galop_native.go` with `nativePackage`) |
| `parser grammar CalcParser;` | `calc_parser.go`                  | `calc_galop_parser.go`                        |
| `lexer grammar CalcLexer;`   | `calc_lexer.go`                   | `calc_galop_lexer.go`                         |

Rust names its modules as Go's `native` flavor names its files, with `.rs`:
`calc_parser.rs` and `calc_lexer.rs` for `grammar Calc;`, `calc_parser.rs` for
`parser grammar CalcParser;` and `calc_lexer.rs` for `lexer grammar
CalcLexer;`. A target with `token_vocab` also yields the lexer grammar's
files.

The naming lives in one function,
[`galop/private/naming.bzl`](galop/private/naming.bzl) (exported as
`galop_outputs` from `defs.bzl`, with `galop_go_outputs` and
`galop_rust_outputs` for one language).

### Testing against a real galop

`galop_parser`'s tests in `//galop/tests` use a fake galop, so `bazel test
//...` needs no download. [`e2e/galop`](e2e/galop) is a separate module that
generates a grammar in both flavors with the real galop release from
`versions.bzl` and builds and runs the native parser. It also builds the antlr
flavor with its converter next to ANTLR's own parser and checks that both
trees convert to the native one, and builds and runs the Rust modules of a
combined grammar and of split grammars with rules_rust. Run it by hand with
`cd e2e/galop && bazel test //...`.

### Why a prebuilt binary rather than building galop from source

The toolchain from the `galop` extension uses galop's **release binaries**, not
a `gala_binary` built from galop's sources. The GALA compiler is itself going
to generate its parser with galop, and in Bazel the `gala` module builds the
GALA compiler from source (`@gala//tools/toolchain:gala_toolchain`). If
`galop_parser` built galop from source, it would need the GALA toolchain, so
the GALA compiler, so the compiler's parser, so `galop_parser` again — a
dependency cycle. A prebuilt binary breaks that cycle. It also means projects
that only want a generated Go parser need no GALA (or Go) toolchain to run
galop, and it skips compiling galop on every clean build.

### Using galop built from source (or any other executable)

`galop_parser` only needs *a* toolchain of type
`@rules_gala//galop:toolchain_type`, so you can register your own instead of,
or ahead of, the extension's — for example in galop's own repository, which
builds `//cmd/galop` from source:

```starlark
load("@rules_gala//galop:toolchain.bzl", "galop_toolchain")

galop_toolchain(
    name = "galop_from_source_impl",
    galop = "//cmd/galop",  # any executable label
)

toolchain(
    name = "galop_from_source",
    toolchain = ":galop_from_source_impl",
    toolchain_type = "@rules_gala//galop:toolchain_type",
)
```

and `register_toolchains("//path/to:galop_from_source")` in `MODULE.bazel`.

The rule itself is tested in [`galop/tests`](galop/tests) against a fake galop
(`bazel test //galop/...`).

## License

Apache 2.0. See `LICENSE`.
