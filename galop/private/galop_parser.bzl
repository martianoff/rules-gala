"""Implementation of galop_parser."""

load(":naming.bzl", "FLAVORS", "KINDS", "LANGUAGES", "LANGUAGE_FLAVORS", "galop_outputs")

_TOOLCHAIN = "@rules_gala//galop:toolchain_type"

# -D options the rule sets itself; the declared outputs depend on them, so
# they must not be overridden through `defines`.
_RESERVED_DEFINES = ["language", "flavor"]

def _grammar_name(rule, file):
    if not file.basename.endswith(".g4"):
        fail("galop_parser: %s must be a .g4 file, got %s" % (rule, file.basename))
    return file.basename[:-len(".g4")]

def _galop_parser_impl(ctx):
    grammar = ctx.file.grammar
    grammar_name = _grammar_name("grammar", grammar)
    language = ctx.attr.language
    flavor = ctx.attr.flavor

    for key in ctx.attr.defines:
        if key in _RESERVED_DEFINES:
            fail(("galop_parser: -D%s is set by the rule; use the `%s` attribute " +
                  "instead of `defines`") % (key, key))

    if flavor not in LANGUAGE_FLAVORS[language]:
        fail("galop_parser: galop's %s target has no %s flavor; its flavors are %s" %
             (language, flavor, ", ".join(LANGUAGE_FLAVORS[language])))
    if ctx.attr.package and language != "Go":
        fail("galop_parser: `package` is a Go package name; galop's %s target " % language +
             "ignores -package (a Rust crate places the modules where it declares them)")

    native_package = ctx.attr.defines.get("nativePackage", "")
    if native_package.strip() and flavor != "antlr":
        fail("galop_parser: the nativePackage define adds the antlr flavor's " +
             "converter to the native tree; it needs flavor = \"antlr\"")

    names = galop_outputs(
        grammar_name = grammar_name,
        kind = ctx.attr.kind,
        language = language,
        flavor = flavor,
        native_package = native_package,
    )

    # A parser grammar's tokenVocab lexer grammar goes on the same command
    # line, before it: galop reads the lexer's tokens from it and generates
    # the lexer too, next to the parser.
    grammars = [grammar]
    vocab = ctx.file.token_vocab
    if vocab:
        if ctx.attr.kind != "parser":
            fail("galop_parser: token_vocab is the lexer grammar of a parser " +
                 "grammar's tokenVocab option; it needs kind = \"parser\"")
        names = names + galop_outputs(
            grammar_name = _grammar_name("token_vocab", vocab),
            kind = "lexer",
            language = language,
            flavor = flavor,
        )
        grammars = [vocab, grammar]

    # Outputs live in a directory named after the target, so several
    # galop_parser targets in one package never collide.
    outs = [ctx.actions.declare_file(ctx.label.name + "/" + n) for n in names]
    out_dir = outs[0].dirname

    args = ctx.actions.args()
    args.add("-o", out_dir)
    args.add("-Xexact-output-dir")
    args.add("-Dlanguage=" + language)
    args.add("-Dflavor=" + flavor)
    if ctx.attr.package:
        args.add("-package", ctx.attr.package)
    for key, value in sorted(ctx.attr.defines.items()):
        args.add("-D%s=%s" % (key, value))
    args.add_all(ctx.attr.galop_opts)
    args.add_all(grammars)

    info = ctx.toolchains[_TOOLCHAIN].galopinfo
    ctx.actions.run(
        executable = info.galop,
        arguments = [args],
        inputs = grammars + ctx.files.imports,
        outputs = outs,
        mnemonic = "GalopGenerate",
        progress_message = "Generating " + language + " parser from %{label} (" + grammar.short_path + ")",
    )

    return [DefaultInfo(files = depset(outs))]

