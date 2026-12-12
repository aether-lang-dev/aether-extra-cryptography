# For an agent working in aether-extra-cryptography

## What this is

Cryptography for [Aether](https://github.com/aether-lang-dev/aether) that is not
in its standard library: for now the **legacy** algorithms (MD2, MD4, MD5,
SHA-1, the RIPEMDs, Tiger, Whirlpool, 3DES, RSA-OAEP with SHA-1), moved out of
`std.cryptography` in aether#3976 after the NSA's post-quantum advisory.
Consumers `ae add github.com/aether-lang-dev/aether-extra-cryptography` and
`import extra.cryptography.legacy.<name>`. README.md has the full table.

The path carries the status: an algorithm found weaker later moves into
`legacy`, and every caller's import changes with it. Nothing leaves `legacy`,
and nothing here goes back into Aether's `std`.

## Rules of this repository

- **Pure Aether, no externs.** Every module compiles as an `--emit=lib`
  library with no capability granted (`tests/test_emit_lib_no_caps.sh`), so a
  consumer whose build compiles modules as libraries (aeb) grants nothing to
  use one. Allocate with `heap.new(T)` / `heap.free(p as *T)`, never an
  `extern malloc`. No OpenSSL: these run in pure Aether by design.
- **Push straight to `main`.** No PR ceremony; Paul and the Claude sessions
  working for him are the only authors. Fast-forward only, never force.
- **Tags are releases.** `ae add` pins a tag (`v0.1.1`, ...) and records its
  hash, so a tag is never moved or reused. Tag only after CI is green on the
  commit, and say what changed for a consumer in the tag message.
- **Every new test fails first.** Break the code it covers (by copying a file
  aside, not `git stash`) and watch the test fail before committing it.
- **Run `ae fmt` on what you touch.** CI runs `ae fmt --check`.

## Tests

```sh
AE=path/to/ae sh tests/run.sh
```

puts this repository on the module search path, as `ae add` does, runs every
`tests/test_*.ae` (the known-answer vectors) and `tests/test_*.sh` (the
no-capability check, and OAEP-SHA1 both ways against `openssl pkeyutl`,
skipped without openssl). Use an installed release (`~/.aether/versions/vX/bin`
on PATH with `AETHER_HOME` pointing at the same version), or an Aether source
tree's `build/ae`; do not mix one's compiler with another's headers.

## The Aether floor

`.github/workflows/ci.yml`'s `AETHER_REF` is the oldest Aether this package
supports, and its comment says why. Move it only for a stated reason (a std
change this package needs or relies on), never just to track the newest
release, and update the README's statement of the minimum with it. The weekly
canary job builds Aether's `main`, so a std change that breaks this package
shows before a release ships it.

Today the floor is v0.967.0 (CI builds v0.984.0): 0.965.0 carried the split itself (#3976), and 0.967.0 is
the first where `std.cryptography` no longer imports `std.fs` (#3979), which is
what lets `rsa_oaep_sha1` build with no capability.

## Who uses it

zsync (MD4 and SHA-1 for its wire format) and servirtium-vcr (MD5,
OAEP-SHA1) import it. avn does not: it dropped SHA-1. A change to a module's
surface is a change to theirs; search `~/scm/*/` for the module before
renaming or removing anything.

MIT licensed, as Aether is. Most modules are ports from Bouncy Castle (MIT),
credited in each file; keep the credit when changing one.
