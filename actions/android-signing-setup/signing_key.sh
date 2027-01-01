#!/usr/bin/env bash
# Writes the signing key and exports where it is. Called by action.yml, which
# documents the inputs (here MODE, KEYSTORE_BASE64, KEYSTORE_PASSWORD,
# KEY_ALIAS and KEY_PASSWORD).
set -euo pipefail
umask 077

keystore="$RUNNER_TEMP/upload.jks"
# keytool refuses to add a key to a file left by a previous call.
rm -f "$keystore"

configured=false
if [ -n "$KEYSTORE_BASE64" ] && [ -n "$KEYSTORE_PASSWORD" ] && [ -n "$KEY_ALIAS" ]; then
  configured=true
fi

case "$MODE" in
  required)
    if [ "$configured" = false ]; then
      echo "::error::No Android signing key: keystore-base64, keystore-password or key-alias is empty."
      exit 1
    fi
    throwaway=false ;;
  fallback)
    throwaway=false
    if [ "$configured" = false ]; then
      echo "::warning::No Android signing key set up: signed with a throwaway key, so this app cannot update a previous one."
      throwaway=true
    fi ;;
  throwaway)
    throwaway=true ;;
  *)
    echo "::error::Unknown mode '$MODE': required, fallback or throwaway."
    exit 1 ;;
esac

if [ "$throwaway" = true ]; then
  if ! command -v keytool > /dev/null; then
    echo "::error::keytool not found: it makes the throwaway key and comes with Java. The GitHub runners have it; on another runner, install a JDK before this action."
    exit 1
  fi
  KEYSTORE_PASSWORD=throwaway KEY_ALIAS=upload KEY_PASSWORD=throwaway
  keytool -genkeypair -keystore "$keystore" -alias "$KEY_ALIAS" \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=throwaway" \
    -storepass "$KEYSTORE_PASSWORD" -keypass "$KEY_PASSWORD" -noprompt
else
  printf '%s' "$KEYSTORE_BASE64" | base64 --decode > "$keystore"
fi

{
  echo "ANDROID_KEYSTORE_PATH=$keystore"
  echo "ANDROID_KEYSTORE_PASSWORD=$KEYSTORE_PASSWORD"
  echo "ANDROID_KEY_ALIAS=$KEY_ALIAS"
  echo "ANDROID_KEY_PASSWORD=${KEY_PASSWORD:-$KEYSTORE_PASSWORD}"
} >> "$GITHUB_ENV"
echo "throwaway=$throwaway" >> "$GITHUB_OUTPUT"
