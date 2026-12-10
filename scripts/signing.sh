# shellcheck shell=bash
# Local code signing for Still Here. Sourced by bundle.sh (bash 3.2 safe).
#
# Why: macOS remembers the Accessibility permission by the app's designated
# requirement (DR). An ad hoc signature's DR is the hash of one exact build,
# so after every rebuild System Settings kept showing Still Here switched on
# while macOS no longer applied the switch. Signed with one certificate,
# every build has the same DR:
#   identifier "local.stillhere" and certificate leaf = H"<certificate hash>"
# and the permission sticks.
#
# What: once, a self-signed code signing identity, "Still Here Local
# Signing" (code signing key usage, valid for 10 years), is created in a
# keychain of its own:
#   ~/Library/Keychains/stillhere-signing.keychain-db
# Its password is random, kept in ~/.config/stillhere/signing-keychain-password
# (mode 600), and protects only this local, self-signed key. The login
# keychain, trust settings and the keychain search list stay as they are,
# so nothing asks for a password. codesign doesn't need the certificate to be
# trusted, and TCC only compares its hash.
#
# Start over:  security delete-keychain ~/Library/Keychains/stillhere-signing.keychain-db
# Ad hoc once: STILLHERE_ADHOC=1 ./scripts/bundle.sh
# If anything here fails, the app is signed ad hoc, as before, with a warning.

SIGN_NAME="Still Here Local Signing"
SIGN_KEYCHAIN="$HOME/Library/Keychains/stillhere-signing.keychain-db"
SIGN_SECRET="$HOME/.config/stillhere/signing-keychain-password"
# "identity" or "adhoc", set by sign_app.
SIGNED_WITH=""

signing_note() { echo "signing: $*"; }
signing_warn() { echo "warning: $*" >&2; }

# The openssl that comes with macOS (LibreSSL), whose PKCS#12 files
# `security import` reads. Any other openssl is the last resort.
signing_openssl() {
  if [[ -x /usr/bin/openssl ]]; then
    echo /usr/bin/openssl
  else
    command -v openssl || true
  fi
}

# SHA-1 of the signing identity in our keychain, or nothing. No -v: an
# untrusted self-signed identity is listed only without it.
signing_identity_hash() {
  [[ -f "$SIGN_KEYCHAIN" ]] || return 0
  security find-identity -p codesigning "$SIGN_KEYCHAIN" 2>/dev/null \
    | awk -v name="\"$SIGN_NAME\"" 'index($0, name) && length($2) == 40 { print $2; exit }' || true
}

signing_unlock() {
  [[ -f "$SIGN_KEYCHAIN" && -s "$SIGN_SECRET" ]] || return 1
  security unlock-keychain -p "$(cat "$SIGN_SECRET")" "$SIGN_KEYCHAIN" >/dev/null 2>&1
}

# Creates the keychain and the identity in it. A subshell, so the umask, the
# temporary files and `set +e` stay inside; non-zero on any failure.
signing_create() (
  set +e
  umask 077
  openssl="$(signing_openssl)"
  if [[ -z "$openssl" ]]; then
    signing_warn "openssl not found"
    exit 1
  fi
  tmp="$(mktemp -d)" || exit 1
  trap 'rm -rf "$tmp"' EXIT

  mkdir -p "$(dirname "$SIGN_SECRET")" || exit 1
  if [[ ! -s "$SIGN_SECRET" ]]; then
    "$openssl" rand -hex 24 > "$SIGN_SECRET" || exit 1
  fi
  chmod 600 "$SIGN_SECRET"
  pass="$(cat "$SIGN_SECRET")"
  p12pass="$("$openssl" rand -hex 16)"
  if [[ -z "$pass" || -z "$p12pass" ]]; then
    signing_warn "couldn't make a password"
    exit 1
  fi

  # A keychain left over from an earlier attempt goes first.
  if [[ -e "$SIGN_KEYCHAIN" ]]; then
    security delete-keychain "$SIGN_KEYCHAIN" >/dev/null 2>&1 || rm -f "$SIGN_KEYCHAIN"
  fi

  # LibreSSL has no -addext: the extensions come from a config file.
  cat > "$tmp/cert.cnf" <<EOF
[ req ]
distinguished_name = dn
prompt = no
default_md = sha256

[ dn ]
CN = $SIGN_NAME

[ codesign ]
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
subjectKeyIdentifier = hash
EOF
  if ! "$openssl" req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$tmp/cert.cnf" \
      -extensions codesign -keyout "$tmp/key.pem" -out "$tmp/cert.pem" >/dev/null 2>&1; then
    signing_warn "openssl couldn't make the certificate"
    exit 1
  fi
  # 3DES and a SHA-1 MAC: the PKCS#12 flavour `security import` reads on
  # every macOS (LibreSSL's default; OpenSSL 3 would pick AES otherwise).
  if ! STILLHERE_P12_PASS="$p12pass" "$openssl" pkcs12 -export -name "$SIGN_NAME" \
      -inkey "$tmp/key.pem" -in "$tmp/cert.pem" -out "$tmp/identity.p12" \
      -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES -macalg sha1 \
      -passout env:STILLHERE_P12_PASS >/dev/null 2>&1; then
    signing_warn "openssl couldn't package the identity"
    exit 1
  fi

  # A keychain of our own stays off the search list (macOS only adds the
  # login and System keychains when they're created).
  if ! security create-keychain -p "$pass" "$SIGN_KEYCHAIN" >/dev/null 2>&1; then
    signing_warn "couldn't create $SIGN_KEYCHAIN"
    exit 1
  fi
  if ! security unlock-keychain -p "$pass" "$SIGN_KEYCHAIN" >/dev/null 2>&1; then
    signing_warn "couldn't unlock $SIGN_KEYCHAIN"
    exit 1
  fi
  if ! security import "$tmp/identity.p12" -k "$SIGN_KEYCHAIN" -f pkcs12 -P "$p12pass" \
      -T /usr/bin/codesign >/dev/null 2>&1; then
    signing_warn "couldn't import the identity into $SIGN_KEYCHAIN"
    exit 1
  fi
  # Lets codesign (an Apple tool) use the key without asking.
  if ! security set-key-partition-list -S apple-tool:,apple:,codesign: -k "$pass" \
      "$SIGN_KEYCHAIN" >/dev/null 2>&1; then
    signing_warn "couldn't let codesign use the key"
    exit 1
  fi
  exit 0
)

