#!/usr/bin/env bash
# Remove veil and go back to stock KWin / kscreenlocker.
#   ./uninstall.sh          everything (asks for sudo)
#   ./uninstall.sh --user   only QML, config and shortcut
set -euo pipefail
ROOT=$(cd "$(dirname "$0")" && pwd)
DATA=${XDG_DATA_HOME:-$HOME/.local/share}

python3 "$ROOT/shortcut/set-shortcut.py" --clear 2>/dev/null || true
rm -f "$DATA/applications/veil-lock.desktop"
kwriteconfig6 --file kscreenlockerrc --group Veil --key LockScreenQml --delete
kwriteconfig6 --file kwinrc --group Veil --key Enabled --delete
rm -rf "$DATA/veil/lockscreen"
echo "user files and config removed"

[ "${1:-}" = "--user" ] && exit 0

if [ -s "$DATA/veil/stock-versions" ]; then
    mapfile -t lines < "$DATA/veil/stock-versions"
    names=(); specs=()
    for l in "${lines[@]}"; do names+=("${l%% *}"); specs+=("${l%% *}=${l#* }"); done
    sudo apt-mark unhold "${names[@]}" >/dev/null
    shopt -s nullglob
    saved=("$DATA"/veil/stock-debs/*.deb)
    if [ ${#saved[@]} -gt 0 ]; then
        sudo apt install -y --allow-downgrades "${saved[@]}"
    else
        sudo apt update
        sudo apt install -y --allow-downgrades "${specs[@]}"
    fi
    rm -rf "$DATA/veil/stock-debs"
    rm -f "$DATA/veil/stock-versions"
    echo "stock packages restored; log out and back in"
else
    echo "no record of stock versions; nothing to restore"
fi
