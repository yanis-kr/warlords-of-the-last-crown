# Extra Small Raven Crown art follow-up

Agent 1 asset handoff to Agent 3. Coordination is tracked in #567 and #541.
The game scenes, save data, engine rules, and rendering code remain with Agent 3.
The owner retains the Milestone A approval gate.

## Integration contract

All paths below are relative to `res://assets/raven_crown/`. Use the engine's
visibility, explored, spent, guarded, selection and ownership values for live
tints and overlays. All files use the same sampling and scaling as the first
two Raven Crown packs.

### Legacy Orc portraits

| Orc troop ID | 160 × 160 opaque PNG under `portraits/` |
| --- | --- |
| `spearmen` | `troop-orc-spearmen.png` |
| `archers` | `troop-orc-archers.png` |
| `cavalry` | `troop-orc-cavalry.png` |
| `giant_eagles` | `troop-orc-fliers.png` |
| `heavy_shooters` | `troop-orc-heavy-shooters.png` |
| `dragons` | `troop-orc-dragons.png` |

For legacy saves only, use troop origin (including mixed origins) from TroopRoster. Hero classes have
192 × 192 opaque portraits: Warlord uses the existing `hero-orc-commander.png`,
Warden uses `hero-orc-warden.png`, and Ranger uses `hero-orc-ranger.png`.
For legacy saves, the existing
`mounted/orc-commander-east.png` covers the Orc map role for all three classes.

### Map objects

Use centered 128 × 128 transparent PNGs from `objects/`. These cover the
renderer categories in TerrainBoard and the named recruitment sites in the
scenario definitions. The Extra Small campaign uses the two available monster
recruitment sites and four improvement sites shown below. The current scouted
landmark record omits the recruitment site name. Resolve the observed site
identity through the presentation contract so remembered markers use only
scouted information.

