// Command json-to-nix converts a JSON settings file (e.g. Zed's
// settings.json) to Nix syntax.
//
// Usage:
//
//	json-to-nix [path/to/file.json]
//
// Without an argument it will:
//  1. open a file-picker dialog (kdialog on Plasma, zenity as fallback)
//  2. fall back to a terminal prompt
//  3. fall back to ~/.config/zed/settings.json
package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
)

// jobj is an ordered JSON object, preserving key order like Python dicts.
type jobj struct {
	keys []string
	vals []any
}

// decodeOrdered decodes JSON while preserving object key order.
func decodeOrdered(dec *json.Decoder) (any, error) {
	tok, err := dec.Token()
	if err != nil {
		return nil, err
	}
	switch t := tok.(type) {
	case json.Delim:
		switch t {
		case '{':
			obj := &jobj{}
			for dec.More() {
				ktok, kerr := dec.Token()
				if kerr != nil {
					return nil, kerr
				}
				k, ok := ktok.(string)
				if !ok {
					return nil, fmt.Errorf("expected object key, got non-string token")
				}
				v, err := decodeOrdered(dec)
				if err != nil {
					return nil, err
				}
				obj.keys = append(obj.keys, k)
				obj.vals = append(obj.vals, v)
			}
			if _, err := dec.Token(); err != nil { // consume '}'
				return nil, err
			}
			return obj, nil
		case '[':
			arr := []any{}
			for dec.More() {
				v, err := decodeOrdered(dec)
				if err != nil {
					return nil, err
				}
				arr = append(arr, v)
			}
			if _, err := dec.Token(); err != nil { // consume ']'
				return nil, err
			}
			return arr, nil
		default:
			return nil, fmt.Errorf("unexpected delimiter %v", t)
		}
	case string:
		return t, nil
	case json.Number:
		return t, nil
	case bool:
		return t, nil
	case nil:
		return nil, nil
	default:
		return nil, fmt.Errorf("unexpected token %v", t)
	}
}

// toNix renders a decoded JSON value as Nix syntax.
func toNix(v any, ind int) string {
	sp := strings.Repeat("  ", ind)
	switch x := v.(type) {
	case *jobj:
		if len(x.keys) == 0 {
			return "{ }"
		}
		items := make([]string, 0, len(x.keys))
		for i, k := range x.keys {
			items = append(items, fmt.Sprintf("%s  %s = %s;", sp, nixKey(k), toNix(x.vals[i], ind+1)))
		}
		return "{\n" + strings.Join(items, "\n") + "\n" + sp + "}"
	case []any:
		if len(x) == 0 {
			return "[ ]"
		}
		parts := make([]string, 0, len(x))
		for _, e := range x {
			parts = append(parts, toNix(e, 0))
		}
		return "[ " + strings.Join(parts, ", ") + " ]"
	case bool:
		if x {
			return "true"
		}
		return "false"
	case nil:
		return "null"
	case string:
		b, _ := json.Marshal(x)
		return string(b)
	case json.Number:
		return x.String()
	default:
		return fmt.Sprintf("%v", x)
	}
}

// nixKey quotes a key unless it is a safe bare Nix identifier
// (alphanumeric/underscore, not starting with a digit).
func nixKey(k string) string {
	trimmed := strings.ReplaceAll(k, "_", "")
	if trimmed != "" && isAlnum(trimmed) && !isDigit(k[0]) {
		return k
	}
	b, _ := json.Marshal(k)
	return string(b)
}

func isAlnum(s string) bool {
	for _, r := range s {
		if !((r >= '0' && r <= '9') || (r >= 'a' && r <= 'z') || (r >= 'A' && r <= 'Z')) {
			return false
		}
	}
	return true
}

func isDigit(c byte) bool { return c >= '0' && c <= '9' }

// pickWithGUI opens a file-picker dialog and returns the chosen path.
func pickWithGUI() string {
	if os.Getenv("DISPLAY") == "" && os.Getenv("WAYLAND_DISPLAY") == "" {
		return ""
	}
	home, _ := os.UserHomeDir()
	tools := []struct {
		name string
		args []string
	}{
		{"kdialog", []string{"--getopenfilename", home, "Select a JSON settings file", "800"}},
		{"zenity", []string{"--file-selection", "--filename="}},
	}
	for _, t := range tools {
		if _, err := exec.LookPath(t.name); err != nil {
			continue
		}
		out, err := exec.Command(t.name, t.args...).Output()
		if err != nil {
			return ""
		}
		path := strings.TrimSpace(string(out))
		if path != "" {
			return path
		}
	}
	return ""
}

func stdinIsTTY() bool {
	fi, err := os.Stdin.Stat()
	return err == nil && fi.Mode()&os.ModeCharDevice != 0
}

func main() {
	var path string
	if len(os.Args) > 1 {
		path = os.Args[1]
	} else {
		path = pickWithGUI()
		if path == "" && stdinIsTTY() {
			fmt.Print("Path to JSON file: ")
			_, _ = fmt.Scanln(&path)
		}
		if path == "" {
			home, _ := os.UserHomeDir()
			path = filepath.Join(home, ".config", "zed", "settings.json")
		}
	}

	data, err := os.ReadFile(path)
	if err != nil {
		fmt.Fprintf(os.Stderr, "error: file not found: %s\n", path)
		os.Exit(1)
	}
	dec := json.NewDecoder(bytes.NewReader(data))
	dec.UseNumber()
	v, err := decodeOrdered(dec)
	if err != nil {
		fmt.Fprintf(os.Stderr, "error: invalid JSON in %s: %v\n", path, err)
		os.Exit(1)
	}
	fmt.Println(toNix(v, 0))
}
