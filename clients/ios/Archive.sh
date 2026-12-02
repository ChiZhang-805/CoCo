#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."

MODE="${1:-validate}"
case "$MODE" in validate|upload) ;; *) echo 'Use validate or upload.' >&2; exit 1 ;; esac
export COCO_BUILD_NUMBER="${COCO_BUILD_NUMBER:-1}"
if [[ ! "$COCO_BUILD_NUMBER" =~ ^[1-9][0-9]*$ ]]; then echo 'Build number must be a positive integer.' >&2; exit 1; fi
OUTPUT="$PWD/clients/ios/Build/TestFlight"
ARCHIVE="$OUTPUT/CoCo.xcarchive"
mkdir -p "$OUTPUT"
SIGNING_ARGS=(CODE_SIGNING_ALLOWED=NO)
SIGNING_DIR=""
KEYCHAIN=""
INSTALLED_PROFILE=""
cleanup() {
  if [[ -n "$KEYCHAIN" && -f "$KEYCHAIN" ]]; then security delete-keychain "$KEYCHAIN" >/dev/null 2>&1 || true; fi
  if [[ -n "$INSTALLED_PROFILE" ]]; then rm -f "$INSTALLED_PROFILE"; fi
  if [[ -n "$SIGNING_DIR" ]]; then
    rm -f "$SIGNING_DIR/distribution.p12" "$SIGNING_DIR/app.mobileprovision" "$SIGNING_DIR/profile.plist" "$SIGNING_DIR/api.p8"
  fi
}
trap cleanup EXIT

if [[ "$MODE" = upload ]]; then
  for name in APPLE_DISTRIBUTION_CERTIFICATE_BASE64 APPLE_DISTRIBUTION_CERTIFICATE_PASSWORD APPLE_PROVISIONING_PROFILE_APP_BASE64 APP_STORE_CONNECT_KEY_ID APP_STORE_CONNECT_ISSUER_ID APP_STORE_CONNECT_PRIVATE_KEY COCO_TESTER_EMAIL; do
    if [[ -z "${!name:-}" ]]; then echo "Missing CoCo testflight environment secret: $name" >&2; exit 1; fi
  done
  node clients/ios/TestFlight.mjs
  umask 077
  SIGNING_DIR="${RUNNER_TEMP:?Run signed uploads on the configured GitHub runner}/coco-signing"
  mkdir -p "$SIGNING_DIR"
  KEYCHAIN="$SIGNING_DIR/signing.keychain-db"
  KEYCHAIN_PASSWORD="$(openssl rand -hex 32)"
  printf '%s' "$APPLE_DISTRIBUTION_CERTIFICATE_BASE64" | base64 --decode > "$SIGNING_DIR/distribution.p12"
  printf '%s' "$APPLE_PROVISIONING_PROFILE_APP_BASE64" | base64 --decode > "$SIGNING_DIR/app.mobileprovision"
  printf '%s' "$APP_STORE_CONNECT_PRIVATE_KEY" > "$SIGNING_DIR/api.p8"
  security cms -D -i "$SIGNING_DIR/app.mobileprovision" > "$SIGNING_DIR/profile.plist"
  python3 - "$SIGNING_DIR/profile.plist" <<'PY'