# Unlocked keychain with the identity in it, created on first use.
signing_ready() {
  if [[ -f "$SIGN_KEYCHAIN" && -s "$SIGN_SECRET" ]] && signing_unlock \
      && [[ -n "$(signing_identity_hash)" ]]; then
    return 0
  fi
  signing_note "creating the local signing identity \"$SIGN_NAME\" (once, no prompts)"
  signing_create || return 1
  if signing_unlock && [[ -n "$(signing_identity_hash)" ]]; then
    signing_note "created $SIGN_KEYCHAIN"
    return 0
  fi
  signing_warn "the new identity isn't usable for code signing"
  return 1
}

# signing_with_search_list <command...>: runs the command with our keychain
# added to the user's keychain search list, then puts the list back.
signing_with_search_list() {
  local kc status=0 count=0
  local -a before
  before=()
  while IFS= read -r kc; do
    if [[ -n "$kc" ]]; then
      before+=("$kc")
      count=$((count + 1))
    fi
  done < <(security list-keychains -d user 2>/dev/null | sed -e 's/^[[:space:]]*"//' -e 's/"[[:space:]]*$//')
  # Never rewrite a list that couldn't be read (and bash 3.2 can't expand an
  # empty array under set -u).
  [[ $count -gt 0 ]] || return 1
  security list-keychains -d user -s "${before[@]}" "$SIGN_KEYCHAIN" >/dev/null 2>&1 || return 1
  trap 'security list-keychains -d user -s "${before[@]}" >/dev/null 2>&1; exit 130' INT TERM
  "$@" || status=$?
  trap - INT TERM
  if ! security list-keychains -d user -s "${before[@]}" >/dev/null 2>&1; then
    signing_warn "couldn't take $SIGN_KEYCHAIN off the keychain search list; see: security list-keychains -d user"
  fi
  return $status
}

# signing_codesign <app> <identifier>: signs with the local identity.
signing_codesign() {
  local app="$1" ident="$2" hash log
  hash="$(signing_identity_hash)"
  log="$(mktemp)"
  if codesign --force --keychain "$SIGN_KEYCHAIN" --sign "$SIGN_NAME" --identifier "$ident" \
      "$app" >/dev/null 2>"$log"; then
    rm -f "$log"
    return 0
  fi
  # --keychain only narrows codesign's search for the identity; some systems
  # also want that keychain on the search list (Apple DTS on the developer
  # forums). It goes on the list for this one signature and comes off again;
  # the certificate's hash picks the identity, so nothing else can match.
  signing_note "retrying with $SIGN_KEYCHAIN on the keychain search list for a moment"
  if [[ -n "$hash" ]] && signing_with_search_list codesign --force --keychain "$SIGN_KEYCHAIN" \
      --sign "$hash" --identifier "$ident" "$app" >/dev/null 2>"$log"; then
    rm -f "$log"
    return 0
  fi
  signing_warn "codesign with \"$SIGN_NAME\" failed: $(tail -n 3 "$log" | tr '\n' ' ')"
  rm -f "$log"
  return 1
}

# sign_app <app> <identifier>: the local identity when it works, ad hoc
# otherwise. Never leaves the app unsigned unless ad hoc signing fails too.
sign_app() {
  local app="$1" ident="$2"
  SIGNED_WITH=adhoc
  if [[ "${STILLHERE_ADHOC:-}" != 1 ]]; then
    if signing_ready && signing_codesign "$app" "$ident"; then
      SIGNED_WITH=identity
    fi
    if [[ -f "$SIGN_KEYCHAIN" ]]; then
      security lock-keychain "$SIGN_KEYCHAIN" >/dev/null 2>&1 || true
    fi
  fi
  if [[ "$SIGNED_WITH" == identity ]]; then
    signing_note "signed with \"$SIGN_NAME\""
  else
    signing_warn "signing ad hoc: macOS will forget the Accessibility permission after every rebuild"
    codesign --force --sign - "$app"
  fi
}

# designated_requirement <app>: the app's DR as codesign prints it, or
# nothing (unsigned, missing). Ad hoc signatures print it as a comment.
designated_requirement() {
  codesign -d -r- "$1" 2>&1 | sed -n 's/^.*designated => //p' | head -n 1 || true
}
