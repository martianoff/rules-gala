// Command fake_galop stands in for the real galop in rules_gala's tests.
//
// It accepts the command line galop_parser produces, checks it the way galop
// would (grammar name equals file name, -o with -Xexact-output-dir, a known
// language and flavor, a parser grammar's tokenVocab resolved), and writes the
// files galop's Go or Rust target would write, each holding a trivial but
// compilable declaration. The output naming is re-implemented here on purpose:
// if galop_parser declared different files than this writes, Bazel fails the
// action.
package main

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

var grammarDecl = regexp.MustCompile(`(?m)^\s*(lexer\s+|parser\s+)?grammar\s+([A-Za-z_][A-Za-z0-9_]*)\s*;`)

var tokenVocab = regexp.MustCompile(`tokenVocab\s*=\s*([A-Za-z_][A-Za-z0-9_]*)\s*;`)

// languageFlavors are the flavors of galop's targets; the first is the
// default.
var languageFlavors = map[string][]string{
	"Go":   {"native", "antlr"},
	"Rust": {"native"},
}

// grammar is one grammar of the command line.
type grammar struct {
	path, kind, name string
	vocab            string // the tokenVocab option, "" for none
}

// usageError is a problem galop reports in its own words, printed as is.
type usageError string

func (e usageError) Error() string { return string(e) }

func main() {
	if err := run(os.Args[1:]); err != nil {
		if u, ok := err.(usageError); ok {
			fmt.Fprintln(os.Stderr, string(u))
		} else {
			fmt.Fprintf(os.Stderr, "error(fake_galop): %v\n", err)
		}
		os.Exit(1)
	}
}

func run(args []string) error {
	var outDir, pkg, language string
	var nativePackage *string
	flavor := ""
	exact := false
	var grammars []string
	for i := 0; i < len(args); i++ {
		a := args[i]
		switch {
		case a == "-o" || a == "-package":
			if i+1 >= len(args) {
				return fmt.Errorf("%s needs a value", a)
			}
			i++
			if a == "-o" {
				outDir = args[i]
			} else {
				pkg = args[i]
			}
		case a == "-Xexact-output-dir":
			exact = true
		case a == "-listener" || a == "-no-listener" || a == "-visitor" || a == "-no-visitor":
			// The native flavor puts its listener and visitor in its parser
			// file; neither adds a file.
		case strings.HasPrefix(a, "-D"):
			kv := strings.SplitN(a[2:], "=", 2)
			if len(kv) != 2 {
				return fmt.Errorf("malformed option %q", a)
			}
			switch kv[0] {
			case "flavor":
				flavor = kv[1]
			case "language":
				language = kv[1]
			case "nativePackage":
				v := strings.TrimSpace(kv[1])
				nativePackage = &v
			}
		case strings.HasPrefix(a, "-"):
			return fmt.Errorf("unknown option %q", a)
		default:
			grammars = append(grammars, a)
		}
	}
	if outDir == "" || !exact {
		return fmt.Errorf("expected -o <dir> -Xexact-output-dir")
	}
	flavors, ok := languageFlavors[language]
	if !ok {
		return fmt.Errorf("expected -Dlanguage=Go or -Dlanguage=Rust, got %q", language)
	}
	if flavor == "" {
		flavor = flavors[0]
	}
	if !known(flavors, flavor) {
		// galop's error 508, in its default (antlr) message format; it
		// writes no files.
		return usageError(fmt.Sprintf("error(508):  unknown %s flavor %s (supported: %s)", language, flavor, strings.Join(flavors, ", ")))
	}
	if len(grammars) == 0 {
		return fmt.Errorf("expected a grammar")
	}
	// galop's error 505 for a nativePackage it cannot use; it writes no files.
	if nativePackage != nil && *nativePackage == "" {
		return usageError("error(505):  Go code generation failed: nativePackage must name the native flavor's Go package, not be empty")
	}
	if nativePackage != nil && flavor != "antlr" {
		return usageError(fmt.Sprintf("error(505):  Go code generation failed: nativePackage=%s needs flavor=antlr: it adds a converter to the antlr flavor's output", *nativePackage))
	}

	var parsed []grammar
	lexers := map[string]bool{} // lexer grammars on the command line
	for _, path := range grammars {
		g, err := read(path)
		if err != nil {
			return err
		}
		if g.kind == "lexer" {
			lexers[g.name] = true
		}
		parsed = append(parsed, g)
	}
	// A parser grammar's tokenVocab names a lexer grammar on the command line
	// or a .tokens file next to the parser grammar (galop's error 114
	// otherwise); a Rust parser grammar needs the option, to know the lexer
	// module it reads (galop's error 505). Both are reported before any file
	// is written.
	for _, g := range parsed {
		if g.kind != "parser" {
			continue
		}
		if g.vocab == "" {
			if language == "Rust" {
				return usageError(fmt.Sprintf("error(505): %s:1:15: Rust code generation failed: Rust target: a parser grammar needs the tokenVocab option, naming the lexer grammar whose native lexer it reads", filepath.Base(g.path)))
			}
			continue
		}
		tokens := filepath.Join(filepath.Dir(g.path), g.vocab+".tokens")
		if _, err := os.Stat(tokens); !lexers[g.vocab] && err != nil {
			return usageError(fmt.Sprintf("error(114): %s: cannot find tokens file %s", filepath.Base(g.path), tokens))
		}
	}
	for _, g := range parsed {
		if err := generate(g, outDir, pkg, language, flavor, nativePackage != nil); err != nil {
			return err
		}
	}
	return nil
}

