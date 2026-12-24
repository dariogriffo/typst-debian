#!/bin/sh
# Generate typst's shell completions into a package root.
#
# Usage: gen-completions.sh <typst-binary> <package-root>
#
# Used by build_debian.sh (Docker path) and debian/rules (source path), so the
# two packages ship identical completions. They come from clap_complete and
# are the same for every architecture.
set -eu

TYPST=$1
ROOT=$2

BASH_DIR="$ROOT/usr/share/bash-completion/completions"
ZSH_DIR="$ROOT/usr/share/zsh/vendor-completions"
FISH_DIR="$ROOT/usr/share/fish/vendor_completions.d"
mkdir -p "$BASH_DIR" "$ZSH_DIR" "$FISH_DIR"

"$TYPST" completions bash > "$BASH_DIR/typst"
"$TYPST" completions zsh > "$ZSH_DIR/_typst"
"$TYPST" completions fish > "$FISH_DIR/typst.fish"

# Fail loudly if a generator printed nothing useful.
grep -q 'complete -F _typst' "$BASH_DIR/typst"
grep -q '^#compdef typst$' "$ZSH_DIR/_typst"
grep -q '^complete -c typst ' "$FISH_DIR/typst.fish"

chmod 644 "$BASH_DIR/typst" "$ZSH_DIR/_typst" "$FISH_DIR/typst.fish"
