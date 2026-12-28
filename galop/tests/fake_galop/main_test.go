package main

import (
	"os"
	"path/filepath"
	"testing"
)

// An unknown flavor is galop's error 508, reported before any file is written.
func TestUnknownFlavor(t *testing.T) {
	dir := t.TempDir()
	grammar := filepath.Join(dir, "Calc.g4")
	if err := os.WriteFile(grammar, []byte("grammar Calc;\ns : ID ;\nID : [a-z]+ ;\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	out := filepath.Join(dir, "out")
	if err := os.Mkdir(out, 0o755); err != nil {
		t.Fatal(err)
	}

	err := run([]string{"-o", out, "-Xexact-output-dir", "-Dlanguage=Go", "-Dflavor=companion", grammar})
	want := "error(508):  unknown Go flavor companion (supported: native, antlr)"
	if err == nil || err.Error() != want {
		t.Fatalf("got %v, want %q", err, want)
	}
	if entries, _ := os.ReadDir(out); len(entries) != 0 {
		t.Errorf("wrote %d files, want none", len(entries))
	}
}

// Without -Dflavor the native flavor is generated.
func TestDefaultFlavorIsNative(t *testing.T) {
	dir := t.TempDir()
	grammar := filepath.Join(dir, "Calc.g4")
	if err := os.WriteFile(grammar, []byte("grammar Calc;\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := run([]string{"-o", dir, "-Xexact-output-dir", "-Dlanguage=Go", grammar}); err != nil {
		t.Fatal(err)
	}
	for _, f := range []string{"calc_parser.go", "calc_lexer.go"} {
		if _, err := os.Stat(filepath.Join(dir, f)); err != nil {
			t.Errorf("%s: %v", f, err)
		}
	}
}

// The antlr flavor with -DnativePackage also writes the converter to the
// native tree, for a grammar with parser rules; galop rejects the define with
// the native flavor, or blank, and writes nothing.
func TestNativePackage(t *testing.T) {
	dir := t.TempDir()
	grammar := filepath.Join(dir, "Calc.g4")
	if err := os.WriteFile(grammar, []byte("grammar Calc;\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	base := []string{"-Xexact-output-dir", "-Dlanguage=Go"}
	run1 := func(out string, opts ...string) error {
		if err := os.MkdirAll(out, 0o755); err != nil {
			t.Fatal(err)
		}
		return run(append(append(append([]string{"-o", out}, base...), opts...), grammar))
	}

	out := filepath.Join(dir, "antlr")
	if err := run1(out, "-Dflavor=antlr", "-DnativePackage=example.com/calc/native"); err != nil {
		t.Fatal(err)
	}
	for _, f := range []string{"calc_galop_parser.go", "calc_galop_native.go", "calc_galop_lexer.go"} {
		if _, err := os.Stat(filepath.Join(out, f)); err != nil {
			t.Errorf("%s: %v", f, err)
		}
	}

	for _, c := range []struct{ name, flavor, value, want string }{
		{"native", "native", "example.com/calc/native", "error(505):  Go code generation failed: nativePackage=example.com/calc/native needs flavor=antlr: it adds a converter to the antlr flavor's output"},
		{"blank", "antlr", "  ", "error(505):  Go code generation failed: nativePackage must name the native flavor's Go package, not be empty"},
	} {
		out := filepath.Join(dir, c.name)
		err := run1(out, "-Dflavor="+c.flavor, "-DnativePackage="+c.value)
		if err == nil || err.Error() != c.want {
			t.Errorf("%s: got %v, want %q", c.name, err, c.want)
		}
		if entries, _ := os.ReadDir(out); len(entries) != 0 {
			t.Errorf("%s: wrote %d files, want none", c.name, len(entries))
		}
	}
}

// write writes a file under dir and returns its path.
func write(t *testing.T, dir, name, content string) string {
	t.Helper()
	path := filepath.Join(dir, name)
	if err := os.WriteFile(path, []byte(content), 0o644); err != nil {
		t.Fatal(err)
	}
	return path
}

// The Rust target writes <base>_lexer.rs and <base>_parser.rs, has only the
// native flavor, and ignores -package.
func TestRust(t *testing.T) {
	dir := t.TempDir()
	grammar := write(t, dir, "Calc.g4", "grammar Calc;\n")
	out := filepath.Join(dir, "out")
	if err := os.Mkdir(out, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := run([]string{"-o", out, "-Xexact-output-dir", "-Dlanguage=Rust", "-package", "ignored", grammar}); err != nil {
		t.Fatal(err)
	}
	for _, f := range []string{"calc_parser.rs", "calc_lexer.rs"} {
		if _, err := os.Stat(filepath.Join(out, f)); err != nil {
			t.Errorf("%s: %v", f, err)
		}
	}

	none := filepath.Join(dir, "none")
	if err := os.Mkdir(none, 0o755); err != nil {
		t.Fatal(err)
	}
	err := run([]string{"-o", none, "-Xexact-output-dir", "-Dlanguage=Rust", "-Dflavor=antlr", grammar})
	want := "error(508):  unknown Rust flavor antlr (supported: native)"
	if err == nil || err.Error() != want {
		t.Fatalf("got %v, want %q", err, want)
	}
	if entries, _ := os.ReadDir(none); len(entries) != 0 {
		t.Errorf("wrote %d files, want none", len(entries))
	}
}

// A parser grammar's tokenVocab is a lexer grammar on the command line or a
// .tokens file next to it; a Rust parser grammar needs the option.
func TestTokenVocab(t *testing.T) {
	dir := t.TempDir()
	lexer := write(t, dir, "CalcLexer.g4", "lexer grammar CalcLexer;\n")
	parser := write(t, dir, "CalcParser.g4", "parser grammar CalcParser;\noptions { tokenVocab = CalcLexer; }\n")
	bare := write(t, t.TempDir(), "CalcParser.g4", "parser grammar CalcParser;\n")

	for _, c := range []struct {
		name     string
		grammars []string
		want     []string
		err      string
	}{
		{"both", []string{lexer, parser}, []string{"calc_lexer.rs", "calc_parser.rs"}, ""},
		{"parser only", []string{parser}, nil, "error(114): CalcParser.g4: cannot find tokens file " + filepath.Join(dir, "CalcLexer.tokens")},
		{"no tokenVocab", []string{bare}, nil, "error(505): CalcParser.g4:1:15: Rust code generation failed: Rust target: a parser grammar needs the tokenVocab option, naming the lexer grammar whose native lexer it reads"},
	} {
		out := filepath.Join(t.TempDir(), "out")
		if err := os.Mkdir(out, 0o755); err != nil {
			t.Fatal(err)
		}
		err := run(append([]string{"-o", out, "-Xexact-output-dir", "-Dlanguage=Rust"}, c.grammars...))
		if c.err != "" {
			if err == nil || err.Error() != c.err {
				t.Errorf("%s: got %v, want %q", c.name, err, c.err)
			}
		} else if err != nil {
			t.Errorf("%s: %v", c.name, err)
		}
		entries, _ := os.ReadDir(out)
		if len(entries) != len(c.want) {
			t.Errorf("%s: wrote %d files, want %v", c.name, len(entries), c.want)
		}
		for _, f := range c.want {
			if _, err := os.Stat(filepath.Join(out, f)); err != nil {
				t.Errorf("%s: %s: %v", c.name, f, err)
			}
		}
	}

	// With the .tokens file next to it, the parser grammar alone works.
	write(t, dir, "CalcLexer.tokens", "PLUS=1\n")
	out := t.TempDir()
	if err := run([]string{"-o", out, "-Xexact-output-dir", "-Dlanguage=Rust", parser}); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(filepath.Join(out, "calc_parser.rs")); err != nil {
		t.Error(err)
	}
}