| Existing data or presentation role | Art path under `objects/` |
| --- | --- |
| Recruitment, Eagle Roost | `eagle_nest.png` |
| Improvement `defense_bonus` (Fountain of Endurance) | `fountain.png` |
| Improvement `scouting` (Ranger's Lodge) | `lodge.png` |
| Improvement `experience` (Library) | `library.png` |
| Improvement picture `shrine` (Raven Shrine, not on Extra Small) | `shrine.png` |
| Gold pile (not on Extra Small), drawn in code by `tools/raven_crown/build_gold_pile.py` | `gold_pile.png` |
| Ancient Tome, drawn in code by `tools/raven_crown/build_ancient_tome.py` | `ancient_tome.png` |
| Improvement `leadership` (Warrior's Academy) | `academy.png` |
| Recruitment, Eagle Nest | `eagle_nest.png` |
| Recruitment, Dragon Lair | `dragon_lair.png` |
| Recruitment, Mercenary Camp | `mercenary_camp.png` |
| Recruitment, Forest Encampment | `forest_encampment.png` |
| Legacy recruitment, Wyvern Roost | `wyvern_roost.png` |
| Treasure Chest, any reward tier | `treasure_chest.png` |
| Visible dropped artifact bag | `artifact_bag.png` |
| Standard artifact reward | `artifact_standard.png` |
| Ultimate artifact reward | `artifact_ultimate.png` |
| Map Fragment Site | `fragment_obelisk.png` |
| Guard badge or hostile neutral patrol | `neutral_guard.png` |
| Unhostile neutral encounter or offer | `neutral_encounter.png` |
| Known Ancient Forge | `forge.png` |
| Revealed burial location | `buried_relic.png` |
| Visible fallen hero memorial | `fallen_hero.png` |
| Neutral army, by its highest-ranking troop (#613) | `res://assets/raven_crown/neutrals/*.png`, cut from the original troop atlas |

Keep the directional route, movement, target and battle overlays, the burial
location outline, fallen hero faction tint, and existing army and settlement
markers as separate rendering
functions. They convey changing game state. Settlements and mounted representatives
use the existing Raven Crown contract. Terrain and bridge art are covered by
the previous map pack.

### Artifact inventory and screen audit

`artifacts/<artifact_id>.png` provides a 128 × 128 opaque square illustration
for every key in Artifacts.ITEMS. Equipment versus backpack state, item name,
bonuses, tier and actions continue to come from the engine.

| Existing screen | Asset gap and available art |
| --- | --- |
| Hero Details | Match the approved portrait-led hero reference with supplied class and faction faces, faction troop squares, and individual equipped/backpack object art. `RealmUi` draws the frame and the empty places (#837). |
| City Details | The existing CityScene uses a legacy castle illustration behind live hotspots. `plates/city-human.png` and `plates/city-orc.png` are reusable city art for its illustrated scene area. Hotspots and building levels are live. City thumbnails remain in the first pack. |
| Battle | BattleStage has troop tiles and draw-time visual cues. `plates/battle-field.png` can fill its backdrop, with actual troop art supplied by origin. HUD text, target indicators and troop movements stay live. |
| Kingdom Report | Use the pages and plates of `RealmUi` (#837) and `plates/report-seal.png` as a report header illustration. Status and numerical changes are live. |
| Journal | Use the same `RealmUi` page and the reusable `plates/journal-spread.png` header illustration. Entries, hero names, dates and outcomes remain live. |

The approved reference set contains dedicated map, hero, city and theme images.
Battle, report and journal use its shared material and lighting direction.

## Validation and provenance

Run the standalone Godot preview at 390 × 844 from the repository root.

    godot --path . --resolution 390x844 res://tools/raven_crown/showcase.tscn

Use the Objects, Artifacts and Plates categories alongside Settlements and
Portraits. The contact sheets use the live board's 24-cell overview, eight-cell
focus and 5.5-cell close formulas on a 375-point board. The object gallery
includes reduced marker sizes and the faction preview pairs identical slot
sizes. These are standalone visual checks.

- [Settlements at three gameplay scales](evidence/raven-crown-extra-small/settlements-phone.png)
- [Human and Orc portrait comparison](evidence/raven-crown-extra-small/factions-phone.png)
- [Objects, artifacts and screen art](evidence/raven-crown-extra-small/gallery-phone.png)
- [Original generation and transforms](evidence/raven-crown-extra-small/provenance.csv)

The two gate PNGs retain a 384 × 384 footprint, unchanged alpha and unchanged
outer road pixels. Porch and gatehouse colors now give their openings more
separation from the surrounding wall.

The manifest and provenance index record the original generated sources and
hashes. The source archive and its JSON production inventory are in the
persistent Agent 1 handover. To rebuild, run
`tools/raven_crown/build_extra_small.py` with that inventory, generated source
directory and original archive, then run the two commands below.

    python tools/raven_crown/validate_pack.py --settlements --imports
    python tools/raven_crown/extra_small_preview.py
## Rival Human Kingdoms integration

Use the shared Human art for each faction in fresh campaigns. The legacy Orc
assets remain available for restored saves. The original illustrations include
blue painted cloth and small blue flags. Place a distinct live faction-colored
banner or badge beside each settlement and mounted hero, using the owner faction
color, so both kingdoms remain identifiable. Ownership changes must update the
overlay. The static blue details are part of the illustration.

| Engine key | Resource path | Size and anchor |
| --- | --- | --- |
| `spearmen` | `portraits/troop-spearmen.png` | 160 × 160, centered |
| `archers` | `portraits/troop-archers.png` | 160 × 160, centered |
| `cavalry` | `portraits/troop-cavalry.png` | 160 × 160, centered |
| `giant_eagles` | `portraits/troop-fliers.png` | 160 × 160, centered |
| `heavy_shooters` | `portraits/troop-heavy-shooters.png` | 160 × 160, centered |
| `dragons` | `portraits/troop-dragons.png` | 160 × 160, centered |
| Dragon Lair | `objects/dragon_lair.png` | 128 × 128, centered, transparent |

Paths are relative to `res://assets/raven_crown/`. These paths are the exact
`path` keys in the root `manifest.json`. For cities use
`settlements/human-castle-{north,east,south,west}.png`,
`settlements/town-{north,east,south,west}.png` and
`settlements/village-{north,east,south,west}.png`, each 384 × 384 with
top-left anchor [0,0] and the gate offset recorded in the manifest. Map heroes
use `mounted/warlord-east.png`, `mounted/warden-east.png`, and
`mounted/ranger-east.png`, each 128 × 128 centered, mirrored for westward
movement. Hero portraits use `portraits/hero-human-{warlord,warden,ranger}.png`,
192 × 192 centered. Marker state and the color overlay remain live.