galop_parser = rule(
    implementation = _galop_parser_impl,
    doc = """Generates a Go or Rust parser from an ANTLR `.g4` grammar with galop.

The generated files are this target's default outputs, so the target can go
straight into the `srcs` of a `go_library` (Go) or a `rust_library` or
`rust_binary` (Rust).

The grammar name is taken from the file name (`Calc.g4` declares grammar
`Calc`); galop, like ANTLR, rejects a grammar whose name differs from its
file name. Because Bazel must know the output file names before galop runs,
`kind` has to say whether the grammar is a combined, lexer or parser grammar.
""",
    attrs = {
        "grammar": attr.label(
            allow_single_file = [".g4"],
            mandatory = True,
            doc = "The `.g4` grammar. Its base name must equal the grammar name.",
        ),
        "imports": attr.label_list(
            allow_files = [".g4", ".tokens"],
            doc = "Other grammars this one imports, or `.tokens` files its " +
                  "`tokenVocab` option names, declared as action inputs " +
                  "(galop 0.6.0 and later read `import`, 0.10.0 and later " +
                  "`tokenVocab`). galop looks for them next to `grammar`; " +
                  "pass `-lib` through `galop_opts` for another directory. " +
                  "For a lexer grammar named by `tokenVocab`, see `token_vocab`.",
        ),
        "kind": attr.string(
            default = "combined",
            values = KINDS,
            doc = "What the grammar declares: `combined` (`grammar T;`), " +
                  "`lexer` (`lexer grammar TLexer;`) or `parser` " +
                  "(`parser grammar TParser;`). Determines the output files.",
        ),
        "language": attr.string(
            default = "Go",
            values = LANGUAGES,
            doc = "galop's target language (`-Dlanguage`): `Go` (the default) " +
                  "or `Rust` (galop 0.19.0 and later). Rust writes " +
                  "`<base>_lexer.rs` and `<base>_parser.rs`, modules that need " +
                  "only `std`, for a `rust_library` or `rust_binary` that " +
                  "declares them side by side (`mod calc_lexer; mod " +
                  "calc_parser;`). Rust has only the `native` flavor, and a " +
                  "Rust parser grammar needs the `tokenVocab` option.",
        ),
        "token_vocab": attr.label(
            allow_single_file = [".g4"],
            doc = "For `kind = \"parser\"`: the lexer grammar the parser " +
                  "grammar's `tokenVocab` option names (`CalcLexer.g4` for " +
                  "`tokenVocab = CalcLexer;`). It goes on galop's command line " +
                  "before the parser grammar, so galop reads the tokens from " +
                  "it and writes its lexer too: the target then yields both " +
                  "the lexer and the parser files, in one directory.",
        ),
        "package": attr.string(
            doc = "Go package name of the generated code (`-package`). " +
                  "Empty means galop's default. Go only: rejected for Rust, " +
                  "whose target ignores it.",
        ),
        "flavor": attr.string(
            default = "native",
            values = FLAVORS,
            doc = "galop's output flavor (`-Dflavor`). `native` (the " +
                  "default, and Rust's only flavor) generates a parser with " +
                  "galop's own compact tokens and tree and no dependencies, in " +
                  "`<base>_parser.go` and `<base>_lexer.go` (Go) or " +
                  "`<base>_parser.rs` and `<base>_lexer.rs` (Rust). `antlr` " +
                  "(Go only) generates a parser that " +
                  "builds ANTLR's own context types, for code written against " +
                  "ANTLR's trees: it needs ANTLR's Go runtime and ANTLR's " +
                  "generated code in the same package, and writes " +
                  "`<base>_galop_parser.go` and `<base>_galop_lexer.go` so it " +
                  "can sit next to them. With a `nativePackage` define (the " +
                  "native package's import path) it also writes " +
                  "`<base>_galop_native.go`, a converter from ANTLR's trees to that native package's " +
                  "tree. The native flavor's listener and visitor (galop's " +
                  "`-listener` and `-visitor`, through `galop_opts`) go into " +
                  "its parser file.",
        ),
        "defines": attr.string_dict(
            doc = "Extra grammar options passed as `-D<key>=<value>`. " +
                  "`language` and `flavor` are set by the rule and rejected here. " +
                  "`nativePackage` (Go antlr flavor only) adds the converter " +
                  "output, see `flavor`.",
        ),
        "galop_opts": attr.string_list(
            doc = "Extra raw command-line arguments, inserted before the grammar. " +
                  "Options that change which files are generated (`-o`, " +
                  "`-Dflavor`, …) will break the declared outputs.",
        ),
    },
    toolchains = [_TOOLCHAIN],
)
