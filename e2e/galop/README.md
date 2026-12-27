# galop end-to-end check

Runs `galop_parser` from this checkout with a **real galop release**, the one
`MODULE.bazel` names, downloaded and verified through the `galop` extension
and the checksums in [`galop/private/versions.bzl`](../../galop/private/versions.bzl).
rules_gala's own tests use a fake galop; this check is what shows that the
declared outputs and the generated code match the real tool. The Rust checks
also download a Rust toolchain through rules_rust.

It is a separate Bazel module, and the root `.bazelignore` skips `e2e/`, so
`bazel test //...` at the repository root stays hermetic. Run it by hand from
this directory:

```shell
cd e2e/galop
bazel test //...
```

| Target             | Flavor   | Checks                                                                                           |
|--------------------|----------|--------------------------------------------------------------------------------------------------|
| `calc_native_test` | `native` | The generated lexer and parser compile with no dependencies, parse `1 + 22 - 3`, report a syntax error, and recover from errors (`ParseProgWithRecovery`). |
| `calc_antlr_test`  | `antlr`  | galop writes `calc_galop_parser.go` and `calc_galop_lexer.go` in package `calc`. They are not compiled, because they need ANTLR's Go runtime and ANTLR's own generated parser in the same package. |
| `calc_rust_test`   | Rust `native` | `language = "Rust"`: `calc_lexer.rs` and `calc_parser.rs` build with rules_rust, lex, parse `1 + 22 - 3`, report a syntax error and recover from errors. |
| `split_rust_test`  | Rust `native` | `CalcParser.g4`, whose `tokenVocab` names `CalcLexer`, with `token_vocab = "CalcLexer.g4"`: one target yields both modules, which build and parse. |

When `versions.bzl` gains a galop release, bump `galop.toolchain(version = ...)`
in `MODULE.bazel` and run this check before releasing rules_gala.
