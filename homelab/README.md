# Homelab adapter

This folder is azeroth-atlas's adapter to the homelab stack (github.com/shengjiex98/homelab), which deploys it when a host lists `azeroth-atlas` in `APPS`.

- `tasks/azeroth-atlas-rosetta-summary` publishes the latest Rosetta journey summary for the homepage tile.
- The synced game data lives in `${SRV_DIR}/wow-forever` (`~/srv/wow-forever` on the Pi): `WTF/` from Syncthing and private `notes/`. Tools that read it take that folder as `FOREVER_DATA_DIR`.
- Syncthing serves `Interface/AddOns/Rosetta` and `Interface/AddOns/!FuncProbe` from this checkout, and apply fast-forwards it to `main`.

Claude sessions for this app run on homelab's own remote-control server and work in a worktree of this checkout.
