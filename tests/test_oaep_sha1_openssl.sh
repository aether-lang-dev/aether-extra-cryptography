#!/bin/sh
# extra.cryptography.legacy.rsa_oaep_sha1, both ways against OpenSSL
# (RSA_PKCS1_OAEP_PADDING, `pkeyutl -pkeyopt rsa_oaep_md:sha1`).
#
# MySQL's caching_sha2_password and sha256_password send the password
# XORed with the scramble, RSA-OAEP encrypted under the server's public key
# with OpenSSL's default OAEP, SHA-1 with MGF1-SHA1.
#
#   1. A 2048-bit key from openssl genrsa; openssl encrypts a message with
#      OAEP-SHA1, rsa_oaep_sha1.decrypt opens it.
#   2. rsa_oaep_sha1.encrypt with a random seed; openssl decrypts it.
#
# Skipped without openssl. Moved from aether's
# tests/integration/crypto_rsa_oaep_sha1_openssl with the code.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AE="${AE:-ae}"
NAME=oaep_sha1_openssl
command -v openssl >/dev/null 2>&1 || { echo "  [SKIP] $NAME: no openssl"; exit 0; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP" || :' EXIT
fail() { echo "  [FAIL] $NAME: $1"; exit 1; }
ssl() { "$@" >"$TMP/ssl.log" 2>&1 || { sed -n '1,10p' "$TMP/ssl.log"; fail "openssl: $*"; }; }
OAEP1="-pkeyopt rsa_padding_mode:oaep -pkeyopt rsa_oaep_md:sha1 -pkeyopt rsa_mgf1_md:sha1"

ssl openssl genrsa -out "$TMP/k.pem" 2048
# PKCS#1 DER (RSAPrivateKey), what rsa.key_from_pkcs1_der reads. OpenSSL 3
# writes PKCS#8 unless told -traditional; LibreSSL knows no such flag and
# writes PKCS#1 as it is.
if ! openssl rsa -in "$TMP/k.pem" -traditional -outform DER -out "$TMP/k.der" >"$TMP/ssl.log" 2>&1; then
    ssl openssl rsa -in "$TMP/k.pem" -outform DER -out "$TMP/k.der"
fi
printf 'scramble XOR password\000' >"$TMP/m.bin"
# shellcheck disable=SC2086
ssl openssl pkeyutl -encrypt -inkey "$TMP/k.pem" -in "$TMP/m.bin" -out "$TMP/c.bin" $OAEP1

AETHER_LIB_DIR="$ROOT" "$AE" build "$ROOT/tests/oaep_sha1_openssl.ae" -o "$TMP/oaep_sha1" >"$TMP/build.log" 2>&1 \
    || { sed -n '1,12p' "$TMP/build.log"; fail "oaep_sha1_openssl.ae did not build"; }
got=$(KEY="$TMP/k.der" MSG="$TMP/m.bin" CT="$TMP/c.bin" OUT="$TMP/a.bin" "$TMP/oaep_sha1" 2>&1)

fails=0
case "$got" in
    *"decrypt: openssl's ciphertext opens to the message"*) echo "    ok: openssl encrypts (OAEP-SHA1), Aether decrypts" ;;
    *) echo "    FAIL: Aether decrypt: [$got]"; fails=$((fails + 1)) ;;
esac
# shellcheck disable=SC2086
if [ -s "$TMP/a.bin" ] && openssl pkeyutl -decrypt -inkey "$TMP/k.pem" -in "$TMP/a.bin" -out "$TMP/a.out" $OAEP1 >"$TMP/dec.log" 2>&1 \
    && cmp -s "$TMP/a.out" "$TMP/m.bin"; then
    echo "    ok: Aether encrypts (OAEP-SHA1), openssl decrypts"
else
    echo "    FAIL: openssl decrypt of Aether's ciphertext: [$got] [$(head -3 "$TMP/dec.log" | tr '\n' '|')]"
    fails=$((fails + 1))
fi
[ "$fails" = 0 ] || fail "$fails case(s)"
echo "  [PASS] $NAME"
