"""Analysis and unit tests for galop_parser and its output naming."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts", "unittest")
load("//galop:defs.bzl", "galop_go_outputs", "galop_outputs", "galop_parser", "galop_rust_outputs")

def _basenames(files):
    return [f.basename for f in files]

def _command_line_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    actions = [a for a in analysistest.target_actions(env) if a.mnemonic == "GalopGenerate"]
    asserts.equals(env, 1, len(actions), "expected one GalopGenerate action")
    argv = actions[0].argv

    # argv[0] is the galop executable.
    o = argv.index("-o")
    asserts.true(
        env,
        argv[o + 1].endswith("galop/tests/args_parser"),
        "-o should be the target's output directory, got %s" % argv[o + 1],
    )
    asserts.equals(env, [
        "-Xexact-output-dir",
        "-Dlanguage=Go",
        "-Dflavor=antlr",
        "-package",
        "calcpkg",
        "-DcontextSuperClass=MyCtx",
        "-DsuperClass=MyBase",
        "-Werror",
        "-message-format",
        "gnu",
    ], argv[o + 2:-1])
    asserts.true(env, argv[-1].endswith("galop/tests/Calc.g4"), "grammar last, got %s" % argv[-1])

    asserts.equals(
        env,
        ["calc_galop_parser.go", "calc_galop_lexer.go"],
        _basenames(target[DefaultInfo].files.to_list()),
    )
    return analysistest.end(env)

_command_line_test = analysistest.make(_command_line_test_impl)

def _minimal_command_line_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    actions = [a for a in analysistest.target_actions(env) if a.mnemonic == "GalopGenerate"]
    argv = actions[0].argv
    asserts.true(env, "-Dflavor=native" in argv, "native is the default flavor")
    asserts.false(env, "-package" in argv, "no -package when package is empty")
    for flag in ["-listener", "-no-listener", "-visitor", "-no-visitor"]:
        asserts.false(env, flag in argv, "%s is not passed: it adds no files" % flag)
    asserts.equals(
        env,
        ["calc_parser.go", "calc_lexer.go"],
        _basenames(target[DefaultInfo].files.to_list()),
    )
    return analysistest.end(env)

_minimal_command_line_test = analysistest.make(_minimal_command_line_test_impl)

def _reserved_define_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, "-Dflavor is set by the rule")
    return analysistest.end(env)

_reserved_define_test = analysistest.make(_reserved_define_test_impl, expect_failure = True)

def _converter_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    actions = [a for a in analysistest.target_actions(env) if a.mnemonic == "GalopGenerate"]
    asserts.true(env, "-DnativePackage=example.com/calc/native" in actions[0].argv, "the define is passed on")
    asserts.equals(
        env,
        ["calc_galop_parser.go", "calc_galop_native.go", "calc_galop_lexer.go"],
        _basenames(target[DefaultInfo].files.to_list()),
    )
    return analysistest.end(env)

_converter_test = analysistest.make(_converter_test_impl)

def _native_package_needs_antlr_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, "it needs flavor = \"antlr\"")
    return analysistest.end(env)

_native_package_needs_antlr_test = analysistest.make(_native_package_needs_antlr_test_impl, expect_failure = True)

def _rust_command_line_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    actions = [a for a in analysistest.target_actions(env) if a.mnemonic == "GalopGenerate"]
    asserts.equals(env, 1, len(actions), "expected one GalopGenerate action")
    argv = actions[0].argv
    o = argv.index("-o")
    asserts.true(
        env,
        argv[o + 1].endswith("galop/tests/rust_args_parser"),
        "-o should be the target's output directory, got %s" % argv[o + 1],
    )
    asserts.equals(env, [
        "-Xexact-output-dir",
        "-Dlanguage=Rust",
        "-Dflavor=native",
        "-DlexerDepth=4",
        "-visitor",
    ], argv[o + 2:-1])
    asserts.true(env, argv[-1].endswith("galop/tests/Calc.g4"), "grammar last, got %s" % argv[-1])
    asserts.equals(
        env,
        ["calc_parser.rs", "calc_lexer.rs"],
        _basenames(target[DefaultInfo].files.to_list()),
    )
    return analysistest.end(env)

_rust_command_line_test = analysistest.make(_rust_command_line_test_impl)

def _token_vocab_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    actions = [a for a in analysistest.target_actions(env) if a.mnemonic == "GalopGenerate"]
    argv = actions[0].argv
    asserts.true(env, "-Dlanguage=Rust" in argv, "the language is passed on")
    asserts.true(env, argv[-2].endswith("galop/tests/CalcLexer.g4"), "the tokenVocab lexer grammar before the parser grammar, got %s" % argv[-2])
    asserts.true(env, argv[-1].endswith("galop/tests/CalcParser.g4"), "the parser grammar last, got %s" % argv[-1])
    asserts.equals(
        env,
        ["CalcLexer.g4", "CalcParser.g4"],
        sorted([f.basename for f in actions[0].inputs.to_list() if f.basename.endswith(".g4")]),
    )
    asserts.equals(
        env,
        ["calc_parser.rs", "calc_lexer.rs"],
        _basenames(target[DefaultInfo].files.to_list()),
    )
    return analysistest.end(env)

_token_vocab_test = analysistest.make(_token_vocab_test_impl)

def _rust_antlr_flavor_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, "galop's Rust target has no antlr flavor; its flavors are native")
    return analysistest.end(env)

_rust_antlr_flavor_test = analysistest.make(_rust_antlr_flavor_test_impl, expect_failure = True)

def _rust_package_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, "`package` is a Go package name")
    return analysistest.end(env)

_rust_package_test = analysistest.make(_rust_package_test_impl, expect_failure = True)

def _token_vocab_needs_parser_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, "it needs kind = \"parser\"")
    return analysistest.end(env)

_token_vocab_needs_parser_test = analysistest.make(_token_vocab_needs_parser_test_impl, expect_failure = True)

def _naming_test_impl(ctx):
    env = unittest.begin(ctx)
    cases = [
        # (grammar name, kind, flavor, expected)
        ("Calc", "combined", "native", ["calc_parser.go", "calc_lexer.go"]),
        ("CalcParser", "parser", "native", ["calc_parser.go"]),
        ("CalcLexer", "lexer", "native", ["calc_lexer.go"]),
        ("Calc", "combined", "antlr", ["calc_galop_parser.go", "calc_galop_lexer.go"]),
        ("CalcParser", "parser", "antlr", ["calc_galop_parser.go"]),
        ("CalcLexer", "lexer", "antlr", ["calc_galop_lexer.go"]),
        # Only a trailing suffix of the matching kind is trimmed.
        ("CalcParser", "combined", "native", ["calcparser_parser.go", "calcparser_lexer.go"]),
        ("CalcLexer", "parser", "native", ["calclexer_parser.go"]),
        ("CalcParser", "combined", "antlr", ["calcparser_galop_parser.go", "calcparser_galop_lexer.go"]),
        ("CalcLexer", "parser", "antlr", ["calclexer_galop_parser.go"]),
        # A name that is only the suffix is kept.
        ("Parser", "parser", "native", ["parser_parser.go"]),
        ("Lexer", "lexer", "antlr", ["lexer_galop_lexer.go"]),
    ]
    for name, kind, flavor, want in cases:
        asserts.equals(
            env,
            want,
            galop_go_outputs(name, kind, flavor),
            "%s %s %s" % (name, kind, flavor),
        )

    # The antlr flavor's converter (nativePackage), for grammars with parser rules.
    asserts.equals(
        env,
        ["calc_galop_parser.go", "calc_galop_native.go", "calc_galop_lexer.go"],
        galop_go_outputs("Calc", "combined", "antlr", "example.com/calc/native"),
    )
    asserts.equals(env, ["calc_galop_parser.go", "calc_galop_native.go"], galop_go_outputs("CalcParser", "parser", "antlr", "x"))
    asserts.equals(env, ["calc_galop_lexer.go"], galop_go_outputs("CalcLexer", "lexer", "antlr", "x"))
    asserts.equals(env, ["calc_galop_parser.go", "calc_galop_lexer.go"], galop_go_outputs("Calc", "combined", "antlr", "  "))

    # native is the default flavor.
    asserts.equals(env, ["expr_parser.go", "expr_lexer.go"], galop_go_outputs("Expr", "combined"))

    # Rust names its modules as Go's native flavor names its files.
    rust_cases = [
        # (grammar name, kind, expected)
        ("Calc", "combined", ["calc_parser.rs", "calc_lexer.rs"]),
        ("CalcParser", "parser", ["calc_parser.rs"]),
        ("CalcLexer", "lexer", ["calc_lexer.rs"]),
        ("Modes", "lexer", ["modes_lexer.rs"]),
        ("CalcParser", "combined", ["calcparser_parser.rs", "calcparser_lexer.rs"]),
        ("Parser", "parser", ["parser_parser.rs"]),
        ("Lexer", "lexer", ["lexer_lexer.rs"]),
    ]
    for name, kind, want in rust_cases:
        asserts.equals(env, want, galop_rust_outputs(name, kind), "%s %s Rust" % (name, kind))
        asserts.equals(env, want, galop_outputs(name, kind, "Rust"), "%s %s galop_outputs Rust" % (name, kind))

    # galop_outputs defaults to Go.
    asserts.equals(env, ["calc_parser.go", "calc_lexer.go"], galop_outputs("Calc", "combined"))
    return unittest.end(env)

_naming_test = unittest.make(_naming_test_impl)

def galop_parser_test_suite(name):
    """Declares the analysis and unit tests.

    Args:
        name: name of the test_suite.
    """
    galop_parser(
        name = "args_parser",
        grammar = "Calc.g4",
        package = "calcpkg",
        flavor = "antlr",
        defines = {"superClass": "MyBase", "contextSuperClass": "MyCtx"},
        galop_opts = ["-Werror", "-message-format", "gnu"],
        tags = ["manual"],
    )
    _command_line_test(name = name + "_command_line", target_under_test = ":args_parser")

    galop_parser(
        name = "minimal_parser",
        grammar = "Calc.g4",
        tags = ["manual"],
    )
    _minimal_command_line_test(name = name + "_minimal_command_line", target_under_test = ":minimal_parser")

    galop_parser(
        name = "reserved_define_parser",
        grammar = "Calc.g4",
        defines = {"flavor": "antlr"},
        tags = ["manual"],
    )
    _reserved_define_test(name = name + "_reserved_define", target_under_test = ":reserved_define_parser")

    galop_parser(
        name = "converter_parser",
        grammar = "Calc.g4",
        flavor = "antlr",
        defines = {"nativePackage": "example.com/calc/native"},
        tags = ["manual"],
    )
    _converter_test(name = name + "_converter", target_under_test = ":converter_parser")

    galop_parser(
        name = "native_package_native_parser",
        grammar = "Calc.g4",
        defines = {"nativePackage": "example.com/calc/native"},
        tags = ["manual"],
    )
    _native_package_needs_antlr_test(
        name = name + "_native_package_needs_antlr",
        target_under_test = ":native_package_native_parser",
    )

    galop_parser(
        name = "rust_args_parser",
        grammar = "Calc.g4",
        language = "Rust",
        defines = {"lexerDepth": "4"},
        galop_opts = ["-visitor"],
        tags = ["manual"],
    )
    _rust_command_line_test(name = name + "_rust_command_line", target_under_test = ":rust_args_parser")

    galop_parser(
        name = "token_vocab_parser",
        grammar = "CalcParser.g4",
        kind = "parser",
        language = "Rust",
        token_vocab = "CalcLexer.g4",
        tags = ["manual"],
    )
    _token_vocab_test(name = name + "_token_vocab", target_under_test = ":token_vocab_parser")

    galop_parser(
        name = "rust_antlr_flavor_parser",
        grammar = "Calc.g4",
        language = "Rust",
        flavor = "antlr",
        tags = ["manual"],
    )
    _rust_antlr_flavor_test(name = name + "_rust_antlr_flavor", target_under_test = ":rust_antlr_flavor_parser")

    galop_parser(
        name = "rust_package_parser",
        grammar = "Calc.g4",
        language = "Rust",
        package = "calc",
        tags = ["manual"],
    )
    _rust_package_test(name = name + "_rust_package", target_under_test = ":rust_package_parser")

    galop_parser(
        name = "token_vocab_combined_parser",
        grammar = "Calc.g4",
        language = "Rust",
        token_vocab = "CalcLexer.g4",
        tags = ["manual"],
    )
    _token_vocab_needs_parser_test(
        name = name + "_token_vocab_needs_parser",
        target_under_test = ":token_vocab_combined_parser",
    )

    unittest.suite(name + "_naming", _naming_test)

    native.test_suite(
        name = name,
        tests = [
            name + "_command_line",
            name + "_minimal_command_line",
            name + "_reserved_define",
            name + "_converter",
            name + "_native_package_needs_antlr",
            name + "_rust_command_line",
            name + "_token_vocab",
            name + "_rust_antlr_flavor",
            name + "_rust_package",
            name + "_token_vocab_needs_parser",
            name + "_naming",
        ],
    )
