package rust_test

import (
	"os"
	"path"
	"path/filepath"
	"strings"
	"testing"
)

// Each galop_parser target with language = "Rust" yields the modules galop
// writes, in a directory named after the target.
func TestModules(t *testing.T) {
	for _, c := range []struct {
		env, dir string
		want     map[string]string // module file -> what it declares
	}{
		{"CALC_RS", "calc_rs", map[string]string{
			"calc_parser.rs": `pub const CALC_PARSER_FILE: &str = "calc_parser.rs";`,
			"calc_lexer.rs":  `pub const CALC_LEXER_FILE: &str = "calc_lexer.rs";`,
		}},
		{"SPLIT_RS", "split_rs", map[string]string{
			"calc_parser.rs": `pub const CALC_PARSER_FILE: &str = "calc_parser.rs";`,
			"calc_lexer.rs":  `pub const CALC_LEXER_FILE: &str = "calc_lexer.rs";`,
		}},
		{"LEXER_RS", "lexer_rs", map[string]string{
			"calc_lexer.rs": `pub const CALC_LEXER_FILE: &str = "calc_lexer.rs";`,
		}},
	} {
		files := strings.Fields(os.Getenv(c.env))
		if len(files) != len(c.want) {
			t.Errorf("%s: got files %v, want %d", c.dir, files, len(c.want))
			continue
		}
		for _, f := range files {
			if dir := path.Base(path.Dir(f)); dir != c.dir {
				t.Errorf("%s: in directory %s, want %s", f, dir, c.dir)
			}
			decl, ok := c.want[path.Base(f)]
			if !ok {
				t.Errorf("%s: unexpected file %s", c.dir, f)
				continue
			}
			// rlocationpaths are relative to the runfiles root.
			src, err := os.ReadFile(filepath.Join(os.Getenv("TEST_SRCDIR"), filepath.FromSlash(f)))
			if err != nil {
				t.Fatal(err)
			}
			if !strings.Contains(string(src), decl) {
				t.Errorf("%s: missing %q", f, decl)
			}
		}
	}
}
