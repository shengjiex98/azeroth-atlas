# Azeroth Atlas

The Azeroth Atlas is a map-first lore companion for World of Warcraft. Explore
continents, zones, and their stories, then overlay your character's journey from
WoW: Forever. [Open the Azeroth Atlas](https://shengjiex98.github.io/azeroth-atlas/).

## Load your journey

1. Copy the `Rosetta` folder from this repository into your WoW: Forever client's
   `Interface/AddOns/` folder. The installed addon should be at
   `Interface/AddOns/Rosetta/`.
2. Play with Rosetta enabled. When you want to see your journey, run
   `/rs export` in game and press Ctrl+C (Cmd+C on a Mac) to copy the full `RSJ1.` summary.
3. Open the atlas, choose **Your journey**, paste the summary, and select **Load**.
   If a journey is already loaded, choose **Load another summary** in the journey
   card. You can also open
   `https://shengjiex98.github.io/azeroth-atlas/atlas/#/ek?j=<string>` with the
   full summary in place of `<string>`.

The atlas builds the journey and stores the summary in your browser. Use the
character picker to switch journeys or **Remove** to delete the selected summary.

Open **Menu → Guide stories** for the RestedXP Forever Alliance Dungeon Guide
from Riverglades through level 60. The stories follow the guide's section
order and include follow-up quests. An imported Alliance journey shows the
chapter you reached and keeps unplayed ones behind **Read ahead**.

## Rosetta commands

| Command | What it does |
| --- | --- |
| `/rs` or `/rosetta` | Opens the Rosetta window: a tab per feature, plugins, and a search. |
| `/rs options` | Opens the options, such as the size of the windows and their text. |
| `/rs snap` | Rebuilds the character snapshot and prints timing and errors. |
| `/rs export` | Opens the window with the journey summary selected for copying (or bind a key under Key Bindings > AddOns > Rosetta); Ctrl+C (Cmd+C on a Mac) copies it and closes the window. |
| `/rs journal off` or `/rs journal on` | Pauses or resumes journey recording. |
| `/rs journal` | Opens the Journal tab, which shows the journal status. |

For details on SavedVariables, backfill, and snapshot sections, see the
[Rosetta README](Interface/AddOns/Rosetta/README.md).

## Develop locally

Open `lore/index.html` in a browser. The site has no build step. From the
repository root, run these checks with Node.js, Lua 5.1, and Python 3 installed.

```sh
set -e
for file in tests/atlas/*_test.mjs; do node "$file"; done
for file in lore/atlas/*.js lore/atlas/data/*.js; do node --check "$file"; done
for file in tests/rosetta/*_test.lua; do lua5.1 "$file"; done
luac5.1 -p Interface/AddOns/Rosetta/*.lua
python3 -m unittest discover -s tests/atlas -p '*_test.py'
```

Regenerate the map geometry from the bundled data with Python 3.

```sh
python3 tools/atlas_geo.py > lore/atlas/data/geo.js
```

To retrace the zone outlines, run `uv run tools/atlas_shapes.py` before
regenerating the geometry.

## Quest chain candidates

Run the offline ranking with Python 3.11+ and Lua 5.1.

```sh
python3 tools/atlas_chains.py --json tools/.cache/candidates.json
python3 tools/atlas_chains.py --journey /path/to/Rosetta.lua --character Lancet
```

The first run downloads QuestieDB v1.1.6 Forever and its matching emulator into
`tools/.cache/`. Later runs use that cache. The table goes to stdout. For a
saved `RSJ1.` summary, pass its file to `--journey`. Summaries contain completed
quests and, starting with Rosetta 1.6.0, the active quest log. Touched chains sort
first. Any completed variant finishes its step, and progress counts finished
steps out of all steps in the chain.

Repeatable and periodic quests are excluded. Links stay within the same class
mask and profession. Class and profession candidates are labeled in the table.
A prerequisite list of three or more alternatives becomes an entry note in JSON.
Starter-zone prerequisites for Camping also become entry notes, so Camping
variants leave the starter chains separate.

The score gives three points per step, one per UiMap (up to ten), and three
per continent beyond the first. Elite, rare-elite and boss objective NPCs earn
one, two and three points respectively (up to ten combined). It counts distinct
kill targets and counts item droppers only when there are at most three and
their spawns belong to the representative cluster. Steps with an instance
objective earn two points, and raid-flagged steps earn one (up to ten combined).
Ties use the first quest ID.

Picks in `tools/data/chain_picks.json` can use a single `firstQuest` or a
`parts` list containing the first quests of candidate chains and standalone
quest IDs. A story that follows selected quests uses `questIds` and a
`faction`. QuestieDB orders linked steps, and independent parts retain their
story order. The table's Pick column shows which stories use quests from each
candidate.
Regenerate the atlas data from those picks with the same cached QuestieDB release.

```sh
python3 tools/atlas_chains.py --site lore/atlas/data/chains.js
```

Only representative points contribute maps, continents and instance locations.
Points use Forever UiMaps and integer coordinates from 0 to 1000. The tool
chooses the map with the most spawns, then the centroid of the largest cluster
formed by spawns within five percentage points of each other. An instance
entrance can stand in for an unmappable interior marker and is labeled in JSON.
The JSON also includes party-accept flags, reward item IDs, prerequisite
alternatives and optional breadcrumbs. QuestieDB supplies no reward item
quality or group-size field.

## Atlas place pins

`tools/data/place_anchors.json` records the QuestieDB Forever NPCs, objects,
and entrances that locate places on their zone UiMaps. Regenerate their
one-decimal map coordinates in `world.js` with the same QuestieDB cache and
Lua 5.1 setup as the chain tool. The generator updates only the listed places.

```sh
python3 tools/atlas_places.py
```

## Repository layout

- `lore/` contains the static site, map images, illustrations, and
  [design notes](lore/DESIGN.md).
- `Interface/AddOns/Rosetta/` contains the addon and the canonical
  [journey summary format](Interface/AddOns/Rosetta/SUMMARY.md).
- `tests/` contains the Node.js atlas tests and Lua addon tests.
- `tools/` contains map data, geometry scripts, and SavedVariables utilities.

## License

The project's code and documentation use the [MIT License](LICENSE). World of
Warcraft maps, icons, and artwork in `lore/maps/` and `lore/img/` belong to
Blizzard Entertainment and are excluded from the MIT license. Quest chain data
in `lore/atlas/data/chains.js` is derived from [QuestieDB](https://github.com/Questie/QuestieDB)
and is also excluded from the MIT license. This is an unofficial fan project.
