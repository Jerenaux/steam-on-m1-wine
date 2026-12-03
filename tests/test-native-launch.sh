#!/usr/bin/env bash
set -euo pipefail
repo_root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/prefix/drive_c/windows" "$scratch/prefix/drive_c/Program Files (x86)/Steam"
touch "$scratch/prefix/drive_c/Program Files (x86)/Steam/Steam.exe"
cat >"$scratch/wineserver" <<'SH'
#!/bin/bash
case "$1" in
    -k) exit "${STOP_STATUS:-1}" ;;
    -w) exit "${WAIT_STATUS:-0}" ;;
esac
SH
cat >"$scratch/wine" <<'SH'
#!/bin/bash
printf '%s\n' "$WINEPREFIX" "$WINEDLLOVERRIDES" "$@" >"$CAPTURE"
SH
chmod +x "$scratch/wine" "$scratch/wineserver"
export WINE_BIN="$scratch/wine" WINESERVER_BIN="$scratch/wineserver"
export WINEPREFIX="$scratch/prefix" STEAM_LAUNCH_LOG="$scratch/steam.log" CAPTURE="$scratch/args"
for STOP_STATUS in 0 1; do
    export STOP_STATUS
    WINE_VIRTUAL_DESKTOP=1280x800 bash "$repo_root/scripts/launch-steam-native.sh" --foreground
    grep -Fxq '/desktop=steam-on-m1-wine,1280x800' "$CAPTURE"
    grep -Fxq 'C:\Program Files (x86)\Steam\Steam.exe' "$CAPTURE"
    grep -Fxq -- '-cef-single-process' "$CAPTURE"
    grep -Fxq 'gameoverlayrenderer,gameoverlayrenderer64=d' "$CAPTURE"
done
WINE_VIRTUAL_DESKTOP='' bash "$repo_root/scripts/launch-steam-native.sh" --foreground
if grep -Fq explorer.exe "$CAPTURE"; then
    echo 'Virtual desktop opt-out was ignored' >&2
    exit 1
fi
export STOP_STATUS=2
if bash "$repo_root/scripts/launch-steam-native.sh" --foreground; then
    echo 'Ignored a wineserver stop failure' >&2
    exit 1
fi
export STOP_STATUS=1 WAIT_STATUS=1
if bash "$repo_root/scripts/launch-steam-native.sh" --foreground; then
    echo 'Ignored a wineserver wait failure' >&2
    exit 1
fi
INSTALL_APP_DIR="$scratch/apps" STEAM_LAUNCH_SCRIPT="$repo_root/scripts/launch-steam-native.sh" \
    bash "$repo_root/scripts/09-install-macos-app.sh"
grep -Fq "exec \"$repo_root/scripts/launch-steam-native.sh\" --foreground" \
    "$scratch/apps/Steam on M1 Wine.app/Contents/MacOS/launcher"
echo 'Native Steam launch checks passed'
