#!/bin/sh
set -eu

d="$PWD/d"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
unset D_NO_PROMPT
mkdir -p "$HOME/.config/devault" "$tmp/a project" "$tmp/b"
cd "$tmp/a project"
root=$(pwd -P)
config="$HOME/.config/devault/config.json"

# v1 files written by the Bun CLI must survive edits in another directory.
cat >"$config" <<JSON
{"version":1,"projects":{"$root":{"command":"exit 42","root":"$root"}}}
JSON
status=0
"$d" || status=$?
test "$status" = 42
cd ../b
other=$(pwd -P)
if D_NO_PROMPT=1 "$d"; then exit 1; fi
"$d" set echo hello
test "$("$d" list)" = "$root -> exit 42
$other -> echo hello"
"$d" forget
test "$("$d" show)" = "d: $other -> none"

# Choice numbers, custom input and the command itself all share stdin.
printf '%s\n' '{"scripts":{"start":"a","dev":"b"}}' >package.json
touch bun.lock pnpm-lock.yaml Cargo.toml
printf 'dev :\n' >Makefile
result=$(printf '5\nread value && echo "got $value"\nhello\n' | "$d")
printf '%s\n' "$result" | grep -Fx '1. bun dev'
printf '%s\n' "$result" | grep -Fx '2. bun start'
printf '%s\n' "$result" | grep -Fx '3. make dev'
printf '%s\n' "$result" | grep -Fx '4. cargo run'
printf '%s\n' "$result" | grep -Fx 'got hello'
test "$(echo again | "$d" | tail -1)" = 'got again'

# Saving a command never counts as permission to run it later.
if printf 'n\n' | "$d" set 'echo reset > marker'; then exit 1; fi
printf 'yes\n' | "$d" set 'echo reset > marker'
if D_NO_PROMPT=1 "$d"; then exit 1; fi
test ! -f marker
printf 'y\n' | "$d"
test "$(cat marker)" = reset

for invalid in '{' '{"version":2,"projects":{}}'; do
    echo "$invalid" >"$config"
    if "$d" set true; then exit 1; fi
    test "$(cat "$config")" = "$invalid"
done
