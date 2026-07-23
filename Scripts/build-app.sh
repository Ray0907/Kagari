#!/bin/zsh

set -euo pipefail

root_project=${0:A:h:h}
configuration_build=${1:-release}

cd "$root_project"
swift build -c "$configuration_build"

path_binary=$(swift build -c "$configuration_build" --show-bin-path)
path_app="$root_project/.build/Kagari.app"
path_contents="$path_app/Contents"
path_iconset="$root_project/.build/AppIcon.iconset"
path_icon_master="$root_project/.build/AppIcon-1024.png"

mkdir -p "$path_contents/MacOS" "$path_contents/Resources"
install -m 755 "$path_binary/Kagari" "$path_contents/MacOS/Kagari"
install -m 644 "$root_project/Resources/Info.plist" "$path_contents/Info.plist"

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

codesign --force --deep --sign - "$path_app"

echo "$path_app"
