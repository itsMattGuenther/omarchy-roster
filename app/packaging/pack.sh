#!/bin/bash
# Builds both programs and packs them: app/packaging/pack.sh WGPU_LIB_FOLDER OUT_FOLDER
set -e
lib=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2"); root=$(cd "$(dirname "$0")/../.." && pwd)
export BLOOD_CPU=generic
box=$(mktemp -d); trap 'rm -rf "$box"' EXIT; name=omarchy-roster-linux-x86_64; mkdir "$box/$name"
(cd "$root" && blood build --release -o "$box/$name/omarchy-roster")
(cd "$root/app" && blood build --release -o "$box/$name/omarchy-roster-app")
cp "$lib/libwgpu_native.so" "$root/LICENSE" "$root"/app/packaging/{install.sh,omarchy-roster.desktop,omarchy-roster.svg,THIRD-PARTY-NOTICES.md} "$box/$name/"
chmod 755 "$box/$name/install.sh"
tar -C "$box" --owner=0 --group=0 --numeric-owner -czf "$out/$name.tar.gz" "$name"
cp "$box/$name/omarchy-roster" "$out/"
(cd "$out" && sha256sum omarchy-roster "$name.tar.gz" > SHA256SUMS.txt)
