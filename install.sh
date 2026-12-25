#!/bin/sh
set -eu
cd "$(dirname "$0")"
RELEASE=v1.0.0

target=$(command -v herdr) || { echo "Install Herdr 0.9.5 first: https://herdr.dev" >&2; exit 1; }
[ "$("$target" --version)" = "herdr 0.9.5" ] || { echo "This is for Herdr 0.9.5, you have $("$target" --version)" >&2; exit 1; }
new="$target.new"
bar="$HOME/.config/herdr/machine-bar.sh"
trap 'rm -f "$new" "$bar.new"' EXIT

if [ -n "${1:-}" ]; then
  cp "$1" "$new"
else
  case "$(uname -sm)" in
    "Darwin arm64") name=herdr-macos-aarch64 ;;
    "Darwin x86_64") name=herdr-macos-x86_64 ;;
    "Linux x86_64") name=herdr-linux-x86_64 ;;
    "Linux aarch64") name=herdr-linux-aarch64 ;;
    *) echo "No download for $(uname -sm): use ./build.sh" >&2; exit 1 ;;
  esac
  wanted=$(awk -v name="$name" '$2 == name { print $1 }' SHA256SUMS)
  curl -fsSL "https://github.com/Wisammad/herdr-machine-colours/releases/download/$RELEASE/$name" -o "$new"
  if command -v sha256sum >/dev/null; then sum=$(sha256sum "$new"); else sum=$(shasum -a 256 "$new"); fi
  [ "${sum%% *}" = "$wanted" ] || { echo "The download does not match its checksum, nothing was changed" >&2; exit 1; }
fi
chmod 755 "$new"
[ "$("$new" --version)" = "herdr 0.9.5" ] || { echo "The new herdr does not run here, nothing was changed" >&2; exit 1; }

mkdir -p "$HOME/.config/herdr"
cp bar.sh "$bar.new"
mv "$bar.new" "$bar"
[ -e "$target.original" ] || cp -pP "$target" "$target.original"
mv "$new" "$target"
echo "Installed. Close the Herdr window (prefix, then q) and run herdr again."
echo "To go back: mv '$target.original' '$target'"
