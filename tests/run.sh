#!/bin/sh
# Run every test in this repository against an Aether toolchain.
#
#   sh tests/run.sh                 # `ae` from PATH
#   AE=../aether/build/ae sh tests/run.sh
#
# The repository's root goes on the module search path (AETHER_LIB_DIR), as
# `ae add` puts it for a consumer, so `import extra.cryptography.legacy.md5`
# resolves here. Each tests/test_*.ae must exit 0; each tests/test_*.sh
# prints its own [PASS] / [SKIP] / [FAIL] and exits non-zero on failure.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AE="${AE:-ae}"
command -v "$AE" >/dev/null 2>&1 || [ -x "$AE" ] || { echo "no ae (set AE=path/to/ae)"; exit 1; }
AETHER_LIB_DIR="$ROOT"
export AETHER_LIB_DIR AE

pass=0
fail=0
for t in "$ROOT"/tests/test_*.ae; do
    name="$(basename "$t" .ae)"
    if out="$("$AE" run "$t" 2>&1)"; then
        echo "  [PASS] $name"
        pass=$((pass + 1))
    else
        echo "  [FAIL] $name"
        printf '%s\n' "$out" | grep -v '^ok ' | head -20 | sed 's/^/      /'
        fail=$((fail + 1))
    fi
done
for t in "$ROOT"/tests/test_*.sh; do
    if sh "$t"; then pass=$((pass + 1)); else fail=$((fail + 1)); fi
done
echo "aether-extra-cryptography: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
