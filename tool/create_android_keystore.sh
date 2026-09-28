#!/bin/sh
set -eu

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
keystore_dir="$project_dir/android/keystore"
keystore_file="$keystore_dir/wanderlust-upload.jks"
properties_file="$project_dir/android/key.properties"

if [ -e "$keystore_file" ] || [ -e "$properties_file" ]; then
  echo "Android signing files already exist; refusing to overwrite them." >&2
  exit 1
fi

keytool_bin=${KEYTOOL_PATH:-$(command -v keytool || true)}
if [ -z "$keytool_bin" ]; then
  echo "keytool was not found. Install or select a JDK first." >&2
  exit 1
fi

store_password=$(openssl rand -base64 36 | tr -d '/+=' | cut -c1-32)
key_password=$(openssl rand -base64 36 | tr -d '/+=' | cut -c1-32)
mkdir -p "$keystore_dir"

"$keytool_bin" -genkeypair -v \
  -keystore "$keystore_file" \
  -storetype JKS \
  -storepass "$store_password" \
  -keypass "$key_password" \
  -alias wanderlust-upload \
  -keyalg RSA \
  -keysize 4096 \
  -validity 10000 \
  -dname "CN=Wanderlust Travel Guide, OU=Mobile, O=Wanderlust, L=Istanbul, C=TR"

umask 077
{
  printf 'ANDROID_KEYSTORE_PATH=keystore/wanderlust-upload.jks\n'
  printf 'ANDROID_KEYSTORE_PASSWORD=%s\n' "$store_password"
  printf 'ANDROID_KEY_ALIAS=wanderlust-upload\n'
  printf 'ANDROID_KEY_PASSWORD=%s\n' "$key_password"
} > "$properties_file"
chmod 600 "$properties_file" "$keystore_file"

echo "Android upload keystore created at: $keystore_file"
echo "Back up the keystore and key.properties securely. Losing them can block future updates."
