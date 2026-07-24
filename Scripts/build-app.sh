#!/bin/zsh

set -euo pipefail

root_project=${0:A:h:h}
configuration_build=${1:-release}
identity_signing=${KAGARI_CODE_SIGN_IDENTITY:--}
version_app=${KAGARI_VERSION:-}
number_build=${KAGARI_BUILD_NUMBER:-}
names_architecture=${KAGARI_ARCHITECTURES:-}

if [[ -n "$version_app" && ! "$version_app" =~ '^[0-9]+(\.[0-9]+){1,2}$' ]]; then
	echo "KAGARI_VERSION must contain two or three numeric components." >&2
	exit 1
fi

if [[ -n "$number_build" && ! "$number_build" =~ '^[0-9]+(\.[0-9]+){0,2}$' ]]; then
	echo "KAGARI_BUILD_NUMBER must contain one to three numeric components." >&2
	exit 1
fi

if ! command -v magick >/dev/null 2>&1; then
	echo "ImageMagick is required. Install it with: brew install imagemagick" >&2
	exit 1
fi

arguments_architecture=()
for name_architecture in ${(z)names_architecture}; do
	arguments_architecture+=(--arch "$name_architecture")
done

cd "$root_project"
swift build -c "$configuration_build" "${arguments_architecture[@]}"

path_binary=$(swift build -c "$configuration_build" \
	"${arguments_architecture[@]}" --show-bin-path)
path_app="$root_project/.build/Kagari.app"
path_contents="$path_app/Contents"
path_iconset="$root_project/.build/AppIcon.iconset"
path_icon_master="$root_project/.build/AppIcon-1024.png"

rm -rf "$path_app" "$path_iconset"
mkdir -p "$path_contents/MacOS" "$path_contents/Resources"
install -m 755 "$path_binary/Kagari" "$path_contents/MacOS/Kagari"
install -m 644 "$root_project/Resources/Info.plist" "$path_contents/Info.plist"

if [[ -n "$version_app" ]]; then
	/usr/libexec/PlistBuddy -c \
		"Set :CFBundleShortVersionString $version_app" "$path_contents/Info.plist"
fi

if [[ -n "$number_build" ]]; then
	/usr/libexec/PlistBuddy -c \
		"Set :CFBundleVersion $number_build" "$path_contents/Info.plist"
fi

mkdir -p "$path_iconset"
magick -background none "$root_project/Resources/AppIcon.svg" \
	-resize 1024x1024 "$path_icon_master"
for size_icon in 16 32 128 256 512; do
	magick "$path_icon_master" \
		-resize "${size_icon}x${size_icon}" \
		"$path_iconset/icon_${size_icon}x${size_icon}.png"
	size_retina=$((size_icon * 2))
	magick "$path_icon_master" \
		-resize "${size_retina}x${size_retina}" \
		"$path_iconset/icon_${size_icon}x${size_icon}@2x.png"
done
iconutil -c icns "$path_iconset" -o "$path_contents/Resources/AppIcon.icns"

if [[ "$identity_signing" == "-" ]]; then
	codesign --force --sign - "$path_app"
else
	codesign --force --options runtime --timestamp \
		--sign "$identity_signing" "$path_app"
fi

codesign --verify --deep --strict --verbose=2 "$path_app"

echo "$path_app"
