#!/usr/bin/env bash
# Install the optional native Linux FSR 4 kit into this checkout, without root.
set -euo pipefail
[[ $(uname -sm) == 'Linux x86_64' ]] || { echo 'Requires Linux x86-64' >&2; exit 1; }
cd "$(dirname "$0")/../.."
kits="$PWD/hd/kits"
mkdir -p "$kits"
work=$(mktemp -d "$kits/.fsr4.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
src="$work/src"
build="$work/build"
stage="$work/kit"
mkdir "$stage"
rev=e1d5a415ed78dd5db7c6d00258d06acccb424307
git init -q "$src"
git -C "$src" fetch --depth=1 https://github.com/DuIslingr/ffx-vk-linux.git "$rev"
git -C "$src" checkout -q --detach "$rev"
cmake -S "$src" -B "$build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_BUILD_RPATH_USE_ORIGIN=ON
cmake --build "$build" --target ffxquery --parallel "${JOBS:-4}"
cp "$build"/{libffx_vk_linux.so,ffxquery} "$stage/"
cp "$src/LICENSE" "$stage/bridge-license.txt"

# Same SDK tag and Git blob IDs as crates/kits. The bridge only needs upscaling.
fetch() {
    local file="$stage/${1##*/}"
    curl -fsSL --retry 3 "https://raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/v2.4.0/Kits/FidelityFX/$1" -o "$file"
    [[ $(git hash-object "$file") == "$2" ]] || { echo "Unexpected SDK content for $1" >&2; exit 1; }
}
fetch signedbin/amd_fidelityfx_loader_vk.dll fb9877780927cd41ee0a25d5cd9314da118ddd27
fetch signedbin/amd_fidelityfx_upscaler_vk.dll 9e2fade37c51fc2fd6323218bf3d736969e9dd2a
fetch docs/license.md aef7adddbcf121c1f7f1248fe97de0f7f7a3d719

# Only replace kit files after all downloads and the build have succeeded.
mkdir -p "$kits/fsr4"
mv -f "$stage"/* "$kits/fsr4/"
echo 'Installed. To test the selected GPU and reject FSR 3 fallback, run'
echo 'hd/kits/fsr4/ffxquery hd/kits/fsr4 --require-fsr4 --dispatch'
