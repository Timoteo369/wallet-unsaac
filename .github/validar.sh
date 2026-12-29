#!/usr/bin/env bash
set -euo pipefail
umask 077
[[ "${WALLET_CI:-}" == true && -n "${RUNNER_TEMP:-}" ]]
for f in android/key.properties android/app/google-services.json android/keystore/wallet-unsaac.jks; do
  if [[ -e "$f" ]]; then echo 'Se requiere un clon aislado'; exit 1; fi
done
tmp=$(mktemp -d "$RUNNER_TEMP/wallet.XXXXXXXX")
trap '(cd android && ./gradlew --stop); rm -f android/key.properties "$tmp/ci.jks"' EXIT
export CI_PASS=$(openssl rand -hex 24)
keytool -genkeypair -storetype JKS -keystore "$tmp/ci.jks" -alias temporal -dname CN=CI -keyalg RSA -keysize 2048 -validity 2 -storepass:env CI_PASS -keypass:env CI_PASS
set -C
printf 'storeFile=%s\nkeyAlias=temporal\nstorePassword=%s\nkeyPassword=%s\n' "$tmp/ci.jks" "$CI_PASS" "$CI_PASS" > android/key.properties
set +C
keytool -exportcert -alias temporal -keystore "$tmp/ci.jks" -storepass:env CI_PASS > "$tmp/expected.der"
unset CI_PASS
flutter build appbundle --release --flavor dev --dart-define=APP_ENV=dev --obfuscate --split-debug-info="$tmp/symbols"
aab=build/app/outputs/bundle/devRelease/app-dev-release.aab
export LC_ALL=C
jarsigner -verify "$aab" > "$tmp/verification"
grep -q 'jar verified' "$tmp/verification"
keytool -printcert -jarfile "$aab" -rfc | openssl x509 -outform DER > "$tmp/actual.der"
cmp "$tmp/expected.der" "$tmp/actual.der"
test -s "$tmp/symbols/app.android-arm64.symbols"
curl -fsSL https://github.com/google/bundletool/releases/download/1.18.2/bundletool-all-1.18.2.jar -o "$tmp/bundletool.jar"
echo "378b5434cd1378bef6b2bc527b8c7f0ff2584b273830335bce54d6d0813c8584  $tmp/bundletool.jar" | sha256sum -c -
java -jar "$tmp/bundletool.jar" validate --bundle="$aab" > "$tmp/structure"
sha256sum "$aab" > control-ci.txt
echo 'Estructura válida y firma temporal verificada' >> control-ci.txt
