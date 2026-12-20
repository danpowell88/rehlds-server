#!/bin/sh
# Install/update HLDS (Steam app 90, anonymous) for $GAME, overlay ReHLDS + Metamod-R + bots, then run it.
set -eu
S=/data/server; A=/opt/addons
mkdir -p /data/home "$S" /data/steamcmd
[ -x /data/steamcmd/steamcmd.sh ] || cp -a /opt/steamcmd/. /data/steamcmd/
case "$GAME" in valve|cstrike|czero|dod|tfc) ;; *) echo "GAME must be valve, cstrike, czero, dod or tfc"; exit 1;; esac
V=""; [ "$VALIDATE" = "1" ] && V=validate
# A new mod on an existing install is only fetched by a validate pass.
[ -d "$S/$GAME/maps" ] || V=validate
MODCFG=""; [ "$GAME" != "valve" ] && MODCFG="+app_set_config 90 mod $GAME"
if [ "$UPDATE" = "1" ] || [ ! -d "$S/$GAME/maps" ]; then
  # App 90 often needs more than one pass before it reports success.
  ok=0
  for i in 1 2 3; do
    # shellcheck disable=SC2086
    if /data/steamcmd/steamcmd.sh +force_install_dir "$S" +login anonymous $MODCFG +app_update 90 $V +quit; then
      [ -d "$S/$GAME/maps" ] && { ok=1; break; }
    fi
    echo "steamcmd pass $i did not finish; retrying"
  done
  [ $ok = 1 ] || { [ -d "$S/$GAME/maps" ] && echo "steamcmd update failed; starting the installed version"; } || exit 1
fi
# ReHLDS engine (re-applied after every steamcmd run, which restores Valve's binaries).
cp -a "$A/engine/." "$S/"
G="$S/$GAME"
# czero/dod/tfc: ReHLDS engine only (CZ has its own built-in bots; no maintained bots for DoD/TFC).
if [ "$GAME" = "valve" ] || [ "$GAME" = "cstrike" ]; then
mkdir -p "$G/addons/metamod"
cp -a "$A/common/addons/metamod/metamod_i386.so" "$G/addons/metamod/"
[ -f "$G/addons/metamod/config.ini" ] || cp "$A/common/addons/metamod/config.ini" "$G/addons/metamod/"
sed -i 's#^gamedll_linux .*#gamedll_linux "addons/metamod/metamod_i386.so"#' "$G/liblist.gam"
PL=""
if [ "$GAME" = "valve" ]; then
  [ "$BUGFIXEDHL" = "1" ] && cp -a "$A/valve/dlls/hl.so" "$G/dlls/hl.so" && cp -a "$A/valve/delta.lst" "$G/delta.lst"
  # jk_botti: refresh binaries, keep your edited cfg/names.
  mkdir -p "$G/addons/jk_botti"; cp -a "$A/valve/addons/jk_botti/dlls" "$G/addons/jk_botti/"
  for f in "$A"/valve/addons/jk_botti/*; do b=$(basename "$f"); [ -e "$G/addons/jk_botti/$b" ] || cp -a "$f" "$G/addons/jk_botti/"; done
  PL="linux addons/jk_botti/dlls/jk_botti_mm.so"
else
  [ "$REGAMEDLL" = "1" ] && cp -a "$A/cstrike/dlls/cs.so" "$G/dlls/cs.so" && cp -a "$A/cstrike/delta.lst" "$G/delta.lst" && \
    { [ -f "$G/game_init.cfg" ] || cp "$A/cstrike/game_init.cfg" "$G/"; }
  mkdir -p "$G/addons/yapb"; cp -a "$A/cstrike/addons/yapb/bin" "$G/addons/yapb/"
  for f in "$A"/cstrike/addons/yapb/*; do b=$(basename "$f"); [ -e "$G/addons/yapb/$b" ] || cp -a "$f" "$G/addons/yapb/"; done
  PL="linux addons/yapb/bin/yapb.so"
fi
if [ "$BOTS" = "1" ]; then echo "$PL" > "$G/addons/metamod/plugins.ini"; else : > "$G/addons/metamod/plugins.ini"; fi
fi
# The engine's Steam API looks for steamclient.so in ~/.steam/sdk32 - use SteamCMD's copy.
mkdir -p /data/home/.steam/sdk32
ln -sf /data/steamcmd/linux32/steamclient.so /data/home/.steam/sdk32/steamclient.so
if [ -z "$MAP" ]; then case "$GAME" in cstrike) MAP=de_dust2;; czero) MAP=de_dust2_cz;; dod) MAP=dod_anzio;; tfc) MAP=2fort;; *) MAP=crossfire;; esac; fi
cd "$S"
export LD_LIBRARY_PATH="$S:${LD_LIBRARY_PATH:-}"
# Settings: $GAME/server.cfg (yours; app_update without validate leaves it alone).
# shellcheck disable=SC2086  # EXTRA_ARGS is word-split on purpose
exec ./hlds_linux -game "$GAME" -port "$PORT" +sv_lan "$SV_LAN" +maxplayers "$MAXPLAYERS" +map "$MAP" $EXTRA_ARGS
