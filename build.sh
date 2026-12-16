#!/usr/bin/env bash
# Build patched kwin + kscreenlocker .debs for the Ubuntu versions currently installed.
# Usage: ./build.sh            (downloads sources, applies patches, clean build into build/)
#        ./build.sh --quick    (rebuild in the existing build/ trees: only changed files recompile;
#                               re-applies nothing, so edit the sources under build/ directly)
#        ./build.sh --deps     (only print the apt command for missing build dependencies)
#        VEIL_LTO=1 ./build.sh (keep Ubuntu's link-time optimization; much slower final link)
set -euo pipefail
ROOT=$(cd "$(dirname "$0")" && pwd)
SRC=$ROOT/src
BUILD=$ROOT/build
SUFFIX=+veil1
mkdir -p "$SRC" "$BUILD"

# Faster builds: no LTO (the slow final link), no debug info, no -dbgsym packages, no tests.
export DEB_BUILD_OPTIONS="nocheck noddebs parallel=$(nproc)"
[ "${VEIL_LTO:-0}" = 1 ] || export DEB_BUILD_MAINT_OPTIONS="optimize=-lto"
export DEB_CFLAGS_MAINT_APPEND="-g0" DEB_CXXFLAGS_MAINT_APPEND="-g0"

# package name, installed binary package used to detect the version, patch dir
PKGS=("kwin kwin-wayland kwin-patch" "kscreenlocker libkscreenlocker6 kscreenlocker-patch")

fetch() { # src-package version
    local pkg=$1 ver=$2 upstream=${2#*:}
    local dsc="${pkg}_${upstream}.dsc"
    [ -f "$SRC/$dsc" ] || curl -sSfL -o "$SRC/$dsc" "https://launchpad.net/ubuntu/+archive/primary/+sourcefiles/$pkg/$ver/$dsc"
    # files listed in the .dsc, verified against its SHA-256 sums
    sed -n '/^Checksums-Sha256:/,/^[A-Z]/p' "$SRC/$dsc" | awk 'NF==3{print $1, $3}' | while read -r sum f; do
        [ -f "$SRC/$f" ] || curl -sSfL -o "$SRC/$f" "https://launchpad.net/ubuntu/+archive/primary/+sourcefiles/$pkg/$ver/$f"
        echo "$sum  $SRC/$f" | sha256sum -c --quiet - || { echo "checksum mismatch: $f" >&2; exit 1; }
    done
    echo "$SRC/$dsc"
}

for entry in "${PKGS[@]}"; do
    read -r pkg binpkg patchdir <<<"$entry"
    ver=$(dpkg-query -W -f='${source:Version}' "$binpkg")
    dsc=$(fetch "$pkg" "$ver")
    dir=$BUILD/$pkg-${ver#*:}
    if [ "${1:-}" = "--quick" ]; then
        [ -d "$dir" ] || { echo "no previous build of $pkg in $dir: run ./build.sh first" >&2; exit 1; }
        (cd "$dir" && dpkg-buildpackage -b -uc -us -nc -j"$(nproc)") || true
        continue
    fi
    rm -rf "$dir"
    (cd "$BUILD" && dpkg-source -x "$dsc" "$dir" >/dev/null)
    if [ "${1:-}" = "--deps" ]; then
        if (cd "$dir" && dpkg-checkbuilddeps >/dev/null 2>&1); then
            echo "# $pkg: all build dependencies installed"
        else
            echo "sudo apt build-dep -y $dir"
        fi
        continue
    fi
    for p in "$ROOT/$patchdir"/*.patch; do
        echo "applying $(basename "$p") to $pkg $ver"
        patch -d "$dir" -p1 --no-backup-if-mismatch < "$p"
    done
    (cd "$dir" &&
        DEBFULLNAME=veil DEBEMAIL=veil@localhost dch --newversion "$ver$SUFFIX" --distribution UNRELEASED \
            "veil: live blurred lock screen (see https://github.com/ahmed-wahaibi/veil)" 2>/dev/null ||
        { tmp=$(mktemp); printf '%s (%s) UNRELEASED; urgency=medium\n\n  * veil: live blurred lock screen\n\n -- veil <veil@localhost>  %s\n\n' \
            "$pkg" "$ver$SUFFIX" "$(date -R)" > "$tmp"; cat debian/changelog >> "$tmp"; mv "$tmp" debian/changelog; })
    # dpkg-genchanges fails at the very end for binary-only builds without a .dsc; the .debs are already built
    (cd "$dir" && dpkg-buildpackage -b -uc -us -j"$(nproc)") || ls "$BUILD"/*"${ver#*:}$SUFFIX"*.deb >/dev/null
done
[ "${1:-}" = "--deps" ] || { echo; echo "Built packages:"; ls -1 "$BUILD"/*.deb; }