func known(flavors []string, flavor string) bool {
	for _, f := range flavors {
		if f == flavor {
			return true
		}
	}
	return false
}

// read reads a grammar's declaration and tokenVocab option.
func read(path string) (grammar, error) {
	src, err := os.ReadFile(path)
	if err != nil {
		return grammar{}, err
	}
	m := grammarDecl.FindSubmatch(src)
	if m == nil {
		return grammar{}, fmt.Errorf("%s: no grammar declaration", path)
	}
	g := grammar{path: path, kind: strings.TrimSpace(string(m[1])), name: string(m[2])}
	if file := strings.TrimSuffix(filepath.Base(path), ".g4"); file != g.name {
		return grammar{}, fmt.Errorf("%s: grammar name %s and file name differ", path, g.name)
	}
	if v := tokenVocab.FindSubmatch(src); v != nil {
		g.vocab = string(v[1])
	}
	return g, nil
}

func generate(g grammar, outDir, pkg, language, flavor string, converter bool) error {
	kind, name := g.kind, g.name
	base := name
	switch kind {
	case "parser":
		base = trim(base, "Parser")
	case "lexer":
		base = trim(base, "Lexer")
	}
	if language == "Rust" {
		return generateRust(kind, base, outDir)
	}
	if pkg == "" {
		pkg = strings.ToLower(base)
	}

	// The antlr flavor's files carry `_galop` so they can sit next to
	// ANTLR's own; the native flavor's are named like ANTLR's.
	fileBase, prefix := strings.ToLower(base), base
	if flavor == "antlr" {
		fileBase += "_galop"
		prefix += "Galop"
	}

	// file name -> exported identifier it declares
	files := map[string]string{}
	if kind != "lexer" {
		files[fileBase+"_parser.go"] = prefix + "ParserFile"
		// The antlr flavor's converter to the native tree (-DnativePackage).
		if converter {
			files[fileBase+"_native.go"] = prefix + "NativeFile"
		}
	}
	if kind != "parser" {
		files[fileBase+"_lexer.go"] = prefix + "LexerFile"
	}

	for file, ident := range files {
		body := fmt.Sprintf("// Code generated by fake_galop. DO NOT EDIT.\n\npackage %s\n\n// %s names the generated file.\nconst %s = %q\n", pkg, ident, ident, file)
		if err := os.WriteFile(filepath.Join(outDir, file), []byte(body), 0o644); err != nil {
			return err
		}
	}
	return nil
}

// generateRust writes the Rust target's modules: `<base>_lexer.rs` and
// `<base>_parser.rs`, each declaring a constant. The Rust target has one
// flavor and ignores -package.
func generateRust(kind, base, outDir string) error {
	module := strings.ToLower(base)
	files := map[string]string{}
	if kind != "lexer" {
		files[module+"_parser"] = strings.ToUpper(module) + "_PARSER_FILE"
	}
	if kind != "parser" {
		files[module+"_lexer"] = strings.ToUpper(module) + "_LEXER_FILE"
	}
	for mod, ident := range files {
		body := fmt.Sprintf("// Generated by fake_galop. DO NOT EDIT.\n\n/// %s names the generated module.\npub const %s: &str = %q;\n", ident, ident, mod+".rs")
		if err := os.WriteFile(filepath.Join(outDir, mod+".rs"), []byte(body), 0o644); err != nil {
			return err
		}
	}
	return nil
}

func trim(s, suffix string) string {
	if len(s) > len(suffix) && strings.HasSuffix(s, suffix) {
		return strings.TrimSuffix(s, suffix)
	}
	return s
}
