# aether-extra-cryptography

Cryptography for [Aether](https://github.com/aether-lang-dev/aether) that is not
in its standard library. For now that is the **legacy** algorithms: hashes and
a cipher that are broken or retired, kept for compatibility with formats and
protocols that still use them.

```sh
ae add github.com/aether-lang-dev/aether-extra-cryptography
```

```aether,fragment
import extra.cryptography.legacy.sha1
import std.string

h = sha1.hex(string.bytes("abc"))   // a9993e364706816aba3e25717850c26c9cd0d89d
```

## Why these left `std`

In December 2026 the NSA's advisory *Immediate Actions to Push Toward
Post-Quantum* (PP-26-4956) asked organisations to inventory where cryptography
is used and to move off what CNSA 2.0 and CNSA 1.0 do not approve.
`std.cryptography` now ships no collision-broken hash: a program that imports
one of these says so in its import line, `extra.cryptography.legacy.*`, which is
what an inventory looks for. By name, std's `hash_hex`, `hash_bytes`,
`digest_new` and `hash_supported` refuse them with an error naming this
package, rather than quietly computing them through OpenSSL.

The path carries the status: an algorithm found weaker later moves into
`legacy`, and every caller's import changes with it. Nothing leaves `legacy`.

## What is here

| Module | What | Still used by |
|---|---|---|
| `extra.cryptography.legacy.md2` | MD2 (RFC 1319) | old PKI fixtures |
| `extra.cryptography.legacy.md4` | MD4 (RFC 1320) | zsync's block checksum, NTLM |
| `extra.cryptography.legacy.md5` | MD5 (RFC 1321) | Content-MD5, S3 ETags, Subversion, Gravatar |
| `extra.cryptography.legacy.sha1` | SHA-1 (FIPS 180-4) | Git object ids, Subversion, zsync, TOTP's HMAC-SHA1 |
| `extra.cryptography.legacy.ripemd128` / `160` / `256` / `320` | RIPEMD (ISO 10118-3) | Bitcoin addresses (160), OpenPGP |
| `extra.cryptography.legacy.tiger` | Tiger | old file-sharing hashes (TTH) |
| `extra.cryptography.legacy.whirlpool` | Whirlpool (ISO 10118-3) | TrueCrypt-era volumes |
| `extra.cryptography.legacy.des3` | 3DES / TDEA, ECB, CBC, CTR | payment and smart-card protocols |
| `extra.cryptography.legacy.rsa_oaep_sha1` | RSAES-OAEP with SHA-1 and MGF1-SHA1 | MySQL's `caching_sha2_password` |
| `extra.cryptography.legacy.digest` | the above hashes by name, in std's old shapes | code moving off `std.cryptography.sha1_hex` and kin |

Every module compiles as an `--emit=lib` library with no capability granted
(no `extern`, no `fs`/`net`/`os`), so a build that compiles modules as
libraries, as aeb's does, grants nothing to use one. It needs Aether 0.1023.0
or later, the release it is built and tested on. (Before 0.967.0,
`rsa_oaep_sha1` needed `fs`: std's `rsa` imports `std.cryptography`, which
imported `std.fs`.)

Every hash module has the same surface, `new` / `update` / `final_hex` /
`final_bytes` / `free_ctx` for a stream and `hex(data)` / `bytes(data)` (also
spelt `<name>_hex` / `<name>_bytes`) for one call. All of it is pure Aether, with
no OpenSSL.

## Moving off `std.cryptography`

`extra.cryptography.legacy.digest` keeps the one-shots std had, with the same
`(value, err)` shapes, so a caller changes its import and module name only:

| Was | Now |
|---|---|
| `import std.cryptography` … `cryptography.sha1_hex(d)` | `import extra.cryptography.legacy.digest` … `digest.sha1_hex(d)` |
| `cryptography.md5_hex(d)`, `md4_hex`, `*_bytes` | `digest.md5_hex(d)`, `digest.md4_hex`, `digest.*_bytes` |
| `cryptography.hash_hex("sha1", d)` | `digest.hash_hex("sha1", d)` (any legacy name; a modern one stays `cryptography.hash_hex`) |
| `cryptography.digest_new("md5")` … | `md5.new()` / `md5.update(ctx, d)` / `md5.final_hex(ctx)` |
| `rsa.encrypt_oaep_hash(k, "sha1", m, seed)` | `rsa_oaep_sha1.encrypt(k, m, seed)` |
| `rsa.decrypt_oaep_hash(k, "sha1", ct)` | `rsa_oaep_sha1.decrypt(k, ct)` |

These run in pure Aether; std's one-shots used OpenSSL when it was linked, so a
very large input hashes more slowly here.

## Tests

```sh
AE=path/to/aether/build/ae sh tests/run.sh
```

puts the repository on the module search path, as `ae add` does, runs every
`tests/test_*.ae`, and `tests/test_oaep_sha1_openssl.sh` (OAEP-SHA1 both ways
against `openssl pkeyutl`, skipped without openssl).

MIT licensed, as Aether is. Most modules are ports from Bouncy Castle (MIT),
credited in each file.
