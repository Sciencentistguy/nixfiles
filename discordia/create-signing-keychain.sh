#!/usr/bin/env bash
# Run once, as root. Creates the self-signed identity that mac-apps.nix uses to sign Nix-built apps,
# so that macOS privacy permissions survive updates. Replacing it resets those permissions.
set -euo pipefail

keychain=${1:-/var/root/nix-apps-signing.keychain-db}

if [[ -e $keychain ]]; then
  echo "$keychain already exists" >&2
  exit 1
fi

umask 077
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cat >"$work/openssl.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = Nix Apps
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF

/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config "$work/openssl.cnf" \
  -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$work/key.pem" -in "$work/cert.pem" \
  -out "$work/identity.p12" -passout pass:nix-apps

# A partial keychain would stop this script from being run again.
trap 'rm -rf "$work"; /usr/bin/security delete-keychain "$keychain" 2>/dev/null || rm -f "$keychain"' EXIT

# The password is not a secret: file permissions are what protect the key.
/usr/bin/security create-keychain -p nix-apps "$keychain"
/usr/bin/security set-keychain-settings "$keychain"
/usr/bin/security import "$work/identity.p12" -k "$keychain" -P nix-apps -T /usr/bin/codesign
/usr/bin/security set-key-partition-list -S apple-tool:,apple: -s -k nix-apps "$keychain" >/dev/null
chmod 600 "$keychain"
trap 'rm -rf "$work"' EXIT
echo "created $keychain"
