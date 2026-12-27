# Rosetta

Version 1.16.1

Exports the logged-in character's data to the account SavedVariables file
`WTF/Account/<account>/SavedVariables/Rosetta.lua`, under `RosettaDB.characters["<Name>-<Realm>"]`.

## Sections

| Section | Contents | Refreshed on |
| --- | --- | --- |
| `info` | level, XP, rested XP, money, zone, hearth, guild | XP, money, zone, rest events |
| `stats` | primary stats, armor, AP, crit, hit, spell power, resistances | stat and equipment events |
| `equipment` | equipped items with item stats and durability | equipment changes |
| `bags` | every bag slot, with quest links from the shared QuestieDB and live quest log resolver | bag and quest log updates |
| `bank` | bank slots | only while the bank is open |
| `talents` | talent tabs, ranks, unspent points | talent point changes |
| `spells` | spellbook | `SPELLS_CHANGED` |
| `skills` | professions, weapon skills, languages | skill changes |
| `recipes` | known recipes per profession | only while a profession window is open |
| `quests` | quest log with objectives | quest log events |
| `completedQuests` | sorted completed quest IDs | quest turn-in |
| `reputation` | factions and standing | `UPDATE_FACTION` |
| `guide` | current RestedXP guide steps and current step | login and logout |
| `journal` | recent character events, time and XP totals by map cell | gameplay events and position samples |
| `summary` | compact journey export for the Azeroth Atlas | `/rs export`, `/reload`, and logout |
| `maps` | each zone's rectangle on its continent map and its world corners (for the lore atlas) | login |
| `notes` | account-wide notes shared by all characters | edits and slash appends |
| `spikes` | the last 20 spike reports, from every computer, and the Spikes button position | each report |
| `ledger` | money changes by day and category, and the latest 500 changes, while the Ledger feature is on | money changes |
| `features` | account-wide on/off state and options of each optional feature | each change |

Each snapshot section is rebuilt only when one of its events fires, at most once per second (`DEBOUNCE_SECONDS` in `Core.lua`).
A section that fails stores its error in `errors.<section>`; `costMs.<section>` records the last rebuild time.

The journal records this character's activity while you play. It appends position,
travel, quest, level, death, and honorable kill events, retaining up to 200,000
entries. Trimming removes the oldest position samples first and removes older
milestones only when position samples cannot cover the overflow. Running totals
track time, quest XP, estimated kill XP and kills, and
other XP in each 5% map cell. The journal uses no combat log or other players' names.

The [v1 journey summary](SUMMARY.md) packages character details, zones, the route,
cells, subzone labels, and quest, death, and level-up milestones into an `RSJ1.`
copy string. It targets 60 KB for a level-60 character. Above 120 KB, Rosetta
reports the labels and low-activity cells it drops from the export.

With QuestieDB loaded, Rosetta looks up completed quests missing from the journal
in small batches. It caches finisher lookups and marks backfilled turn-ins with
`b` and an empty time. Journal status counts quests whose finisher could not be
located.

## Use

- Data reaches disk only on `/reload`, logout, or exit.
- `/rs` opens and closes the Rosetta window (also under Options > AddOns > Rosetta). `/rosetta` works the same; if something else already uses `/rs`, Rosetta says so at login and keeps only `/rosetta`.
- `/rs snap` rebuilds the snapshot sections and prints per-section cost and errors.
- `/rs export` opens the window with the copy string selected. A key can be bound under Key Bindings > AddOns > Rosetta. Ctrl+C (Cmd+C on a Mac) copies it and closes the window; paste it into the Azeroth Atlas.
- `/rs journal off` and `/rs journal on` pause and resume recording.
- `/rs journal status` (or the Journal tab) shows the journal's event count, cell count, recording state, estimated SavedVariables size, and backfill skip count.
- Open the bank and each profession window once to capture `bank` and `recipes`.
- Read the file as JSON: `python3 tools/sv_to_json.py WTF/Account/<account>/SavedVariables/Rosetta.lua RosettaDB`.

To add a section, call `collector(name, events, collect, onLogout)` in `Collectors.lua`.
Set `onLogout` only for a section with no refresh event: on a real logout most game APIs already return empty values.

## Window

The window has one tab per feature: Overview (journey export, what is recorded, every
command), Bag check, Journal, Notes, Route, Spikes, one for each running plugin that has
something to show, Plugins, and Options. `/rs note`, `/rs route`, `/rs ledger` and so on open their
tab, or close the window when it already shows it. Esc closes the window; the route
tracker and the Notes pop-out stay on the screen until you close them.

