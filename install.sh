#!/usr/bin/env bash
# Install veil. Run ./build.sh first.
#   ./install.sh          user files + config + shortcut, then installs the patched .debs (asks for sudo)
#   ./install.sh --user   only the user part (QML, config, shortcut); no sudo
set -euo pipefail
ROOT=$(cd "$(dirname "$0")" && pwd)
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
SHORTCUT=${VEIL_SHORTCUT:-Meta+K}

echo "== lock screen QML -> $DATA/veil/lockscreen"
rm -rf "$DATA/veil/lockscreen"
mkdir -p "$DATA/veil"
cp -r "$ROOT/lockscreen" "$DATA/veil/lockscreen"

echo "== config"
kwriteconfig6 --file kscreenlockerrc --group Veil --key LockScreenQml "$DATA/veil/lockscreen/LockScreen.qml"
kwriteconfig6 --file kwinrc --group Veil --key Enabled true
kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect blur >/dev/null 2>&1 || true

echo "== shortcut $SHORTCUT"
mkdir -p "$DATA/applications"
cp "$ROOT/shortcut/veil-lock.desktop" "$DATA/applications/"
python3 "$ROOT/shortcut/set-shortcut.py" "$SHORTCUT"

[ "${1:-}" = "--user" ] && exit 0

echo "== patched packages"
shopt -s nullglob
debs=()
mkdir -p "$DATA/veil"
: > "$DATA/veil/stock-versions.new"
for deb in "$ROOT"/build/*.deb; do
    name=$(dpkg-deb -f "$deb" Package)
    # only replace packages that are installed now; remember their stock version for uninstall.sh
    if ver=$(dpkg-query -W -f='${db:Status-Status} ${Version}' "$name" 2>/dev/null) && [ "${ver%% *}" = installed ]; then
        debs+=("$deb")
        echo "$name ${ver#* }" >> "$DATA/veil/stock-versions.new"
    fi
done
[ ${#debs[@]} -gt 0 ] || { echo "no built packages in build/: run ./build.sh first" >&2; exit 1; }
# keep the first recorded stock versions if we are reinstalling over veil
if [ -s "$DATA/veil/stock-versions" ] && grep -q veil "$DATA/veil/stock-versions.new"; then
    rm "$DATA/veil/stock-versions.new"
else
    mv "$DATA/veil/stock-versions.new" "$DATA/veil/stock-versions"
fi
# keep the stock .debs so uninstall.sh can restore them offline
mkdir -p "$DATA/veil/stock-debs"
while read -r name ver; do
    ls "$DATA/veil/stock-debs/${name}_"*.deb >/dev/null 2>&1 && continue
    (cd "$DATA/veil/stock-debs" && apt download "$name=$ver" >/dev/null) || echo "warning: could not save stock $name $ver" >&2
done < "$DATA/veil/stock-versions"
printf '  %s\n' "${debs[@]##*/}"
sudo apt install -y --allow-downgrades "${debs[@]}"
sudo apt-mark hold $(for d in "${debs[@]}"; do dpkg-deb -f "$d" Package; done) >/dev/null
echo
echo "Done. Log out and back in so the patched KWin is running, then press $SHORTCUT."
echo "If anything goes wrong while locked: Ctrl+Alt+F3, log in, run: loginctl unlock-session"
