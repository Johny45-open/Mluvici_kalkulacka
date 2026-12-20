#!/usr/bin/env bash
# Ověření podpisu AAB před nahráním do Google Play.
#
# Použití: tool/verify_play_bundle.sh <cesta.k.aab> <ocekavany-sha256-upload-klice>
#
# Co dělá (v tomto pořadí):
#   1. jarsigner -verify BEZ -strict – selhání (exit 1) znamená neplatný
#      podpis a vždy končí chybou. Varování (např. samopodepsaný certifikát)
#      má exit 0, vypíše se jako varování a build neblokuje – přísný režim
#      (-strict) by totiž samopodepsaný upload klíč odmítl (signerSelfSigned).
#   2. keytool -printcert -jarfile – vytáhne SHA-256 otisk podpisového
#      certifikátu (JDK 17 má tuto volbu; ověří se explicitně).
#   3. Porovná otisk s očekávanou hodnotou. Bez vyplněné hodnoty skript
#      končí chybou (fail-closed) – nikdy se „přeskočí“ kontrola podpisu.
set -euo pipefail

AAB="${1:?Použití: verify_play_bundle.sh <cesta.k.aab> <ocekavany-sha256>}"
EXPECTED="${2:?Chybí očekávaný SHA-256 otisk podpisového certifikátu.}"

if [ ! -f "$AAB" ]; then
  echo "Chyba: AAB nenalezen: $AAB" >&2
  exit 1
fi

if ! command -v jarsigner >/dev/null 2>&1; then
  echo "Chyba: jarsigner není v PATH (je potřeba JDK, ne jen JRE)." >&2
  exit 1
fi

if ! command -v keytool >/dev/null 2>&1; then
  echo "Chyba: keytool není v PATH (je potřeba JDK, ne jen JRE)." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# --- 1. Kontrola integrity podpisu (bez -strict) ---------------------------
if ! jarsigner -verify "$AAB" >"$TMP_DIR/jarsigner.txt" 2>&1; then
  echo "Chyba: podpis AAB je NEPLATNÝ." >&2
  cat "$TMP_DIR/jarsigner.txt" >&2
  exit 1
fi

# jarsigner vrací 0 i u NEPODEPSANÉHO archivu (jen napíše "jar is
# unsigned."), takže se to musí hlídat podle výstupu, ne podle exit kódu.
if grep -qiE 'unsigned|no signature|no manifest' "$TMP_DIR/jarsigner.txt"; then
  echo "Chyba: AAB není vůbec podepsán." >&2
  cat "$TMP_DIR/jarsigner.txt" >&2
  exit 1
fi

if ! grep -q 'jar verified' "$TMP_DIR/jarsigner.txt"; then
  echo "Chyba: jarsigner nepotvrdil ověření podpisu." >&2
  cat "$TMP_DIR/jarsigner.txt" >&2
  exit 1
fi

# Varování odděleně od selhání: samopodepsaný certifikát je u upload klíče
# očekávaný, takže build neblokuje – ale musí být vidět v logu.
if grep -qiE 'warning|self-signed' "$TMP_DIR/jarsigner.txt"; then
  echo "Varování jarsigner (neznamená selhání podpisu):"
  grep -iE 'warning|self-signed' "$TMP_DIR/jarsigner.txt" || true
fi
echo "jarsigner -verify: podpis je platný."

# --- 2. Otisk podpisového certifikátu -------------------------------------
# keytool vrací 0 i při chybě ("Not a signed jar file"), proto se kontroluje
# i výstup, ne jen návratový kód.
if ! CERT_OUT="$(keytool -printcert -jarfile "$AAB" 2>&1)"; then
  echo "Chyba: keytool -printcert -jarfile selhal:" >&2
  echo "$CERT_OUT" >&2
  exit 1
fi

if printf '%s\n' "$CERT_OUT" | grep -qiE 'not a signed jar|not a valid|error'; then
  echo "Chyba: keytool nedokázal přečíst podpisový certifikát:" >&2
  echo "$CERT_OUT" >&2
  exit 1
fi

# Formát JDK: "SHA256: AB:CD:12:..." (některé verze píší "SHA-256:").
ACTUAL="$(printf '%s\n' "$CERT_OUT" \
  | grep -iE 'sha-?256' \
  | head -n 1 \
  | grep -oE '[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2})+' \
  | tr -d ':' \
  | tr 'A-F' 'a-f')"

if [ -z "$ACTUAL" ]; then
  echo "Chyba: z keytool výstupu se nepodařilo vyčíst SHA-256 otisk." >&2
  echo "$CERT_OUT" >&2
  exit 1
fi

# --- 3. Porovnání s očekávanou hodnotou -----------------------------------
EXPECTED_NORM="$(printf '%s' "$EXPECTED" | tr -d ':' | tr 'A-F' 'a-f')"

if [ -z "$EXPECTED_NORM" ]; then
  echo "Chyba: očekávaný otisk je prázdný (fail-closed)." >&2
  exit 1
fi

if [ "$ACTUAL" != "$EXPECTED_NORM" ]; then
  echo "Chyba: otisk certifikátu AAB neodpovídá očekávanému klíči." >&2
  echo "  očekáváno: $EXPECTED_NORM" >&2
  echo "  nalezeno:  $ACTUAL" >&2
  exit 1
fi

echo "verify_play_bundle: podpis AAB odpovídá očekávanému klíči ($ACTUAL)."