The search box covers tabs, plugins (also those turned off), settings, notes and every
item in the ledger. Enter opens the best match.

The window remembers its place, size and last tab. A tab is built when you first open it
and does nothing while it is not in view.

Options (`/rs options`) sets the size of every Rosetta window and its text, per screen
size, because computers can share the saved file. "Match the game's UI scale and text
size" is on at first; off keeps Rosetta's size when those settings change. Sizes at which
the window would not fit the screen are grey.

To add a tab, call `ns.Window.addTab(tab)`, or give a plugin a `tab`. `Window.lua`
documents the fields and `UI.lua` has the widgets. To see the pages without the game, run
`lua5.1 tests/rosetta/window_test.lua FOLDER`; it writes each one as an HTML file.

## Plugins

The Plugins tab (`/rs plugins`) lists the optional features, all off by default, and their
options. A plugin whose required addons are not loaded is greyed out with the reason.
When a change needs a `/reload`, the page says so and shows a Reload UI button.

To add one, create a file in `Features/` that calls `ns.Features.register(def)`
and list it in `Rosetta.toc`. `Features.lua` documents the fields. Add the addons it
requires to `OptionalDeps` so they load first.

### AHDB -> CraftProfit price source

Lets CraftProfit price recipes from AHDB's scans. Turn it on, then pick AHDB as the
price source in CraftProfit's options (or `/cf source ahdb`); CraftProfit's Automatic
setting never picks it. Before turning it off, pick another source there.

Reagent cost and sale price can each use the latest lowest price (default), the latest
median, or the typical lowest price over 30 days. The sale price falls back to the
30-day typical price when the last scan of an item is over 7 days old. Prices come from
your faction's auction house, or the neutral one if you viewed that last.

### Craft Bell

Rings once, flashes the taskbar icon and prints how many crafts finished when a
run of crafting stops: batch done, bags full, out of materials, moved or attacked. It
adds the game's error message if there was one, and also alerts if the logout countdown
starts while you craft. One run gets one alert. Runs under 10 seconds stay silent. It never crafts for you.

`/rs bell test` plays the alert, even while the feature is off. To hear it while
another window is in front, turn on Sound in Background in the game's audio options.

### Shopping plan -> CraftProfit

Paste a list of materials in its tab (`/rs shop`). Send puts them on CraftProfit's
shopping list as one entry, "Plan: <name>", in place of the last plan. Recipes you added
there yourself stay.

```
RSL1 Alchemy to 225
765 56 # Silverleaf
3371 149 vendor # Empty Vial
```

Each line is `itemID count`, with `vendor` for items a merchant sells; CraftProfit marks
those and leaves them out of its auction searches. `#` starts a comment. A list holds up
to 100 items.

Give the full count the plan needs. CraftProfit subtracts what the current character has
in bags, bank and mail, and lowers the rest as you buy. Leave out anything the plan crafts
itself. Paste a new list after crafting, because used-up materials count as missing again.

### Ledger

`/rs ledger` shows where gold comes from and goes, for today, 7 days, 30 days or all time,
and for this character or all:

- **Items**: how many you bought and sold, the total, the average price each and the net.
  Click a title to sort and an item for its history per day. `?` marks a count the game
  did not tell. Amounts from 10 gold on leave out the copper here. A narrow window leaves
  out the two totals, which the history also shows.
- **Categories**: money in, out and net per category.
- **Recent**: the latest 500 changes.

It also records what you craft, with each recipe's reagents. No page shows this yet.

A change counts as Auction house, Vendor, Repairs, Training, Mail, Quests, Loot, Flights
or Trade when the open window, a click or a game event gives the reason, and as Other when
nothing does. Money from auction sale mail counts as Auction house, with the item name.

Sale prices are what the buyer paid. An item's history lists the auction house cut and
the returned deposit apart. The net is all the money, so it also holds deposits returned
for auctions you posted while the ledger was off; the page says how much that is.

Auction mail names an item without its ID. Such an item has a question mark icon and no
item tooltip until Rosetta learns the ID: when you open a profession that makes or uses
it, look at it in the auction house, or list your own auctions. Older entries then get it
too.

- This is cash flow: materials show as a loss until what you make from them sells.
- Mail between your own characters is a Transfer and not part of the total. Each character
  must have logged in once with the ledger on, so Rosetta knows its full name.
- Changes made while the ledger was off are not filed under any category. With All
  chosen, Categories shows their sum below the list.
- An item is recorded only when the money changes, from the click or mail that explains
  the amount. Money that no item explains stays in its category without one.
