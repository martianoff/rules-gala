"""Names of the files galop generates for a grammar.

This is the single place that encodes galop's output naming. galop_parser
declares exactly these files as action outputs, so if galop's naming changes
only this file needs to follow.
"""

KINDS = ["combined", "lexer", "parser"]

# The targets galop_parser generates for, as galop's `-Dlanguage` spells them.
# The first is the default.
LANGUAGES = ["Go", "Rust"]

# Each language's output flavors (`-Dflavor`); the first is galop's default.
# ANTLR has no Rust runtime, so galop's Rust target has only `native`.
LANGUAGE_FLAVORS = {
    "Go": ["native", "antlr"],
    "Rust": ["native"],
}

# Every flavor some language has, for the rule's `flavor` attribute.
FLAVORS = ["native", "antlr"]

_EXTENSIONS = {
    "Go": ".go",
    "Rust": ".rs",
}

def _trim_suffix(s, suffix):
    if s.endswith(suffix) and len(s) > len(suffix):
        return s[:-len(suffix)]
    return s

def _base(grammar_name, kind):
    if kind == "parser":
        return _trim_suffix(grammar_name, "Parser").lower()
    if kind == "lexer":
        return _trim_suffix(grammar_name, "Lexer").lower()
    return grammar_name.lower()

def galop_outputs(grammar_name, kind, language = "Go", flavor = "native", native_package = ""):
    """Returns the basenames of the files galop writes for one grammar.

    Go follows ANTLR's Go target: the file prefix is the grammar name,
    lowercased. For a `parser grammar` a trailing `Parser` is trimmed from the
    name, for a `lexer grammar` a trailing `Lexer`, so `parser grammar
    CalcParser` and `lexer grammar CalcLexer` produce `calc_parser.go` and
    `calc_lexer.go`. The `antlr` flavor adds `_galop` (`calc_galop_parser.go`),
    so its files can sit next to the ones ANTLR generates. Given a native
    package (galop's `-DnativePackage`), it also writes the converter from
    ANTLR's trees to that package's native tree, `calc_galop_native.go`, for a
    grammar with parser rules.

    Rust names its modules the same way, with `.rs`: `calc_parser.rs` and
    `calc_lexer.rs`. A Rust parser grammar's module reads the lexer module its
    `tokenVocab` option names, as `super::<base>_lexer`.

    The listener and visitor galop generates (`-listener`, the default, and
    `-visitor`) go into the parser file; no language or flavor writes
    listener or visitor files of their own.

    Args:
        grammar_name: the grammar name, which equals the .g4 file's base name.
        kind: "combined", "lexer" or "parser".
        language: "Go" or "Rust", as `-Dlanguage` spells it.
        flavor: one of the language's flavors: "native" or "antlr" for Go,
            "native" for Rust.
        native_package: the `nativePackage` define, the Go import path the antlr
            flavor's converter writes trees for; blank for none.

    Returns:
        A list of file basenames.
    """
    if kind not in KINDS:
        fail("galop: unknown grammar kind %r; expected one of %s" % (kind, KINDS))
    if language not in LANGUAGES:
        fail("galop: unknown language %r; expected one of %s" % (language, LANGUAGES))
    if flavor not in LANGUAGE_FLAVORS[language]:
        fail("galop: unknown %s flavor %r; expected one of %s" % (language, flavor, LANGUAGE_FLAVORS[language]))

    base = _base(grammar_name, kind)
    if flavor == "antlr":
        base += "_galop"
    ext = _EXTENSIONS[language]

    outs = []
    if kind in ("combined", "parser"):
        outs.append(base + "_parser" + ext)
        if flavor == "antlr" and native_package.strip():
            outs.append(base + "_native" + ext)
    if kind in ("combined", "lexer"):
        outs.append(base + "_lexer" + ext)
    return outs

def galop_go_outputs(grammar_name, kind, flavor = "native", native_package = ""):
    """Returns the basenames of the Go files galop writes for one grammar.

    `galop_outputs` with `language = "Go"`; see there for the naming.

    Args:
        grammar_name: the grammar name, which equals the .g4 file's base name.
        kind: "combined", "lexer" or "parser".
        flavor: "native" or "antlr".
        native_package: the `nativePackage` define, the Go import path the antlr
            flavor's converter writes trees for; blank for none.

    Returns:
        A list of file basenames.
    """
    return galop_outputs(grammar_name, kind, "Go", flavor, native_package)

def galop_rust_outputs(grammar_name, kind):
    """Returns the basenames of the Rust modules galop writes for one grammar.

    `galop_outputs` with `language = "Rust"`: `<base>_parser.rs` for a
    combined or parser grammar, `<base>_lexer.rs` for a combined or lexer
    grammar.

    Args:
        grammar_name: the grammar name, which equals the .g4 file's base name.
        kind: "combined", "lexer" or "parser".

    Returns:
        A list of file basenames.
    """
    return galop_outputs(grammar_name, kind, "Rust")
