#!/bin/bash
# Signs an exported Xcode project and either writes an encrypted IPA (development, ad-hoc) or sends the build to
# TestFlight (testflight). Runs only in the protected "distribute" job of ios.yml. Never prints a credential, and keeps
# Xcode's own output, which names the team and certificate, out of the public log.
# Run on macOS: tools/ios/sign.sh <development|ad-hoc|testflight> <folder with LastCrown.xcodeproj> <output folder>
set -euo pipefail

mode=$1
project=$2
out=$3

need=(EXPECT_VERSION EXPECT_NAME IOS_BUNDLE_ID IOS_TEAM_ID IOS_BUILD_NUMBER IOS_CERTIFICATE_P12_BASE64 IOS_CERTIFICATE_PASSWORD IOS_PROVISIONING_PROFILE_BASE64)
case "$mode" in
  development) method=debugging; identity='Apple Development'; need+=(IOS_IPA_PASSWORD) ;;
  ad-hoc) method=release-testing; identity='Apple Distribution'; need+=(IOS_IPA_PASSWORD) ;;
  testflight) method=app-store-connect; identity='Apple Distribution'; need+=(ASC_API_KEY_ID ASC_API_ISSUER_ID ASC_API_KEY_P8_BASE64) ;;
  *) echo "Unknown distribution $mode" >&2; exit 2 ;;