import datetime, plistlib, sys, uuid
with open(sys.argv[1], 'rb') as f: p = plistlib.load(f)
e = p['Entitlements']
assert p['TeamIdentifier'] == ['P9N6YYZ7Y9'], 'Profile belongs to another Team'
assert e['application-identifier'] == 'P9N6YYZ7Y9.com.chizhang.cocobot', 'Profile is not for CoCo'
assert e.get('get-task-allow') is False, 'Development profile is not a distribution profile'
assert e.get('beta-reports-active') is True, 'An App Store Connect distribution profile is required'
assert not p.get('ProvisionedDevices') and not p.get('ProvisionsAllDevices'), 'Ad Hoc/Enterprise profiles are not accepted'
assert p['ExpirationDate'] > datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None), 'Profile expired'
uuid.UUID(p['UUID'])
print('Verified CoCo App Store Connect provisioning profile.')
PY
  PROFILE_UUID="$(/usr/libexec/PlistBuddy -c 'Print :UUID' "$SIGNING_DIR/profile.plist")"
  PROFILE_DIR="$HOME/Library/MobileDevice/Provisioning Profiles"
  mkdir -p "$PROFILE_DIR"
  INSTALLED_PROFILE="$PROFILE_DIR/$PROFILE_UUID.mobileprovision"
  cp "$SIGNING_DIR/app.mobileprovision" "$INSTALLED_PROFILE"
  security create-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
  security set-keychain-settings -lut 21600 "$KEYCHAIN"
  security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
  security import "$SIGNING_DIR/distribution.p12" -P "$APPLE_DISTRIBUTION_CERTIFICATE_PASSWORD" \
    -T /usr/bin/codesign -T /usr/bin/security -k "$KEYCHAIN" >/dev/null
  security set-key-partition-list -S apple-tool:,apple: -k "$KEYCHAIN_PASSWORD" "$KEYCHAIN" >/dev/null
  EXISTING_KEYCHAINS=()
  while IFS= read -r path; do EXISTING_KEYCHAINS+=("$path"); done < <(security list-keychains -d user | sed 's/^[[:space:]]*"//; s/"$//')
  security list-keychains -d user -s "$KEYCHAIN" "${EXISTING_KEYCHAINS[@]}"
  SIGNING_ARGS=(CODE_SIGN_STYLE=Manual 'CODE_SIGN_IDENTITY=Apple Distribution' "PROVISIONING_PROFILE_SPECIFIER=$PROFILE_UUID")
fi

xcodebuild -project clients/ios/CoCo.xcodeproj -scheme CoCo \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$OUTPUT/DerivedData" -archivePath "$ARCHIVE" \
  "CURRENT_PROJECT_VERSION=$COCO_BUILD_NUMBER" "${SIGNING_ARGS[@]}" archive \
  | tee "$OUTPUT/archive.log"

APP="$ARCHIVE/Products/Applications/CoCo.app"
python3 - "$APP/Info.plist" "$COCO_BUILD_NUMBER" <<'PY'
import plistlib, sys
with open(sys.argv[1], 'rb') as f: p = plistlib.load(f)
assert p['CFBundleIdentifier'] == 'com.chizhang.cocobot', 'Archive Bundle ID mismatch'
assert p['CFBundleVersion'] == sys.argv[2], 'Archive build number mismatch'
assert p['CFBundleSupportedPlatforms'] == ['iPhoneOS'], 'Not an iPhone device archive'
assert p['UIDeviceFamily'] == [1], 'Unexpected device family'
assert p.get('CFBundleIcons', {}).get('CFBundlePrimaryIcon'), 'Missing compiled App icon'
print(f"Device Release archive verified: {p['CFBundleIdentifier']} {p['CFBundleShortVersionString']} ({p['CFBundleVersion']})")
PY
lipo -verify_arch arm64 "$APP/CoCo"

if [[ "$MODE" = validate ]]; then
  echo 'Unsigned device Release archive passed. Signing and Apple upload validation have NOT run.'
  exit 0
fi

codesign --verify --strict "$APP"
python3 - "$OUTPUT/ExportOptions.plist" "$PROFILE_UUID" <<'PY'
import plistlib, sys
with open(sys.argv[1], 'wb') as f:
    plistlib.dump({
        'method': 'app-store-connect', 'destination': 'upload',
        'teamID': 'P9N6YYZ7Y9', 'signingStyle': 'manual',
        'signingCertificate': 'Apple Distribution',
        'provisioningProfiles': {'com.chizhang.cocobot': sys.argv[2]},
        'testFlightInternalTestingOnly': True,
        'manageAppVersionAndBuildNumber': False, 'uploadSymbols': True,
    }, f)
PY
# Re-read recipients after the build, immediately before the irreversible upload.
node clients/ios/TestFlight.mjs
xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$OUTPUT/ExportOptions.plist" -exportPath "$OUTPUT/Export" \
  -authenticationKeyPath "$SIGNING_DIR/api.p8" \
  -authenticationKeyID "$APP_STORE_CONNECT_KEY_ID" \
  -authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID" \
  | tee "$OUTPUT/upload.log"
echo 'Upload command completed. Check Apple processing, export compliance and recipients in TestFlight before assigning the build.'
