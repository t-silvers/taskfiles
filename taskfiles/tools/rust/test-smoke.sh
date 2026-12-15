#!/usr/bin/env bash
# Compile and execute an isolated offline Rust smoke test with rustc and cargo on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/hello.rs" <<'EOF'
fn main() {
    println!("{}", 6 * 7);
}
EOF

rustc "$tmp/hello.rs" -o "$tmp/hello"
out=$("$tmp/hello")
test "$out" = 42

mkdir -p "$tmp/pkg/src"
cat >"$tmp/pkg/Cargo.toml" <<'EOF'
[package]
name = "smoke"
version = "0.1.0"
edition = "2021"
EOF
cat >"$tmp/pkg/src/main.rs" <<'EOF'
fn main() {
    println!("cargo-ok");
}
EOF

cargo_out=$(cargo run --quiet --offline --manifest-path "$tmp/pkg/Cargo.toml")
test "$cargo_out" = "cargo-ok"
