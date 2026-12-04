#!/bin/sh
# Every module but rsa_oaep_sha1 compiles as an --emit=lib library with no
# capability granted: no extern, no fs/net/os. A consumer whose build
# compiles its modules as libraries (aeb's regen) must otherwise grant
# `extern` just to hash something, which is what an extern malloc in a
# context allocation used to cost. rsa_oaep_sha1 needs fs only because std's
# rsa imports std.cryptography, which imports std.fs.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AE="${AE:-ae}"
NAME=emit_lib_no_caps
AETHERC="$(dirname "$(command -v "$AE" 2>/dev/null || echo "$AE")")/aetherc"
[ -x "$AETHERC" ] || AETHERC=aetherc
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP" || :' EXIT
fails=0
for d in "$ROOT"/extra/cryptography/legacy/*/; do
    m="$(basename "$d")"
    [ "$m" = rsa_oaep_sha1 ] && continue
    if (cd "$d" && "$AETHERC" --emit=lib --lib "$ROOT" module.ae "$TMP/$m.c" >"$TMP/$m.log" 2>&1); then
        :
    else
        echo "    FAIL: $m does not compile as a library with no capability:"
        grep -m3 -E 'Error|error' "$TMP/$m.log" | sed 's/^/      /'
        fails=$((fails + 1))
    fi
done
[ "$fails" = 0 ] || { echo "  [FAIL] $NAME: $fails module(s)"; exit 1; }
echo "  [PASS] $NAME"