esac
missing=()
for name in "${need[@]}"; do [[ -n "${!name:-}" ]] || missing+=("$name"); done
if ((${#missing[@]})); then
  echo "::error::Signing is not configured. Missing: ${missing[*]}. See docs/ios/owner-guide.md."
  exit 1
fi
[[ "$IOS_BUNDLE_ID" != com.example.* ]] || { echo '::error::IOS_BUNDLE_ID is still the example value.'; exit 1; }

umask 077
work=$(mktemp -d)
keychain="$work/signing.keychain-db"
installed=
finish() {
  security delete-keychain "$keychain" > /dev/null 2>&1 || true
  [[ -z "$installed" ]] || rm -f "$installed"
  rm -rf "$work"
}
trap finish EXIT
quiet() { # label, hint, command...: on failure show only the error lines, without team or certificate names
  local label=$1 hint=$2 reasons; shift 2
  if "$@" > "$work/$label.log" 2>&1; then echo "ok    $label"; return; fi
  echo "::error::$label failed. $hint"
  reasons=$(grep -Ei 'error|^security:|invalid|not found' "$work/$label.log" | sed -E 's/"[^"]*"/"…"/g; s/\([A-Z0-9]{10}\)/(…)/g' | cut -c1-300 | sort -u | head -15 || true)
  echo "${reasons:-The tool gave no reason that can be shown here.}"
  exit 1
}

# A keychain of its own, deleted at the end. Its password is made here and used nowhere else.
keychain_password=$(openssl rand -hex 24)
echo "::add-mask::$keychain_password"
printf '%s' "$IOS_CERTIFICATE_P12_BASE64" | base64 --decode > "$work/certificate.p12"
printf '%s' "$IOS_PROVISIONING_PROFILE_BASE64" | base64 --decode > "$work/app.mobileprovision"
security create-keychain -p "$keychain_password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
quiet 'certificate import' 'Is IOS_CERTIFICATE_PASSWORD the export password of the .p12, and was it exported with -legacy?' security import "$work/certificate.p12" -k "$keychain" -P "$IOS_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
quiet 'keychain access' '' security set-key-partition-list -S apple-tool:,apple: -s -k "$keychain_password" "$keychain"
security list-keychains -d user -s "$keychain" login.keychain-db
umask 022 # the app's own files must be readable; the folder around them stays private

security cms -D -i "$work/app.mobileprovision" > "$work/profile.plist" 2> /dev/null || { echo '::error::The provisioning profile cannot be read.'; exit 1; }
profile() { /usr/libexec/PlistBuddy -c "Print :$1" "$work/profile.plist" 2> /dev/null || true; }
uuid=$(profile UUID)
[[ "$(profile TeamIdentifier:0)" == "$IOS_TEAM_ID" ]] || { echo '::error::The profile belongs to another team than IOS_TEAM_ID.'; exit 1; }
[[ "$(profile Entitlements:application-identifier)" == "$IOS_TEAM_ID.$IOS_BUNDLE_ID" ]] || { echo '::error::The profile is for another app than IOS_BUNDLE_ID.'; exit 1; }
profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles"
installed="$profiles/$uuid.mobileprovision"
cp "$work/app.mobileprovision" "$installed"

quiet 'signed archive' 'Does the profile contain this certificate, and is it of the right kind for this distribution?' xcodebuild archive -project "$project/LastCrown.xcodeproj" -scheme LastCrown -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$work/LastCrown.xcarchive" \
  PRODUCT_BUNDLE_IDENTIFIER="$IOS_BUNDLE_ID" DEVELOPMENT_TEAM="$IOS_TEAM_ID" CURRENT_PROJECT_VERSION="$IOS_BUILD_NUMBER" \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$identity" PROVISIONING_PROFILE= PROVISIONING_PROFILE_SPECIFIER="$uuid" \
  OTHER_CODE_SIGN_FLAGS="--keychain $keychain"

options="$work/options.plist"
plutil -create xml1 "$options"
plutil -insert method -string "$method" "$options"
plutil -insert teamID -string "$IOS_TEAM_ID" "$options"
plutil -insert signingStyle -string manual "$options"
plutil -insert signingCertificate -string "$identity" "$options"
/usr/libexec/PlistBuddy -c 'Add :provisioningProfiles dict' -c "Add :provisioningProfiles:$IOS_BUNDLE_ID string $uuid" "$options" > /dev/null
quiet 'IPA export' 'Is the profile of the right kind for this distribution?' xcodebuild -exportArchive -archivePath "$work/LastCrown.xcarchive" -exportOptionsPlist "$options" -exportPath "$work/ipa"
ipa=$(find "$work/ipa" -name '*.ipa' | head -1)
[[ -s "$ipa" ]] || { echo '::error::Xcode wrote no IPA.'; exit 1; }
unzip -q "$ipa" -d "$work/check"
quiet 'signature check' '' codesign --verify --strict --deep "$work"/check/Payload/*.app
# The signed app must pass the same checks as the unsigned one before it goes anywhere.
EXPECT_BUNDLE_ID=$IOS_BUNDLE_ID EXPECT_BUILD=$IOS_BUILD_NUMBER "$(dirname "$0")/verify-app.sh" device "$(echo "$work"/check/Payload/*.app)"

if [[ "$mode" == testflight ]]; then
  mkdir -p "$work/private_keys"
  (umask 077; printf '%s' "$ASC_API_KEY_P8_BASE64" | base64 --decode > "$work/private_keys/AuthKey_$ASC_API_KEY_ID.p8")
  export API_PRIVATE_KEYS_DIR="$work/private_keys"
  quiet 'App Store Connect check' 'Does the app exist in App Store Connect, and does the API key have the role App Manager?' xcrun altool --validate-app "$ipa" --api-key "$ASC_API_KEY_ID" --api-issuer "$ASC_API_ISSUER_ID"
  quiet 'TestFlight upload' 'Has this build number been uploaded before?' xcrun altool --upload-package "$ipa" --api-key "$ASC_API_KEY_ID" --api-issuer "$ASC_API_ISSUER_ID"
  echo 'Sent to App Store Connect. Apple processes the build before TestFlight offers it.'
else
  # Anyone signed in to GitHub can download artifacts of a public repository, and the IPA names the team and the
  # registered devices. So it leaves this machine only as an AES-256 encrypted archive.
  mkdir -p "$out"
  quiet 'IPA encryption' '' 7z a -tzip -mem=AES256 -p"$IOS_IPA_PASSWORD" "$out/LastCrown-$mode.zip" "$ipa"
  echo "Wrote LastCrown-$mode.zip"
fi
