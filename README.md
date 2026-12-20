# rehlds-server

Half-Life Deathmatch / Counter-Strike 1.6 dedicated server on [ReHLDS](https://github.com/rehlds/ReHLDS), built by GitHub Actions to `ghcr.io/danpowell88/rehlds-server:latest`.

- SteamCMD installs Valve's free server (app 90, anonymous) into `/data/server` at start; no Valve content is in the image.
- After every update the image overlays: ReHLDS 3.15 engine (+ its `libsteam_api.so`), Metamod-R 1.3, and
  - `GAME=valve`: BugfixedHL-Rebased 1.13.2 `hl.so` (`BUGFIXEDHL=0` to skip) + jk_botti 1.62 bots
  - `GAME=cstrike`: ReGameDLL_CS 5.30 (`REGAMEDLL=0` to skip) + YaPB 4.4 bots
- `BOTS=0` disables the bot plugin. Your `server.cfg`, `jk_botti.cfg` and `yapb.cfg` are never overwritten.
- Steam clients (protocol 48) join normally; `SV_LAN=0` lists the server on the Steam master.

| Env | Default | |
|---|---|---|
| GAME | valve | `valve`, `cstrike`, `czero`, `dod` or `tfc` (the last three get the ReHLDS engine only; CZ uses its built-in bots) |
| PORT | 27015 | UDP |
| MAP | crossfire / de_dust2 | first map |
| MAXPLAYERS | 16 | |
| UPDATE / VALIDATE | 1 / 0 | steamcmd at start; validate reverts edited stock files |
| EXTRA_ARGS | | appended to the hlds_linux command line |

Run as any non-root uid with `/data` writable, e.g. `--user 99:100 --read-only --tmpfs /tmp`.