- `ledger.items` holds each day's count and money per item: auction purchases, sales (with
  gross and cut), deposits and bids, and vendor purchases, sales and buybacks. An outbid
  refund cancels its bid. A won bid becomes a purchase when you collect the item.
- `ledger.crafts`, `made` and `training` hold crafts per recipe, items made and training
  cost per profession. `RosettaDB.ledgerRecipes` holds each recipe's reagents.
- `ledger.errors` holds errors from reading a click. It should stay empty.
- Totals are kept per day, so trimming the list of latest changes does not alter them.
- Like all Rosetta data, the ledger is part of one SavedVariables file. If you play on a
  second computer before the file has synced, one computer's changes are replaced; that
  character's money difference then shows as changed while the ledger was off.

## Route

Paste a route in the Route tab (`/rs route`) to load it for this character. The tracker
then opens in its own window; `/rs route track` shows or hides it. Start with
`RSR1` and an optional title, then add up to 300 steps. Blank lines and lines
starting with `#` are ignored.

```
RSR1 Farholde
2548 60.7 81.5 | Fly to Farholde
> Land beside the flight master and follow the path north.
2548 66.7 81.0 | Talk to Demar Brant | accept 94982
- | Collect the supplies | item 123 2
```

Each step is `mapID x% y% | text` (omit the percent signs) or `- | text` without
a waypoint. Append conditions with `|`. All must hold. Use `accept ID` for a quest
in the log, `done ID` for ready to turn in, `turnin ID` for turned in, or
`item ID [count]` for items in bags (default 1). Turned-in quests satisfy all
three quest checks. Add `| optional` to pass a step once a later step is done.

Add `>` lines below a step for a description of up to 2,000 characters
(`>` alone starts a paragraph), and use `/rs route details` to switch between
showing descriptions for the current step (default) and all steps.

A step with a location and no conditions is done within 25 yards, or once a
later step is done. Use Next for instructions without a location. Click a step
to revisit it. `/rs route next` skips the current step, `/rs route prev`
goes back, and `/rs route clear` removes the route.

Drag the bottom-right grip to resize, click Lock or use
`/rs route lock` to keep the window in place, and adjust background opacity with
Ctrl + mouse wheel or `/rs route opacity N` (0–100), even while locked.

## Bag check

- The Bag check tab (`/rs bag`) lists obsolete quest items first and bankable items second. For
  a quest still in the log, the report names the quest to abandon before deleting
  its items. Deletion advice requires a finished QuestieDB index and checks quest
  completion, grey quests and their follow-ups, and explicit RestedXP abandon
  steps. Live quest log matches can protect items while the index builds.
- `/rs bag keep <item link>` toggles an item on the account-wide keep list.
  `/rs bag keep` lists the items you have marked to keep.
- `/rs bag deposit` moves bankable items from normal bags into the open bank
  while out of combat. Quest items, quest starters, consumables, reagents, keys,
  projectiles, and the hearthstone stay in your bags.

Rosetta reminds you once per capital visit when you carry obsolete quest items,
and repeats the advice at most every ten minutes when four or fewer normal bag
slots are free.

## Spikes

Rosetta reads the client's addon profiler every frame and keeps the last
120 seconds. After a stutter, click the movable **Spikes** button or type
`/rs spikes` to open the Spikes tab with the last 20 seconds:

- the worst frame per addon, its count of frames over 5 ms, and its total time
- hitches, frames at least twice the usual frame time, split into addon time and
  "not addons" (the game itself)
- the longest frame in each second

The 10 s, 20 s, 60 s and 120 s buttons read the same moment over a different
span, and `/rs spikes 60` opens at that span. `/rs spikes button` hides or shows the
button. The last 20 reports are saved to `RosettaDB.spikes.reports`. Rosetta's
own time includes the tracker; the report's last line gives the tracker's peak.
It replaces the standalone Spike Probe addon.

## Notes

`/rs note` opens the Notes tab. Open in own window moves the notes to a window that stays
on the screen. Add text after the command to append a line to the selected note, creating one if needed. With the
editor focused, shift-click an item, spell, recipe, or quest to insert its link
at the cursor. Notes are stored in `RosettaDB.notes` in the account SavedVariables
file, so they follow all characters and sync with that file between computers.
Type `$1g20s5c` (no spaces) for a price or `@today` for the local date. Add the token to a slash append, or follow it with a space, newline, or one of `.` `,` `;` `)` in the editor. Chips are fixed at entry time.
In `RosettaDB.notes`, chips are stored inline as hyperlinks with payloads `addon:Rosetta:money:<copper>` and `addon:Rosetta:date:<YYYY-MM-DD>` using the local date.
