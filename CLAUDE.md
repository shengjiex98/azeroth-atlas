# Azeroth Atlas and WoW Forever

This repo holds the Azeroth Atlas lore site (`lore/`), the Rosetta and Func Probe addons (`Interface/AddOns/`), tools for World of Warcraft: Forever data (`tools/`), and its Hearth tasks (`hearth/`).

On the Hearth host, `hearth/README.md` names the synced data folder that holds the game's `WTF/`; tools take it as `FOREVER_DATA_DIR`. Before WoW work there, read `notes/CLAUDE.md` in that folder: it is private and covers the machines, sync, accounts, characters, and what earlier sessions learned. Keep reports and other personal output in `notes/`, not in this public repo.

## Goal

Help me with character building and planning: gear, talents, professions, leveling route, bag management. Do this by writing addons, reading SavedVariables and addon data, and reading guide content.

## WoW Forever

World of Warcraft: Forever (flavor `wowf`) launched in November 2026. It runs Classic Era content (levels, zones, quests, talent trees) on a modern Retail-style client.

- TOC interface version: `## Interface: 16001`. Installed addons detect Forever by `16000 <= interface < 17000`; `WOW_PROJECT_ID` equals Retail's.
- APIs are Retail-style namespaces: `C_Container`, `C_Item`, `C_SkillInfo` (replaces `GetSkillLineInfo`), `C_SpecializationInfo.GetTalentInfo({specializationIndex=, talentIndex=})` for Era-style talent tabs.
- Some values can be "secret" (`issecretvalue`); `UnitAura` may fail. Wrap fragile calls in `pcall`.
- `C_AddOns.EnableAddOn`/`DisableAddOn` silently ignore a character name. Pass `UnitGUID("player")` to switch an addon for the current character; `nil` switches every character. `ReloadUI()` works from a click, not from a timer.
- Reference implementations for Forever quirks: `Interface/AddOns/Questie/Modules/QuestieCompat.lua`, `Interface/AddOns/SpellActivationOverlay/components/util.lua`. Other addons' code (Questie, RXPGuides) exists only on the game computers.

## Game data

- Account SavedVariables: `WTF/Account/<account>/SavedVariables/`. Per character: `WTF/Account/<account>/91/<Name>-<Realm>/SavedVariables/`.
- SavedVariables are written only on `/reload`, logout, or exit.
- `/reload` picks up every addon change on Forever, new addon folders included; no client restart is needed.
- Edit SavedVariables only while WoW is closed on every game computer. WoW rewrites them on exit, which overwrites the edit and can leave a `*.sync-conflict-*` file.
- `tools/sv_to_json.py` converts a SavedVariables file to JSON for reading.
- `tools/journey_summary.py ROSETTA_LUA CHARACTER` prints a character's journey `summary` for a character key or name prefix (e.g. `Lancet`); `--latest` picks the most recent export. Paste it into the atlas, or run `/rosetta export` in game.
- Rosetta keys characters by `UnitName-NormalizedRealm`; Syndicator uses `Name Realm-RP`.
- Purchased RestedXP guides are stored compressed in the account `RXPGuides.lua`; read them through Rosetta's `guide` section instead.
- RestedXP current guide and step: `RXPCData.currentGuideName` / `currentStep` in the per-character `RXPGuides.lua`.
- Other data sources: Syndicator (`SYNDICATOR_DATA`, all characters' bags/bank/equipment), Questie (`QuestieConfigCharacter`), WhatsTraining.

## Addons

- Rosetta exports character data for AI tools and the atlas; see its README. It was called CharSnapshot until 2026-11-20.
- Func Probe times chosen addons' functions and saves slow frames to `FuncProbeDB`; see its README. `tools/probe_run.py` runs a test and prints the result. `--plan FAMILIES.json` bisects addon families in about log2(n) one-click steps and restores them afterwards.
- Syncthing serves both addon folders from the Pi's main checkout, so whatever that checkout holds reaches the game computers. After a merge, deploy with `git pull --ff-only` there (Hearth's apply also fast-forwards it). Never switch branches or commit in the main checkout; work in a worktree.
