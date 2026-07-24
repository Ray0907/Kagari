#!/bin/zsh

set -euo pipefail

root_project=${0:A:h:h}
path_plist="$root_project/Resources/Info.plist"
version_app=${1:-${KAGARI_VERSION:-}}
configuration_build=${KAGARI_BUILD_CONFIGURATION:-release}
identity_signing=${KAGARI_CODE_SIGN_IDENTITY:--}
path_output=${KAGARI_OUTPUT_DIR:-"$root_project/dist"}
profile_notary=${KAGARI_NOTARY_PROFILE:-}
path_notary_key=${KAGARI_NOTARY_KEY:-}
id_notary_key=${KAGARI_NOTARY_KEY_ID:-}
id_notary_issuer=${KAGARI_NOTARY_ISSUER_ID:-}

if [[ -z "$version_app" ]]; then
	version_app=$(/usr/libexec/PlistBuddy -c \
		"Print :CFBundleShortVersionString" "$path_plist")
fi

if [[ ! "$version_app" =~ '^[0-9]+(\.[0-9]+){1,2}$' ]]; then
	echo "Version must contain two or three numeric components." >&2
	exit 1
fi

if [[ -n "$profile_notary" &&
	( -n "$path_notary_key" || -n "$id_notary_key" || -n "$id_notary_issuer" ) ]]; then
	echo "Use either KAGARI_NOTARY_PROFILE or App Store Connect API key settings." >&2
	exit 1
fi

if [[ ( -z "$path_notary_key" && -n "$id_notary_key" ) ||
	( -n "$path_notary_key" && -z "$id_notary_key" ) ]]; then
	echo "KAGARI_NOTARY_KEY and KAGARI_NOTARY_KEY_ID must be provided together." >&2
	exit 1
fi

export KAGARI_VERSION="$version_app"
if [[ -z ${KAGARI_ARCHITECTURES:-} ]]; then
	export KAGARI_ARCHITECTURES="arm64 x86_64"
fi

"$root_project/Scripts/build-app.sh" "$configuration_build"

path_app="$root_project/.build/Kagari.app"
name_dmg="Kagari-$version_app.dmg"
path_dmg="$path_output/$name_dmg"
path_staging=$(mktemp -d "$root_project/.build/Kagari-dmg.XXXXXX")

cleanup() {
	rm -rf "$path_staging"
}
trap cleanup EXIT

mkdir -p "$path_output" "$path_staging/volume"
ditto "$path_app" "$path_staging/volume/Kagari.app"
ln -s /Applications "$path_staging/volume/Applications"

hdiutil create \
	-volname "Kagari $version_app" \
	-srcfolder "$path_staging/volume" \
	-fs HFS+ \
	-format UDZO \
	-ov \
	"$path_dmg"

if [[ "$identity_signing" != "-" ]]; then
	codesign --force --timestamp --sign "$identity_signing" "$path_dmg"
	codesign --verify --strict --verbose=2 "$path_dmg"
fi

arguments_notary=()
if [[ -n "$profile_notary" ]]; then
	arguments_notary+=(--keychain-profile "$profile_notary")
elif [[ -n "$path_notary_key" ]]; then
	arguments_notary+=(--key "$path_notary_key" --key-id "$id_notary_key")
	if [[ -n "$id_notary_issuer" ]]; then
		arguments_notary+=(--issuer "$id_notary_issuer")
	fi
fi

if (( ${#arguments_notary[@]} > 0 )); then
	if [[ "$identity_signing" == "-" ]]; then
		echo "Notarization requires KAGARI_CODE_SIGN_IDENTITY." >&2
		exit 1
	fi

	xcrun notarytool submit "$path_dmg" "${arguments_notary[@]}" --wait
	xcrun stapler staple "$path_dmg"
	xcrun stapler validate "$path_dmg"
	codesign --verify --strict --verbose=2 "$path_dmg"
fi

echo "$path_dmg"
