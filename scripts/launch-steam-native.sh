#!/usr/bin/env bash
# MetalSharp includes its own graphics and CEF fixes; do not install the legacy wrapper.
: "${WINE_APP:=$HOME/Applications/MetalSharp-Wine.app}"
: "${WINE_BIN:=$WINE_APP/Contents/MacOS/wine}"
: "${WINESERVER_BIN:=$WINE_APP/Contents/MacOS/wineserver}"
: "${WINEPREFIX:=$HOME/.wine-steam-metalsharp}"
source "$(dirname "$0")/lib/common.sh"
require_wine_installed
require_prefix_initialised

STEAM_EXE="$WINEPREFIX/drive_c/Program Files (x86)/Steam/Steam.exe"
[[ -f "$STEAM_EXE" ]] || die "Steam.exe not found in $WINEPREFIX"

"$WINESERVER_BIN" -k || [[ $? == 1 ]] || die "Could not stop the Steam Wine prefix"
"$WINESERVER_BIN" -w || die "Could not wait for the Steam Wine prefix to stop"

# Keep the overlay disabled as in the Rosetta launcher; the runtime supplies graphics DLLs.
export WINEDLLOVERRIDES="gameoverlayrenderer,gameoverlayrenderer64=d"
command=("$WINE_BIN")
if [[ -n "${WINE_VIRTUAL_DESKTOP-1440x900}" ]]; then
    command+=(explorer.exe "/desktop=steam-on-m1-wine,${WINE_VIRTUAL_DESKTOP-1440x900}")
fi
command+=("C:\\Program Files (x86)\\Steam\\Steam.exe" -no-cef-sandbox -cef-single-process)
cd "$(dirname "$STEAM_EXE")"
LOG_FILE="${STEAM_LAUNCH_LOG:-/tmp/steam-on-m1-wine-native.log}"
log_info "Native Wine: $WINE_BIN; prefix: $WINEPREFIX; log: $LOG_FILE"
if [[ "${1:-}" == --detach ]]; then
    nohup /usr/bin/script -q /dev/null "${command[@]}" >"$LOG_FILE" 2>&1 &
    disown
else
    exec /usr/bin/script -q /dev/null "${command[@]}" >"$LOG_FILE" 2>&1
fi
