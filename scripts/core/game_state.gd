extends RefCounted

const Footprints = preload("res://scripts/core/footprints.gd")
const Scenario = preload("res://scripts/core/extra_small_scenario.gd")
const SmallScenario = preload("res://scripts/core/small_scenario.gd")
const SeededSmallScenario = preload("res://scripts/core/seeded_small_scenario.gd")
const StandardScenario = preload("res://scripts/core/standard_scenario.gd")
const LargeScenario = preload("res://scripts/core/large_scenario.gd")
const ClassicScenario = preload("res://scripts/core/classic_scenario.gd")
const MAP_GENERATOR_VERSION := 8
const EXTRA_SMALL := "extra_small"
const SMALL := "small"
const SEEDED_SMALL := "seeded_small"
const STANDARD := "standard"
const LARGE := "large"
const CLASSIC := "classic"
const WIDE_MAPS: Array[String] = [SEEDED_SMALL, STANDARD, LARGE, CLASSIC]  # with gold piles, grass lanes and raised lairs
const TutorialScenario = preload("res://scripts/core/tutorial_scenario.gd")
const TUTORIAL := "tutorial"
const SCENARIOS := {
    EXTRA_SMALL: Scenario, SMALL: SmallScenario, SEEDED_SMALL: SeededSmallScenario,
    STANDARD: StandardScenario, LARGE: LargeScenario, CLASSIC: ClassicScenario, TUTORIAL: TutorialScenario,
}
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const Guardians = preload("res://scripts/core/guardians.gd")
const Watch = preload("res://scripts/core/scout_towers.gd")
const GoldPiles = preload("res://scripts/core/gold_piles.gd")
const Treasures = preload("res://scripts/core/treasures.gd")
const LairMountains = preload("res://scripts/core/lair_mountains.gd")
const OpenLanes = preload("res://scripts/core/open_lanes.gd")
const MovementPlan = preload("res://scripts/core/movement_plan.gd")
const Movement = preload("res://scripts/core/movement.gd")
const HeroLanes = preload("res://scripts/core/hero_lanes.gd")
const ActionQueue = preload("res://scripts/core/action_queue.gd")
const CombatPrediction = preload("res://scripts/core/combat_prediction.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Production = preload("res://scripts/core/production.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Tavern = preload("res://scripts/core/tavern.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const TileAccess = Movement.TileAccess

enum Visibility { UNEXPLORED, EXPLORED, VISIBLE }
enum Landmark { OTHER, FRAGMENT, IMPROVEMENT, ARTIFACT, CHEST, RECRUITMENT, GOLD, TOME }  # saved as numbers: add at the end
enum ChestReward { GOLD, EXPERIENCE }
enum CampaignOutcome { ONGOING, STEEL, CROWN, STEEL_AND_CROWN, DRAW }
const AiDifficulty = FactionSetup.AiDifficulty

const ARMY_HERO_LIMIT := 3
const ReportProjection = preload("res://scripts/core/report_projection.gd")
const Rumors = preload("res://scripts/core/rumors.gd")
const REPORT_HISTORY_LIMIT := 32
const REPORT_HISTORY_BYTES := 128 * 1024
const FRAGMENT_XP := 100
const CROWN_RELIC_XP := 300
const FIRST_CAPTURE_XP := 200
const RECAPTURE_XP := 25
# Mixed lobbies use the strongest configured rival for the shared frontier.
const FRONTIER_REINFORCEMENTS := {
    AiDifficulty.NORMAL: {"spearmen": 8, "archers": 4},
    AiDifficulty.HARD: {"spearmen": 20, "archers": 8},
}
## The head start of Hard rivals. New Campaign shows it where the level is chosen (owner, 2027-01-01, #961).
const HARD_OPENING_GOLD_BONUS := 1500
const HARD_OPENING_SPEARMEN := 12
const HARD_OPENING_GUARD := {"spearmen": 24, "archers": 36, "cavalry": 10}  # in the capital, which has room for them
const HARD_SETTLEMENT_INCOME_PERCENT := 25
const HARD_WIDE_INCOME_PERCENT := 75  # every map but Extra Small, whose balance was measured with 25 (#730)
const NO_TILE := Vector2i(-1, -1)
const CITY_SIGHT := 3  # squares a city with troops in it sees beyond its walls (#922)
const SNAPSHOT_FIELDS := [
    "scenario_id", "map_size", "terrain", "locations", "factions", "hamlets", "player", "ai_difficulties", "day", "battle_count",
    "campaign_outcome", "winner", "_scenario_relics", "burial_tile", "buried_relic_recovered", "artifact_bags",
    "fallen_heroes", "excavation_result", "match_seed", "_first_player", "_visible", "_explored",
    "_selected_armies", "_next_army_id", "_next_hero_id",
]
enum ExcavationResult { NONE, EMPTY, INTERRUPTED, RECOVERED }

var scenario_id := EXTRA_SMALL
var _scenario = Scenario
var map_size := Scenario.MAP_SIZE
var _wall_access := {}
var footprint_cells: Dictionary:
    set(cells):
        footprint_cells = cells
        _wall_access.clear()
        _wall_access[Movement.TOWER_APPROACH] = Watch.approaches(_towers)
        _wall_access[Movement.GATE_FACING] = Footprints.orientations(cells)
        for cell in cells:
            if cells[cell] != cell:
                _wall_access[cell] = TileAccess.WALL
var terrain: Dictionary
var locations: Dictionary
var factions: Dictionary
var hamlets: Dictionary
var player: int
var ai_difficulties: Dictionary = {}
# The two-seat campaign menu selects at most one computer opponent.
var computer_faction: int:
    get:
        return ai_difficulties.keys().front() if ai_difficulties.size() == 1 else 0
    set(faction_id):
        ai_difficulties.clear()
        if faction_id != 0:
            ai_difficulties[faction_id] = AiDifficulty.NORMAL
var day: int
var _daily_receipt := {}
var _towers := {}
var _sightings := {}
var _falls := {}
## Player -> the public totals of every kingdom when that player last ended a turn (#899).
var _known_kingdoms := {}
## Extra Small: the kingdoms forging the Crown -> the day they began (#789).
var _forging := {}
var _report_history: Dictionary = {}
var _next_report_id := 1
## Campaign Journal counters per faction (TAD 26.3). A save without them is "untracked" and shows no totals.
var _campaign_stats: Dictionary = {}
## Tells two campaigns on the same map apart in the Hall of Fame (#803). No rule uses it; 0 in older saves.
var campaign_id := 0
var last_interceptions: Array[Dictionary] = []
var battle_count: int
var campaign_outcome := CampaignOutcome.ONGOING
var winner := 0
var _scenario_relics: Array
var burial_tile: Vector2i
var buried_relic_recovered: bool
var artifact_bags: Dictionary
var fallen_heroes: Dictionary
var excavation_result := ExcavationResult.NONE
var match_seed: int
var generator_version := MAP_GENERATOR_VERSION
var actions := ActionQueue.new()
var _first_player: int
var _visible: Dictionary
var _explored: Dictionary
var _selected_armies: Dictionary
var _targeted_attacks: Dictionary = {}
var _neutral_approaches: Dictionary = {}
var _next_army_id: int
var _predictions := {}  # derived from the state on demand; never saved
var _next_hero_id: int
var _gold_found := {}  # for the screen, right after the move; never saved
var _site_gains := []  # what places on the way gave to heroes, told like _gold_found

func _init(first_player: int = 1, initial_seed: int = 1, initial_scenario := EXTRA_SMALL) -> void:
    match_seed = initial_seed
    reset(first_player, initial_scenario)

func snapshot() -> Dictionary:
    var data := {}
    for field: String in SNAPSHOT_FIELDS:
        data[field] = get(field)
    data.generator_version = generator_version
    data.action_navigation = actions.snapshot()
    data.targeted_attacks = _targeted_attacks
    data.neutral_approaches = _neutral_approaches
    data.towers = _towers
    data.sightings = _sightings
    data.falls = _falls
    data.known_kingdoms = _known_kingdoms
    data.forging = _forging
    data.report_history = _report_history
    data.next_report_id = _next_report_id
    data.campaign_stats = _campaign_stats
    data.campaign_id = campaign_id
    return data.duplicate(true)

## Check before migrations or roster normalization can erase incompatible identities.
## Reports, taverns and fallen heroes can contain nested copies. Ignore free text and names.
static func contains_orcs(value: Variant, in_origins := false) -> bool:
    if value is Array:
        for item: Variant in value:
            if contains_orcs(item, in_origins):
                return true
    elif value is Dictionary:
        for key: Variant in value:
            var child: Variant = value[key]
            var origins := in_origins
            # Dot assignment can introduce StringName keys, including on tavern offers.
            if key is String or key is StringName:
                var field := String(key)
                if in_origins and field.to_lower() == "orc":
                    return true
                origins = in_origins or field == "origins" or field.ends_with("_origins")
                if field in ["civilization", "portrait_variant", "origin"] and (child is String or child is StringName) \
                        and String(child).to_lower() == "orc":
                    return true
            if (child is Dictionary or child is Array) and contains_orcs(child, origins):
                return true
    return false

func restore_snapshot(data: Dictionary, migrate_army_numbers := true, migrate_footprints := false) -> bool:
    if contains_orcs(data):
        return false
    data = data.duplicate(true)
    var version: Variant = data.get("generator_version", 0)
    if not version is int or version < 0:
        return false
    var history: Variant = data.get("report_history", {})
    var next_report_id: Variant = data.get("next_report_id", 1)
    if not history is Dictionary or not next_report_id is int or next_report_id < 1:
        return false
    for field: String in SNAPSHOT_FIELDS:
        if not data.has(field) or typeof(data[field]) != typeof(get(field)):
            return false
    Scenario.update_saved_locations(data.locations, data.factions, data.scenario_id == EXTRA_SMALL)
    FactionSetup.update_saved_capital_names(data.factions)
    # Validate structure before accessing it; assign missing legacy identities in
    # persistent ID order without disturbing existing identities or the caller.
    var army_ids := {}
    var hero_ids := {}
    for faction_id: Variant in data.factions:
        var faction: Variant = data.factions[faction_id]
        if not faction is Dictionary or not faction.get("armies") is Dictionary:
            return false
        var armies: Dictionary = faction.armies
        var ids: Array = armies.keys()
        for army_id: Variant in ids:
            if not army_id is int or army_id <= 0 or army_id >= data._next_army_id or army_ids.has(army_id) or not armies[army_id] is Dictionary or not armies[army_id].get("heroes") is Array:
                return false
            army_ids[army_id] = true
            for hero: Variant in armies[army_id].heroes:
                if not hero is Dictionary or not hero.get("id") is int or hero.id <= 0 or hero.id >= data._next_hero_id or hero_ids.has(hero.id) or not hero.get("hp") is int or hero.hp <= 0:
                    return false
                hero_ids[hero.id] = true
        ids.sort()
        var used_numbers := {}
        for army_id: int in ids:
            var army: Dictionary = armies[army_id]
            if army.heroes.size() < 1 or army.heroes.size() > ARMY_HERO_LIMIT:
                return false
            var revision: Variant = army.get("composition_revision", 0)
            if not revision is int or revision < 0 or not HeroLanes.valid(army):
                return false
            if army.has("combined_number"):
                var n: Variant = army.combined_number
                if army.heroes.size() < 2 or not n is int or n < 1 or used_numbers.has(n):
                    return false
                used_numbers[n] = true
        var candidate := 1
        for army_id: int in ids:
            var army: Dictionary = armies[army_id]
            if army.heroes.size() >= 2 and not army.has("combined_number"):
                if not migrate_army_numbers:
                    return false
                while used_numbers.has(candidate):
                    candidate += 1
                army.combined_number = candidate
                used_numbers[candidate] = true
    # Fallen and pending heroes also reserve their IDs across save/load.
    for hero_id: Variant in data.fallen_heroes:
        var marker: Variant = data.fallen_heroes[hero_id]
        if not hero_id is int or hero_id <= 0 or hero_id >= data._next_hero_id or hero_ids.has(hero_id) or not marker is Dictionary or not marker.get("hero") is Dictionary or marker.hero.get("id") != hero_id:
            return false
        hero_ids[hero_id] = true
    var saved_settlements: Array = data.hamlets.values()
    for faction: Variant in data.factions.values():
        if not faction.get("capital") is Dictionary:
            return false
        saved_settlements.append(faction.capital)
    for settlement: Variant in saved_settlements:
        if not settlement is Dictionary or not settlement.get("pending_recruits", []) is Array:
            return false
        for job: Variant in settlement.get("pending_recruits", []):
            if not job is Dictionary or not job.get("hero") is Dictionary:
                return false
            var hero_id: Variant = job.hero.get("id")
            if not hero_id is int or hero_id <= 0 or hero_id >= data._next_hero_id or hero_ids.has(hero_id):
                return false
            hero_ids[hero_id] = true
    var rules = SCENARIOS.get(data.scenario_id)
    if rules == null or data.map_size != rules.MAP_SIZE or data._scenario_relics != rules.crown_relics() \
            or data.day < 1 or data.battle_count < 0 \
            or data.excavation_result not in ExcavationResult.values():
        return false
    if data.campaign_outcome not in CampaignOutcome.values() \
            or (data.winner != 0 and not data.factions.has(data.winner)) \
            or (data.campaign_outcome in [CampaignOutcome.ONGOING, CampaignOutcome.DRAW]) != (data.winner == 0):
        return false
    if data.factions.size() != rules.FACTION_COUNT or not data.factions.has(data.player) \
            or not data.factions.has(data._first_player):
        return false
    if not _valid_falls(data) or not _valid_forging(data) or not Watch.valid(data) \
            or not Rumors.valid(data):
        return false
    for audience: Variant in history:
        if not audience is int or not data.factions.has(audience) or not history[audience] is Array \
                or history[audience].size() > REPORT_HISTORY_LIMIT \
                or var_to_bytes(history[audience]).size() > REPORT_HISTORY_BYTES:
            return false
        var previous_id := 0
        for entry: Variant in history[audience]:
            if not entry is Dictionary or entry.get("kind") not in ["daily", "battle"] \
                    or entry.size() != 3 or not entry.get("payload") is Dictionary \
                    or not entry.get("id") is int or entry.id <= previous_id or entry.id >= next_report_id:
                return false
            previous_id = entry.id
            if entry.payload == {"unavailable": true}:
                continue
            if entry.kind == "daily" and not ReportProjection.valid_daily(entry.payload, audience, data.day):
                return false
            if entry.kind == "battle" and not ReportProjection.valid_battle(entry.payload, audience):
                return false
            if entry.kind == "battle" and (not data.factions.has(entry.payload.attacker_faction) \
                    or (entry.payload.defender_faction != 0 and not data.factions.has(entry.payload.defender_faction)) \
                    or entry.payload.day > data.day or not data.terrain.has(entry.payload.tile)):
                return false
    for seat: Variant in data.ai_difficulties:
        var difficulty: Variant = data.ai_difficulties[seat]
        if not seat is int or not data.factions.has(seat) or seat <= 0 \
                or not difficulty is int or difficulty not in AiDifficulty.values():
            return false
    if not Movement.is_ground_passable(data.terrain, data.burial_tile) or data.locations.has(data.burial_tile):
        return false
    var used_colors := {}
    for faction_id in range(1, rules.FACTION_COUNT + 1):
        if not data.factions.has(faction_id) or not data._selected_armies.has(faction_id) \
                or not data._visible.has(faction_id) or not data._explored.has(faction_id):
            return false
        var faction: Variant = data.factions[faction_id]
        if not faction is Dictionary or faction.get("civilization") not in FactionSetup.CIVILIZATIONS:
            return false
        var color: Variant = faction.get("color", FactionSetup.COLORS.keys()[faction_id - 1])
        if not color is String or not FactionSetup.COLORS.has(color) or used_colors.has(color):
            return false
        used_colors[color] = true
    var intents: Variant = data.get("targeted_attacks", {})
    if not _valid_targeted_attacks(intents, data.factions):
        return false
    if not _valid_neutral_approaches(data.get("neutral_approaches", {}), data.factions):
        return false
    var cells := Footprints.build(data, data.scenario_id, data.map_size, false, migrate_footprints)
    if cells.is_empty() or not Guardians.valid(data, cells, false) \
            or not Footprints.valid_positions(data, cells) or not Footprints.connected(data.terrain, cells):
        return false
    footprint_cells = cells
    _record_gate_orientation(data.factions, data.hamlets)
    actions.reset()
    last_interceptions = []
    _daily_receipt = {}
    _report_history = history.duplicate(true)
    _next_report_id = next_report_id
    var stats: Variant = data.get("campaign_stats", {})
    _campaign_stats = stats.duplicate(true) if stats is Dictionary else {}
    var id: Variant = data.get("campaign_id", 0)
    campaign_id = maxi(0, id) if id is int else 0
    var restored := data.duplicate(true)
    generator_version = version
    actions.restore(restored.get("action_navigation", {}))
    _targeted_attacks = restored.get("targeted_attacks", {})
    _neutral_approaches = restored.get("neutral_approaches", {})
    for field: String in SNAPSHOT_FIELDS:
        set(field, restored[field])
    _scenario = rules
    _towers = restored.get("towers", {})
    _wall_access[Movement.TOWER_APPROACH] = Watch.approaches(_towers)
    _sightings = restored.get("sightings", {})
    _falls = restored.get("falls", {})
    _known_kingdoms = restored.get("known_kingdoms", {})
    _forging = restored.get("forging", {})
    _record_falls(0, true)
    if scenario_id == EXTRA_SMALL:
        _name_founders()  # saves from before the founders had names
    _offer_due_levels()
    _evaluate_xs_crown()
    return true

## Saves from before levels needed less experience (#892): whoever has enough by now may choose at once.
func _offer_due_levels() -> void:
    var heroes := []
    for faction: Dictionary in factions.values():
        for army: Dictionary in faction.armies.values():
            heroes.append_array(army.heroes)
    for marker: Dictionary in fallen_heroes.values():
        heroes.append(marker.hero)
    for hero: Dictionary in heroes:
        Heroes.offer_due_level(hero, match_seed)

## Saves from before heroes led their own troops: settle the shares once, so they no longer depend on leadership.
func settle_hero_troops() -> void:
    for faction: Dictionary in factions.values():
        for army: Dictionary in faction.armies.values():
            if not army.has("hero_troops"):
                HeroLanes.store(army, HeroLanes.of(army))

func first_player() -> int:
    return _first_player

func faction_color(faction_id: int) -> Color:
    var color: String = factions[faction_id].get("color", FactionSetup.COLORS.keys()[faction_id - 1])
    return FactionSetup.COLORS[color]

## The kingdom's color name, such as "Orange"; "" for anyone who is not a kingdom.
func faction_color_name(faction_id: int) -> String:
    if not factions.has(faction_id):
        return ""
    return factions[faction_id].get("color", FactionSetup.COLORS.keys()[faction_id - 1])

func faction_label(faction_id: int) -> String:
    if faction_id == 0:
        return ""
    var faction: Dictionary = factions[faction_id]
    return "%s Kingdom" % faction.get("color", FactionSetup.COLORS.keys()[faction_id - 1])

func _capital_name(faction_id: int) -> String:
    return "%s Capital" % factions[faction_id].get("color", FactionSetup.COLORS.keys()[faction_id - 1])

func is_computer_turn() -> bool:
    return campaign_outcome == CampaignOutcome.ONGOING and ai_difficulties.has(player)

func ai_difficulty(faction_id: int) -> int:
    return ai_difficulties.get(faction_id, AiDifficulty.NORMAL)

func _can_act(acting_player: int) -> bool:
    return acting_player == player and campaign_outcome == CampaignOutcome.ONGOING

func victory_progress(faction_id: int) -> Dictionary:
    var relics := {}
    for army: Dictionary in factions[faction_id].armies.values():
        for hero: Dictionary in army.heroes:
            for relic: String in carried_crown_relics(hero):
                relics[relic] = true
    var rivals := 0
    for other: int in factions:
        if other != faction_id and _faction_survives(other):
            rivals += 1
    return {"relics": relics.size(), "total_relics": _scenario_relics.size(), "rivals": rivals}

func carried_crown_relics(hero: Dictionary) -> Array:
    var equipped: Dictionary = hero.get("equipment", {})
    var carried: Array = equipped.values() + hero.get("backpack", [])
    return _scenario_relics.filter(func(relic: String) -> bool: return carried.has(relic))

func _faction_survives(faction_id: int) -> bool:
    if active_hero_count(faction_id) > 0:
        return true
    for settlement in settlements():
        if settlement.owner == faction_id:
            return true
    return false

func crown_holders(actor: int) -> Dictionary:
    var holders := {}
    for relic: String in _scenario_relics:
        holders[relic] = ""
    for army: Dictionary in factions[actor].armies.values():
        for hero: Dictionary in army.heroes:
            for relic: String in carried_crown_relics(hero):
                holders[relic] = hero.get("name", "Hero")
    return holders

## Extra Small has no forge to walk to: whoever holds every relic can forge the Crown anywhere. It takes a day: begun on a
## kingdom's own turn, it is done when its next turn begins, so every other kingdom has a full turn to take a relic, which
## stops it (#789). A computer kingdom begins as soon as it can; a player decides (#693).
func _evaluate_xs_crown() -> void:
    if campaign_outcome != CampaignOutcome.ONGOING:
        return
    for actor: int in _forging.keys():
        if not holds_xs_crown(actor):
            _forging.erase(actor)
    if is_computer_turn() and can_forge_xs_crown(player):
        _forging[player] = day

func is_forging(actor: int) -> bool:
    return _forging.has(actor)

## What `viewer` is told about the other kingdoms that are forging the Crown: who, and which hero holds which relics where.
func crown_forgers(viewer: int) -> Array:
    var found := []
    for actor: int in _forging:
        if actor == viewer or campaign_outcome != CampaignOutcome.ONGOING:
            continue
        var bearers := []
        for army: Dictionary in factions[actor].armies.values():
            for hero: Dictionary in army.heroes:
                var relics := carried_crown_relics(hero)
                if not relics.is_empty():
                    bearers.append({"name": hero.get("name", "Hero"), "tile": army.tile, "relics": relics})
        found.append({"faction": actor, "bearers": bearers})
    return found

static func _valid_forging(data: Dictionary) -> bool:
    var forging: Variant = data.get("forging", {})
    if not forging is Dictionary or (data.scenario_id != EXTRA_SMALL and not forging.is_empty()):
        return false
    return forging.keys().all(func(actor: Variant) -> bool: return actor is int and data.factions.has(actor) \
        and forging[actor] is int and forging[actor] >= 1 and forging[actor] <= data.day)

func holds_xs_crown(actor: int) -> bool:
    return scenario_id == EXTRA_SMALL and not _scenario_relics.is_empty() \
        and victory_progress(actor).relics == _scenario_relics.size()

func can_forge_xs_crown(acting_player: int) -> bool:
    return _can_act(acting_player) and not is_forging(acting_player) and holds_xs_crown(acting_player)

## Begins the forging. The Crown is won when this kingdom's next turn begins.
func forge_xs_crown(acting_player: int) -> bool:
    if not can_forge_xs_crown(acting_player):
        return false
    _forging[acting_player] = day
    return true

func kingdom_status(viewer: int, awaiting_handoff: bool) -> Array:
    var rows := []
    if awaiting_handoff or not factions.has(viewer):
        return rows
    for seat in range(1, factions.size() + 1):
        var cities := 0
        for city in settlements():
            if city.owner == seat:
                cities += 1
        var heroes := active_hero_count(seat)
        var artifacts := 0
        for army: Dictionary in factions[seat].armies.values():
            for hero: Dictionary in army.heroes:
                artifacts += (hero.get("equipment", {}).values() + hero.get("backpack", [])).filter(func(item: String) -> bool: return not item.is_empty()).size()
        rows.append({"faction": seat, "name": faction_label(seat),
            "color": factions[seat].get("color", FactionSetup.COLORS.keys()[seat - 1]),
            "cities": cities, "heroes": heroes, "artifacts": artifacts,
            "crown_relics": victory_progress(seat).relics, "obelisks": fragment_count(seat), "eliminated": cities + heroes == 0,
            "fallen_day": _falls.get(seat, {}).get("day", 0)})
    return rows

func eliminations(viewer: int, awaiting_handoff: bool, pending_only := false) -> Array:
    var events := []
    if awaiting_handoff or not factions.has(viewer):
        return events
    for seat: int in _falls:
        var event: Dictionary = _falls[seat]
        if event.day > 0 and (not pending_only or viewer not in event.seen):
            events.append({"faction": seat, "day": event.day, "victor": event.victor})
    return events

## What changed in the other kingdoms since `viewer` ended their last turn. Ask when their turn begins: later answers
## include what the viewer did themselves.
func rumors(viewer: int, awaiting_handoff: bool) -> Array:
    if awaiting_handoff or viewer != player or not _known_kingdoms.has(viewer):
        return []
    return Rumors.changes(viewer, _known_kingdoms[viewer], kingdom_status(viewer, false))

func acknowledge_elimination(viewer: int, faction: int) -> void:
    if factions.has(viewer) and _falls.has(faction) and viewer not in _falls[faction].seen:
        _falls[faction].seen.append(viewer)

func _record_falls(defender: int, historical := false) -> void:
    for seat: int in factions:
        if _falls.has(seat) or _faction_survives(seat):
            continue
        var victor := defender if seat == player else player if seat == defender else 0
        if victor and not _faction_survives(victor):
            victor = 0
        _falls[seat] = {"day": 0 if historical else day, "victor": victor, "seen": []}
        for tile: Vector2i in _towers:
            if _towers[tile].owner == seat:
                _clear_watch(tile)

static func _valid_falls(data: Dictionary) -> bool:
    if not data.get("falls", {}) is Dictionary:
        return false
    for seat: Variant in data.get("falls", {}):
        var event: Variant = data.falls[seat]
        if not seat is int or not data.factions.has(seat) or not event is Dictionary or event.size() != 3 \
                or not event.get("day") is int or event.day < 0 or event.day > data.day \
                or not event.get("victor") is int or event.victor == seat \
                or (event.victor != 0 and not data.factions.has(event.victor)) or not event.get("seen") is Array:
            return false
        var unique := {}
        for viewer: Variant in event.seen:
            if not viewer is int or not data.factions.has(viewer) or unique.has(viewer):
                return false
            unique[viewer] = true
    return true

func _evaluate_victory(defender := 0) -> void:
    _record_falls(defender)
    _evaluate_xs_crown()
    if campaign_outcome != CampaignOutcome.ONGOING:
        return
    var living: Array[int] = []
    for faction_id: int in factions:
        if _faction_survives(faction_id):
            living.append(faction_id)
    if living.is_empty():
        campaign_outcome = CampaignOutcome.DRAW
    elif living.size() == 1:
        # The campaign is over either way; with every relic in hand it is the Crown's victory.
        _finish_victory(living.front(), CampaignOutcome.CROWN if holds_xs_crown(living.front()) else CampaignOutcome.STEEL)

func _finish_victory(faction_id: int, outcome: CampaignOutcome) -> void:
    winner = faction_id
    campaign_outcome = outcome
    for army: Dictionary in factions[faction_id].armies.values():
        for hero: Dictionary in army.heroes:
            _record_hero_event(hero, "Campaign victory", army.tile)

# Within a campaign timeline, a faction gets at most one turn per day.
func turn_scope() -> Vector2i:
    return Vector2i(player, day)

# Pass the existing hot-seat curtain state. Receipt details are transient.
func daily_report(viewer: int, awaiting_handoff: bool) -> Dictionary:
    if awaiting_handoff or viewer != player or _daily_receipt.get("turn") != turn_scope():
        return {}
    return _daily_receipt.duplicate(true)

# A save made under the handoff curtain precedes the mandatory report.
# Saves made after the handoff must not re-present an acknowledged report.
func restore_handoff_report() -> void:
    _daily_receipt = {}
    var reports: Array = _report_history.get(player, [])
    for index in range(reports.size() - 1, -1, -1):
        var entry: Dictionary = reports[index]
        if entry.kind == "daily" and entry.payload.get("turn") == turn_scope():
            _daily_receipt = entry.payload.duplicate(true)
            return

func report_history(viewer: int, awaiting_handoff: bool) -> Array:
    if awaiting_handoff or viewer != player:
        return []
    return _report_history.get(viewer, []).duplicate(true)

## The same history without the copy, for display code that runs on every refresh. Callers must not change it.
func report_history_view(viewer: int, awaiting_handoff: bool) -> Array:
    return [] if awaiting_handoff or viewer != player else _report_history.get(viewer, [])

func _remember_report(audience: int, id: int, kind: String, payload: Dictionary) -> void:
    var reports: Array = _report_history.get_or_add(audience, [])
    var retained := payload.duplicate(true)
    if kind == "battle" and var_to_bytes(retained).size() > REPORT_HISTORY_BYTES / 2:
        # Preserve the authoritative outcome and identify the missing playback.
        retained.rounds = []
        retained.detailed_rounds = 0
        retained.rounds_unavailable = true
    reports.append({"id": id, "kind": kind, "payload": retained})
    while reports.size() > 1 and (reports.size() > REPORT_HISTORY_LIMIT \
            or var_to_bytes(reports).size() > REPORT_HISTORY_BYTES):
        reports.pop_front()
    if var_to_bytes(reports).size() > REPORT_HISTORY_BYTES:
        reports[0].payload = {"unavailable": true}

static func _empty_stats() -> Dictionary:
    return {"captured": 0, "lost_settlements": 0, "battles_won": 0, "battles_lost": 0, "heroes_defeated": 0,
        "artifacts_found": 0}

func _count(faction_id: int, key: String, amount := 1) -> void:
    if _campaign_stats.is_empty() or faction_id == 0 or not _campaign_stats.has(faction_id):
        return
    _campaign_stats[faction_id][key] = int(_campaign_stats[faction_id].get(key, 0)) + amount

## Totals for the Campaign Journal. `tracked` is false for saves made before v0.12.
func campaign_stats(viewer: int) -> Dictionary:
    if _campaign_stats.is_empty() or not _campaign_stats.has(viewer):
        return {"tracked": false}
    var result: Dictionary = _campaign_stats[viewer].duplicate()
    result.tracked = true
    return result

func _record_battle_stats(result: Dictionary) -> void:
    # A raw engine result does not name its attacker: the seat acting when the battle is remembered is the attacker
    # (the same assumption the report projection makes). Reports that already carry the faction keep it.
    var attacker: int = result.get("attacker_faction", player)
    var defender: int = result.get("defender_faction", 0)
    var outcome: int = result.get("outcome", -1)
    if outcome == Battle.Outcome.ATTACKER_WINS:
        _count(attacker, "battles_won")
        _count(defender, "battles_lost")
    elif outcome == Battle.Outcome.DEFENDER_WINS:
        _count(defender, "battles_won")
        _count(attacker, "battles_lost")
    var heroes_lost := [0, 0]
    for round: Dictionary in result.get("rounds", []):
        heroes_lost[0] += round.attacker_loss.hero_ids.size()
        heroes_lost[1] += round.defender_loss.hero_ids.size()
    _count(attacker, "heroes_defeated", heroes_lost[1])
    _count(defender, "heroes_defeated", heroes_lost[0])
    if result.get("captured", false):
        _count(attacker, "captured")
        _count(defender, "lost_settlements")

func _remember_battle(result: Dictionary, tile: Vector2i) -> void:
    _record_battle_stats(result)
    var report := Battle.finalize_report(result)
    var id := _next_report_id
    _next_report_id += 1
    var audiences := [player]
    var defender: int = result.get("defender_faction", 0)
    if defender != 0 and defender != player:
        audiences.append(defender)
    for audience: int in audiences:
        var projection := ReportProjection.battle(report, player, audience)
        projection.day = day
        projection.tile = tile
        _remember_report(audience, id, "battle", projection)

func end_turn(acting_player: int) -> bool:
    if not _can_act(acting_player):
        return false

    if not is_computer_turn():
        _known_kingdoms[player] = Rumors.observe(kingdom_status(player, false))
    last_interceptions = []
    _daily_receipt = {}
    _gold_found = {}
    _site_gains = []
    actions.reset()
    var seats := factions.keys()
    seats.sort()
    var first_seat := seats.find(_first_player)
    var current_position := posmod(seats.find(player) - first_seat, seats.size())
    var next_position := current_position + 1
    while next_position < current_position + seats.size():
        var candidate: int = seats[(first_seat + next_position) % seats.size()]
        if _faction_survives(candidate):
            player = candidate
            break
        next_position += 1
    if next_position == current_position + seats.size():
        _evaluate_victory()
        return true
    var forged := is_forging(player)
    if next_position >= seats.size():
        day += 1
        Production.advance_neutral(locations)
    var capitals := owned_settlements(player)
    var starting_gold: int = factions[player].gold
    var settlement_updates := {}
    var occupied_before := {}
    for capital in capitals:
        occupied_before[capital.tile] = Economy.is_occupied(capital)
    if day > 1:
        _process_settlement_turns(capitals)
        for capital in capitals:
            var updates: Dictionary = capital.turn_updates
            if updates.has("building") or updates.has("produced") or updates.has("recruit"):
                settlement_updates[capital.tile] = updates.duplicate(true)
    var restored_movement := {}
    for army_id: int in factions[player].armies:
        var army: Dictionary = factions[player].armies[army_id]
        var previous := Movement.army_remaining(army)
        Movement.refresh(army)
        var restored := Movement.army_remaining(army) - previous
        if restored > 0:
            restored_movement[army_id] = restored
    _daily_receipt = {"turn": turn_scope(), "gold_received": factions[player].gold - starting_gold,
        "treasury": factions[player].gold, "settlements": settlement_updates,
        "movement_restored": restored_movement}
    _daily_receipt.merge(_kingdom_report_extras(capitals, starting_gold, occupied_before))
    if _sightings.has(player):
        _daily_receipt.sightings = _sightings[player].values()
        _sightings.erase(player)
    _remember_report(player, _next_report_id, "daily", _daily_receipt)
    _next_report_id += 1
    for tower: Dictionary in _towers.values():
        if tower.owner == player:
            tower.garrison_fatigue.clear()
    for capital in capitals:
        capital.garrison_fatigue.clear()
    _resolve_excavations()
    if day >= factions[player].tavern.refresh_day:
        _refresh_candidates(player)
    _update_scouting(player)
    if forged and holds_xs_crown(player):
        _finish_victory(player, CampaignOutcome.CROWN)
        return true
    _evaluate_victory()
    return true

## Extra authoritative facts for the start-of-turn Kingdom Report (TAD 26.2). Every value
## is read from state already computed this turn; nothing here changes the campaign.
func _kingdom_report_extras(capitals: Array[Dictionary], starting_gold: int, occupied_before: Dictionary) -> Dictionary:
    var rows := []
    var names := {}
    var income := {}
    var occupation := {}
    var settlement_total := 0
    for capital in capitals:
        var yielded := Economy.settlement_income(capital) if day > 1 else 0
        names[capital.tile] = settlement_name(capital)
        if yielded:
            rows.append({"kind": "settlement", "tile": capital.tile, "name": names[capital.tile], "amount": yielded})
        income[capital.tile] = yielded
        settlement_total += yielded
        if Economy.is_occupied(capital):
            occupation[capital.tile] = {"state": "occupied", "normal": Economy.normal_income(capital),
                "resumes": Economy.resume_day(capital, day)}
        elif occupied_before.get(capital.tile, false):
            occupation[capital.tile] = {"state": "resumed", "normal": Economy.normal_income(capital), "resumes": day}
    var received: int = factions[player].gold - starting_gold
    var remaining := received - settlement_total
    if settlement_total > 0:
        rows.push_front({"kind": "stipend", "amount": Economy.BASIC_FACTION_INCOME})
        remaining -= Economy.BASIC_FACTION_INCOME
    var levelups: Array = []
    for army: Dictionary in factions[player].armies.values():
        for hero: Dictionary in army.heroes:
            if not hero.get("level_options", []).is_empty():
                levelups.append(hero.id)
            if day > 1:
                for item: String in hero.get("equipment", {}).values():
                    var definition: Dictionary = Artifacts.ITEMS[item]
                    var amount := int(definition.bonuses.get("income", 0))
                    if amount:
                        rows.append({"kind": "artifact", "name": definition.name, "bearer": hero.name, "amount": amount})
                        remaining -= amount
    if remaining:
        rows.append({"kind": "adjustment", "amount": remaining})
    levelups.sort()
    # Battles since this faction's previous report: defensive fights and captures happen on other turns.
    var events: Array = []
    var reports: Array = _report_history.get(player, [])
    for index in range(reports.size() - 1, -1, -1):
        var entry: Dictionary = reports[index]
        if entry.kind == "daily":
            break
        var payload: Dictionary = entry.payload
        if entry.kind == "battle" and payload.get("tile") is Vector2i:
            events.push_front({"id": entry.id, "tile": payload.tile, "outcome": int(payload.get("outcome", 0)),
                "captured": bool(payload.get("captured", false)), "attacker": int(payload.get("attacker_faction", 0)),
                "defender": int(payload.get("defender_faction", 0)), "day": int(payload.get("day", day))})
    return {"income_rows": rows, "city_names": names, "previous_treasury": starting_gold, "income": income, "other_income": received - settlement_total,
        "expenses": 0, "occupation": occupation, "levelups": levelups, "events": events}

func _process_settlement_turns(settlements_for_turn: Array[Dictionary]) -> void:
    var newly_completed := {}
    for settlement in settlements_for_turn:
        Economy.begin_turn(settlement)
        var project: Dictionary = settlement.get("pending_construction", {})
        newly_completed[settlement.tile] = Construction.complete_due(settlement, day)
        settlement.turn_updates = {}
        settlement.erase("notices_acknowledged")
        if not project.is_empty() and not settlement.has("pending_construction"):
            settlement.turn_updates.building = project.building
            actions.record_city_event(settlement.tile, "construction")
            actions.record_city_event(settlement.tile, "recruitment")
            if project.building in ["Town Hall", "City Hall"]:
                var present := []
                for army_id: int in army_ids_at(player, settlement.tile):
                    present.append_array(factions[player].armies[army_id].heroes)
                _visit_hall(player, settlement.tile, present)
    for settlement in settlements_for_turn:
        var recruit := _complete_hero_recruitment(settlement)
        if not recruit.is_empty():
            settlement.turn_updates.recruit = recruit
    factions[player].gold += daily_income(player)
    for settlement in settlements_for_turn:
        var first_batch: String = newly_completed[settlement.tile]
        var produced := Production.advance(settlement, first_batch)
        if not first_batch.is_empty():
            produced[first_batch] = settlement.production[first_batch].reserve
        if not produced.is_empty():
            settlement.turn_updates.restocked = PackedStringArray(produced.keys())
            settlement.turn_updates.produced = produced
            for troop: String in produced:
                actions.record_city_event(settlement.tile, "stock:" + troop)

## More troops than another kingdom has at the start.
static func hard_opening_troops() -> int:
    return HARD_OPENING_SPEARMEN + HARD_OPENING_GUARD.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)

func daily_income(acting_player: int) -> int:
    if acting_player != player:
        return 0
    var bonus_percent := 0
    if ai_difficulty(acting_player) == AiDifficulty.HARD:
        bonus_percent = HARD_SETTLEMENT_INCOME_PERCENT if scenario_id == EXTRA_SMALL else HARD_WIDE_INCOME_PERCENT
    var income := Economy.faction_income(owned_settlements(acting_player), bonus_percent)
    for army: Dictionary in factions[acting_player].armies.values():
        for hero: Dictionary in army.heroes:
            income += int(Artifacts.bonus(hero, "income"))
    return income

# Only new maps must contain every objective. A saved campaign can have collected any of them.
static func _valid_opening(layout: Dictionary, cells: Dictionary, scenario: String) -> bool:
    if scenario == TUTORIAL:
        return Footprints.connected(layout.terrain, cells)
    var rules = SCENARIOS[scenario]
    if layout.locations.has(layout.burial_tile) or layout.factions.size() != rules.FACTION_COUNT:
        return false
    var missing: Array = rules.crown_relics()
    missing.erase(rules.BURIED_RELIC)
    var fragments := 0
    var lairs := 0
    for site: Dictionary in layout.locations.values():
        missing.erase(site.get("artifact", ""))
        if site.get("fragment", false):
            fragments += 1
        if site.get("production", {}).has("dragons"):
            lairs += 1
    return missing.is_empty() and fragments >= rules.FRAGMENT_COUNT and lairs > 0 \
        and Footprints.connected(layout.terrain, cells, layout.locations.keys() + [layout.burial_tile])

func reset(first_player: int, next_scenario := "", seats: Array = []) -> bool:
    var selected_scenario: String = next_scenario if SCENARIOS.has(next_scenario) else scenario_id
    var rules = SCENARIOS[selected_scenario]
    var settings: Array[Dictionary] = []
    if not seats.is_empty():
        if selected_scenario == TUTORIAL:
            return false
        settings = FactionSetup.resolve(seats, rules.FACTION_COUNT, first_player, match_seed)
        if settings.is_empty():
            return false
    var layout: Dictionary = rules.create_map(match_seed)
    var cells := Footprints.build(layout, selected_scenario, rules.MAP_SIZE)
    var watches := {}
    if selected_scenario in WIDE_MAPS:
        Footprints.clear_perimeter(layout.terrain, cells)
    if not cells.is_empty():
        Footprints.connect_roads(layout.terrain, cells, layout.locations)
        if selected_scenario in WIDE_MAPS:
            LairMountains.raise(layout, cells)
        if selected_scenario != TUTORIAL:
            watches = Watch.place(layout, cells, rules.MAP_SIZE)
            Watch.guard(watches, match_seed)
        if selected_scenario == CLASSIC:  # before the gold and with one seed, so that the drawn land never changes
            OpenLanes.lay(layout, rules, 0)
        if selected_scenario in WIDE_MAPS:
            GoldPiles.place(layout, cells, rules, match_seed, Watch.approaches(watches).keys())
        if selected_scenario != TUTORIAL:
            # The drawn maps are the same in every campaign, and so are their treasures.
            Treasures.place(layout, cells, rules, 0 if selected_scenario in [EXTRA_SMALL, SMALL] else match_seed,
                Watch.approaches(watches).keys())
        if selected_scenario in WIDE_MAPS and selected_scenario != CLASSIC:
            OpenLanes.lay(layout, rules, match_seed)
    if cells.is_empty() or not Guardians.valid(layout, cells, true) \
            or not Footprints.valid_positions(layout, cells) or not _valid_opening(layout, cells, selected_scenario):
        return false
    footprint_cells = cells
    _record_gate_orientation(layout.factions, layout.hamlets)
    actions.reset()
    generator_version = MAP_GENERATOR_VERSION
    scenario_id = selected_scenario
    _scenario = rules
    map_size = _scenario.MAP_SIZE
    terrain = layout.terrain
    locations = layout.locations
    factions = layout.factions
    hamlets = layout.hamlets
    var difficulty := AiDifficulty.EASY
    if settings.is_empty() and not ai_difficulties.is_empty():
        difficulty = ai_difficulties.values().max()
    for seat in settings:
        difficulty = maxi(difficulty, seat.get("ai_difficulty", AiDifficulty.EASY))
    if not hamlets.is_empty() and FRONTIER_REINFORCEMENTS.has(difficulty):
        var extra: Dictionary = FRONTIER_REINFORCEMENTS[difficulty]
        for city: Dictionary in hamlets.values():
            for troop: String in extra:
                city.garrison[troop] = city.garrison.get(troop, 0) + extra[troop]
            city.garrison_origins = TroopRoster.from_counts(city.garrison, city.civilization)
        for city: Dictionary in settlements():
            var allowance := Movement.leadership_used(extra)
            city.capacity_bonus = city.get("capacity_bonus", 0) + allowance
            city.garrison_capacity += allowance
    burial_tile = layout.burial_tile
    _scenario_relics = _scenario.crown_relics()
    _first_player = first_player if factions.has(first_player) else 1
    player = _first_player
    day = 1
    _daily_receipt = {}
    _sightings = {}
    _towers = watches
    _wall_access[Movement.TOWER_APPROACH] = Watch.approaches(_towers)
    _falls = {}
    _known_kingdoms = {}
    _forging = {}
    _report_history = {}
    _next_report_id = 1
    campaign_id = 0
    _campaign_stats = {}
    for seat: int in factions:
        _campaign_stats[seat] = _empty_stats()
    last_interceptions = []
    battle_count = 0
    campaign_outcome = CampaignOutcome.ONGOING
    winner = 0
    buried_relic_recovered = false
    artifact_bags = {}
    fallen_heroes = {}
    excavation_result = ExcavationResult.NONE
    _visible = {}
    _explored = {}
    _selected_armies = {}
    _targeted_attacks = {}
    _neutral_approaches = {}
    _next_army_id = 1
    _next_hero_id = 1
    if not settings.is_empty():
        ai_difficulties.clear()
    for faction_id: int in factions:
        if not settings.is_empty():
            _apply_faction_setup(faction_id, settings[faction_id - 1])
        var armies: Dictionary = factions[faction_id].armies
        _explored[faction_id] = {}
        _selected_armies[faction_id] = 0 if armies.is_empty() else armies.keys().front()
        for army_id: int in armies:
            _next_army_id = maxi(_next_army_id, army_id + 1)
            for hero: Dictionary in armies[army_id].heroes:
                _next_hero_id = maxi(_next_hero_id, hero.id + 1)
        factions[faction_id].fragments = {}
        factions[faction_id].recovered_relics = {}
        factions[faction_id].captured_settlements = {}
        factions[faction_id].excavations = {}
        factions[faction_id].tavern = {"generation": 0, "last_recruit_day": 0, "previously_recruited": false}
        _refresh_candidates(faction_id)
        _update_scouting(faction_id)
    _name_founders()
    return true

func _name_founders() -> void:
    var founders := {1: "Aldric", 2: "Isolde", 3: "Berengar", 4: "Morwen", 5: "Hadrian", 6: "Ysolda"}
    var roster := []
    for faction: Dictionary in factions.values():
        for army: Dictionary in faction.armies.values():
            roster.append_array(army.heroes)
    for marker: Dictionary in fallen_heroes.values():
        roster.append(marker.hero)
    for hero: Dictionary in roster:
        if hero.id <= factions.size() and founders.has(hero.id) and hero.name == "Warlord %d" % hero.id:
            var candidate: String = founders[hero.id]
            if roster.any(func(other: Dictionary) -> bool: return other.name == candidate):
                candidate += " of " + ("Westmere" if hero.id == 1 else "Eastmere")
            hero.name = candidate
            hero.portrait_variant = Tavern.FOUNDERS[founders[hero.id]]

func _apply_faction_setup(faction_id: int, settings: Dictionary) -> void:
    var faction: Dictionary = factions[faction_id]
    var civilization: String = settings.civilization
    var capital: Dictionary = faction.capital
    faction.civilization = civilization
    faction.color = settings.color
    capital.civilization = civilization
    capital.name = _capital_name(faction_id)
    capital.garrison_origins = TroopRoster.from_counts(capital.garrison, civilization)
    if settings.has("ai_difficulty"):
        ai_difficulties[faction_id] = settings.ai_difficulty
    var armies: Dictionary = faction.armies
    if ai_difficulty(faction_id) == AiDifficulty.HARD:
        faction.gold += HARD_OPENING_GOLD_BONUS
        for troop: String in HARD_OPENING_GUARD:
            capital.garrison[troop] = capital.garrison.get(troop, 0) + HARD_OPENING_GUARD[troop]
        capital.garrison_origins = TroopRoster.from_counts(capital.garrison, civilization)
        var guard_room := Movement.leadership_used(HARD_OPENING_GUARD)
        capital.capacity_bonus = capital.get("capacity_bonus", 0) + guard_room
        capital.garrison_capacity += guard_room
        if not armies.is_empty():
            var opening_army: Dictionary = armies.values().front()
            opening_army.troops.spearmen = opening_army.troops.get("spearmen", 0) + HARD_OPENING_SPEARMEN
    for army: Dictionary in armies.values():
        army.troop_origins = TroopRoster.from_counts(army.troops, civilization)

func _refresh_candidates(faction_id: int) -> void:
    var faction: Dictionary = factions[faction_id]
    var tavern: Dictionary = faction.tavern
    tavern.candidates = Tavern.candidates(match_seed, faction_id, faction.civilization, tavern.generation,
        _scenario.STARTING_HERO_CLASS, tavern.previously_recruited, _tavern_reserved_names(faction_id))
    tavern.generation += 1
    tavern.refresh_day = day + Tavern.REFRESH_DAYS

func _tavern_reserved_names(faction_id: int) -> Array[String]:
    var names: Array[String] = []
    for army: Dictionary in factions[faction_id].armies.values():
        for hero: Dictionary in army.heroes:
            names.append(hero.name)
    for job in _pending_heroes(faction_id):
        names.append(job.hero.name)
    for marker: Dictionary in fallen_heroes.values():
        if marker.faction == faction_id:
            names.append(marker.hero.name)
    return names

func _pending_heroes(faction_id: int) -> Array:
    var pending := []
    for settlement in settlements():
        if settlement.owner == faction_id:
            pending.append_array(settlement.get("pending_recruits", []))
    return pending

func faction_hero_limit() -> int:
    return _scenario.FACTION_HERO_LIMIT

func fragment_total() -> int:
    return _scenario.FRAGMENT_COUNT

func active_hero_count(faction_id: int) -> int:
    var current := 0
    for army: Dictionary in factions[faction_id].armies.values():
        current += army.heroes.size()
    return current

func tavern_status(acting_player: int, tile: Vector2i) -> Dictionary:
    var capital := settlement_at(tile)
    if not _can_act(acting_player) or capital.get("owner") != player or not capital.buildings.has("Tavern"):
        return {}
    var faction: Dictionary = factions[player]
    var count := active_hero_count(player) + _pending_heroes(player).size()
    var reserved := _tavern_reserved_names(player)
    var candidates: Array = faction.tavern.candidates.filter(func(candidate: Dictionary) -> bool:
        return not reserved.has(candidate.name))
    return {
        "candidates": candidates.duplicate(true),
        "price": Tavern.price(count),
        "refresh_day": faction.tavern.refresh_day,
        "pending": capital.get("pending_recruits", []).duplicate(true),
        "occupied": Economy.is_occupied(capital),
    }

func hero_recruitment_restriction(acting_player: int, tile: Vector2i) -> String:
    var status := tavern_status(acting_player, tile)
    if status.is_empty():
        return "Tavern unavailable."
    if status.occupied:
        return "Tavern closed during occupation."
    if not status.pending.is_empty():
        return "Tavern is already recruiting a hero."
    var faction: Dictionary = factions[player]
    if faction.tavern.last_recruit_day == day:
        return "This faction has already hired a hero today."
    if active_hero_count(player) + _pending_heroes(player).size() >= faction_hero_limit():
        return "Faction hero limit reached."
    if not _can_host_recruit(tile):
        return "No legal position for the recruit."
    if faction.gold < status.price:
        return "Insufficient gold."
    return ""

func recruit_hero(acting_player: int, tile: Vector2i, candidate_id: int) -> bool:
    if not hero_recruitment_restriction(acting_player, tile).is_empty():
        return false
    var faction: Dictionary = factions[player]
    var candidates: Array = faction.tavern.candidates
    var index := candidates.find_custom(func(entry: Dictionary) -> bool: return entry.id == candidate_id)
    if index == -1 or _tavern_reserved_names(player).has(candidates[index].name):
        return false
    var price: int = tavern_status(acting_player, tile).price
    var candidate: Dictionary = candidates.pop_at(index)
    var hero := Heroes.create(_next_hero_id, candidate.class, candidate.name)
    if scenario_id == TUTORIAL and candidate.class == "Ranger":
        hero.leadership = 2 * Movement.TROOPS.dragons.leadership
    hero.portrait_variant = Tavern.portrait_variant(candidate, faction.civilization)
    _next_hero_id += 1
    faction.tavern.last_recruit_day = day
    faction.tavern.previously_recruited = true
    faction.gold -= price
    _place_recruited_hero(hero, tile)
    actions.observe_cities(self, acting_player)
    _update_scouting(player)
    return true

func _can_host_recruit(tile: Vector2i) -> bool:
    if not Movement.is_ground_passable(terrain, tile) or _army_faction_at(tile, player) != 0:
        return false
    return army_id_at(player, tile) == 0 or _recruit_host_id(tile) != 0

# With several armies at the gate, the first one with room takes the new hero.
func _recruit_host_id(tile: Vector2i) -> int:
    for army_id in army_ids_at(player, tile):
        if factions[player].armies[army_id].heroes.size() < ARMY_HERO_LIMIT:
            return army_id
    return 0

func _complete_hero_recruitment(capital: Dictionary) -> String:
    var pending: Array = capital.get("pending_recruits", [])
    if pending.is_empty() or Economy.is_occupied(capital) or not capital.buildings.has("Tavern"):
        return ""
    var job: Dictionary = pending.front()
    if job.completes_day > day or not _can_host_recruit(capital.tile):
        return ""
    capital.erase("pending_recruits")
    var stationed := _place_recruited_hero(job.hero, capital.tile)
    _explore_arrival(player, stationed)
    _update_scouting(player)
    return job.hero.name

# A hero who joins brings no troops and takes none from the others.
func _join_hero(army: Dictionary, hero: Dictionary) -> void:
    var shares := HeroLanes.of(army)
    shares[hero.id] = {}
    army.heroes.append(hero)
    HeroLanes.store(army, shares)

func _place_recruited_hero(hero: Dictionary, tile: Vector2i) -> Dictionary:
    var visitor := _recruit_host_id(tile)
    if visitor == 0:
        visitor = _next_army_id
        _store_army(player, {
            "tile": tile, "heroes": [hero], "troops": {}, "movement_spent": Vector2i(0, 1),
        })
        if selected_army(player).is_empty():
            _selected_armies[player] = visitor
    else:
        var army: Dictionary = factions[player].armies[visitor]
        _join_hero(army, hero)
        _ensure_army_number(player, army)
        _invalidate_army_orders(player, [visitor])
    _record_hero_event(hero, "Recruited", tile)
    return factions[player].armies[visitor]

func selected_army(faction_id: int) -> Dictionary:
    return factions[faction_id].armies.get(_selected_armies[faction_id], {})

# An owned gate address denotes the internal visiting slot. Derive it from
# the army's saved position so capture, merge and departure cannot leave stale IDs.
func visiting_army_id(gate: Vector2i) -> int:
    var settlement := settlement_at(gate)
    return 0 if settlement.is_empty() else army_id_at(settlement.owner, gate)

func world_army_id_at(faction_id: int, tile: Vector2i) -> int:
    return 0 if footprint_cells.has(tile) else army_id_at(faction_id, tile)

func is_wall(tile: Vector2i) -> bool:
    return footprint_cells.get(tile, tile) != tile

# Armies of one faction may share a square. The selected army speaks for it.
func army_id_at(faction_id: int, tile: Vector2i) -> int:
    if faction_id == 0:
        return 0
    var armies: Dictionary = factions[faction_id].armies
    var selected_id: int = _selected_armies.get(faction_id, 0)
    if armies.has(selected_id) and armies[selected_id].tile == tile:
        return selected_id
    for army_id: int in armies:
        if armies[army_id].tile == tile:
            return army_id
    return 0

func army_ids_at(faction_id: int, tile: Vector2i) -> Array[int]:
    var ids: Array[int] = []
    var first := army_id_at(faction_id, tile)
    if first == 0:
        return ids
    ids.append(first)
    var armies: Dictionary = factions[faction_id].armies
    for army_id: int in armies:
        if army_id != first and armies[army_id].tile == tile:
            ids.append(army_id)
    return ids

## The actor's other armies on the selected army's square: the ones it can merge with.
func companion_army_ids(actor: int) -> Array[int]:
    var ids: Array[int] = []
    if actor == player and not selected_army(actor).is_empty():
        ids = army_ids_at(actor, selected_army(actor).tile)
        ids.erase(_selected_armies[actor])
    return ids

# The strongest army on a shared square meets the attacker; equal strength falls to the lower ID.
func defending_army_id(faction_id: int, tile: Vector2i) -> int:
    var ids := army_ids_at(faction_id, tile)
    if ids.size() < 2:
        return 0 if ids.is_empty() else ids[0]
    ids.sort()
    var best := ids[0]
    var best_power := -1.0
    for army_id in ids:
        var power := float(Battle._power(Battle._combatants(factions[faction_id].armies[army_id]), 0, false, false))
        if power > best_power:
            best_power = power
            best = army_id
    return best

func _army_faction_at(tile: Vector2i, except_faction := 0) -> int:
    for faction_id: int in factions:
        if faction_id != except_faction and army_id_at(faction_id, tile) != 0:
            return faction_id
    return 0

## The other kingdom whose army this viewer sees on the square, else 0.
func army_faction_seen(viewer: int, tile: Vector2i) -> int:
    return _army_faction_at(tile, viewer) if tile_visibility(viewer, tile) == Visibility.VISIBLE else 0

func select_army(acting_player: int, army_id: int) -> bool:
    if not _can_act(acting_player) or not factions[player].armies.has(army_id):
        return false
    _selected_armies[acting_player] = army_id
    return true

## What the heroes of an army can lead between them. Each is limited by their own part: see HeroLanes and room_for().
func leadership(army: Dictionary) -> int:
    var capacity := 0
    for member: Dictionary in army.heroes:
        capacity += HeroLanes.capacity(member)
    return capacity

## How many more of one troop an army can take, each hero within their own limit.
func room_for(army: Dictionary, troop: String) -> int:
    return HeroLanes.most(army, troop)

# Replaces an army's troops and keeps every hero's share as close as possible to what they had.
func _set_troops(army: Dictionary, troops: Dictionary, lanes := {}) -> void:
    if lanes.is_empty():
        lanes = HeroLanes.settle(army.heroes, HeroLanes.of(army), troops)
    army.troops = troops
    if army.has("troop_spent"):
        Movement.set_stacks(army, army.troop_spent)
    HeroLanes.store(army, lanes)

func can_attack_army(acting_player: int, tile: Vector2i) -> bool:
    return _can_attack_tile(acting_player, tile) and not _is_hostile_settlement(acting_player, tile) \
        and _army_faction_at(tile, acting_player) != 0 and not locations.get(tile, {}).get("guarded", false)

func can_attack_settlement(acting_player: int, tile: Vector2i) -> bool:
    return _is_hostile_settlement(acting_player, tile) \
        and not locations.get(tile, {}).get("guarded", false) and _can_attack_tile(acting_player, tile)

func can_attack_neutral(acting_player: int, tile: Vector2i) -> bool:
    return _can_contact_neutral(acting_player, tile) and known_guardians(acting_player, tile).is_empty()

func _can_contact_neutral(acting_player: int, tile: Vector2i) -> bool:
    var site: Dictionary = locations.get(tile, {})
    return site.get("guarded", false) and not site.get("guardians", {}).is_empty() \
        and _can_attack_tile(acting_player, tile)

# Visible targets can be inspected before approach. Recompute at contact and
# Use can_attack_* for command legality. Forecasts are calculated on demand.
func attack_prediction(acting_player: int, tile: Vector2i, preview_seed := 0) -> Dictionary:
    tile = _known_settlement_gate(tile)
    return _attack_prediction_at(acting_player, tile, preview_seed, tile)

func _attack_prediction_at(acting_player: int, tile: Vector2i, preview_seed: int, battle_tile: Vector2i,
        include_offers := false) -> Dictionary:
    var target := _observed_defense(acting_player, tile, include_offers)
    if target.is_empty():
        return {}
    # Keyed by everything the simulation reads, so a changed army or a new observation is always computed afresh.
    var inputs := [selected_army(player), target.known, target.tier, preview_seed, target.walls, target.settlement,
        not is_wall(battle_tile) and Movement.is_ground_passable(terrain, battle_tile)]
    if not _predictions.has(inputs):
        if _predictions.size() >= 32:
            _predictions.clear()
        _predictions[inputs.duplicate(true)] = CombatPrediction.predict.callv(inputs)
    return _predictions[inputs].duplicate(true)

# The prediction behind an attack the player asked for. Unlike attack_prediction it also answers for an army that
# offers to join, and for a guardian that intercepts on a neighboring battle tile.
func engagement_prediction(acting_player: int, tile: Vector2i, battle_tile := NO_TILE) -> Dictionary:
    tile = _known_settlement_gate(tile)
    return _attack_prediction_at(acting_player, tile, 0, tile if battle_tile == NO_TILE else battle_tile, true)

# Read-only forecast for the selected army against the enemy known on this tile: {} when none is known, otherwise
# tile, kind (field, neutral, settlement), offer (it would also join) and one of CombatPrediction's categories.
func battle_forecast(acting_player: int, tile: Vector2i) -> Dictionary:
    return _battle_forecast_at(acting_player, _known_settlement_gate(tile), NO_TILE)

func _battle_forecast_at(acting_player: int, tile: Vector2i, battle_tile: Vector2i) -> Dictionary:
    if not _can_act(acting_player) or selected_army(player).is_empty():
        return {}
    var forecast := _known_enemy(tile)
    if forecast.is_empty():
        return {}
    var prediction: Dictionary
    if battle_tile == NO_TILE and forecast.kind != "settlement" and not forecast.offer:
        # The same order the attack itself uses, including where its approach would start the battle.
        prediction = preview_targeted_attack(acting_player, tile).get("prediction", {})
    else:
        prediction = engagement_prediction(acting_player, tile, battle_tile)
    forecast.category = CombatPrediction.category(prediction)
    return forecast

# The enemy on the tapped tile, or else every known enemy that borders it or intercepts on the way there.
# Armies that offer to join are no threat to a passer-by and are left out of the second list.
func battle_forecasts(acting_player: int, destination: Vector2i) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if not _can_act(acting_player):
        return result
    destination = _known_settlement_gate(destination)
    var target := battle_forecast(acting_player, destination)
    if not target.is_empty():
        result.append(target)
        return result
    var battle_tiles := {}
    for direction: Vector2i in Movement.DIRECTIONS:
        battle_tiles[_known_settlement_gate(destination + direction)] = NO_TILE
    for guard: Vector2i in known_interceptors(acting_player, destination):
        battle_tiles[guard] = destination
    var route := preview_route(acting_player, destination)
    for guard: Vector2i in route.get("encounters", []):
        battle_tiles[guard] = route.path.back()
    var tiles := battle_tiles.keys()
    tiles.sort()
    for tile: Vector2i in tiles:
        var forecast := _battle_forecast_at(acting_player, tile, battle_tiles[tile])
        if not forecast.is_empty() and not forecast.offer:
            result.append(forecast)
    return result

# Only what the acting faction sees now or remembers. Moving armies are never remembered.
func _known_enemy(tile: Vector2i) -> Dictionary:
    var visibility := tile_visibility(player, tile)
    if visibility == Visibility.UNEXPLORED:
        return {}
    if visibility == Visibility.VISIBLE:
        var site: Dictionary = locations.get(tile, {})
        if site.get("guarded", false) and not site.get("guardians", {}).is_empty():
            return {"tile": tile, "kind": "neutral", "offer": site.has("join_offer")}
    else:
        var memory: Dictionary = factions[player].get("scouted_landmarks", {}).get(tile, {})
        if memory.get("guarded", false):
            return {"tile": tile, "kind": "neutral", "offer": not memory.get("hostile", false)}
    var settlement := settlement_at(tile)
    if not settlement.is_empty() and scouted_settlement_owner(player, settlement) != player:
        return {"tile": tile, "kind": "settlement", "offer": false}
    if visibility == Visibility.VISIBLE and _hostile_watch(player, tile) and _army_faction_at(tile) == 0:
        return {"tile": tile, "kind": "tower", "offer": false}
    if visibility == Visibility.VISIBLE and _army_faction_at(tile, player) != 0:
        return {"tile": tile, "kind": "field", "offer": false}
    return {}

func _observed_defense(acting_player: int, tile: Vector2i, include_offers := false) -> Dictionary:
    if not _can_act(acting_player) or tile_visibility(player, tile) != Visibility.VISIBLE:
        return {}
    var attacker := selected_army(player)
    if attacker.is_empty():
        return {}
    var defender: Dictionary
    var walls := Watch.DEFENSE if _towers.has(tile) else 0
    var settlement := false
    var site: Dictionary = locations.get(tile, {})
    if site.get("guarded", false) and not site.get("guardians", {}).is_empty():
        if not include_offers and site.has("join_offer"):
            return {}
        defender = _neutral_defense(tile)
    elif _hostile_watch(player, tile) and _army_faction_at(tile) == 0:
        defender = {"troops": _towers[tile].garrison, "heroes": []}
    elif _is_hostile_settlement(player, tile):
        var target := settlement_at(tile)
        var defense := _settlement_defense(target, defending_army_id(target.owner, tile))
        defender = defense.force
        walls = defense.walls
        settlement = true
    else:
        var rival := _army_faction_at(tile, player)
        if rival == 0:
            return {}
        defender = factions[rival].armies[defending_army_id(rival, tile)]
    var offset: Vector2i = (tile - attacker.tile).abs()
    var radius := Heroes.highest(attacker.heroes, "scouting")
    var tier := CombatPrediction.tier_for(attacker.heroes) if maxi(offset.x, offset.y) <= radius \
        else CombatPrediction.Tier.POOR
    return {"tier": tier, "known": CombatPrediction.observe(defender, tier), "walls": walls,
        "settlement": settlement, "ground": Movement.is_ground_passable(terrain, tile)}

# A hostile army can be named only at its currently observed tile.
func preview_targeted_attack(acting_player: int, tile: Vector2i, preview_seed := 0) -> Dictionary:
    var target := _targeted_identity(acting_player, tile)
    if target.is_empty():
        return {"status": "missing"}
    var plan := _movement_plan(acting_player)
    if plan == null:
        return {"status": "no_attacker"}
    var attacker := selected_army(acting_player)
    var order := {"status": "blocked", "player": acting_player, "day": day, "army": plan.army_id,
        "force": _targeted_force(attacker), "remaining": plan.remaining, "target": target,
        "seed": preview_seed}
    var decision := actions.army_decision(self, attacker)
    if not decision.is_empty():
        order.status = "pending"
        order.reason = decision
        order.prediction = attack_prediction(acting_player, tile, preview_seed)
        return order
    var guardians := known_guardians(acting_player, tile)
    if not guardians.is_empty():
        order.reason = "guardian"
        order.guardians = guardians
        order.prediction = attack_prediction(acting_player, tile, preview_seed)
        return order
    var approach := _targeted_approach(plan, tile, _target_has_zone(target))
    var battle_tile: Vector2i = approach.approach if approach.get("enters_zone", false) else tile
    order.prediction = _attack_prediction_at(acting_player, tile, preview_seed, battle_tile)
    if approach.is_empty() or order.prediction.is_empty():
        # Beside several enemies at once the player must accept every battle on that square, not only this one.
        order.reason = "several" if approach.is_empty() and plan.zones.values().any(
            func(ids: Array) -> bool: return ids.size() > 1 and ids.has(tile)) else "no_approach"
        return order
    order.merge(approach)
    var route: Dictionary = order.route
    if order.contact_day == day:
        order.status = "ready"
    elif not route.is_empty() and route.today > 0:
        order.status = "approach"
    else:
        order.status = "insufficient"
    return order

func _targeted_identity(acting_player: int, tile: Vector2i) -> Dictionary:
    if not _can_act(acting_player) or tile_visibility(acting_player, tile) != Visibility.VISIBLE \
            or footprint_cells.has(tile):
        return {}
    var site: Dictionary = locations.get(tile, {})
    if site.get("guarded", false):
        if site.has("join_offer") or site.get("guardians", {}).is_empty():
            return {}
        return {"kind": "neutral", "tile": tile, "name": site.get("name", "")}
    var rival := _army_faction_at(tile, acting_player)
    if _hostile_watch(acting_player, tile) and _army_faction_at(tile) == 0:
        return {"kind": "tower", "tile": tile, "faction": _towers[tile].owner}
    return {} if rival == 0 else {"kind": "field", "tile": tile, "faction": rival, "army": defending_army_id(rival, tile)}

func _target_has_zone(target: Dictionary) -> bool:
    return target.kind == "neutral" or (target.kind == "field" and settlement_at(target.tile).is_empty())

func _targeted_force(attacker: Dictionary) -> Dictionary:
    return {"heroes": attacker.heroes.duplicate(true), "troops": attacker.troops.duplicate(),
        "troop_origins": army_origins(attacker).duplicate(true)}

func _targeted_approach(plan: MovementPlan, tile: Vector2i, zoned: bool) -> Dictionary:
    var direct := Movement.step_cost(plan.terrain, plan.source, tile, plan.flies, plan.relief, plan.access)
    if direct > 0 and direct <= plan.remaining:
        return {"approach": plan.source, "route": {}, "contact_day": plan.day,
            "strike_cost": direct, "cost": direct, "enters_zone": false}
    var best := {}
    for direction: Vector2i in Movement.DIRECTIONS:
        var contact := tile + direction
        var strike := Movement.step_cost(plan.terrain, contact, tile, plan.flies, plan.relief, plan.access)
        var enters_zone := false
        var route := {}
        var arrival_day := plan.day
        var balance := plan.remaining
        var cost := strike
        if plan.source != contact:
            route = plan.route(contact)
            if route.is_empty() or route.stops.back().tile != contact:
                continue
            enters_zone = zoned and route.encounters == [tile]
            if not route.encounters.is_empty() and not enters_zone:
                continue
            if enters_zone:
                strike = 0
                cost = 0
            arrival_day = route.stops.back().day
            balance = route.balances.back()
            cost += route.cost
        if not enters_zone and (strike == 0 or strike > plan.allowance):
            continue
        if strike > balance:
            arrival_day += 1
        if best.is_empty() or arrival_day < best.contact_day \
                or (arrival_day == best.contact_day and (cost < best.cost \
                    or (cost == best.cost and contact < best.approach))):
            best = {"approach": contact, "route": route, "contact_day": arrival_day,
                "strike_cost": strike, "cost": cost, "enters_zone": enters_zone}
    return best

func commit_targeted_attack(acting_player: int, tile: Vector2i, accepted: Dictionary) -> Dictionary:
    if accepted.is_empty():
        return {"status": "unconfirmed"}
    var current := preview_targeted_attack(acting_player, tile, int(accepted.get("seed", 0)))
    if accepted != current:
        return {"status": "stale", "preview": current}
    if current.status not in ["ready", "approach"]:
        return {"status": current.status, "reason": current.get("reason", "")}
    return _execute_and_store_targeted_attack(acting_player, tile, current)

func targeted_attack_intent(acting_player: int) -> Dictionary:
    if not _can_act(acting_player):
        return {}
    var intent: Dictionary = _targeted_attacks.get(acting_player, {})
    return {"army": intent.army, "target": intent.target.duplicate()} if not intent.is_empty() else {}

func cancel_targeted_attack(acting_player: int) -> bool:
    return _can_act(acting_player) and _targeted_attacks.erase(acting_player)

func continue_targeted_attack(acting_player: int) -> Dictionary:
    if not _can_act(acting_player):
        return {"status": "inactive"}
    var intent: Dictionary = _targeted_attacks.get(acting_player, {})
    if intent.is_empty():
        return {"status": "no_intent"}
    var tile: Vector2i = intent.target.tile
    var current := preview_targeted_attack(acting_player, tile, intent.seed)
    if intent.get("needs_confirmation", false) \
            or current.get("target") != intent.target or current.get("army") != intent.army \
            or current.get("force") != intent.force or current.get("prediction") != intent.prediction \
            or selected_army(acting_player).tile != intent.start \
            or _targeted_route_signature(current) != intent.route:
        intent.needs_confirmation = true
        return {"status": "reconfirm", "tile": selected_army(acting_player).get("tile", intent.start),
            "preview": current}
    if current.status not in ["ready", "approach"]:
        return {"status": current.status, "reason": current.get("reason", "")}
    return _execute_and_store_targeted_attack(acting_player, tile, current)

func _execute_and_store_targeted_attack(acting_player: int, tile: Vector2i, current: Dictionary) -> Dictionary:
    var result := _execute_targeted_attack(acting_player, tile, current)
    _targeted_attacks.erase(acting_player)
    if result.status in ["day_stop", "reconfirm", "dig_stop"]:
        _targeted_attacks[acting_player] = {"target": current.target.duplicate(), "army": current.army,
            "force": current.force, "prediction": current.prediction.duplicate(true), "seed": current.seed,
            "start": result.tile, "route": _targeted_route_signature(current, result.get("walked", current.route.get("today", 0))),
            "needs_confirmation": result.status == "reconfirm"}
    return result

# Compare the untraveled tiles and costs independently of the turn schedule.
func _targeted_route_signature(order: Dictionary, offset := 0) -> Dictionary:
    var route: Dictionary = order.get("route", {})
    var steps: Array = route.get("steps", [])
    var remaining := []
    for index in range(offset, steps.size()):
        remaining.append({"tile": steps[index].tile, "cost": steps[index].cost})
    return {"steps": remaining, "approach": order.get("approach"), "strike_cost": order.get("strike_cost"),
        "enters_zone": order.get("enters_zone")}

func _valid_targeted_attacks(intents: Variant, seats: Dictionary) -> bool:
    if not intents is Dictionary:
        return false
    for seat: Variant in intents:
        var intent: Variant = intents[seat]
        if not seat is int or not seats.has(seat) or not intent is Dictionary \
                or not intent.get("army") is int or not intent.get("seed") is int \
                or not intent.get("start") is Vector2i or not intent.get("route") is Dictionary \
                or not intent.get("force") is Dictionary or not intent.get("prediction") is Dictionary \
                or not intent.get("needs_confirmation", false) is bool:
            return false
        var target: Variant = intent.get("target")
        if not target is Dictionary or not target.get("tile") is Vector2i \
                or target.get("kind") not in ["field", "neutral", "tower"]:
            return false
    return true

func _execute_targeted_attack(acting_player: int, tile: Vector2i, current: Dictionary) -> Dictionary:
    var route: Dictionary = current.route
    if not route.is_empty():
        var renewed := {"required": false}
        var confirm_zone := Callable()
        if current.enters_zone:
            confirm_zone = func() -> bool:
                var valid: bool = _targeted_identity(acting_player, tile) == current.target \
                    and _targeted_force(selected_army(acting_player)) == current.force \
                    and _attack_prediction_at(acting_player, tile, current.seed, current.approach) == current.prediction
                renewed.required = not valid
                return valid
        var end := _walk_route(route, confirm_zone)
        if not last_interceptions.is_empty():
            if current.enters_zone and last_interceptions[0].guardian_tile == tile:
                return {"status": "attacked", "tile": end, "battle": last_interceptions[0], "reports": last_interceptions}
            return {"status": "intercepted", "tile": end, "reports": last_interceptions}
        if _paused_at_dig(route, end):
            return {"status": "dig_stop", "tile": end, "walked": route.path.find(end) + 1}
        if renewed.required:
            return {"status": "reconfirm", "tile": end, "preview": preview_targeted_attack(acting_player, tile, current.seed)}
        if end != route.stops.front().tile:
            return {"status": "reconfirm", "tile": end,
                "preview": preview_targeted_attack(acting_player, tile, current.seed)}
        if current.contact_day > day:
            return {"status": "day_stop", "tile": end}
        var contact := preview_targeted_attack(acting_player, tile, current.seed)
        if contact.status == "pending":
            return {"status": "pending", "tile": end, "reason": contact.reason, "preview": contact}
        if contact.status != "ready" or contact.target != current.target \
                or contact.force != current.force or contact.prediction != current.prediction \
                or contact.strike_cost != current.strike_cost \
                or not contact.route.is_empty():
            return {"status": "reconfirm", "tile": end, "preview": contact}
    var battle: Dictionary
    match current.target.kind:
        "neutral":
            battle = attack_neutral(acting_player, tile)
        "tower":
            battle = attack_tower(acting_player, tile)
        _:
            battle = attack_army(acting_player, tile)
    return {"status": "blocked"} if battle.is_empty() else {"status": "attacked", "battle": battle}

func attack_estimate(acting_player: int, tile: Vector2i) -> String:
    tile = _known_settlement_gate(tile)
    if not _can_attack_tile(acting_player, tile):
        return ""
    return observed_estimate(acting_player, tile)

# The same scouting-limited estimate for planning beyond immediate strike range.
func observed_estimate(acting_player: int, tile: Vector2i) -> String:
    var target := _observed_defense(acting_player, tile, true)
    if target.is_empty():
        return ""
    return Battle.estimate(selected_army(player), CombatPrediction.representative(target.known, target.ground),
        target.walls, target.settlement)

## Movement an adjacent attack needs against what the selected army has left (TAD 6.1).
## Never changes state; the reason is always explicit when the attack is unavailable.
func attack_movement(acting_player: int, tile: Vector2i) -> Dictionary:
    var army := selected_army(player)
    if not _can_act(acting_player) or army.is_empty():
        return {"enough": false, "required_units": 0, "remaining_units": 0, "reason": "No army is selected."}
    var required := 0 if is_wall(tile) else Movement.army_step_cost(terrain, army.tile, tile, army, _wall_access)
    var remaining := movement_left(player)
    var result := {"enough": required > 0 and required <= remaining, "required_units": required,
        "remaining_units": remaining, "reason": ""}
    if required <= 0:
        result.reason = "That target cannot be attacked from here."
    elif required > remaining:
        result.reason = MovementFormat.shortfall("Attack", required, remaining)
    return result

func _can_attack_tile(acting_player: int, tile: Vector2i) -> bool:
    if not _can_act(acting_player) or tile_visibility(player, tile) != Visibility.VISIBLE:
        return false
    var army := selected_army(player)
    if army.is_empty():
        return false
    if is_wall(tile):
        return false
    var cost := Movement.army_step_cost(terrain, army.tile, tile, army, _wall_access)
    return cost > 0 and cost <= movement_left(player)

func _neutral_defense(tile: Vector2i) -> Dictionary:
    var site: Dictionary = locations[tile]
    return {"troops": site.guardians, "heroes": [], "lair": site.get("production", {}).has("dragons"),
        "troop_origins": TroopRoster.from_pool(
        site.guardians, site.get("guardian_origins", TroopRoster.from_counts(site.guardians, _site_origin(site))))}

func attack_neutral(acting_player: int, tile: Vector2i) -> Dictionary:
    if not can_attack_neutral(acting_player, tile):
        return {}
    var result := _resolve_battle(tile, _neutral_defense(tile))
    if result.is_empty():
        return {}
    Guardians.apply_result(locations, tile, result)
    _remember_battle(result, tile)
    _after_combat(tile, result)
    _update_scouting(player)
    _evaluate_victory()
    return Battle.finalize_report(result)

# Remote inspection uses the same disclosure and knowledge-only planner as combat.
func inspect_neutral_offer(acting_player: int, tile: Vector2i) -> Dictionary:
    if not _can_act(acting_player) or tile_visibility(acting_player, tile) != Visibility.VISIBLE:
        return {}
    var site: Dictionary = locations.get(tile, {})
    if not site.get("neutral_encounter", false) or not site.get("guarded", false) \
            or site.get("join_offer") not in ["free", "paid"] or site.get("guardians", {}).is_empty():
        return {}
    var observed := _observed_defense(acting_player, tile, true)
    if observed.is_empty():
        return {}
    var price: Variant = null
    if site.join_offer == "free":
        price = [0, 0]
    elif observed.tier != CombatPrediction.Tier.POOR:
        price = [0, 0]
        for troop: String in observed.known.troops:
            var band: Array = observed.known.troops[troop]
            price[0] += band[0] * Production.LINES[troop].price
            price[1] += band[1] * Production.LINES[troop].price
    var risks := known_guardians(acting_player, tile)
    var links: Array = scouted_landmarks(acting_player).get(tile, {}).get("known_guardians", [])
    var result := {"status": "blocked", "target": tile, "army": _selected_armies[player],
        "disclosure": {"tier": observed.tier, "troops": observed.known.troops,
            "intention": site.join_offer, "price": price, "known_guardians": links.duplicate()},
        "risks": risks, "route": {}, "force": _targeted_force(selected_army(player))}
    var decision := actions.army_decision(self, selected_army(player))
    if not decision.is_empty():
        result.status = "pending"
        result.reason = decision
        return result
    if not risks.is_empty() or not links.is_empty():
        return result
    var approach := _targeted_approach(_movement_plan(acting_player), tile, false)
    if approach.is_empty():
        return result
    result.merge(approach, true)
    if result.route.is_empty() and result.contact_day == day:
        result.status = "contact"
    elif not result.route.is_empty() and result.route.today > 0:
        result.status = "approach"
    else:
        result.status = "insufficient"
    return result

func commit_neutral_approach(acting_player: int, tile: Vector2i, accepted: Dictionary) -> Dictionary:
    if accepted.is_empty():
        return {"status": "unconfirmed"}
    var current := inspect_neutral_offer(acting_player, tile)
    if current != accepted:
        return {"status": "reconfirm", "preview": current}
    return _execute_neutral_approach(acting_player, current)

func neutral_approach_intent(acting_player: int) -> Dictionary:
    if not _can_act(acting_player):
        return {}
    var order: Dictionary = _neutral_approaches.get(acting_player, {})
    return {"army": order.army, "target": order.target} if not order.is_empty() else {}

func cancel_neutral_approach(acting_player: int) -> bool:
    return _can_act(acting_player) and _neutral_approaches.erase(acting_player)

func continue_neutral_approach(acting_player: int) -> Dictionary:
    var intent := neutral_approach_intent(acting_player)
    if intent.is_empty():
        return {"status": "no_intent"}
    var order: Dictionary = _neutral_approaches[acting_player]
    var current := inspect_neutral_offer(acting_player, order.target)
    if current.get("status") == "pending":
        return {"status": "pending", "reason": current.reason}
    if order.reconfirm or current.get("army") != order.army \
            or selected_army(acting_player).get("tile") != order.start \
            or current.get("force") != order.force or current.get("disclosure") != order.disclosure \
            or _targeted_route_signature(current) != order.route:
        order.reconfirm = true
        return {"status": "reconfirm", "preview": current}
    return _execute_neutral_approach(acting_player, current)

func _execute_neutral_approach(acting_player: int, current: Dictionary) -> Dictionary:
    if current.status not in ["approach", "contact"]:
        return {"status": current.status}
    _neutral_approaches.erase(acting_player)
    if current.status == "contact":
        return {"status": "contact"}
    var route: Dictionary = current.route
    var end := _walk_route(route)
    if not last_interceptions.is_empty():
        return {"status": "intercepted", "tile": end, "reports": last_interceptions}
    var fresh := inspect_neutral_offer(acting_player, current.target)
    var digging := _paused_at_dig(route, end)
    var signature := _targeted_route_signature(current, route.path.find(end) + 1 if digging else route.today)
    var changed: bool = end != route.stops.front().tile or fresh.get("disclosure") != current.disclosure \
        or fresh.get("force") != current.force or _targeted_route_signature(fresh) != signature
    if not digging and not changed and fresh.status == "contact":
        return {"status": "contact", "tile": end}
    _neutral_approaches[acting_player] = {"army": current.army, "target": current.target,
        "start": end, "route": signature, "force": current.force,
        "disclosure": current.disclosure.duplicate(true),
        "reconfirm": changed and not digging}
    if digging:
        return {"status": "dig_stop", "tile": end}
    return {"status": "reconfirm" if changed else "day_stop", "tile": end, "preview": fresh}

func _valid_neutral_approaches(intents: Variant, seats: Dictionary) -> bool:
    if not intents is Dictionary:
        return false
    for seat: Variant in intents:
        var order: Variant = intents[seat]
        if not seat is int or not seats.has(seat) or not order is Dictionary \
                or not order.get("target") is Vector2i or not order.get("start") is Vector2i \
                or not order.get("army") is int or not order.get("route") is Dictionary \
                or not order.get("force") is Dictionary or not order.get("disclosure") is Dictionary or not order.get("reconfirm") is bool:
            return false
    return true

# Exact quote comparison keeps the approval scoped to the currently selected army.
func confirm_neutral_recruitment(acting_player: int, tile: Vector2i, accepted: Dictionary) -> bool:
    return not accepted.is_empty() and accepted == neutral_offer(acting_player, tile) \
        and accept_neutral_offer(acting_player, tile)

func neutral_offer(acting_player: int, tile: Vector2i) -> Dictionary:
    if not _can_contact_neutral(acting_player, tile) or not known_guardians(acting_player, tile).is_empty():
        return {}
    var site: Dictionary = locations[tile]
    if not site.get("neutral_encounter", false) or not site.has("join_offer"):
        return {}
    var army := selected_army(player)
    var extra: Dictionary = site.guardians
    var price := 0
    if site.join_offer == "paid":
        for troop: String in extra:
            price += extra[troop] * Production.LINES[troop].price
    var combined: Dictionary = army.troops.duplicate()
    for troop: String in extra:
        combined[troop] = combined.get(troop, 0) + extra[troop]
    var used := Movement.leadership_used(combined)
    var restriction := ""
    if not scouted_landmarks(acting_player).get(tile, {}).get("known_guardians", []).is_empty():
        restriction = "Protected by a guardian"
    elif used < 0 or HeroLanes.join(army, extra).is_empty():
        restriction = "Not enough leadership"
    elif price > factions[player].gold:
        restriction = "Not enough gold"
    elif not _can_stop_at(tile, combined, army.heroes):
        restriction = "Cannot land with these troops"
    var cost := Movement.army_step_cost(terrain, army.tile, tile, army, _wall_access)
    return {"target": tile, "army": _selected_armies[player], "start": army.tile, "cost": cost,
        "price": price, "troops": combined, "joining": extra.duplicate(), "restriction": restriction}

func accept_neutral_offer(acting_player: int, tile: Vector2i) -> bool:
    var offer := neutral_offer(acting_player, tile)
    if offer.is_empty() or not offer.restriction.is_empty():
        return false
    for guardian: Vector2i in locations[tile].get("protected_by", []):
        if Guardians.hostile(locations.get(guardian, {})):
            return false
    var army := selected_army(player)
    var cost := Movement.army_step_cost(terrain, army.tile, tile, army, _wall_access)
    Movement.pay(army, cost)
    army.troop_origins = TroopRoster.combine(army_origins(army),
        TroopRoster.from_counts(offer.joining, _site_origin(locations[tile])))
    _set_troops(army, offer.troops, HeroLanes.join(army, offer.joining))
    _invalidate_army_orders(player, [_selected_armies[player]])
    army.tile = tile
    factions[player].gold -= offer.price
    locations.erase(tile)
    _arrival(tile)
    actions.observe_cities(self, acting_player)
    _update_scouting(player)
    _evaluate_victory()
    return true

func attack_army(acting_player: int, tile: Vector2i) -> Dictionary:
    if not can_attack_army(acting_player, tile):
        return {}
    var enemy_id := _army_faction_at(tile, acting_player)
    var defender_id := defending_army_id(enemy_id, tile)
    var defender: Dictionary = factions[enemy_id].armies[defender_id]
    var result := _resolve_battle(tile, defender, enemy_id, Watch.DEFENSE if _towers.has(tile) else 0)
    if result.is_empty():
        return {}
    _apply_survivors(enemy_id, defender_id, result.defender)
    if result.attacker.heroes.is_empty() and result.defender.heroes.is_empty():
        result.outcome = Battle.Outcome.MUTUAL_ELIMINATION
    elif not result.attacker.heroes.is_empty():
        result.outcome = Battle.Outcome.ATTACKER_WINS
    else:
        result.outcome = Battle.Outcome.DEFENDER_WINS
    _remember_battle(result, tile)
    _after_combat(tile, result)
    _update_scouting(player)
    _update_scouting(enemy_id)
    _evaluate_victory()
    return Battle.finalize_report(result)

func attack_settlement(acting_player: int, tile: Vector2i) -> Dictionary:
    tile = _known_settlement_gate(tile)
    if not can_attack_settlement(acting_player, tile):
        return {}
    var capital := settlement_at(tile)
    var owner: int = capital.owner
    var defender_id := defending_army_id(owner, tile)
    var defense := _settlement_defense(capital, defender_id)
    var result := _resolve_battle(tile, defense.force, owner, defense.walls, true)
    if result.is_empty():
        return {}
    result.capture_target = capital.get("name", "Capital")
    if owner == 0:
        result.neutral_name = settlement_name(capital)
    var surviving_garrison := {}
    var surviving_army := {}
    var stationed_origins := {}
    var visiting_origins: Dictionary = result.defender.troop_origins.duplicate(true)
    var original_garrison := garrison_origins(capital)
    var original_visitors := army_origins(factions[owner].armies[defender_id]) if defender_id != 0 else {}
    for troop: String in result.defender.troops:
        var survivors: int = result.defender.troops[troop]
        var total: int = defense.force.troops[troop]
        # Prefer the earlier proportional split with ties toward the garrison.
        # Keep each survivor with a troop pool that contained their origin.
        @warning_ignore("integer_division")
        var stationed: int = (2 * survivors * capital.garrison.get(troop, 0) + total) / (2 * total)
        var cohort := TroopRoster.stationed_survivors(visiting_origins[troop],
            original_garrison.get(troop, {}), original_visitors.get(troop, {}), stationed)
        stationed = 0
        for quantity: int in cohort.values():
            stationed += quantity
        if stationed > 0:
            stationed_origins[troop] = cohort
            surviving_garrison[troop] = stationed
        if survivors > stationed:
            surviving_army[troop] = survivors - stationed
    for troop: String in capital.garrison:
        var lost: int = capital.garrison[troop] - surviving_garrison.get(troop, 0)
        _take_garrison_batches(capital.garrison_fatigue, troop, lost, capital.garrison[troop])
    TroopRoster.remove(visiting_origins, stationed_origins)
    capital.garrison = surviving_garrison
    capital.garrison_origins = stationed_origins
    if defender_id != 0:
        _apply_survivors(owner, defender_id, {"heroes": result.defender.heroes, "troops": surviving_army,
            "troop_origins": visiting_origins})
    # A second army still at the gate keeps the settlement until it too is beaten.
    result.captured = result.outcome == Battle.Outcome.ATTACKER_WINS and not result.attacker.heroes.is_empty() \
        and army_id_at(owner, tile) == 0
    if result.captured:
        for hero: Dictionary in selected_army(player).heroes:
            _record_hero_event(hero, "Settlement captured", tile, settlement_name(capital))
        var captured: Dictionary = factions[player].captured_settlements
        var award := RECAPTURE_XP if captured.has(tile) else FIRST_CAPTURE_XP
        captured[tile] = true
        result.capture_experience_by_hero = _share_experience(selected_army(player).heroes, award)
        result.capture_experience = award
        capital.owner = player
        for kind in ["recruitment", "construction", "tavern", "visitor"]:
            actions.record_city_event(tile, kind)
        capital.occupation_turns = 1
        for stock: Dictionary in capital.production.values():
            stock.reserve = 0
        capital.garrison_fatigue.clear()
        capital.erase("pending_construction")
        capital.erase("pending_recruits")
        capital.erase("turn_updates")
    if owner != 0:
        if result.captured:
            var observed_owners: Dictionary = factions[owner].get_or_add("scouted_owners", {})
            observed_owners[tile] = capital.owner
        _update_scouting(owner)
    _remember_battle(result, tile)
    _after_combat(tile, result)
    _update_scouting(player)
    _evaluate_victory()
    return Battle.finalize_report(result)

func _settlement_defense(capital: Dictionary, defender_id: int) -> Dictionary:
    var defender: Dictionary = {"troops": {}, "heroes": []}
    if defender_id != 0:
        defender = factions[capital.owner].armies[defender_id]
    var combined: Dictionary = defender.troops.duplicate()
    for troop: String in capital.garrison:
        combined[troop] = combined.get(troop, 0) + capital.garrison[troop]
    return {
        "force": {"troops": combined, "heroes": defender.heroes,
            "troop_origins": TroopRoster.combine(army_origins(defender), garrison_origins(capital))},
        "walls": Battle.CITY_WALLS.defense if capital.buildings.has("City Walls") else 0,
    }

func _resolve_battle(tile: Vector2i, defender: Dictionary, defender_faction := 0,
        walls := 0, at_settlement := false, intercept := false, sentry := false) -> Dictionary:
    var attacker := selected_army(player)
    if not Battle._supported(attacker) or not Battle._supported(defender):
        return {}
    # Snapshot the actual participants (including visiting defenders) before
    # battle, movement, rewards, equipment recovery or casualties.
    var attacker_power: int = Battle.army_power(attacker).total
    var defender_power: int = Battle.army_power(defender).total
    var result := Battle.resolve_encounter(attacker, defender, match_seed + battle_count, walls, at_settlement,
        not is_wall(tile) and Movement.is_ground_passable(terrain, tile), true)
    if result.is_empty():
        return {}
    result.attacker_power = attacker_power
    result.defender_power = defender_power
    result.report_initial_heroes = [[], []]
    for index in 2:
        var participants: Array = attacker.heroes if index == 0 else defender.heroes
        for hero: Dictionary in participants:
            result.report_initial_heroes[index].append({"id": hero.id, "name": hero.get("name", "")})
    result.defender_faction = defender_faction
    if not result.rounds.is_empty():
        battle_count += 1
    if not intercept:
        var cost := Movement.army_step_cost(terrain, attacker.tile, tile, attacker, _wall_access)
        Movement.pay(attacker, cost)
    var drop: Vector2i = attacker.tile if is_wall(tile) else tile
    result.initial[0].troop_origins = army_origins(attacker)
    result.initial[1].troop_origins = army_origins(defender)
    _assign_surviving_origins(attacker, result.attacker)
    _assign_surviving_origins(defender, result.defender)
    # A tower's neutral guard never returns, so it pays like any neutral fight. Posted troops never do.
    if not intercept and (not sentry or defender_faction == 0):
        _award_battle_rewards(attacker, defender, defender_faction, result, tile)
    var held: bool = not intercept and not result.attacker.heroes.is_empty() \
        and ((not sentry and _hostile_watch(player, tile)) or army_ids_at(defender_faction, tile).size() > 1)
    # The victor cannot enter a square held by a second defender. Leave its
    # overflow with the victor, without moving casualty markers off the battle.
    var loot_tile: Vector2i = attacker.tile if held else drop
    _recover_battle_artifacts(loot_tile, attacker.heroes, defender.heroes, result)
    _record_fallen(player, drop, attacker.heroes, result.attacker.heroes)
    _record_fallen(defender_faction, drop, defender.heroes, result.defender.heroes)
    _apply_survivors(player, _selected_armies[player], result.attacker)
    if not result.attacker.heroes.is_empty():
        result.attacker_movement = {"faction": player, "units": Movement.army_remaining(attacker)}
    if not intercept and not result.attacker.heroes.is_empty():
        # The beaten defender is still listed here; any other army keeps the attacker off the square.
        result.held = held
        if not result.held:
            attacker.tile = tile
    return result

func _after_combat(tile: Vector2i, result: Dictionary) -> void:
    ReportProjection.filter_power(result, player, player)
    last_interceptions = []
    _collect_left_artifacts(result)
    _evaluate_victory(result.get("defender_faction", 0))
    if campaign_outcome != CampaignOutcome.ONGOING:
        return
    if not result.attacker.heroes.is_empty() and not result.get("held", false):
        _arrival(tile)
        result.interceptions = last_interceptions
    actions.observe_cities(self, player)

## An army of another kingdom fights whoever steps beside it, like a hostile neutral group (#832). Inside a settlement
## it has no zone: a settlement is attacked on purpose, together with its walls and garrison.
func _rival_holds_zone(tile: Vector2i, ground: bool) -> bool:
    var rival := _army_faction_at(tile, player)
    return rival != 0 and settlement_at(tile).is_empty() \
        and (ground or _army_holds_air(factions[rival].armies[defending_army_id(rival, tile)]))

## Everyone known to attack an army that steps onto this square: guardians, and rival armies in sight.
func known_interceptors(acting_player: int, tile: Vector2i) -> Array[Vector2i]:
    var ids := known_guardians(acting_player, tile)
    if not _can_act(acting_player) or tile_visibility(player, tile) == Visibility.UNEXPLORED:
        return ids
    var ground := not is_wall(tile) and Movement.is_ground_passable(terrain, tile)
    for offset: Vector2i in Movement.DIRECTIONS:
        var id := tile + offset
        if tile_visibility(player, id) == Visibility.VISIBLE and _rival_holds_zone(id, ground):
            ids.append(id)
    ids.sort()
    return ids

func known_guardians(acting_player: int, tile: Vector2i) -> Array[Vector2i]:
    var ids: Array[Vector2i] = []
    if not _can_act(acting_player) or tile_visibility(player, tile) == Visibility.UNEXPLORED:
        return ids
    var ground := not is_wall(tile) and Movement.is_ground_passable(terrain, tile)
    var memory := scouted_landmarks(player)
    for offset in Movement.DIRECTIONS:
        var id: Vector2i = tile + offset
        var info: Dictionary = memory.get(id, {})
        if info.get("hostile", false) and (ground or info.flying):
            ids.append(id)
    ids.sort()
    return ids

## Only a deliberate step wakes a rival army beside the square. Advancing after a battle, taking a gate, recruiting,
## merging and splitting do not (#832).
## Residents are heroes of the army who stood on the square before it came there, as after a merge.
func _arrival(tile: Vector2i, previous := Vector2i(-100, -100), stepped := false, residents := []) -> bool:
    last_interceptions = []
    var moving := selected_army(player)
    _watch_arrival(moving, previous)
    var ground := not is_wall(tile) and Movement.is_ground_passable(terrain, tile)
    var ids := Guardians.triggers(locations, tile, ground)
    for offset: Vector2i in Movement.DIRECTIONS:
        if stepped and _rival_holds_zone(tile + offset, ground):
            ids.append(tile + offset)
    ids.sort()
    var foes: Array[Array] = []
    for id in ids:
        var rival := _army_faction_at(id, player)
        var result: Dictionary
        if rival == 0:
            result = _resolve_battle(tile, _neutral_defense(id), 0, 0, false, true)
            Guardians.apply_result(locations, id, result)
            foes.append([])
        else:
            var defender_id := defending_army_id(rival, id)
            var defender: Dictionary = factions[rival].armies[defender_id]
            foes.append(defender.heroes.duplicate())
            result = _resolve_battle(tile, defender, rival, Watch.DEFENSE if _towers.has(id) else 0, false, true)
            if result.outcome == Battle.Outcome.DEFENDER_WINS:
                _reward_victor(rival, result.defender.heroes, moving, result.attacker, result, tile)
            _apply_survivors(rival, defender_id, result.defender)
        result.trigger_tile = tile
        result.guardian_tile = id
        last_interceptions.append(result)
        _evaluate_victory(rival)
        if result.attacker.heroes.is_empty() or campaign_outcome != CampaignOutcome.ONGOING:
            break
    if last_interceptions.is_empty():
        if not is_wall(tile):
            _explore_arrival(player, moving)
            _visit_hall(player, tile, moving.heroes, residents)
        return false
    # Preserve participation per battle without letting XP or loot influence the
    # next mandatory fight. Later casualties retain rewards from prior victories.
    var participants := {}
    for hero in moving.heroes:
        participants[hero.id] = hero
    for index in last_interceptions.size():
        var report := last_interceptions[index]
        if report.outcome != Battle.Outcome.ATTACKER_WINS:
            continue
        var winners := []
        for hero in report.attacker.heroes:
            winners.append(fallen_heroes[hero.id].hero if fallen_heroes.has(hero.id) else participants[hero.id])
        var defeated := {"troops": report.initial[1].troops, "heroes": foes[index]}
        _reward_victor(player, winners, defeated, report.defender, report, tile)
    if not is_wall(tile) and not last_interceptions.back().attacker.heroes.is_empty() \
            and campaign_outcome == CampaignOutcome.ONGOING:
        _explore_arrival(player, moving)
        _visit_hall(player, tile, moving.heroes, residents)
    _collect_left_artifacts(last_interceptions.back())
    for index in last_interceptions.size():
        var report := last_interceptions[index]
        _remember_battle(report, report.guardian_tile)
        if report.defender_faction != 0:
            ReportProjection.filter_power(report, player, player)
            _update_scouting(report.defender_faction)
        last_interceptions[index] = Battle.finalize_report(report)
    last_interceptions.make_read_only()
    return true

func _award_battle_rewards(attacker: Dictionary, defender: Dictionary,
        defender_faction: int, result: Dictionary, tile: Vector2i) -> void:
    match result.outcome:
        Battle.Outcome.ATTACKER_WINS:
            _reward_victor(player, result.attacker.heroes, defender, result.defender, result, tile)
        Battle.Outcome.DEFENDER_WINS:
            if defender_faction != 0:
                _reward_victor(defender_faction, result.defender.heroes, attacker, result.attacker, result, tile)

func _reward_victor(faction_id: int, heroes: Array, defeated: Dictionary,
        survivors: Dictionary, result: Dictionary, tile: Vector2i) -> void:
    var troop_value := 0
    var dragons_defeated := 0
    var heroes_defeated := PackedStringArray()
    var experience := 0
    for troop: String in defeated.troops:
        var lost: int = defeated.troops[troop] - survivors.troops.get(troop, 0)
        if lost == 0:
            continue
        if troop == "dragons":
            dragons_defeated = lost
        var line: Dictionary = Production.LINES.get(troop, Production.NEUTRAL_LINES.get(troop, {}))
        troop_value += lost * int(line.get("price", 0))
        experience += lost * Movement.TROOPS[troop].leadership * 10
    @warning_ignore("integer_division")
    var gold := troop_value / 5
    for hero: Dictionary in defeated.heroes:
        if not survivors.heroes.any(func(survivor: Dictionary) -> bool: return survivor.id == hero.id):
            gold += 50
            experience += 100 + 25 * int(hero.get("level", 1))
            heroes_defeated.append(hero.name)
    for hero: Dictionary in heroes:
        if not result.rounds.is_empty():
            _record_hero_event(hero, "Won battle", tile)
        for name: String in heroes_defeated:
            _record_hero_event(hero, "Enemy hero defeated", tile, name)
        if dragons_defeated > 0:
            _record_hero_event(hero, "Dragons defeated", tile, str(dragons_defeated))
    if heroes.is_empty():
        experience = 0
    if gold == 0 and experience == 0:
        return
    factions[faction_id].gold += gold
    result.rewards = {"gold": gold, "experience": experience}
    result.reward_faction = faction_id
    if experience > 0:
        result.reward_experience_by_hero = _share_experience(heroes, experience)

func _share_experience(heroes: Array, experience: int) -> Dictionary:
    var awarded := {}
    var recipients := heroes.duplicate()
    recipients.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id)
    @warning_ignore("integer_division")
    var share := experience / recipients.size()
    var remainder := experience % recipients.size()
    for index in recipients.size():
        var hero: Dictionary = recipients[index]
        var points := share + int(index < remainder)
        Heroes.add_experience(hero, points, match_seed)
        awarded[hero.id] = points
    return awarded

func _recover_battle_artifacts(tile: Vector2i, attackers: Array, defenders: Array, result: Dictionary) -> void:
    var fallen := Artifacts.fallen_items(attackers, result.attacker.heroes)
    fallen.append_array(Artifacts.fallen_items(defenders, result.defender.heroes))
    if fallen.is_empty():
        return
    var winners: Array = []
    match result.outcome:
        Battle.Outcome.ATTACKER_WINS:
            winners = result.attacker.heroes
        Battle.Outcome.DEFENDER_WINS:
            winners = result.defender.heroes
    if winners.is_empty():
        var bag: Array = artifact_bags.get_or_add(tile, [])
        bag.append_array(fallen)
        result.artifact_drop = {"tile": tile, "items": fallen}
    else:
        var faction_id: int = player if result.outcome == Battle.Outcome.ATTACKER_WINS else result.defender_faction
        var recipient := Artifacts.first_hero(winners)
        var room := maxi(0, AUTO_LOOT_LIMIT - recipient.backpack.size())
        if fallen.size() > room:
            var extra := fallen.slice(room)
            artifact_bags.get_or_add(tile, []).append_array(extra)
            result.artifact_drop = {"tile": tile, "items": extra, "overflow": true}
            fallen = fallen.slice(0, room)
            if fallen.is_empty():
                return
        result.artifact_recovery = {"hero_id": recipient.id, "items": fallen}
        for artifact_id: String in fallen:
            var award := _recover_artifact(faction_id, recipient, artifact_id, winners, tile, true)
            if not award.is_empty():
                var by_relic: Dictionary = result.artifact_recovery.get_or_add("experience_by_relic", {})
                by_relic[artifact_id] = award

# Artifacts left where another army still stands are picked up by that army.
func _collect_left_artifacts(result: Dictionary) -> void:
    if not result.has("artifact_drop") or result.artifact_drop.get("overflow", false):
        return
    for faction_id: int in factions:
        var army_id := army_id_at(faction_id, result.artifact_drop.tile)
        if army_id != 0:
            _explore_arrival(faction_id, factions[faction_id].armies[army_id])

func _record_fallen(faction_id: int, tile: Vector2i, original: Array, survivors: Array) -> void:
    for hero: Dictionary in original:
        if survivors.any(func(survivor: Dictionary) -> bool: return survivor.id == hero.id):
            continue
        var fallen := hero.duplicate(true)
        fallen.equipment = {}
        fallen.backpack = []
        _record_hero_event(fallen, "Fallen", tile)
        fallen_heroes[hero.id] = {"faction": faction_id, "tile": tile, "hero": fallen}

func _record_hero_event(hero: Dictionary, event: String, tile: Vector2i, detail := "") -> void:
    var history: Array = hero.get_or_add("history", [])
    var entry := {"event": event, "day": day, "tile": tile}
    if not detail.is_empty():
        entry.detail = detail
    history.append(entry)

func resurrection_options(acting_player: int) -> Array[Dictionary]:
    var options: Array[Dictionary] = []
    if not _can_act(acting_player):
        return options
    var army := selected_army(player)
    if army.is_empty():
        return options
    for hero_id: int in fallen_heroes:
        var marker: Dictionary = fallen_heroes[hero_id]
        if marker.faction != player or marker.tile != army.tile:
            continue
        var cost := Heroes.resurrection_price(marker.hero)
        options.append({"id": hero_id, "name": marker.hero.name, "cost": cost,
            "restriction": _resurrection_restriction(army, cost)})
    return options

func _resurrection_restriction(army: Dictionary, cost: int) -> String:
    if _army_faction_at(army.tile, player) != 0 or _is_hostile_settlement(player, army.tile) \
            or locations.get(army.tile, {}).get("guarded", false):
        return "Hostile forces occupy this tile"
    if not _can_stop_at(army.tile, army.troops, army.heroes):
        return "This army cannot stay on this tile"
    if army.heroes.size() >= ARMY_HERO_LIMIT:
        return "This army is full"
    if active_hero_count(player) + _pending_heroes(player).size() >= faction_hero_limit():
        return "No available hero slot"
    if factions[player].gold < cost:
        return "Not enough gold"
    return ""

func resurrect_hero(acting_player: int, hero_id: int) -> bool:
    for option: Dictionary in resurrection_options(acting_player):
        if option.id != hero_id or not option.restriction.is_empty():
            continue
        var army := selected_army(player)
        var hero: Dictionary = fallen_heroes[hero_id].hero
        hero.hp = hero.get("max_hp", maxi(Heroes.BASE_HP, hero.hp))
        _record_hero_event(hero, "Resurrected", army.tile)
        _join_hero(army, hero)
        _ensure_army_number(player, army)
        _invalidate_army_orders(player, [_selected_armies[player]])
        army.movement_spent = Vector2i(1, 1)
        army.erase("troop_spent")
        army.erase("hero_spent")
        factions[player].gold -= option.cost
        fallen_heroes.erase(hero_id)
        actions.observe_cities(self, acting_player)
        _update_scouting(player)
        return true
    return false

func _apply_survivors(faction_id: int, army_id: int, survivors: Dictionary) -> void:
    var armies: Dictionary = factions[faction_id].armies
    if armies[army_id].heroes != survivors.heroes or armies[army_id].troops != survivors.troops:
        _invalidate_army_orders(faction_id, [army_id])
    if survivors.heroes.is_empty():
        armies.erase(army_id)
        if _selected_armies[faction_id] == army_id:
            var remaining_ids := armies.keys()
            remaining_ids.sort()
            _selected_armies[faction_id] = 0 if remaining_ids.is_empty() else remaining_ids.front()
        return
    var shares := HeroLanes.of(armies[army_id])
    armies[army_id].heroes = survivors.heroes.duplicate(true)
    if armies[army_id].has("hero_spent"):
        Movement.inherit_group(armies[army_id], armies[army_id])
    if survivors.heroes.size() == 1:
        armies[army_id].erase("combined_number")
    # A fallen hero's troops follow the heroes who are left.
    _set_troops(armies[army_id], survivors.troops.duplicate(),
        HeroLanes.settle(survivors.heroes, shares, survivors.troops))
    armies[army_id].troop_origins = survivors.troop_origins

func _assign_surviving_origins(original: Dictionary, survivors: Dictionary) -> void:
    var roster := army_origins(original)
    var losses := {}
    for troop: String in original.troops:
        losses[troop] = original.troops[troop] - survivors.troops.get(troop, 0)
    TroopRoster.remove(roster, TroopRoster.select_counts(roster, losses))
    survivors.troop_origins = roster

func add_scenario_army(faction_id: int, army: Dictionary) -> bool:
    if campaign_outcome != CampaignOutcome.ONGOING or not factions.has(faction_id) or army.heroes.is_empty():
        return false
    var count: int = army.heroes.size() + _pending_heroes(faction_id).size()
    var hero_ids := {}
    for new_hero: Dictionary in army.heroes:
        if hero_ids.has(new_hero.id) or fallen_heroes.has(new_hero.id):
            return false
        hero_ids[new_hero.id] = true
    for owner: int in factions:
        for pending in _pending_heroes(owner):
            if hero_ids.has(pending.hero.id):
                return false
        for existing: Dictionary in factions[owner].armies.values():
            if owner == faction_id:
                count += existing.heroes.size()
            for member: Dictionary in existing.heroes:
                if hero_ids.has(member.id):
                    return false
    var used := Movement.leadership_used(army.troops)
    if count > faction_hero_limit() or army.heroes.size() > ARMY_HERO_LIMIT \
            or used < 0 or not HeroLanes.within(army.heroes, HeroLanes.of(army), {}):
        return false
    if not _is_free_army_tile(faction_id, army.tile, army.troops, army.heroes):
        return false
    var stored := army.duplicate(true)
    stored.erase("combined_number")
    _store_army(faction_id, stored)
    for hero: Dictionary in army.heroes:
        _next_hero_id = maxi(_next_hero_id, hero.id + 1)
    _update_scouting(faction_id)
    return true

# Explicit-ID merge/split contracts for fixture-backed management clients.
func preview_merge(actor: int, source_id: int, destination_id: int) -> Dictionary:
    var result := {"available": false, "reason": "unavailable", "source": source_id,
        "destination": destination_id}
    if actor != player or not factions.has(actor) or source_id == destination_id:
        return result
    var armies: Dictionary = factions[actor].armies
    if not armies.has(source_id) or not armies.has(destination_id):
        return result
    var source: Dictionary = armies[source_id]
    var destination: Dictionary = armies[destination_id]
    if not _meeting_contact(source.tile, destination.tile, source, terrain, _wall_access):
        result.reason = "not_adjacent"
        return result
    var heroes: Array = destination.heroes.duplicate(true)
    heroes.append_array(source.heroes.duplicate(true))
    if heroes.size() > ARMY_HERO_LIMIT:
        result.reason = "hero_limit"
        return result
    var troops: Dictionary = destination.troops.duplicate()
    for troop: String in source.troops:
        troops[troop] = troops.get(troop, 0) + source.troops[troop]
    var together: bool = source.tile == destination.tile
    var cost := Movement.army_step_cost(terrain, source.tile, destination.tile, source, _wall_access)
    if cost <= 0 and not together:
        result.reason = "terrain"
        return result
    if cost > Movement.army_remaining(source):
        result.reason = "insufficient_movement"
        return result
    var used := Movement.leadership_used(troops)
    if used < 0:
        result.reason = "invalid_quantity"
        return result
    if locations.get(destination.tile, {}).get("guarded", false) or not _can_stop_at(destination.tile, troops, heroes):
        result.reason = "terrain"
        return result
    var number: int = destination.get("combined_number", source.get("combined_number", 0))
    result.merge({"available": true, "reason": "", "source_revision": source.get("composition_revision", 0),
        "destination_revision": destination.get("composition_revision", 0), "source_tile": source.tile,
        "destination_tile": destination.tile, "step_cost": cost, "hero_ids": heroes.map(func(h): return h.id),
        "troops": troops, "origins": TroopRoster.combine(army_origins(destination), army_origins(source)),
        "movement_spent": Movement.greater_spent(destination.movement_spent,
            source.movement_spent if together else Movement.spend(source, cost)),
        "combined_number": number,
        "state": {"source": source.duplicate(true), "destination": destination.duplicate(true),
            "tiles": _management_tile_state(source.tile, destination.tile),
            "combined_numbers": _combined_number_state(actor)}}, true)
    return result

func merge(actor: int, source_id: int, destination_id: int, accepted: Dictionary) -> Dictionary:
    var current := preview_merge(actor, source_id, destination_id)
    if accepted != current:
        return {"success": false, "reason": "state_changed", "preview": current}
    if not current.available:
        return {"success": false, "reason": current.reason}
    if not _can_act(actor) or actions.status(self, actor).blocked != "":
        return {"success": false, "reason": "mandatory_decision"}
    var before_orders := _management_orders(actor)
    var armies: Dictionary = factions[actor].armies
    var source: Dictionary = armies[source_id]
    var destination: Dictionary = armies[destination_id]
    var incoming := source.duplicate(true)
    if current.step_cost > 0:
        Movement.pay(incoming, current.step_cost)
    var fractions := Movement.hero_fractions(destination)
    fractions.merge(Movement.hero_fractions(incoming))
    var stacks := {}
    for troop: String in destination.troops:
        stacks[troop] = Movement.stack_spent(destination, troop)
    for troop: String in incoming.troops:
        Movement.receive(stacks, destination, troop, Movement.stack_spent(incoming, troop))
    var shares := HeroLanes.of(destination)
    shares.merge(HeroLanes.of(source))
    var residents: Array = destination.heroes.map(func(hero: Dictionary) -> int: return hero.id)
    destination.heroes.append_array(source.heroes)
    _set_troops(destination, current.troops.duplicate(true), shares)
    destination.troop_origins = current.origins.duplicate(true)
    Movement.set_heroes(destination, fractions)
    Movement.set_stacks(destination, stacks)
    if source.has("combined_number"):
        destination.combined_number = source.combined_number
    _invalidate_army_orders(actor, [source_id, destination_id])
    var together: bool = source.tile == destination.tile
    if together:
        _move_excavation(actor, source_id, destination_id)
    armies.erase(source_id)
    _ensure_army_number(actor, destination)
    _selected_armies[actor] = destination_id
    if not together:
        _arrival(destination.tile, Vector2i(-100, -100), false, residents)
    actions.observe_cities(self, actor)
    _update_scouting(actor)
    _evaluate_victory()
    return _management_success(actor, [source_id, destination_id], before_orders)

func preview_split(actor: int, source_id: int, departing_hero_ids: Array, troop_origin_quantities: Dictionary,
        destination: Vector2i) -> Dictionary:
    var result := {"available": false, "reason": "unavailable", "source": source_id,
        "destination": destination, "departing_hero_ids": departing_hero_ids.duplicate()}
    if actor != player or not factions.has(actor) or not factions[actor].armies.has(source_id):
        return result
    var source: Dictionary = factions[actor].armies[source_id]
    var ids := []
    var hero_map := {}
    for member: Dictionary in source.heroes:
        hero_map[member.id] = member
    for hero_id: Variant in departing_hero_ids:
        if not hero_id is int or ids.has(hero_id) or not hero_map.has(hero_id):
            result.reason = "hero_selection"
            return result
        ids.append(hero_id)
    if ids.size() not in [1, 2] or source.heroes.size() <= ids.size():
        result.reason = "hero_selection"
        return result
    var departing_heroes := []
    var retained_heroes := []
    for member: Dictionary in source.heroes:
        if ids.has(member.id):
            departing_heroes.append(member.duplicate(true))
        else:
            retained_heroes.append(member.duplicate(true))
    var supplied := {}
    var source_origins := army_origins(source)
    for troop: Variant in troop_origin_quantities:
        if not troop is String or not Movement.TROOPS.has(troop) or not troop_origin_quantities[troop] is Dictionary:
            result.reason = "invalid_quantity"
            return result
        for origin: Variant in troop_origin_quantities[troop]:
            var quantity: Variant = troop_origin_quantities[troop][origin]
            if not origin is String or origin not in TroopRoster.ORIGINS or not quantity is int or quantity < 0 \
                    or quantity > source_origins.get(troop, {}).get(origin, 0):
                result.reason = "invalid_quantity"
                return result
            if quantity > 0:
                supplied.get_or_add(troop, {})[origin] = quantity
    var counts := {}
    var origin_batches := {}
    for troop: String in Movement.TROOPS:
        for origin: String in TroopRoster.ORIGINS:
            var quantity: int = supplied.get(troop, {}).get(origin, 0)
            if quantity > 0:
                origin_batches.get_or_add(troop, {})[origin] = quantity
                counts[troop] = counts.get(troop, 0) + quantity
    var total_origins := TroopRoster.combine(source_origins, {})
    TroopRoster.remove(total_origins, origin_batches)
    var retained_troops: Dictionary = source.troops.duplicate()
    for troop: String in counts:
        if counts[troop] > retained_troops.get(troop, 0):
            result.reason = "invalid_quantity"
            return result
        _remove_troops(retained_troops, troop, counts[troop])
    var departed := {"tile": destination, "heroes": departing_heroes, "troops": counts,
        "movement_spent": source.movement_spent}
    var retained := {"tile": source.tile, "heroes": retained_heroes, "troops": retained_troops,
        "movement_spent": source.movement_spent}
    Movement.inherit_group(departed, source)
    var departing_used := Movement.leadership_used(counts)
    var retained_used := Movement.leadership_used(retained_troops)
    if departing_used < 0 or retained_used < 0:
        result.reason = "invalid_quantity"
        return result
    var shares := HeroLanes.of(source)
    var departing_shares := HeroLanes.settle(departing_heroes, shares, counts)
    var retained_shares := HeroLanes.settle(retained_heroes, shares, retained_troops)
    if not HeroLanes.within(departing_heroes, departing_shares, shares) \
            or not HeroLanes.within(retained_heroes, retained_shares, shares):
        result.reason = "capacity"
        return result
    # Splitting in place is free: both armies stay on the square, equally tired.
    var in_place: bool = destination == source.tile
    if not _can_stop_at(source.tile, retained_troops, retained_heroes) \
            or not (_can_stop_at(destination, counts, departing_heroes) if in_place else _is_free_army_tile(actor, destination, counts, departing_heroes)):
        result.reason = "terrain"
        return result
    if not in_place:
        var cost := Movement.army_step_cost(terrain, source.tile, destination, departed, _wall_access)
        if cost <= 0:
            result.reason = "terrain"
            return result
        if cost > Movement.army_remaining(departed):
            result.reason = "insufficient_movement"
            return result
        Movement.pay(departed, cost)
    var retained_number: int = source.get("combined_number", 0) if retained_heroes.size() > 1 else 0
    var departed_number: int = source.get("combined_number", 0) if departing_heroes.size() > 1 else 0
    result.merge({"available": true, "reason": "", "source_revision": source.get("composition_revision", 0),
        "retained_hero_ids": retained_heroes.map(func(h): return h.id), "retained_troops": retained_troops,
        "retained_origins": total_origins, "retained_capacity": leadership(retained),
        "departing_troops": counts, "departing_origins": origin_batches,
        "departing_fractions": Movement.hero_fractions(departed),
        "departing_stacks": departed.get("troop_spent", {}), "departing_capacity": leadership(departed), "movement_spent": departed.movement_spent,
        "retained_combined_number": retained_number, "departing_combined_number": departed_number,
        "retained_shares": retained_shares, "departing_shares": departing_shares,
        "state": {"source": source.duplicate(true), "next_army_id": _next_army_id,
            "tiles": _management_tile_state(source.tile, destination)}}, true)
    return result

func split(actor: int, source_id: int, departing_hero_ids: Array, troop_origin_quantities: Dictionary,
        destination: Vector2i, accepted: Dictionary) -> Dictionary:
    var current := preview_split(actor, source_id, departing_hero_ids, troop_origin_quantities, destination)
    if accepted != current:
        return {"success": false, "reason": "state_changed", "preview": current}
    if not current.available:
        return {"success": false, "reason": current.reason}
    if not _can_act(actor) or actions.status(self, actor).blocked != "":
        return {"success": false, "reason": "mandatory_decision"}
    var before_orders := _management_orders(actor)
    var source: Dictionary = factions[actor].armies[source_id]
    var detached := {"tile": destination, "heroes": [], "troops": current.departing_troops.duplicate(true),
        "movement_spent": current.movement_spent, "troop_origins": current.departing_origins.duplicate(true)}
    Movement.set_stacks(detached, current.departing_stacks.duplicate())
    var retained_members := []
    for member: Dictionary in source.heroes:
        if departing_hero_ids.has(member.id):
            detached.heroes.append(member)
        else:
            retained_members.append(member)
    Movement.set_heroes(detached, current.departing_fractions)
    source.heroes = retained_members
    Movement.inherit_group(source, source)
    _set_troops(source, current.retained_troops.duplicate(true), current.retained_shares.duplicate(true))
    HeroLanes.store(detached, current.departing_shares.duplicate(true))
    source.troop_origins = current.retained_origins.duplicate(true)
    if current.retained_combined_number > 0:
        source.combined_number = current.retained_combined_number
    else:
        source.erase("combined_number")
    _invalidate_army_orders(actor, [source_id])
    var next_id := _next_army_id
    if current.departing_combined_number > 0:
        detached.combined_number = current.departing_combined_number
    _store_army(actor, detached)
    var new_id := next_id
    if detached.heroes.size() > 1:
        detached.combined_number = current.departing_combined_number
    if destination == source.tile:
        if departing_hero_ids.has(factions[actor].excavations.get(source_id, {}).get("hero")):
            _move_excavation(actor, source_id, new_id)
    else:
        _selected_armies[actor] = new_id
        _arrival(destination)
    _selected_armies[actor] = source_id
    actions.observe_cities(self, actor)
    _update_scouting(actor)
    _evaluate_victory()
    var response := _management_success(actor, [source_id, new_id], before_orders)
    response.new_army_id = new_id
    return response

## The troops the departing heroes lead themselves: where a split starts from (#888).
func own_split(actor: int, source_id: int, departing_hero_ids: Array, destination: Vector2i) -> Dictionary:
    if actor != player or not factions.has(actor) or not factions[actor].armies.has(source_id):
        return {"available": false, "reason": "unavailable"}
    var source: Dictionary = factions[actor].armies[source_id]
    var shares := HeroLanes.of(source)
    var leaving := {}
    for hero_id: Variant in departing_hero_ids:
        for troop: String in shares.get(hero_id, {}):
            leaving[troop] = leaving.get(troop, 0) + shares[hero_id][troop]
    var preview := preview_split(actor, source_id, departing_hero_ids,
        TroopRoster.select_counts(army_origins(source), leaving), destination)
    return preview if preview.available else proportional_split(actor, source_id, departing_hero_ids, destination)

## The same share of every troop, by the leadership that leaves.
func proportional_split(actor: int, source_id: int, departing_hero_ids: Array, destination: Vector2i) -> Dictionary:
    if actor != player or not factions.has(actor) or not factions[actor].armies.has(source_id):
        return {"available": false, "reason": "unavailable"}
    var source: Dictionary = factions[actor].armies[source_id]
    var total := leadership(source)
    var leaving := leadership({"heroes": source.heroes.filter(func(h): return departing_hero_ids.has(h.id))})
    var staying := leadership({"heroes": source.heroes.filter(func(h): return not departing_hero_ids.has(h.id))})
    var share := {}
    for troop: String in source.troops:
        @warning_ignore("integer_division")
        share[troop] = int(source.troops[troop]) * leaving / maxi(total, 1)
    # Rounding down can leave too many behind in a full army; the lightest troops make up the difference.
    var weight := func(troop: String) -> int: return Movement.TROOPS[troop].get("leadership", 0)
    var lightest: Array = source.troops.keys()
    lightest.sort_custom(func(a: String, b: String) -> bool:
        return weight.call(a) < weight.call(b) or (weight.call(a) == weight.call(b) and a < b))
    var excess := Movement.leadership_used(source.troops) - Movement.leadership_used(share) - staying
    for troop: String in lightest:
        while excess > 0 and weight.call(troop) > 0 and share[troop] < source.troops[troop]:
            share[troop] += 1
            excess -= weight.call(troop)
    var preview := preview_split(actor, source_id, departing_hero_ids,
        TroopRoster.select_counts(army_origins(source), share), destination)
    return preview if preview.available else suggest_split_distribution(actor, source_id, departing_hero_ids, destination)

func suggest_split_distribution(actor: int, source_id: int, departing_hero_ids: Array,
        destination: Vector2i) -> Dictionary:
    if actor != player or not factions.has(actor) or not factions[actor].armies.has(source_id):
        return {"available": false, "reason": "unavailable"}
    var source: Dictionary = factions[actor].armies[source_id]
    var capacity := leadership({"heroes": source.heroes.filter(func(h): return departing_hero_ids.has(h.id))})
    var total_capacity := leadership(source)
    var total_used := Movement.leadership_used(source.troops)
    var best := {}
    var best_distance := 2147483647
    var best_used := 2147483647
    # Keep departure speed alongside leadership and flight composition: equal
    # weight allocations can have different remaining movement.
    var totals := {Vector3i.ZERO: {}}
    for troop: String in Movement.TROOPS:
        var weight: int = Movement.TROOPS[troop].get("leadership", 0)
        if weight <= 0:
            continue
        var expanded := {}
        var flies: bool = Movement.TROOPS[troop].flies
        for encoded: Vector3i in totals:
            var used: int = encoded.x
            var mask: int = encoded.y
            for quantity in range(0, mini(source.troops.get(troop, 0), capacity / weight) + 1):
                var next_used := used + quantity * weight
                if next_used > capacity:
                    continue
                var next_mask := mask
                if quantity > 0:
                    next_mask |= 2 if flies else 1
                if source.troops.get(troop, 0) - quantity > 0:
                    next_mask |= 8 if flies else 4
                var speed: int = encoded.z
                if quantity > 0:
                    var points: int = Movement.TROOPS[troop].points
                    speed = points if speed == 0 else mini(speed, points)
                var key := Vector3i(next_used, next_mask, speed)
                if expanded.has(key):
                    continue
                var allocation: Dictionary = totals[encoded].duplicate()
                if quantity > 0:
                    allocation[troop] = quantity
                expanded[key] = allocation
        totals = expanded
    # A side with a Master of the Wild may stay over water with any troops (#892).
    var retained_heroes: Array = source.heroes.filter(func(hero: Dictionary) -> bool: return hero.id not in departing_hero_ids)
    var departing_heroes: Array = source.heroes.filter(func(hero: Dictionary) -> bool: return hero.id in departing_hero_ids)
    var retained_has_ground := not Movement.is_ground_passable(terrain, source.tile) \
        and not Movement.crosses(Movement.terrain_relief(retained_heroes))
    var departing_has_ground := not Movement.is_ground_passable(terrain, destination) \
        and not Movement.crosses(Movement.terrain_relief(departing_heroes))
    for encoded: Vector3i in totals:
        var used: int = encoded.x
        var mask: int = encoded.y
        if retained_has_ground and mask & 4 != 0:
            continue
        if departing_has_ground and mask & 1 != 0:
            continue
        if retained_has_ground and mask & 8 == 0:
            continue
        if departing_has_ground and mask & 2 == 0:
            continue
        var distance: int = abs(used * total_capacity - total_used * capacity)
        if distance > best_distance or (distance == best_distance and used >= best_used):
            continue
        var batches := TroopRoster.select_counts(army_origins(source), totals[encoded])
        var candidate := preview_split(actor, source_id, departing_hero_ids, batches, destination)
        if not candidate.available:
            continue
        best_distance = distance
        best_used = used
        best = candidate
    return best if not best.is_empty() else preview_split(actor, source_id, departing_hero_ids, {}, destination)

func merge_with_army(acting_player: int, target_id: int) -> bool:
    if not _can_act(acting_player) or target_id == _selected_armies[player]:
        return false
    var source_id: int = _selected_armies[player]
    var preview := preview_merge(acting_player, source_id, target_id)
    return preview.available and merge(acting_player, source_id, target_id, preview).success

func split_army(acting_player: int, hero_id: int, troops: Dictionary, destination: Vector2i) -> bool:
    if not _can_act(acting_player):
        return false
    var source := selected_army(player)
    if source.is_empty() or source.heroes.size() < 2:
        return false
    var roster := army_origins(source)
    for troop: Variant in troops:
        if not troop is String or not troops[troop] is int or troops[troop] <= 0 \
                or troops[troop] > source.troops.get(troop, 0):
            return false
    var batches := TroopRoster.select_counts(roster, troops)
    var source_id: int = _selected_armies[player]
    var preview := preview_split(acting_player, source_id, [hero_id], batches, destination)
    return preview.available and split(acting_player, source_id, [hero_id], batches, destination, preview).success

func _ensure_army_number(faction_id: int, army: Dictionary) -> void:
    if army.heroes.size() < 2:
        army.erase("combined_number")
        return
    if army.has("combined_number"):
        return
    var used := {}
    for other: Dictionary in factions[faction_id].armies.values():
        if other.has("combined_number"):
            used[other.combined_number] = true
    var number := 1
    while used.has(number):
        number += 1
    army.combined_number = number

func army_display_name(faction_id: int, army_id: int, viewer_id: int) -> String:
    if viewer_id != faction_id:
        return ""
    var army: Dictionary = factions.get(faction_id, {}).get("armies", {}).get(army_id, {})
    if army.is_empty():
        return ""
    return "Army %d" % army.combined_number if army.heroes.size() > 1 else army.heroes[0].name

func _invalidate_army_orders(faction_id: int, army_ids: Array) -> void:
    for army_id: int in army_ids:
        var army: Dictionary = factions[faction_id].armies.get(army_id, {})
        if not army.is_empty():
            army.composition_revision = army.get("composition_revision", 0) + 1
    for seat: int in _targeted_attacks.keys():
        var target: Dictionary = _targeted_attacks[seat].get("target", {})
        if target.get("kind") == "field" and target.get("faction") == faction_id and target.get("army") in army_ids:
            _targeted_attacks.erase(seat)
    if _targeted_attacks.get(faction_id, {}).get("army", 0) in army_ids:
        _targeted_attacks.erase(faction_id)
    if _neutral_approaches.get(faction_id, {}).get("army", 0) in army_ids:
        _neutral_approaches.erase(faction_id)

func _store_army(faction_id: int, army: Dictionary) -> void:
    _ensure_army_number(faction_id, army)
    if not army.has("hero_troops"):
        HeroLanes.store(army, HeroLanes.of(army))
    factions[faction_id].armies[_next_army_id] = army
    _next_army_id += 1

func _army_holds_air(army: Dictionary) -> bool:
    return Movement.holds_air(army.troops, army.heroes)

func _can_stop_at(tile: Vector2i, troops: Dictionary, heroes: Array) -> bool:
    return not is_wall(tile) and terrain.has(tile) \
        and (Movement.is_ground_passable(terrain, tile) or Movement.holds_air(troops, heroes))

func _is_free_army_tile(faction_id: int, tile: Vector2i, troops: Dictionary, heroes := []) -> bool:
    return not _hostile_watch(faction_id, tile) and _can_stop_at(tile, troops, heroes) and not _is_hostile_settlement(faction_id, tile) \
        and _army_faction_at(tile) == 0 \
        and not locations.get(tile, {}).get("guarded", false)

func movement_left(faction_id: int) -> int:
    var army := selected_army(faction_id)
    return 0 if army.is_empty() else Movement.army_remaining(army)

# Read-only explicit-ID queries. Non-owners receive the same unavailable result
# regardless of whether an army exists, so this cannot probe hidden forces.
func army_strength(faction_id: int, army_id: int, viewer_id: int, context := "field") -> Dictionary:
    var result := {"available": false, "scale": 1, "context": context, "reason": "unavailable"}
    if context != "field" or viewer_id != faction_id or not factions.has(faction_id):
        return result
    var army: Dictionary = factions[faction_id].armies.get(army_id, {})
    if army.is_empty() or not Battle._supported(army):
        return result
    result.available = true
    result.reason = ""
    result.value = Battle.army_power(army).total
    return result

func settlement_defense_strength(faction_id: int, tile: Vector2i, viewer_id: int) -> Dictionary:
    var result := {"available": false, "scale": 10, "context": "settlement_defense", "reason": "unavailable"}
    if viewer_id != faction_id or not factions.has(faction_id):
        return result
    var settlement := settlement_at(tile)
    if settlement.is_empty() or settlement.owner != faction_id:
        return result
    var defense := _settlement_defense(settlement, defending_army_id(faction_id, tile))
    if not Battle._supported(defense.force):
        return result
    result.available = true
    result.reason = ""
    result.value = int(floor(Battle._power(Battle._combatants(defense.force), defense.walls, false, true) / 10.0 + 0.5))
    return result

func army_movement(faction_id: int, army_id: int, viewer_id: int) -> Dictionary:
    var result := {"available": false, "reason": "unavailable"}
    if viewer_id != faction_id or not factions.has(faction_id):
        return result
    var army: Dictionary = factions[faction_id].armies.get(army_id, {})
    if army.is_empty():
        return result
    var spent: Vector2i = army.movement_spent
    var maximum := Movement.army_allowance(army)
    if army.has("troop_spent"):
        spent = Vector2i(maximum - Movement.army_remaining(army), maximum)
    var numerator := maximum * (spent.y - spent.x)
    result = {"available": true, "reason": "", "remaining_numerator": numerator,
        "remaining_denominator": spent.y, "maximum_units": maximum,
        "spendable_units": Movement.army_remaining(army)}
    return result

# Stable roster order does not depend on the currently selected army.
func army_roster(faction_id: int, viewer_id: int) -> Array:
    if faction_id != viewer_id or not factions.has(faction_id):
        return []
    var ids: Array = factions[faction_id].armies.keys()
    ids.sort()
    return ids

func navigate_army(faction_id: int, current_id: int, direction: int, available_only := false) -> int:
    if not _can_act(faction_id) or direction not in [-1, 1]:
        return 0
    var ids := army_roster(faction_id, faction_id)
    if ids.is_empty():
        return 0
    var index := ids.find(current_id)
    if index == -1:
        index = -1 if direction == 1 else 0
    for offset in range(1, ids.size() + 1):
        var id: int = ids[posmod(index + direction * offset, ids.size())]
        if not available_only or army_can_move(faction_id, id):
            return id
    return 0

func settlement_roster(faction_id: int, viewer_id: int) -> Array:
    var gates := []
    if faction_id != viewer_id or not factions.has(faction_id):
        return gates
    for settlement: Dictionary in settlements():
        if settlement.owner == faction_id:
            gates.append(settlement.tile)
    gates.sort()
    return gates

func navigate_settlement(faction_id: int, current: Vector2i, direction: int, actionable_only := false) -> Variant:
    if not _can_act(faction_id) or direction not in [-1, 1]:
        return null
    var gates := settlement_roster(faction_id, faction_id)
    if gates.is_empty():
        return null
    var index := gates.find(current)
    if index == -1:
        index = -1 if direction == 1 else 0
    for offset in range(1, gates.size() + 1):
        var gate: Vector2i = gates[posmod(index + direction * offset, gates.size())]
        if not actionable_only or (not actions.city_dismissed(self, faction_id, settlement_at(gate)) and actions._city(self, faction_id, settlement_at(gate))):
            return gate
    return null

# Interaction cannot cross a wall corner, even for flying armies.
func _meeting_contact(from: Vector2i, to: Vector2i, army: Dictionary, known: Dictionary, access: Dictionary) -> bool:
    if from == to:
        return access.get(from) != TileAccess.WALL
    var offset := to - from
    if offset not in Movement.DIRECTIONS or access.get(from) == TileAccess.WALL or access.get(to) == TileAccess.WALL:
        return false
    var gates: Dictionary = access.get(Movement.GATE_FACING, {})
    if not gates.has(from) and not gates.has(to) and offset.x != 0 and offset.y != 0 and (access.get(from + Vector2i(offset.x, 0)) == TileAccess.WALL \
            or access.get(from + Vector2i(0, offset.y)) == TileAccess.WALL):
        return false
    return Movement.army_step_cost(known, from, to, army, access) > 0

func _management_orders(actor: int) -> Array:
    var result := []
    if _targeted_attacks.has(actor):
        result.append("targeted_attack")
    if _neutral_approaches.has(actor):
        result.append("neutral_approach")
    return result

func _management_success(actor: int, affected: Array, previous_orders: Array) -> Dictionary:
    var current_orders := _management_orders(actor)
    var invalidated := previous_orders.filter(func(order): return order not in current_orders)
    var refreshed := {}
    for entity: Variant in affected:
        if entity is int and factions[actor].armies.has(entity):
            refreshed[entity] = {"strength": army_strength(actor, entity, actor),
                "movement": army_movement(actor, entity, actor)}
        elif entity is Vector2i:
            refreshed[entity] = {"defense": settlement_defense_strength(actor, entity, actor)}
    return {"success": true, "reason": "", "affected": affected,
        "selection_successor": _selected_armies[actor], "invalidated_orders": invalidated,
        "refreshed": refreshed}

func _management_tile_state(first: Vector2i, second: Vector2i) -> Dictionary:
    var tiles := [first, second]
    var offset := second - first
    if offset.x != 0 and offset.y != 0:
        tiles.append(first + Vector2i(offset.x, 0))
        tiles.append(first + Vector2i(0, offset.y))
    var state := {}
    for tile: Vector2i in tiles:
        var settlement := settlement_at(tile)
        state[tile] = {"terrain": terrain.get(tile, -1), "wall": _wall_access.get(tile, -1),
            "occupant": _army_faction_at(tile), "guarded": locations.get(tile, {}).get("guarded", false),
            "owner": settlement.get("owner", 0)}
    return state

func _combined_number_state(faction_id: int) -> Dictionary:
    var state := {}
    for army_id: int in factions[faction_id].armies:
        var army: Dictionary = factions[faction_id].armies[army_id]
        if army.has("combined_number"):
            state[army_id] = army.combined_number
    return state

# Origin batches are explicit so a partial transfer cannot silently change provenance.
func preview_troops(actor: int, source_id: int, target_id: int, batches: Dictionary, viewer_id := 0) -> Dictionary:
    var rejected := {"available": false, "reason": "unavailable"}
    var viewer: int = player if viewer_id == 0 else viewer_id
    if actor != viewer or not factions.has(actor) or source_id == target_id:
        return rejected
    var armies: Dictionary = factions[actor].armies
    if not armies.has(source_id) or not armies.has(target_id):
        return rejected
    var source: Dictionary = armies[source_id]
    var target: Dictionary = armies[target_id]
    if not _meeting_contact(source.tile, target.tile, source, terrain, _wall_access):
        return {"available": false, "reason": "not_adjacent"}
    var source_roster := army_origins(source)
    var source_troops: Dictionary = source.troops.duplicate()
    var target_troops: Dictionary = target.troops.duplicate()
    var moved := 0
    for troop: Variant in batches:
        if not troop is String or not batches[troop] is Dictionary or batches[troop].is_empty():
            return {"available": false, "reason": "invalid_quantity"}
        var count := 0
        for origin: Variant in batches[troop]:
            var quantity: Variant = batches[troop][origin]
            if not origin is String or origin not in TroopRoster.ORIGINS or not quantity is int or quantity <= 0 \
                    or quantity > source_roster.get(troop, {}).get(origin, 0):
                return {"available": false, "reason": "invalid_quantity"}
            count += quantity
        _remove_troops(source_troops, troop, count)
        target_troops[troop] = target_troops.get(troop, 0) + count
        moved += count
    if moved == 0:
        return {"available": false, "reason": "invalid_quantity"}
    var source_used := Movement.leadership_used(source_troops)
    var target_used := Movement.leadership_used(target_troops)
    if source_used < 0 or target_used < 0 or HeroLanes.arrange(target, target_troops).is_empty():
        return {"available": false, "reason": "capacity"}
    if not _can_stop_at(source.tile, source_troops, source.heroes) or not _can_stop_at(target.tile, target_troops, target.heroes):
        return {"available": false, "reason": "terrain"}
    TroopRoster.remove(source_roster, batches)
    var stacks: Dictionary = target.get("troop_spent", {}).duplicate()
    for troop: String in batches:
        Movement.receive(stacks, target, troop, Movement.stack_spent(source, troop))
    return {"available": true, "reason": "", "source": source_id, "target": target_id,
        "batches": batches.duplicate(true), "source_before": source.duplicate(true),
        "target_before": target.duplicate(true), "source_troops": source_troops,
        "target_troops": target_troops, "source_origins": source_roster,
        "target_origins": TroopRoster.combine(army_origins(target), batches),
        "target_spent": target.movement_spent, "stacks": stacks}

func transfer_troops(actor: int, source_id: int, target_id: int, batches: Dictionary,
        accepted: Dictionary) -> Dictionary:
    var current := preview_troops(actor, source_id, target_id, batches)
    if accepted != current:
        return {"success": false, "reason": "state_changed", "preview": current}
    if not current.available:
        return {"success": false, "reason": current.reason}
    if actions.status(self, actor).blocked != "":
        return {"success": false, "reason": "mandatory_decision"}
    var previous_orders := _management_orders(actor)
    var source: Dictionary = factions[actor].armies[source_id]
    var target: Dictionary = factions[actor].armies[target_id]
    _set_troops(source, current.source_troops.duplicate(true))
    _set_troops(target, current.target_troops.duplicate(true))
    source.troop_origins = current.source_origins.duplicate(true)
    target.troop_origins = current.target_origins.duplicate(true)
    Movement.set_stacks(target, current.stacks.duplicate())
    _invalidate_army_orders(actor, [source_id, target_id])
    actions.observe_cities(self, actor)
    _update_scouting(actor)
    return _management_success(actor, [source_id, target_id], previous_orders)

## Limits for the exchange screens (#658). A side is an army ID, or the gate of a city for its garrison. Every answer
## comes from the preview the transfer itself uses, so it cannot disagree with what the transfer accepts.
func _preview_exchange(actor: int, from: Variant, to: Variant, batches: Dictionary, viewer: int) -> Dictionary:
    if from is Vector2i and to is int:
        return preview_garrison_transfer(actor, to, from, true, batches, viewer)
    if from is int and to is Vector2i:
        return preview_garrison_transfer(actor, from, to, false, batches, viewer)
    if from is int and to is int:
        return preview_troops(actor, from, to, batches, viewer)
    return {"available": false, "reason": "unavailable"}

# The troops of one side with their room, or nothing for anybody but their owner.
func _exchange_side(actor: int, side: Variant, viewer: int) -> Dictionary:
    if actor != viewer or not factions.has(actor):
        return {}
    if side is Vector2i:
        var city := settlement_at(side)
        return {} if city.get("owner") != actor else {"troops": city.garrison, "origins": garrison_origins(city),
            "capacity": city.garrison_capacity}
    var army: Dictionary = factions[actor].armies.get(side, {})
    return {} if army.is_empty() else {"troops": army.troops, "origins": army_origins(army),
        "capacity": leadership(army), "movement": Movement.army_remaining(army)}

## How many of one troop type can move, and what keeps the rest: "capacity", "terrain" or a reason nothing can move.
## short_one and short_all are the leadership the receiver must free for one more troop and for all that can leave.
func exchange_limit(actor: int, from: Variant, to: Variant, troop: String, viewer_id := 0) -> Dictionary:
    var viewer: int = player if viewer_id == 0 else viewer_id
    var source := _exchange_side(actor, from, viewer)
    var target := _exchange_side(actor, to, viewer)
    if source.is_empty() or target.is_empty():
        return {"max": 0, "held": 0, "reason": "unavailable", "short_one": 0, "short_all": 0}
    var held: int = source.troops.get(troop, 0)
    var result := {"max": held, "held": held, "reason": "", "short_one": 0, "short_all": 0}
    if held == 0:
        return result
    var whole := _preview_exchange(actor, from, to, {troop: source.origins[troop]}, viewer)
    if whole.available:
        return result
    # Below the whole stack the terrain answer is the same for every number and only leadership grows with it.
    var low := 1
    var high := held - 1
    result.max = 0
    result.reason = whole.reason
    while low <= high:
        @warning_ignore("integer_division")
        var mid := (low + high) / 2
        var preview := _preview_exchange(actor, from, to, TroopRoster.select_counts(source.origins, {troop: mid}), viewer)
        if preview.available:
            result.max = mid
            low = mid + 1
        else:
            result.reason = preview.reason
            high = mid - 1
    # Over water the last flyer cannot leave its army, however much leadership the receiver frees.
    var can_leave := held
    if from is int:
        var rest: Dictionary = source.troops.duplicate()
        rest.erase(troop)
        if not _can_stop_at(factions[actor].armies[from].tile, rest, factions[actor].armies[from].heroes):
            can_leave = held - 1
    if result.reason == "capacity" and result.max == can_leave:
        result.reason = "terrain"
    if result.reason == "capacity":
        var each: int = Movement.TROOPS.get(troop, {}).get("leadership", 0)
        var room: int = target.capacity - Movement.leadership_used(target.troops) - result.max * each
        if to is int:
            # Room is no use in pieces: what counts is the hero who comes closest to taking one more.
            room = -each
            for row: Array in HeroLanes.rooms(factions[actor].armies[to]):
                room = maxi(room, row[1] % maxi(1, each))
            if factions[actor].armies[to].heroes.size() == 1:
                room = target.capacity - Movement.leadership_used(target.troops) - result.max * each
        result.short_one = maxi(0, each - room)
        result.short_all = maxi(0, (can_leave - result.max) * each - room)
    return result

## One chosen number: whether it can move, the batches to hand to the transfer, and the receiving army's movement now
## and afterwards. A garrison has no movement, so both are 0 when it receives.
func exchange_quote(actor: int, from: Variant, to: Variant, troop: String, quantity: int, viewer_id := 0) -> Dictionary:
    var viewer: int = player if viewer_id == 0 else viewer_id
    var source := _exchange_side(actor, from, viewer)
    var target := _exchange_side(actor, to, viewer)
    var result := {"available": false, "reason": "unavailable", "batches": {}, "movement_now": 0, "movement_left": 0}
    if source.is_empty() or target.is_empty():
        return result
    result.movement_now = target.get("movement", 0)
    result.movement_left = result.movement_now
    if quantity <= 0 or quantity > source.troops.get(troop, 0):
        result.reason = "invalid_quantity"
        return result
    result.batches = TroopRoster.select_counts(source.origins, {troop: quantity})
    var preview := _preview_exchange(actor, from, to, result.batches, viewer)
    result.available = preview.available
    result.reason = preview.reason
    if preview.available and to is int:
        var projected := {"heroes": factions[actor].armies[to].heroes,
            "troops": preview.army_troops if from is Vector2i else preview.target_troops,
            "movement_spent": preview.spent if from is Vector2i else preview.target_spent}
        Movement.set_stacks(projected, preview.stacks.duplicate())
        result.movement_left = Movement.army_remaining(projected)
    return result

## Involuntary overflow may decrease but never increase.
func exchange_capacity(army: Dictionary) -> int:
    return maxi(leadership(army), Movement.leadership_used(army.troops))


## One side of the troop screens (#888): a hero, by ID, or a garrison, by the gate of its city. {} for anybody but the owner.
## `movement` is what the troops and the hero have left today, in quarter points; the army moves as far as its slowest part.
func lane(actor: int, side: Variant, viewer_id := 0) -> Dictionary:
    if actor != (player if viewer_id == 0 else viewer_id) or not factions.has(actor):
        return {}
    if side is Vector2i:
        var city := settlement_at(side)
        if city.get("owner") != actor:
            return {}
        var moves := {}
        for troop: String in city.garrison:
            moves[troop] = Movement.remaining(Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT, _garrison_spent(city.garrison_fatigue, troop))
        return {"side": side, "army": 0, "hero": {}, "troops": city.garrison.duplicate(), "capacity": city.garrison_capacity,
            "used": Movement.leadership_used(city.garrison), "power": Battle.army_power({"troops": city.garrison, "heroes": []}).total,
            "movement": moves}
    var place := _owned_hero_location(actor, side) if side is int else {}
    if place.is_empty():
        return {}
    var troops: Dictionary = HeroLanes.of(place.army)[side]
    var left := {}
    for troop: String in troops:
        left[troop] = Movement.remaining(Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT, Movement.stack_spent(place.army, troop))
    left["hero"] = Movement.army_remaining({"heroes": [place.hero], "troops": {}, "movement_spent": Movement.hero_fractions(place.army)[side]})
    return {"side": side, "army": place.army_id, "hero": place.hero, "troops": troops.duplicate(),
        "capacity": HeroLanes.capacity(place.hero), "used": Movement.leadership_used(troops),
        "power": Battle.army_power({"troops": troops, "heroes": [place.hero]}).total, "movement": left}

## How many of a lane's troops may go to the other side. Over water the last flyer cannot leave its army.
func can_leave(actor: int, from: Variant, to: Variant, troop: String) -> int:
    var source := lane(actor, from)
    var held: int = source.get("troops", {}).get(troop, 0)
    if held == 0 or source.army == 0 or source.army == lane(actor, to).get("army", 0):
        return held
    var army: Dictionary = factions[actor].armies[source.army]
    var rest: Dictionary = army.troops.duplicate()
    rest[troop] -= held
    if rest[troop] == 0:
        rest.erase(troop)
    return held if _can_stop_at(army.tile, rest, army.heroes) else held - 1

## The heroes on a square, army by army in the order the armies were raised.
func heroes_at(actor: int, tile: Vector2i) -> Array[int]:
    var ids: Array[int] = []
    var armies := army_ids_at(actor, tile)
    armies.sort()
    for army_id: int in armies:
        for hero: Dictionary in factions[actor].armies[army_id].heroes:
            ids.append(hero.id)
    return ids

## Give two lanes these troops at once: a move, a division, a swap and every way of sharing out are the same command.
## Between them the lanes must hold exactly what they hold now. `tired` lists who has fewer moves left because tired
## troops join them: {"army": ID, "troop": name} or {"gate": tile, "troop": name}; or because they join tired ones: {"moving": side they
## leave, "troop": name}. Each has `before` and `after` in quarter points.
func preview_lanes(actor: int, first: Variant, second: Variant, after: Array, viewer_id := 0) -> Dictionary:
    var sides := [first, second]
    var now := [lane(actor, first, viewer_id), lane(actor, second, viewer_id)]
    if now.any(func(row: Dictionary) -> bool: return row.is_empty()) or is_same(first, second) or after.size() != 2 \
            or (first is Vector2i and second is Vector2i):
        return {"available": false, "reason": "unavailable"}
    var balance := {}
    for index in 2:
        if not after[index] is Dictionary:
            return {"available": false, "reason": "invalid_quantity"}
        for troop: String in now[index].troops:
            balance[troop] = balance.get(troop, 0) + now[index].troops[troop]
    for counts: Dictionary in after:
        for troop: Variant in counts:
            if not balance.has(troop) or not counts[troop] is int or counts[troop] <= 0:
                return {"available": false, "reason": "invalid_quantity"}
            balance[troop] -= counts[troop]
    if balance.values().any(func(count: int) -> bool: return count != 0):
        return {"available": false, "reason": "invalid_quantity"}
    var together: bool = now[0].army == now[1].army
    var gate: Variant = first if first is Vector2i else second if second is Vector2i else null
    if gate != null:
        if not army_ids_at(actor, gate).has(maxi(now[0].army, now[1].army)):
            return {"available": false, "reason": "not_local"}
    elif not together and not can_exchange(actor, now[0].army, now[1].army, viewer_id):
        return {"available": false, "reason": "not_adjacent"}
    for index in 2:
        var used := Movement.leadership_used(after[index])
        if used < 0 or used > maxi(now[index].capacity, now[index].used):
            return {"available": false, "reason": "capacity", "side": sides[index], "shortfall": maxi(0, used - now[index].capacity)}
    var result := {"available": true, "reason": "", "sides": sides, "after": after.duplicate(true), "armies": {}, "tired": []}
    var armies: Dictionary = factions[actor].armies
    var city := settlement_at(gate) if gate != null else {}
    if gate != null:
        result.city = {"garrison": {}, "origins": garrison_origins(city), "fatigue": city.garrison_fatigue.duplicate(true)}
    for row: Dictionary in now:
        if row.army != 0 and not result.armies.has(row.army):
            var army: Dictionary = armies[row.army]
            result.armies[row.army] = {"before": army.duplicate(true), "shares": HeroLanes.of(army),
                "origins": army_origins(army), "spent": army.movement_spent, "stacks": army.get("troop_spent", {}).duplicate()}
    for index in 2:
        if now[index].army != 0:
            result.armies[now[index].army].shares[sides[index]] = after[index].duplicate()
        else:
            result.city.garrison = after[index].duplicate()
    if not together:
        _move_between_lanes(result, now, after, city, armies)
    for army_id: int in result.armies:
        var change: Dictionary = result.armies[army_id]
        change.troops = {}
        for share: Dictionary in change.shares.values():
            for troop: String in share:
                change.troops[troop] = change.troops.get(troop, 0) + share[troop]
        if not _can_stop_at(armies[army_id].tile, change.troops, armies[army_id].heroes):
            return {"available": false, "reason": "terrain"}
    if not together:
        for index in 2:
            var from: Dictionary = now[1 - index]
            for troop: String in after[index]:
                if after[index][troop] <= now[index].troops.get(troop, 0):
                    continue
                var spent: Vector2i = _garrison_spent(result.city.fatigue, troop) if now[index].army == 0 \
                    else result.armies[now[index].army].stacks[troop]
                var left := Movement.remaining(Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT, spent)
                if left < from.movement[troop]:
                    result.tired.append({"moving": sides[1 - index], "troop": troop, "before": from.movement[troop], "after": left})
    if gate != null:
        result.city.before = city.duplicate(true)
    return result

# Origins and spent movement of whatever changes hands. Every kind of troop goes one way only.
func _move_between_lanes(result: Dictionary, now: Array, after: Array, city: Dictionary, armies: Dictionary) -> void:
    for index in 2:
        var to: Dictionary = result.city if now[index].army == 0 else result.armies[now[index].army]
        var from: Dictionary = result.city if now[1 - index].army == 0 else result.armies[now[1 - index].army]
        for troop: String in after[index]:
            var stood: int = now[index].troops.get(troop, 0)
            var gain: int = after[index][troop] - stood
            if gain <= 0:
                continue
            var moved := TroopRoster.select_counts(from.origins, {troop: gain})
            TroopRoster.remove(from.origins, moved)
            to.origins = TroopRoster.combine(to.origins, moved)
            if now[index].army == 0:
                var arriving := Movement.stack_spent(armies[now[1 - index].army], troop)
                var before := _garrison_spent(city.garrison_fatigue, troop)
                _tire_garrison(to.fatigue, troop, after[index][troop], arriving)
                var points: int = Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT
                if stood > 0 and Movement.remaining(points, arriving) < Movement.remaining(points, before):
                    result.tired.append({"gate": city.tile, "troop": troop, "before": Movement.remaining(points, before),
                        "after": Movement.remaining(points, arriving)})
            else:
                var arriving := _take_garrison_batches(from.fatigue, troop, gain, city.garrison[troop]) if now[1 - index].army == 0 \
                    else Movement.stack_spent(armies[now[1 - index].army], troop)
                var army: Dictionary = armies[now[index].army]
                Movement.receive(to.stacks, army, troop, arriving)
                if army.troops.get(troop, 0) > 0:
                    var points: int = Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT
                    var before := Movement.remaining(points, Movement.stack_spent(army, troop))
                    var left := Movement.remaining(points, to.stacks[troop])
                    if left < before:
                        result.tired.append({"army": now[index].army, "troop": troop, "before": before, "after": left})

func change_lanes(actor: int, accepted: Dictionary) -> Dictionary:
    if not accepted.get("sides") is Array or accepted.sides.size() != 2 or not accepted.get("after") is Array:
        return {"success": false, "reason": "invalid_preview"}
    var current := preview_lanes(actor, accepted.sides[0], accepted.sides[1], accepted.after)
    if current != accepted:
        return {"success": false, "reason": "state_changed", "preview": current}
    if not _can_act(actor) or actions.status(self, actor).blocked != "":
        return {"success": false, "reason": "mandatory_decision"}
    var previous_orders := _management_orders(actor)
    var affected: Array = current.armies.keys()
    for army_id: int in affected:
        var army: Dictionary = factions[actor].armies[army_id]
        var change: Dictionary = current.armies[army_id]
        _set_troops(army, change.troops, change.shares)
        army.troop_origins = change.origins
        Movement.set_stacks(army, change.stacks.duplicate())
    _invalidate_army_orders(actor, affected)
    if current.has("city"):
        var gate: Vector2i = current.sides[0] if current.sides[0] is Vector2i else current.sides[1]
        var city := settlement_at(gate)
        city.garrison = current.city.garrison
        city.garrison_origins = current.city.origins
        city.garrison_fatigue = current.city.fatigue
        affected.append(gate)
    actions.observe_cities(self, actor)
    _update_scouting(actor)
    return _management_success(actor, affected, previous_orders)

## Whether two armies can hand troops and artifacts over in both directions, so that everything can also go back.
func can_exchange(actor: int, first_id: int, second_id: int, viewer_id := 0) -> bool:
    var viewer: int = player if viewer_id == 0 else viewer_id
    if actor != viewer or not factions.has(actor) or first_id == second_id:
        return false
    var armies: Dictionary = factions[actor].armies
    if not armies.has(first_id) or not armies.has(second_id):
        return false
    var first: Dictionary = armies[first_id]
    var second: Dictionary = armies[second_id]
    return _meeting_contact(first.tile, second.tile, first, terrain, _wall_access) \
        and _meeting_contact(second.tile, first.tile, second, terrain, _wall_access)

func preview_garrison_transfer(actor: int, army_id: int, gate: Vector2i, to_army: bool,
        batches: Dictionary, viewer_id := 0) -> Dictionary:
    var viewer: int = player if viewer_id == 0 else viewer_id
    if actor != viewer or not factions.has(actor):
        return {"available": false, "reason": "unavailable"}
    var city := settlement_at(gate)
    if city.get("owner") != actor or not army_ids_at(actor, gate).has(army_id):
        return {"available": false, "reason": "not_local"}
    var army: Dictionary = factions[actor].armies[army_id]
    var army_troops: Dictionary = army.troops.duplicate()
    var city_troops: Dictionary = city.garrison.duplicate()
    var army_roster := army_origins(army)
    var city_roster := garrison_origins(city)
    var source_troops := city_troops if to_army else army_troops
    var destination_troops := army_troops if to_army else city_troops
    var source_roster := city_roster if to_army else army_roster
    var destination_roster := army_roster if to_army else city_roster
    var fatigue: Dictionary = city.garrison_fatigue.duplicate(true)
    var spent: Vector2i = army.movement_spent
    var stacks: Dictionary = army.get("troop_spent", {}).duplicate()
    var total := 0
    for troop: Variant in batches:
        if not troop is String or not batches[troop] is Dictionary or batches[troop].is_empty():
            return {"available": false, "reason": "invalid_quantity"}
        var count := 0
        for origin: Variant in batches[troop]:
            var quantity: Variant = batches[troop][origin]
            if not origin is String or origin not in TroopRoster.ORIGINS or not quantity is int or quantity <= 0 \
                    or quantity > source_roster.get(troop, {}).get(origin, 0):
                return {"available": false, "reason": "invalid_quantity"}
            count += quantity
        if to_army:
            Movement.receive(stacks, army, troop, _take_garrison_batches(fatigue, troop, count, source_troops[troop]))
        else:
            _tire_garrison(fatigue, troop, destination_troops.get(troop, 0) + count, Movement.stack_spent(army, troop))
        _remove_troops(source_troops, troop, count)
        destination_troops[troop] = destination_troops.get(troop, 0) + count
        total += count
    if total == 0:
        return {"available": false, "reason": "invalid_quantity"}
    var army_used := Movement.leadership_used(army_troops)
    var city_used := Movement.leadership_used(city_troops)
    if army_used < 0 or city_used < 0 or HeroLanes.arrange(army, army_troops).is_empty() \
            or city_used > maxi(city.garrison_capacity, Movement.leadership_used(city.garrison)):
        return {"available": false, "reason": "capacity"}
    if not _can_stop_at(gate, army_troops, []):
        return {"available": false, "reason": "terrain"}
    TroopRoster.remove(source_roster, batches)
    for troop: String in batches:
        for origin: String in batches[troop]:
            TroopRoster.add(destination_roster, troop, origin, batches[troop][origin])
    return {"available": true, "reason": "", "army": army_id, "gate": gate, "to_army": to_army,
        "batches": batches.duplicate(true), "army_before": army.duplicate(true), "city_before": city.duplicate(true),
        "army_troops": army_troops, "city_troops": city_troops, "army_origins": army_roster,
        "city_origins": city_roster, "fatigue": fatigue, "spent": spent, "stacks": stacks}

func transfer_garrison(actor: int, army_id: int, gate: Vector2i, to_army: bool, batches: Dictionary,
        accepted: Dictionary) -> Dictionary:
    var current := preview_garrison_transfer(actor, army_id, gate, to_army, batches)
    if current != accepted:
        return {"success": false, "reason": "state_changed", "preview": current}
    if not current.available:
        return {"success": false, "reason": current.reason}
    if actions.status(self, actor).blocked != "":
        return {"success": false, "reason": "mandatory_decision"}
    var previous_orders := _management_orders(actor)
    var army: Dictionary = factions[actor].armies[army_id]
    var city := settlement_at(gate)
    _set_troops(army, current.army_troops.duplicate(true))
    army.troop_origins = current.army_origins.duplicate(true)
    Movement.set_stacks(army, current.stacks.duplicate())
    city.garrison = current.city_troops.duplicate(true)
    city.garrison_origins = current.city_origins.duplicate(true)
    city.garrison_fatigue = current.fatigue.duplicate(true)
    actions.observe_cities(self, actor)
    _invalidate_army_orders(actor, [army_id])
    _update_scouting(actor)
    return _management_success(actor, [army_id, gate], previous_orders)

func _owned_hero_location(actor: int, hero_id: int) -> Dictionary:
    for army_id: int in factions[actor].armies:
        var army: Dictionary = factions[actor].armies[army_id]
        for hero: Dictionary in army.heroes:
            if hero.id == hero_id:
                return {"army_id": army_id, "army": army, "hero": hero}
    return {}

func preview_artifact(actor: int, from_id: int, from_place: String, to_id: int,
        to_place: String, artifact_id: String, viewer_id := 0) -> Dictionary:
    var viewer: int = player if viewer_id == 0 else viewer_id
    if actor != viewer or not factions.has(actor) or not Artifacts.ITEMS.has(artifact_id):
        return {"available": false, "reason": "unavailable"}
    var source := _owned_hero_location(actor, from_id)
    var target := _owned_hero_location(actor, to_id)
    if source.is_empty() or target.is_empty():
        return {"available": false, "reason": "unavailable"}
    if source.army_id != target.army_id and not _meeting_contact(source.army.tile,
            target.army.tile, source.army, terrain, _wall_access):
        return {"available": false, "reason": "not_adjacent"}
    var slot: String = Artifacts.ITEMS[artifact_id].slot
    if from_place not in ["backpack", slot] or to_place not in ["backpack", slot]:
        return {"available": false, "reason": "invalid_slot"}
    var source_hero: Dictionary = source.hero.duplicate(true)
    var target_hero: Dictionary = source_hero if from_id == to_id else target.hero.duplicate(true)
    if from_place == "backpack":
        if not source_hero.backpack.has(artifact_id):
            return {"available": false, "reason": "missing_artifact"}
        source_hero.backpack.erase(artifact_id)
    else:
        if source_hero.equipment.get(slot) != artifact_id:
            return {"available": false, "reason": "missing_artifact"}
        source_hero.equipment.erase(slot)
    if to_place == "backpack":
        target_hero.backpack.append(artifact_id)
    else:
        if target_hero.equipment.has(slot):
            target_hero.backpack.append(target_hero.equipment[slot])
        target_hero.equipment[slot] = artifact_id
    var army_ids := [source.army_id]
    if target.army_id != source.army_id:
        army_ids.append(target.army_id)
    for army_id: int in army_ids:
        var army: Dictionary = factions[actor].armies[army_id]
        var revised := []
        for hero: Dictionary in army.heroes:
            revised.append(source_hero if hero.id == from_id else target_hero if hero.id == to_id else hero)
        var shares := HeroLanes.of(army)
        for index in revised.size():
            var bearer: Dictionary = army.heroes[index]
            var new_capacity := HeroLanes.capacity(revised[index])
            var used := Movement.leadership_used(shares[bearer.id])
            if new_capacity >= HeroLanes.capacity(bearer) or used <= new_capacity:
                continue
            var removed_id: String = artifact_id
            if not (bearer.id == from_id and from_place == slot and Artifacts.ITEMS[artifact_id].bonuses.get("leadership", 0) > 0) \
                    and bearer.id == to_id and to_place == slot and bearer.equipment.has(slot) and bearer.equipment[slot] != artifact_id:
                removed_id = bearer.equipment[slot]
            var name: String = Artifacts.ITEMS[removed_id].name
            var message := "Cannot remove %s. Removing this artifact reduces %s's leadership to %d, but their troops currently use %d. Move troops away to free at least %d leadership first." % [name, bearer.name, new_capacity, used, used - new_capacity]
            return {"available": false, "reason": "capacity", "artifact": removed_id,
                "capacity": new_capacity, "used": used, "shortfall": used - new_capacity,
                "message": message}
    return {"available": true, "reason": "", "from_id": from_id, "to_id": to_id,
        "from_place": from_place, "to_place": to_place, "artifact": artifact_id,
        "source_army": source.army_id, "target_army": target.army_id,
        "source_before": source.army.duplicate(true), "target_before": target.army.duplicate(true),
        "source_after": source_hero, "target_after": target_hero}

func change_artifact(actor: int, from_id: int, from_place: String, to_id: int, to_place: String,
        artifact_id: String, accepted: Dictionary) -> Dictionary:
    var current := preview_artifact(actor, from_id, from_place, to_id, to_place, artifact_id)
    if accepted != current:
        return {"success": false, "reason": "state_changed", "preview": current}
    if not current.available:
        return {"success": false, "reason": current.reason}
    if actions.status(self, actor).blocked != "":
        return {"success": false, "reason": "mandatory_decision"}
    var previous_orders := _management_orders(actor)
    var source := _owned_hero_location(actor, from_id)
    var target := _owned_hero_location(actor, to_id)
    _apply_equipment(source.hero, current.source_after)
    if from_id != to_id:
        _apply_equipment(target.hero, current.target_after)
    _evaluate_xs_crown()
    var affected := [source.army_id]
    if target.army_id != source.army_id:
        affected.append(target.army_id)
    _invalidate_army_orders(actor, affected)
    actions.observe_cities(self, actor)
    _update_scouting(actor)
    return _management_success(actor, affected, previous_orders)

func managed_settlement(acting_player: int) -> Dictionary:
    if not _can_act(acting_player):
        return {}
    var army := selected_army(player)
    if army.is_empty():
        return {}
    var capital := settlement_at(army.tile)
    return capital if capital.get("owner") == player else {}

func settlements() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for faction: Dictionary in factions.values():
        result.append(faction.capital)
    result.append_array(hamlets.values())
    return result

func owned_settlements(acting_player: int) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if acting_player == player:
        for settlement in settlements():
            if settlement.owner == acting_player:
                result.append(settlement)
    return result

func settlement_name(settlement: Dictionary) -> String:
    if not settlement.has("name") and settlement.has("tile"):
        for faction_id: int in factions:
            if factions[faction_id].capital.tile == settlement.tile:
                return _capital_name(faction_id)
    return settlement.get("name", "%s Capital" % settlement.civilization)

func military_completion_day(settlement: Dictionary, building: String) -> int:
    var dates: Dictionary = settlement.get("military_completion_days", {})
    if dates.has(building):
        return dates[building]
    # A capital in a legacy save always started with its Barracks.
    if building == "Barracks" and not hamlets.has(settlement.tile) and building in settlement.buildings:
        return 1
    return 0

## Records that the owner has seen this settlement's turn updates; only the notice dot is affected.
func acknowledge_settlement_notices(tile: Vector2i) -> void:
    var settlement: Dictionary = settlement_at(tile)
    if not settlement.is_empty() and settlement.owner == player:
        settlement.notices_acknowledged = true

func settlement_notices(settlement: Dictionary) -> PackedStringArray:
    var notices := PackedStringArray()
    if settlement.owner != player:
        return notices
    # Completed/recruited/replenished notices end when the owner opens the settlement (TAD 31.7);
    # "Undefended" is a standing condition and stays until it is resolved.
    var updates: Dictionary = {} if settlement.get("notices_acknowledged", false) else settlement.get("turn_updates", {})
    for troop: String in updates.get("restocked", []):
        notices.append(troop.capitalize() + " replenished")
    if updates.has("building"):
        notices.append(updates.building + " completed")
    if updates.has("recruit"):
        notices.append(updates.recruit + " recruited")
    if settlement.garrison.is_empty() and army_id_at(player, settlement.tile) == 0:
        notices.append("Undefended")
    return notices

func army_can_move(acting_player: int, army_id: int) -> bool:
    if not _can_act(acting_player):
        return false
    var army: Dictionary = factions[player].armies.get(army_id, {})
    if army.is_empty() or Movement.army_remaining(army) <= 0:
        return false
    return not Movement.reachable(_known_terrain(player), army.tile, Movement.army_remaining(army),
        _known_access(army), Movement.can_fly(army.troops), Movement.terrain_relief(army.heroes)).is_empty()

func settlement_gate_facing(gate: Vector2i) -> Vector2i:
    return _wall_access.get(Movement.GATE_FACING, {}).get(gate, Vector2i.ZERO)

func _record_gate_orientation(seats: Dictionary, neutral_settlements: Dictionary) -> void:
    var cities := neutral_settlements.values()
    for faction: Dictionary in seats.values():
        cities.append(faction.capital)
    for city: Dictionary in cities:
        city.gate_facing = settlement_gate_facing(city.tile)

func _known_settlement_gate(tile: Vector2i) -> Vector2i:
    if tile_visibility(player, tile) == Visibility.UNEXPLORED:
        return tile
    var gate: Vector2i = footprint_cells.get(tile, tile)
    return tile if tile_visibility(player, gate) == Visibility.UNEXPLORED else gate

func settlement_at(tile: Vector2i) -> Dictionary:
    for faction: Dictionary in factions.values():
        if faction.capital.tile == tile:
            return faction.capital
    return hamlets.get(tile, {})

func _is_hostile_settlement(faction_id: int, tile: Vector2i) -> bool:
    var capital := settlement_at(tile)
    return not capital.is_empty() and capital.owner != faction_id

func recruitment_limit(acting_player: int, tile: Vector2i, troop: String, into_army: bool) -> int:
    return recruitment_quote(acting_player, tile, troop, into_army).get("maximum", 0)

func army_origins(army: Dictionary) -> Dictionary:
    return TroopRoster.from_pool(army.troops, army.get("troop_origins", {}))

func garrison_origins(settlement: Dictionary) -> Dictionary:
    return TroopRoster.from_pool(settlement.garrison, settlement.get("garrison_origins", {}))

func _site_origin(site: Dictionary) -> String:
    return site.get("civilization", "Human" if site.name == "Eagle Nest" else TroopRoster.NEUTRAL)

func recruitment_quote(acting_player: int, tile: Vector2i, troop: String, into_army: bool) -> Dictionary:
    if not _can_act(acting_player):
        return {"restriction": "Recruitment unavailable."}
    var army := selected_army(player)
    var site := neutral_recruitment_site(acting_player)
    if not site.is_empty() and army.tile == tile and site.production.has(troop):
        if not into_army:
            return {"restriction": "This site recruits to armies."}
        return _army_recruitment(troop, army, site.production[troop].reserve, Production.NEUTRAL_LINES[troop].price)

    var settlement := settlement_at(tile)
    var line: Dictionary = Production.LINES.get(troop, {})
    if settlement.get("owner") != player or line.is_empty() \
            or not settlement.production.has(troop) or not settlement.buildings.has(line.building):
        return {"restriction": "Recruitment unavailable."}
    if Economy.is_occupied(settlement):
        return {"restriction": "Recruitment paused during occupation."}
    if into_army:
        if army.is_empty() or army.tile != tile:
            return {"restriction": "Bring the selected army to this settlement."}
        return _army_recruitment(troop, army, settlement.production[troop].reserve, line.price)
    return _recruitment_capacity(troop, settlement.garrison, settlement.garrison_capacity,
        settlement.production[troop].reserve, line.price)

# The same fraction of the day remains when a purchase changes the army's pace.
func _project_recruits(force: Dictionary, additions: Dictionary, side: Dictionary) -> void:
    var joined := force.duplicate()
    joined.troops = force.troops.duplicate()
    for troop: String in additions:
        if additions[troop] > 0:
            joined.troops[troop] = joined.troops.get(troop, 0) + additions[troop]
    side.power_before = Battle.army_power(force).total
    side.power_after = Battle.army_power(joined).total
    if force.has("movement_spent"):
        @warning_ignore("integer_division")
        side.movement_after = Movement.army_allowance(joined) / Movement.UNITS_PER_POINT
        side.remaining_before = Movement.army_remaining(force)
        side.remaining_after = Movement.army_remaining(joined)

func _stack_preview(troop: String, count: int) -> Dictionary:
    return {"stack_power": Battle.army_power({"troops": {troop: count}, "heroes": []}).total,
        "stack_leadership": Movement.TROOPS[troop].leadership * count}

func preview_neutral_purchase(actor: int, tile: Vector2i, troop: String, count: int) -> Dictionary:
    var site := neutral_recruitment_site(actor)
    if site.is_empty() or not site.production.has(troop) or count <= 0 or count > recruitment_limit(actor, tile, troop, true):
        return {}
    var army := selected_army(actor)
    if army.tile != tile:
        return {}
    var result := _recruit_side(army.troops, leadership(army))
    result.merge(_stack_preview(troop, count))
    result.capacity_after += result.stack_leadership
    result.cost = Production.NEUTRAL_LINES[troop].price * count
    result.gold_remaining = factions[actor].gold - result.cost
    @warning_ignore("integer_division")
    result.movement_before = Movement.army_allowance(army) / Movement.UNITS_PER_POINT
    _project_recruits(army, {troop: count}, result)
    return result

func _recruitment_capacity(troop: String, pool: Dictionary, capacity: int, reserve: int, price: int) -> Dictionary:
    var used := Movement.leadership_used(pool)
    @warning_ignore("integer_division")
    var space: int = maxi(0, capacity - used) / Movement.TROOPS[troop].leadership if used >= 0 else 0
    @warning_ignore("integer_division")
    var affordable: int = factions[player].gold / price
    return {"capacity": space, "affordable": affordable, "reserve": reserve,
        "maximum": mini(reserve, mini(space, affordable))}

func _army_recruitment(troop: String, army: Dictionary, reserve: int, price: int) -> Dictionary:
    var result := _recruitment_capacity(troop, {}, 0, reserve, price)
    result.capacity = room_for(army, troop)
    result.maximum = mini(reserve, mini(result.capacity, result.affordable))
    return result

## Troops wait in this own city and not one of them fits, neither in the garrison nor with an army that stands there (#936).
## Gold does not matter. False while the city is occupied: nobody can be recruited then, whatever the room.
func is_recruitment_full(acting_player: int, tile: Vector2i) -> bool:
    var city := settlement_at(tile)
    if city.get("owner", 0) != acting_player or Economy.is_occupied(city):
        return false
    var waiting: Array = city.production.keys().filter(func(troop: String) -> bool: return city.production[troop].get("reserve", 0) > 0)
    if waiting.is_empty():
        return false
    var free: int = city.garrison_capacity - Movement.leadership_used(city.garrison)
    var armies: Array = army_ids_at(acting_player, tile).map(func(id: int) -> Dictionary: return factions[acting_player].armies[id])
    return waiting.all(func(troop: String) -> bool:
        return free < Movement.TROOPS[troop].leadership \
            and armies.all(func(army: Dictionary) -> bool: return room_for(army, troop) <= 0))

# Moves bought troops from the reserve into the army, or into the garrison when it is empty. `joining` says which hero
# takes which of them.
func _add_recruits(settlement: Dictionary, army: Dictionary, quantities: Dictionary, joining := {}) -> void:
    var shares := {} if army.is_empty() else HeroLanes.of(army)
    for id: int in joining:
        for troop: String in joining[id]:
            shares[id][troop] = shares[id].get(troop, 0) + joining[id][troop]
    var pool: Dictionary = settlement.garrison if army.is_empty() else army.troops
    var roster := garrison_origins(settlement) if army.is_empty() else army_origins(army)
    for troop: String in Production.RECRUIT_ALL_ORDER:
        var count: int = quantities[troop]
        if count == 0:
            continue
        TroopRoster.add(roster, troop, settlement.civilization, count)
        pool[troop] = pool.get(troop, 0) + count
        settlement.production[troop].reserve -= count
    if army.is_empty():
        settlement.garrison_origins = roster
    else:
        army.troop_origins = roster
        HeroLanes.store(army, HeroLanes.settle(army.heroes, shares, army.troops))

# One order for a city: the army at its gate is filled first, strongest troops first,
# and the garrison takes the rest. army_id 0 means that no hero is there.
# A null quantities value asks for everything that can be bought, the army's part first.
## Kingdom shortcuts spend a limited treasury on cheaper lines first. The normal
## split remains authoritative for where these troops fit and the commit recheck.
func kingdom_recruit_quote(actor: int, tile: Vector2i) -> Dictionary:
    var visitor := visiting_army_id(tile)
    var quote := preview_recruit_split(actor, tile, visitor)
    if not quote.available or not quote.lines.any(func(line): return line.exclusions.has("gold")):
        return quote
    var reserves := {}
    var order := {}
    for line: Dictionary in quote.lines:
        reserves[line.troop] = 0 if line.exclusions.has("production_unavailable") else line.reserve
        order[line.troop] = 0
    var cheapest := order.keys()
    cheapest.sort_custom(func(a, b): return Production.LINES[a].price < Production.LINES[b].price)
    for key: String in cheapest:
        for n in reserves[key]:
            order[key] += 1
            if _split_recruits(order, reserves, quote.gold, quote.hero.get("rooms", []), quote.garrison.room).reason != "":
                order[key] -= 1
                break
    return preview_recruit_split(actor, tile, visitor, order)

## `hero_id` names the hero of that army who is filled first; the others follow in their order.
func preview_recruit_split(actor: int, tile: Vector2i, army_id: int, quantities = null, hero_id := 0) -> Dictionary:
    var result := {"available": false, "reason": "unavailable", "tile": tile, "army_id": army_id, "hero_id": hero_id,
        "quantities": {}, "lines": [], "total_cost": 0, "hero": {}, "garrison": {}}
    if not _can_act(actor) or not factions.has(actor):
        return result
    var settlement := settlement_at(tile)
    if settlement.get("owner") != actor:
        return result
    var army: Dictionary = {}
    if army_id != 0:
        army = factions[actor].armies.get(army_id, {})
        if army.is_empty() or army.tile != tile:
            result.reason = "invalid_destination"
            return result
    var gold: int = factions[actor].gold
    var garrison := _recruit_side(settlement.garrison, settlement.garrison_capacity)
    var hero := {}
    if not army.is_empty():
        hero = _recruit_side(army.troops, leadership(army))
        hero.rooms = HeroLanes.rooms(army, hero_id)
        hero.room = hero.rooms.reduce(func(sum: int, row: Array) -> int: return sum + row[1], 0)
        @warning_ignore("integer_division")
        hero.movement_before = Movement.army_allowance(army) / Movement.UNITS_PER_POINT
        hero.movement_after = hero.movement_before
    result.merge({"gold": gold, "gold_remaining": gold, "hero": hero, "garrison": garrison}, true)
    if Economy.is_occupied(settlement):
        result.reason = "occupation"
        return result
    var reserves := {}
    for troop: String in Production.RECRUIT_ALL_ORDER:
        var stock: Dictionary = settlement.production.get(troop, {})
        reserves[troop] = stock.get("reserve", 0) if settlement.buildings.has(Production.LINES[troop].building) else 0
    var hero_rooms: Array = hero.get("rooms", [])
    var order := {}
    if quantities == null:
        order = _largest_recruit_order(reserves, gold, hero_rooms, garrison.room)
    elif quantities is Dictionary:
        for key: Variant in quantities:
            if not Production.RECRUIT_ALL_ORDER.has(key) or not quantities[key] is int or quantities[key] < 0:
                result.reason = "invalid_quantity"
                return result
        for troop: String in Production.RECRUIT_ALL_ORDER:
            order[troop] = quantities.get(troop, 0)
    else:
        result.reason = "invalid_quantity"
        return result
    var split := _split_recruits(order, reserves, gold, hero_rooms, garrison.room)
    if split.reason != "":
        result.reason = "invalid_allocation"
        return result
    for troop: String in Production.RECRUIT_ALL_ORDER:
        var count: int = order[troop]
        # The most that plus and Max can reach from here, one troop at a time.
        var trial := order.duplicate()
        var stopped := ""
        while stopped == "":
            trial[troop] += 1
            stopped = _split_recruits(trial, reserves, gold, hero_rooms, garrison.room).reason
        var maximum: int = trial[troop] - 1
        var stock: Dictionary = settlement.production.get(troop, {})
        var reserve: int = stock.get("reserve", 0)
        var exclusions := []
        if stock.is_empty() or not settlement.buildings.has(Production.LINES[troop].building):
            exclusions.append("production_unavailable")
        elif reserve <= 0:
            exclusions.append("no_reserve")
        elif reserve > count:
            trial[troop] = count + 1
            if _split_recruits(trial, reserves, split.cost + Production.LINES[troop].price, hero_rooms, garrison.room).reason == "capacity":
                exclusions.append("capacity")
            if gold - split.cost < Production.LINES[troop].price:
                exclusions.append("gold")
            if exclusions.is_empty():
                exclusions.append("unselected")
        result.quantities[troop] = count
        result.lines.append({"troop": troop, "reserve": reserve, "selected": count, "maximum": maximum,
            "hero": split.hero[troop], "garrison": split.garrison[troop], "price": Production.LINES[troop].price,
            "excluded": maxi(0, reserve - count),
            "exclusion": "" if exclusions.is_empty() else exclusions.front(), "exclusions": exclusions})
        # Test one above Max with stock relaxed to expose simultaneous limits.
        trial[troop] = maximum + 1
        var relaxed := reserves.duplicate()
        relaxed[troop] = maximum + 1
        var beyond := _split_recruits(trial, relaxed, gold, hero_rooms, garrison.room)
        var limits := PackedStringArray()
        if maximum == reserves[troop]:
            limits.append("stock")
        if beyond.cost > gold:
            limits.append("gold")
        if beyond.reason == "capacity":
            limits.append("room")
        result.lines.back().limits = limits
        result.lines.back().merge(_stack_preview(troop, count))
    _fill_recruit_side(garrison, split.garrison)
    _project_recruits({"troops": settlement.garrison, "heroes": []}, split.garrison, garrison)
    garrison.tired = {}  # recruits who join a tired stack, with the moves that leaves them today
    for troop: String in split.garrison:
        if split.garrison[troop] > 0 and settlement.garrison.get(troop, 0) > 0:
            var whole: int = Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT
            var left := Movement.remaining(whole, _garrison_spent(settlement.garrison_fatigue, troop))
            if left < whole:
                garrison.tired[troop] = left
    if not army.is_empty():
        _fill_recruit_side(hero, split.hero)
        hero.joining = split.joining
        _project_recruits(army, split.hero, hero)
    result.merge({"available": true, "reason": "", "total_cost": split.cost, "gold_remaining": gold - split.cost,
        "state": {"settlement": settlement.duplicate(true), "army": army.duplicate(true)}}, true)
    return result

func recruit_split(actor: int, tile: Vector2i, army_id: int, accepted: Dictionary) -> Dictionary:
    var quantities: Variant = accepted.get("quantities")
    if not quantities is Dictionary:
        return {"success": false, "reason": "invalid_preview"}
    var current := preview_recruit_split(actor, tile, army_id, quantities, int(accepted.get("hero_id", 0)))
    if current != accepted:
        return {"success": false, "reason": "state_changed", "preview": current}
    if not current.available:
        return {"success": false, "reason": current.reason}
    if current.total_cost == 0:
        return {"success": false, "reason": "empty_allocation"}
    if actions.status(self, actor).blocked != "":
        return {"success": false, "reason": "mandatory_decision"}
    var settlement := settlement_at(tile)
    if current.garrison.cost > 0:
        _add_recruits(settlement, {}, current.garrison.quantities)
    if army_id != 0 and current.hero.cost > 0:
        _add_recruits(settlement, factions[actor].armies[army_id], current.hero.quantities, current.hero.joining)
        _invalidate_army_orders(actor, [army_id])
    factions[actor].gold -= current.total_cost
    actions.observe_cities(self, actor)
    _update_scouting(actor)
    return {"success": true, "reason": "", "total_cost": current.total_cost}

# A side that is over its capacity has no room, and does not stop the other side.
func _recruit_side(pool: Dictionary, capacity: int) -> Dictionary:
    var used := Movement.leadership_used(pool)
    return {"quantities": {}, "cost": 0, "capacity": capacity, "capacity_used": used,
        "capacity_after": used, "room": maxi(0, capacity - used) if used >= 0 else 0}

func _fill_recruit_side(side: Dictionary, quantities: Dictionary) -> void:
    side.quantities = quantities
    for troop: String in quantities:
        side.cost += quantities[troop] * Production.LINES[troop].price
        side.capacity_after += quantities[troop] * Movement.TROOPS[troop].leadership

func _largest_recruit_order(reserves: Dictionary, gold: int, hero_rooms: Array, garrison_room: int) -> Dictionary:
    var order := {}
    var rooms := hero_rooms.map(func(row: Array) -> int: return row[1])
    rooms.append(garrison_room)
    for room: int in rooms:
        for troop: String in Production.RECRUIT_ALL_ORDER:
            var price: int = Production.LINES[troop].price
            var weight: int = Movement.TROOPS[troop].leadership
            var chosen: int = order.get(troop, 0)
            @warning_ignore("integer_division")
            var count := mini(reserves[troop] - chosen, mini(gold / price, room / weight))
            order[troop] = chosen + count
            gold -= count * price
            room -= count * weight
    return order

# The one place that decides who gets what. "reason" says why the order cannot be bought. Each hero, in the order given,
# takes as many of every kind as they have room for; `joining` is each hero's part of `hero`.
func _split_recruits(order: Dictionary, reserves: Dictionary, gold: int, hero_rooms: Array, garrison_room: int) -> Dictionary:
    var split := {"reason": "", "cost": 0, "hero": {}, "garrison": {}, "joining": {}}
    var free := hero_rooms.map(func(row: Array) -> int: return row[1])
    for troop: String in Production.RECRUIT_ALL_ORDER:
        var count: int = order[troop]
        if count > reserves[troop]:
            split.reason = "reserve"
            return split
        var weight: int = Movement.TROOPS[troop].leadership
        var left := count
        for index in free.size():
            @warning_ignore("integer_division")
            var taking := mini(left, free[index] / weight)
            if taking > 0:
                split.joining.get_or_add(hero_rooms[index][0], {})[troop] = taking
                free[index] -= taking * weight
                left -= taking
        split.hero[troop] = count - left
        split.garrison[troop] = left
        split.cost += count * Production.LINES[troop].price
        garrison_room -= left * weight
    if garrison_room < 0:
        split.reason = "capacity"
    elif split.cost > gold:
        split.reason = "gold"
    return split

func recruit_troops(acting_player: int, tile: Vector2i, troop: String, quantity: int, into_army: bool) -> bool:
    if quantity <= 0 or quantity > recruitment_limit(acting_player, tile, troop, into_army):
        return false
    var site := neutral_recruitment_site(acting_player)
    var at_neutral: bool = not site.is_empty() and selected_army(player).tile == tile
    var source := site if at_neutral else settlement_at(tile)
    var line: Dictionary = Production.NEUTRAL_LINES[troop] if at_neutral else Production.LINES[troop]
    var army := selected_army(player)
    var pool: Dictionary = army.troops if into_army else source.garrison
    var roster := army_origins(army) if into_army else garrison_origins(source)
    var shares := HeroLanes.join(army, {troop: quantity}) if into_army else {}
    TroopRoster.add(roster, troop, _site_origin(site) if at_neutral else source.civilization, quantity)
    if into_army:
        army.troop_origins = roster
        _invalidate_army_orders(player, [_selected_armies[player]])
    else:
        source.garrison_origins = roster
    pool[troop] = pool.get(troop, 0) + quantity
    if into_army:
        HeroLanes.store(army, shares)
    source.production[troop].reserve -= quantity
    factions[player].gold -= quantity * line.price
    actions.observe_cities(self, acting_player)
    _update_scouting(acting_player)
    return true

func neutral_recruitment_site(acting_player: int) -> Dictionary:
    if acting_player != player:
        return {}
    var army := selected_army(player)
    if army.is_empty():
        return {}
    var site: Dictionary = locations.get(army.tile, {})
    return site if site.has("production") and not Guardians.locked(locations, site) else {}

func recruitment_stock(acting_player: int, tile: Vector2i) -> Dictionary:
    if acting_player != player:
        return {}
    var site := neutral_recruitment_site(acting_player)
    if not site.is_empty() and selected_army(player).tile == tile:
        return site.production.duplicate(true)
    var capital := settlement_at(tile)
    return capital.production.duplicate(true) if capital.get("owner") == player else {}

func construction_restriction(acting_player: int, tile: Vector2i, building: String) -> String:
    var capital := settlement_at(tile)
    if not _can_act(acting_player) or capital.get("owner") != player:
        return "Construction unavailable."
    return Construction.restriction(capital, building, factions[player].gold)

func start_construction(acting_player: int, tile: Vector2i, building: String) -> bool:
    if not construction_restriction(acting_player, tile, building).is_empty():
        return false
    var plan: Dictionary = Construction.BUILDINGS[building]
    var capital := settlement_at(tile)
    capital.pending_construction = {"building": building, "completes_day": day + plan.days}
    factions[player].gold -= plan.cost
    actions.observe_cities(self, acting_player)
    return true

func adjacent_transfer_armies(acting_player: int) -> Array[int]:
    var recipients: Array[int] = []
    if not _can_act(acting_player):
        return recipients
    var source := selected_army(player)
    if source.is_empty():
        return recipients
    for army_id: int in factions[player].armies:
        var target: Dictionary = factions[player].armies[army_id]
        if army_id != _selected_armies[player] and (target.tile == source.tile
                or Movement.army_step_cost(terrain, source.tile, target.tile, source, _wall_access) > 0):
            recipients.append(army_id)
    return recipients

func transfer_at_capital(acting_player: int, troop: String, quantity: int,
        to_army: bool) -> bool:
    var moved := _transfer_garrison(acting_player, managed_settlement(acting_player), troop, quantity, to_army)
    if moved:
        _update_scouting(acting_player)
    return moved

func _transfer_garrison(acting_player: int, capital: Dictionary, troop: String, quantity: int, to_army: bool, tower := false) -> bool:
    if capital.is_empty() or quantity <= 0:
        return false
    var army := selected_army(player)
    if army.is_empty():
        return false
    var troops: Dictionary = army.troops
    var garrison: Dictionary = capital.garrison
    var source := garrison if to_army else troops
    var destination := troops if to_army else garrison
    var stock: int = source.get(troop, 0)
    var capacity: int = capital.garrison_capacity
    var used := Movement.leadership_used(destination)
    var cost: int = Movement.TROOPS.get(troop, {}).get("leadership", 0)
    if tower and not to_army:
        cost = mini(cost, Watch.CAPACITY)
    if stock < quantity or used < 0 or cost <= 0 or (quantity > room_for(army, troop) if to_army else used + quantity * cost > capacity):
        return false
    var shares := HeroLanes.join(army, {troop: quantity}) if to_army else HeroLanes.of(army)
    var fatigue: Dictionary = capital.garrison_fatigue
    var stacks: Dictionary = army.get("troop_spent", {}).duplicate()
    if to_army:
        var spent := _take_garrison_batches(fatigue, troop, quantity, stock)
        Movement.receive(stacks, army, troop, spent)
    else:
        _tire_garrison(fatigue, troop, destination.get(troop, 0) + quantity, Movement.stack_spent(army, troop))
    var army_roster := army_origins(army)
    var garrison_roster := garrison_origins(capital)
    var source_roster := garrison_roster if to_army else army_roster
    var destination_roster := army_roster if to_army else garrison_roster
    var moved := TroopRoster.select_counts(source_roster, {troop: quantity})
    TroopRoster.remove(source_roster, moved)
    for origin: String in moved[troop]:
        TroopRoster.add(destination_roster, troop, origin, moved[troop][origin])
    army.troop_origins = army_roster
    capital.garrison_origins = garrison_roster
    _remove_troops(source, troop, quantity)
    destination[troop] = destination.get(troop, 0) + quantity
    Movement.set_stacks(army, stacks)
    HeroLanes.store(army, HeroLanes.settle(army.heroes, shares, army.troops))
    _invalidate_army_orders(player, [_selected_armies[player]])
    actions.observe_cities(self, acting_player)
    return true

## Troops of one kind in a garrison are equally tired (#888): the whole stack has the moves of its most tired part.
## Saves from before that rule can hold several batches, which count as one.
func _garrison_spent(fatigue: Dictionary, troop: String) -> Vector2i:
    var spent := Vector2i(0, 1)
    for batch: Dictionary in fatigue.get(troop, []):
        spent = Movement.greater_spent(spent, batch.spent)
    return spent

# `stock` is how many there are once the others have joined.
func _tire_garrison(fatigue: Dictionary, troop: String, stock: int, spent: Vector2i) -> void:
    spent = Movement.greater_spent(_garrison_spent(fatigue, troop), spent)
    if spent.x > 0 and stock > 0:
        fatigue[troop] = [{"quantity": stock, "spent": spent}]
    else:
        fatigue.erase(troop)

func _take_garrison_batches(fatigue: Dictionary, troop: String, quantity: int, stock: int) -> Vector2i:
    var spent := _garrison_spent(fatigue, troop)
    _tire_garrison(fatigue, troop, stock - quantity, Vector2i(0, 1))
    return spent if quantity > 0 else Vector2i(0, 1)

## From one hero, or when hero_id is 0 from all heroes of the selected army in proportion.
func disband_troops(acting_player: int, troop: String, quantity: int, hero_id := 0) -> bool:
    if not _can_act(acting_player) or quantity <= 0:
        return false
    var army_id: int = _selected_armies.get(player, 0)
    if hero_id != 0:
        army_id = _owned_hero_location(player, hero_id).get("army_id", 0)
    var army: Dictionary = factions[player].armies.get(army_id, {})
    if army.is_empty():
        return false
    var troops: Dictionary = army.troops
    var shares := HeroLanes.of(army)
    if quantity > (troops if hero_id == 0 else shares.get(hero_id, {})).get(troop, 0):
        return false
    if not Movement.is_ground_passable(terrain, army.tile):
        var reduced := troops.duplicate()
        _remove_troops(reduced, troop, quantity)
        if not Movement.holds_air(reduced, army.heroes):
            return false
    var roster := army_origins(army)
    TroopRoster.remove(roster, TroopRoster.select_counts(roster, {troop: quantity}))
    army.troop_origins = roster
    _remove_troops(troops, troop, quantity)
    if hero_id != 0:
        _remove_troops(shares[hero_id], troop, quantity)
    HeroLanes.store(army, HeroLanes.settle(army.heroes, shares, troops))
    _invalidate_army_orders(player, [army_id])
    actions.observe_cities(self, acting_player)
    _update_scouting(acting_player)
    return true

func _remove_troops(troops: Dictionary, troop: String, quantity: int) -> void:
    var remaining: int = troops[troop] - quantity
    if remaining == 0:
        troops.erase(troop)
    else:
        troops[troop] = remaining

func _selected_hero(acting_player: int, hero_id: int) -> Dictionary:
    if _can_act(acting_player):
        for hero: Dictionary in selected_army(player).get("heroes", []):
            if hero.id == hero_id:
                return hero
    return {}

func level_up_heroes(acting_player: int) -> Array[Dictionary]:
    var ready: Array[Dictionary] = []
    if _can_act(acting_player):
        for hero: Dictionary in selected_army(player).get("heroes", []):
            if not hero.get("level_options", []).is_empty():
                ready.append(hero)
    return ready

func level_up_hero(acting_player: int, hero_id: int, target_level: int, attribute: String) -> bool:
    var hero := _selected_hero(acting_player, hero_id)
    if hero.is_empty() or hero.level + 1 != target_level:
        return false
    var army := selected_army(player)
    var allowance := Movement.army_allowance(army)
    if not Heroes.improve(hero, attribute, match_seed):
        return false
    var new_allowance := Movement.army_allowance(army)
    if new_allowance != allowance:
        var fractions := Movement.hero_fractions(army)
        var gain := new_allowance - allowance
        var hero_budget := Movement.hero_budget(army) if army.has("troop_spent") else new_allowance
        for id: int in fractions:
            fractions[id] = Movement.after_allowance_gain(fractions[id], hero_budget - gain, hero_budget)
        if army.has("troop_spent"):
            var bonus := Heroes.highest(army.heroes, "movement_bonus") * Movement.UNITS_PER_POINT
            var stacks := {}
            for troop: String in army.troops:
                var budget: int = Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT + bonus
                stacks[troop] = Movement.after_allowance_gain(Movement.stack_spent(army, troop), budget - gain, budget)
            Movement.set_heroes(army, fractions)
            Movement.set_stacks(army, stacks)
        else:
            Movement.set_heroes(army, fractions)
    var milestone: Dictionary = Heroes.MILESTONES.get(hero.class, {}).get(hero.level, {})
    if not milestone.is_empty():
        _record_hero_event(hero, "Class milestone", army.tile, milestone.title)
    actions.observe_cities(self, acting_player)
    _update_scouting(player)
    return true

func equip_artifact(acting_player: int, hero_id: int, artifact_id: String, equipped: bool) -> bool:
    if not Artifacts.ITEMS.has(artifact_id):
        return false
    var hero := _selected_hero(acting_player, hero_id)
    if hero.is_empty():
        return false
    var updated := hero.duplicate(true)
    var changed := Artifacts.equip(updated, artifact_id) if equipped else Artifacts.unequip(updated, artifact_id)
    if not changed or not _can_change_equipment([hero], [updated]):
        return false
    _apply_equipment(hero, updated)
    actions.observe_cities(self, acting_player)
    _update_scouting(player)
    _evaluate_xs_crown()
    return true

func exchange_artifact(acting_player: int, from_id: int, to_id: int, artifact_id: String) -> bool:
    if from_id == to_id or not Artifacts.ITEMS.has(artifact_id):
        return false
    var source := _selected_hero(acting_player, from_id)
    var recipient := _selected_hero(acting_player, to_id)
    if source.is_empty() or recipient.is_empty():
        return false
    var updated_source := source.duplicate(true)
    var updated_recipient := recipient.duplicate(true)
    if not Artifacts.transfer(updated_source, updated_recipient, artifact_id) \
            or not _can_change_equipment([source, recipient], [updated_source, updated_recipient]):
        return false
    _apply_equipment(source, updated_source)
    _apply_equipment(recipient, updated_recipient)
    actions.observe_cities(self, acting_player)
    _update_scouting(player)
    _evaluate_xs_crown()
    return true

func _can_change_equipment(before: Array, after: Array) -> bool:
    var shares := HeroLanes.of(selected_army(player))
    for index in before.size():
        var capacity := HeroLanes.capacity(after[index])
        if capacity < HeroLanes.capacity(before[index]) and Movement.leadership_used(shares[before[index].id]) > capacity:
            return false
    return true

func _apply_equipment(hero: Dictionary, updated: Dictionary) -> void:
    hero.equipment = updated.equipment
    hero.backpack = updated.backpack

func known_forge_tile(faction_id: int) -> Vector2i:
    var seen: bool = factions[faction_id].get("forge_seen", false)
    if buried_relic_recovered and (seen or tile_visibility(faction_id, burial_tile) == Visibility.VISIBLE):
        return burial_tile
    return Vector2i(-1, -1)

## The Ancient Forge of the larger maps. Extra Small has none: there the forging takes a day (#789), also where the buried
## relic was dug up.
func can_forge_crown(acting_player: int, hero_id: int, artifact_id: String) -> bool:
    if scenario_id == EXTRA_SMALL:
        return false
    if not buried_relic_recovered or not _scenario_relics.has(artifact_id):
        return false
    var hero := _selected_hero(acting_player, hero_id)
    if hero.is_empty() or selected_army(acting_player).tile != burial_tile:
        return false
    return carried_crown_relics(hero).size() == _scenario_relics.size()

func forge_crown(acting_player: int, hero_id: int, artifact_id: String) -> bool:
    if not can_forge_crown(acting_player, hero_id, artifact_id):
        return false
    _finish_victory(acting_player, CampaignOutcome.CROWN)
    return true

func available_artifact(acting_player: int) -> String:
    if not _can_act(acting_player):
        return ""
    var army := selected_army(player)
    var site: Dictionary = locations.get(army.get("tile"), {})
    return "" if Guardians.locked(locations, site) else site.get("artifact", "")

func collect_artifact(acting_player: int, hero_id: int) -> bool:
    var artifact_id := available_artifact(acting_player)
    var hero := _selected_hero(acting_player, hero_id)
    if artifact_id.is_empty() or hero.is_empty():
        return false
    var army := selected_army(player)
    _recover_artifact(player, hero, artifact_id, army.heroes, army.tile)
    locations.erase(army.tile)
    actions.observe_cities(self, acting_player)
    _update_scouting(player)
    _evaluate_victory()
    return true

func improvement_visit(acting_player: int) -> Dictionary:
    if not _can_act(acting_player):
        return {}
    var army := selected_army(player)
    if army.is_empty():
        return {}
    var tile: Vector2i = army.tile
    var site: Dictionary = locations.get(tile, {})
    if not site.has("improvement") or Guardians.locked(locations, site):
        return {}
    var eligible: Array[Dictionary] = []
    for hero: Dictionary in army.heroes:
        if not hero.get("visited_improvements", {}).has(tile):
            eligible.append({"id": hero.id, "name": hero.name})
    return {"name": site.name, "description": site.improvement.description, "heroes": eligible}

func visit_improvement(acting_player: int, hero_id: int) -> bool:
    var visit := improvement_visit(acting_player)
    if visit.is_empty() or not visit.heroes.any(func(hero: Dictionary) -> bool: return hero.id == hero_id):
        return false
    _improve_hero(_selected_hero(acting_player, hero_id), selected_army(player).tile)
    _update_scouting(player)
    return true

## For heroes who did not arrive by a move, such as one who joined an army that already stands there.
func visit_with_all(acting_player: int) -> bool:
    if improvement_visit(acting_player).get("heroes", []).is_empty():
        return false
    _use_improvement(player, selected_army(player))
    return true

## Explains a non-chest, non-artifact site under the selected army so stepping on it never feels
## dead (v0.12 owner addendum). Empty when nothing is worth saying or an action is offered instead.
func site_feedback(acting_player: int) -> String:
    if not _can_act(acting_player):
        return ""
    var army := selected_army(player)
    if army.is_empty():
        return ""
    var site: Dictionary = locations.get(army.tile, {})
    if site.is_empty():
        return ""
    if site.get("fragment", false):
        if Guardians.locked(locations, site):
            return "%s is guarded. Defeat the guards to study it." % site.name
        return ""  # arrival already shows "Obelisks: n / N" in the move hint
    if not site.has("improvement") and not site.has("production") and Guardians.locked(locations, site):
        return "%s is guarded. Defeat the guards first." % site.name
    if site.has("improvement"):
        if Guardians.locked(locations, site):
            return "%s is guarded. Defeat the guards to use it." % site.name
        if improvement_visit(acting_player).get("heroes", []).is_empty():
            return "%s: every hero here has already visited (%s)." % [site.name, site.improvement.description]
    elif site.has("production") and Guardians.locked(locations, site):
        return "%s is guarded. Defeat the guards to recruit here." % site.name
    return ""

func chest_rewards(acting_player: int) -> Dictionary:
    if not _can_act(acting_player):
        return {}
    var army := selected_army(player)
    if army.is_empty():
        return {}
    var site: Dictionary = locations.get(army.tile, {})
    if Guardians.locked(locations, site):
        return {}
    return site.get("chest", {}).duplicate()

## What standing on a chest means (TAD 36). A guarded chest stays locked by design
## (Guardians.locked); the answer must say so instead of silently doing nothing.
## Guard names are given only for guards the faction can currently see.
func chest_status(acting_player: int) -> Dictionary:
    var result := {"present": false, "available": false, "reason": "", "guards": []}
    if not _can_act(acting_player):
        return result
    var army := selected_army(player)
    if army.is_empty():
        return result
    var site: Dictionary = locations.get(army.tile, {})
    if site.get("chest", {}).is_empty():
        return result
    result.present = true
    if not Guardians.locked(locations, site):
        result.available = true
        return result
    var names := PackedStringArray()
    for id: Vector2i in site.get("protected_by", []):
        if Guardians.hostile(locations.get(id, {})):
            result.guards.append(id)
            if tile_visibility(player, id) == Visibility.VISIBLE:
                names.append("%s at %d, %d" % [locations[id].get("name", "Guards"), id.x + 1, id.y + 1])
    result.reason = "Guarded by %s. Defeat them to open this chest." % (
        ", ".join(names) if not names.is_empty() else "unseen guards (scout the area)")
    return result

func claim_chest(acting_player: int, reward: ChestReward, hero_id: int = 0) -> bool:
    var rewards := chest_rewards(acting_player)
    if rewards.is_empty():
        return false
    var army := selected_army(player)
    match reward:
        ChestReward.GOLD:
            factions[player].gold += rewards.gold
        ChestReward.EXPERIENCE:
            var index: int = army.heroes.find_custom(
                func(hero: Dictionary) -> bool: return hero.id == hero_id)
            if index == -1:
                return false
            var hero: Dictionary = army.heroes[index]
            Heroes.add_experience(hero, rewards.experience, match_seed)
        _:
            return false
    locations.erase(army.tile)
    actions.observe_cities(self, acting_player)
    return true

func _movement_plan(acting_player: int) -> MovementPlan:
    if not _can_act(acting_player):
        return null
    var army := selected_army(player)
    if army.is_empty():
        return null
    var landmarks := scouted_landmarks(player)
    var access := _known_access(army, landmarks)
    for rival: int in factions:
        if rival == player:
            continue
        for enemy: Dictionary in factions[rival].armies.values():
            if tile_visibility(player, enemy.tile) == Visibility.VISIBLE and _rival_holds_zone(enemy.tile, true):
                landmarks[enemy.tile] = {"hostile": true, "flying": _rival_holds_zone(enemy.tile, false)}
    return MovementPlan.new(_known_terrain(player), access, landmarks, army, day, _selected_armies[player])

func movement_range(acting_player: int) -> Dictionary:
    var plan := _movement_plan(acting_player)
    return {} if plan == null else plan.costs()

func reachable_tiles(acting_player: int) -> Dictionary:
    var area := movement_range(acting_player)
    if area.is_empty():
        return {}
    var tiles: Dictionary = area.safe
    tiles.merge(area.danger)
    return tiles

func move_hero(acting_player: int, destination: Vector2i) -> bool:
    destination = _known_settlement_gate(destination)
    var costs := reachable_tiles(acting_player)
    if not costs.has(destination):
        return false
    var start: Vector2i = selected_army(player).tile
    return follow_route(acting_player, destination) != start or not last_interceptions.is_empty()

func direction_cost(acting_player: int, direction: Vector2i) -> int:
    if not _can_act(acting_player):
        return 0
    var army := selected_army(player)
    if army.is_empty():
        return 0
    var next: Vector2i = army.tile + direction
    return _legal_step(army, next)

func move_direction(acting_player: int, direction: Vector2i) -> bool:
    var cost := direction_cost(acting_player, direction)
    if cost == 0:
        return false
    var tile: Vector2i = selected_army(player).tile + direction
    _take_step(tile, cost)
    return true

func preview_route(acting_player: int, destination: Vector2i) -> Dictionary:
    destination = _known_settlement_gate(destination)
    if not _can_act(acting_player) or tile_visibility(player, destination) == Visibility.UNEXPLORED:
        return {}
    var plan := _movement_plan(acting_player)
    if plan == null:
        return {}
    var route := plan.route(destination)
    if not route.is_empty():
        route.composition = _targeted_force(selected_army(player))
        route.composition_revision = selected_army(player).get("composition_revision", 0)
    return route

func inspect_destination(acting_player: int, destination: Vector2i) -> Dictionary:
    destination = _known_settlement_gate(destination)
    var plan := _movement_plan(acting_player)
    if plan == null or not plan.terrain.has(destination):
        return {"status": "unreachable", "reason": "No known route."}
    if plan.access.get(destination) == TileAccess.BLOCKED:
        var offer := not neutral_offer(player, destination).is_empty()
        var hostile: bool = not offer and (scouted_landmarks(player).get(destination, {}).get("hostile", false) \
            or _known_opponent(destination))
        if hostile:
            return {"status": "encounter", "reason": "Confirm an attack on this target."}
        return {"status": "occupied", "reason": "The destination is occupied."}
    var route := preview_route(acting_player, destination)
    if route.is_empty():
        return {"status": "unreachable", "reason": "No legal route."}
    if not route.encounters.is_empty():
        return {"status": "encounter", "reason": "Confirm entry into a guardian zone.", "route": route}
    if route.stops.size() > 1:
        return {"status": "insufficient", "reason": "More movement is needed to arrive.", "route": route}
    return {"status": "valid", "reason": "", "route": route}

# Authoritative combat preview for a tapped tile (TAD 12.6, #503). Reuses the movement plan, the guardian zones the
# viewer has scouted and the targeted-attack approach; the UI only draws the answer. Returns {} when the move would
# not trigger combat or when the trigger is not known to the viewer (hidden enemies are never revealed).
func preview_combat_route(acting_player: int, tile: Vector2i) -> Dictionary:
    tile = _known_settlement_gate(tile)
    if not _can_act(acting_player) or tile_visibility(player, tile) == Visibility.UNEXPLORED:
        return {}
    var plan := _movement_plan(acting_player)
    if plan == null:
        return {}
    var target := _targeted_identity(acting_player, tile)
    var settlement_target: bool = tile_visibility(player, tile) == Visibility.VISIBLE and _is_hostile_settlement(player, tile)
    if not target.is_empty() or settlement_target:
        var approach := _targeted_approach(plan, tile, not target.is_empty() and _target_has_zone(target))
        var path: Array[Vector2i] = []
        var battle := tile
        if not approach.is_empty():
            var route: Dictionary = approach.route
            if not route.is_empty():
                path.assign(route.path)
            if approach.get("enters_zone", false):
                battle = approach.approach
            else:
                path.append(tile)
        return {"combat": true, "kind": "target", "start": plan.source, "path": path, "battle_tile": battle,
            "interrupted": false, "reachable": not approach.is_empty(), "siege": target.is_empty()}
    var route := preview_route(acting_player, tile)
    if route.is_empty() or route.encounters.is_empty():
        return {}
    var steps: Array[Vector2i] = []
    steps.assign(route.path)
    return {"combat": true, "kind": "zone", "start": plan.source, "path": steps, "battle_tile": steps.back(),
        "interrupted": steps.back() != tile, "reachable": true}

func _known_opponent(tile: Vector2i) -> bool:
    if tile_visibility(player, tile) == Visibility.VISIBLE and (_hostile_watch(player, tile) or _army_faction_at(tile, player) != 0):
        return true
    var settlement := settlement_at(tile)
    return not settlement.is_empty() and scouted_settlement_owner(player, settlement) != player

# Player-facing adapter. Recompute on commit, reject stale or missing consent
# without spending any movement. Low-level follow_route is an explicit order.
func commit_route(acting_player: int, destination: Vector2i, accepted := {}) -> Dictionary:
    destination = _known_settlement_gate(destination)
    var preview := preview_route(acting_player, destination)
    if not accepted.is_empty() and accepted != preview:
        return {"status": "stale", "reason": "Review the updated route.", "route": preview}
    if preview.is_empty():
        return inspect_destination(acting_player, destination)
    if preview.today == 0:
        return {"status": "insufficient", "reason": "No affordable step.", "route": preview}
    if not preview.encounters.is_empty() and accepted.is_empty():
        return {"status": "encounter", "reason": "Confirm entry into a guardian zone.", "route": preview}
    var end := _walk_route(preview)
    var status := "arrived"
    if not last_interceptions.is_empty():
        status = "intercepted"
    elif end != preview.stops.front().tile or (not preview.encounters.is_empty() and preview.today == preview.path.size()):
        status = "blocked"
    elif end != destination:
        status = "day_stop"
    return {"status": status, "tile": end, "reports": last_interceptions}

func follow_route(acting_player: int, destination: Vector2i) -> Vector2i:
    if not _can_act(acting_player) or selected_army(player).is_empty():
        return Vector2i(-1, -1)
    return _walk_route(preview_route(acting_player, destination))

func _paused_at_dig(route: Dictionary, end: Vector2i) -> bool:
    return not ai_difficulties.has(player) and end == revealed_burial_tile(player) \
        and route.path.has(end) and campaign_outcome == CampaignOutcome.ONGOING

func _walk_route(preview: Dictionary, confirm_encounter := Callable()) -> Vector2i:
    var army := selected_army(player)
    last_interceptions = []
    if preview.is_empty() or preview.today == 0:
        return army.tile
    for index in preview.today:
        var tile: Vector2i = preview.path[index]
        # A newly scouted danger on a later step needs a new order. Detection
        # on the step itself remains mandatory.
        if index > 0:
            var expected: Array = preview.encounters if index == preview.path.size() - 1 else []
            if known_interceptors(player, tile) != expected:
                break
        if confirm_encounter.is_valid() and index == preview.path.size() - 1 and not confirm_encounter.call():
            break
        var cost := Movement.army_step_cost(terrain, army.tile, tile, army, _wall_access)
        if cost == 0 or cost > movement_left(player):
            break
        if _hostile_watch(player, tile) or _is_hostile_settlement(player, tile) or _army_faction_at(tile, _shares_with(player)) != 0 \
                or locations.get(tile, {}).get("guarded", false):
            break
        var stop := _is_location_stop(player, tile)
        if not ai_difficulties.has(player) and tile == revealed_burial_tile(player):
            stop = true
        _take_step(tile, cost)
        if not last_interceptions.is_empty() or stop or campaign_outcome != CampaignOutcome.ONGOING:
            break
    return army.tile

func tile_visibility(faction_id: int, tile: Vector2i) -> int:
    if _visible.get(faction_id, {}).has(tile):
        return Visibility.VISIBLE
    if _explored.get(faction_id, {}).has(tile):
        return Visibility.EXPLORED
    return Visibility.UNEXPLORED

func scouted_landmarks(faction_id: int) -> Dictionary:
    var memory: Dictionary = factions[faction_id].get("scouted_landmarks", {}).duplicate()
    _observe_landmarks(memory, _visible[faction_id])
    return memory

# A forecast may name categories that were observed, never the site's contents.
func known_protected_rewards(faction_id: int, guardian: Vector2i) -> Array[Dictionary]:
    var rewards: Array[Dictionary] = []
    if not factions.has(faction_id):
        return rewards
    var memory := scouted_landmarks(faction_id)
    if not memory.get(guardian, {}).get("hostile", false):
        return rewards
    var tiles := memory.keys()
    tiles.sort()
    for tile: Vector2i in tiles:
        var observation: Dictionary = memory[tile]
        if guardian in observation.get("known_guardians", []):
            rewards.append({"tile": tile, "kind": observation.reward_kind, "ultimate": observation.ultimate,
                "remembered": not (_visible[faction_id].has(tile) and _visible[faction_id].has(guardian))})
    return rewards

func scouted_settlement_owner(faction_id: int, settlement: Dictionary) -> int:
    if tile_visibility(faction_id, settlement.tile) == Visibility.VISIBLE:
        return settlement.owner
    return factions[faction_id].get("scouted_owners", {}).get(settlement.tile, -1)

func _observe_landmarks(memory: Dictionary, visible: Dictionary) -> void:
    for tile: Vector2i in memory.keys():
        if visible.has(tile) and not locations.has(tile):
            memory.erase(tile)
    for tile: Vector2i in locations:
        if visible.has(tile):
            var site: Dictionary = locations[tile]
            var kind := Landmark.OTHER
            if site.get("fragment", false):
                kind = Landmark.FRAGMENT
            elif site.has("improvement"):
                kind = Landmark.IMPROVEMENT
            elif site.has("artifact"):
                kind = Landmark.ARTIFACT
            elif site.has("chest"):
                kind = Landmark.CHEST
            elif site.has("gold"):
                kind = Landmark.GOLD
            elif site.has("tome"):
                kind = Landmark.TOME
            var observation := {
                "kind": kind,
                "guarded": site.get("guarded", false),
                "hostile": Guardians.hostile(site),
                "flying": Guardians.hostile(site) and Movement.can_fly(site.guardians),
                "ultimate": kind == Landmark.ARTIFACT and Artifacts.ITEMS[site.artifact].ultimate,
                # What the visible building improves, so the map can draw the right kind of site (#470).
                "improves": str(site.improvement.get("picture", site.improvement.get("attribute", ""))) if kind == Landmark.IMPROVEMENT else "",
                "leader": Guardians.leader(site),
            }
            var reward_kind := Landmark.RECRUITMENT if site.has("production") else kind
            var previous: Dictionary = memory.get(tile, {})
            if (reward_kind != Landmark.OTHER or site.has("join_offer")) and (observation.hostile or site.has("protected_by")
                    or previous.has("known_guardians")):
                var remembered: Array = []
                if previous.get("reward_kind") == reward_kind and previous.get("ultimate") == observation.ultimate:
                    remembered = previous.get("known_guardians", [])
                var known := _observed_guardian_links(tile, site, remembered, visible)
                if not known.is_empty():
                    observation.known_guardians = known
                    observation.reward_kind = reward_kind
            memory[tile] = observation

func _observed_guardian_links(tile: Vector2i, site: Dictionary, remembered: Array,
        visible: Dictionary) -> Array[Vector2i]:
    var known: Array[Vector2i] = []
    for guard: Vector2i in remembered:
        if not visible.has(guard):
            known.append(guard)
    for guard: Vector2i in site.get("protected_by", []):
        if visible.has(guard) and Guardians.hostile(locations.get(guard, {})) and guard not in known:
            known.append(guard)
    if site.get("guarded", false) and Guardians.hostile(site) and tile not in known:
        known.append(tile)
    known.sort()
    return known

func _take_step(tile: Vector2i, cost: int) -> void:
    var army := selected_army(player)
    var previous: Vector2i = army.tile
    army.tile = tile
    Movement.pay(army, cost)
    _arrival(tile, previous, true)
    actions.observe_cities(self, player)
    _update_scouting(player)
    _evaluate_victory()

func fragment_count(faction_id: int) -> int:
    return factions[faction_id].fragments.size()

func revealed_burial_tile(faction_id: int) -> Vector2i:
    if not buried_relic_recovered and fragment_count(faction_id) == fragment_total():
        return burial_tile
    return Vector2i(-1, -1)

func can_excavate(acting_player: int) -> bool:
    if not _can_act(acting_player):
        return false
    var army := selected_army(player)
    return not army.is_empty() and army.movement_spent.x == 0 \
        and Movement.is_ground_passable(terrain, army.tile)

func start_excavation(acting_player: int, hero_id: int) -> bool:
    if not can_excavate(acting_player):
        return false
    var army := selected_army(player)
    if not army.heroes.any(func(hero: Dictionary) -> bool: return hero.id == hero_id):
        return false
    factions[player].excavations[_selected_armies[player]] = {"hero": hero_id, "tile": army.tile}
    army.movement_spent = Vector2i(1, 1)
    army.erase("troop_spent")
    army.erase("hero_spent")
    return true

# A dig belongs to its army and square, so it follows the digging hero into the other army there.
func _move_excavation(faction_id: int, from_id: int, to_id: int) -> void:
    var digs: Dictionary = factions[faction_id].excavations
    if digs.has(from_id):
        if not digs.has(to_id):
            digs[to_id] = digs[from_id]
        digs.erase(from_id)

func _resolve_excavations() -> void:
    excavation_result = ExcavationResult.NONE
    var faction: Dictionary = factions[player]
    for army_id: int in faction.excavations:
        var dig: Dictionary = faction.excavations[army_id]
        var army: Dictionary = faction.armies.get(army_id, {})
        var heroes: Array = army.get("heroes", [])
        var hero_index := heroes.find_custom(func(hero: Dictionary) -> bool: return hero.id == dig.hero)
        if hero_index == -1 or army.tile != dig.tile:
            excavation_result = maxi(excavation_result, ExcavationResult.INTERRUPTED)
        elif buried_relic_recovered or dig.tile != burial_tile:
            excavation_result = maxi(excavation_result, ExcavationResult.EMPTY)
        else:
            var hero: Dictionary = heroes[hero_index]
            _recover_artifact(player, hero, _scenario.BURIED_RELIC, heroes, dig.tile)
            buried_relic_recovered = true
            faction.forge_seen = true
            for faction_id: int in factions:
                if _visible[faction_id].has(dig.tile):
                    factions[faction_id].forge_seen = true
            excavation_result = ExcavationResult.RECOVERED
    faction.excavations.clear()
    _evaluate_xs_crown()

func has_fragment(faction_id: int, tile: Vector2i) -> bool:
    return factions[faction_id].fragments.has(tile)

func _explore_arrival(faction_id: int, army: Dictionary) -> void:
    _discover_fragment(faction_id, army)
    _collect_gold(faction_id, army.tile)
    _read_tome(faction_id, army)
    _use_improvement(faction_id, army)
    if artifact_bags.has(army.tile) and _can_stop_at(army.tile, army.troops, army.heroes):
        var recipient := Artifacts.first_hero(army.heroes)
        _take_loot(faction_id, army, recipient, false)

const AUTO_LOOT_LIMIT := 12

func collect_loot(actor: int) -> bool:
    if actor != player or campaign_outcome != CampaignOutcome.ONGOING:
        return false
    var army := selected_army(actor)
    if army.is_empty() or not artifact_bags.has(army.tile) or not _can_stop_at(army.tile, army.troops, army.heroes):
        return false
    _take_loot(actor, army, Artifacts.first_hero(army.heroes), true)
    return true

func _take_loot(actor: int, army: Dictionary, recipient: Dictionary, manual: bool) -> void:
    var bag: Array = artifact_bags[army.tile]
    while not bag.is_empty():
        if not manual and recipient.backpack.size() >= AUTO_LOOT_LIMIT:
            break
        _recover_artifact(actor, recipient, bag.pop_front(), army.heroes, army.tile, true)
    if bag.is_empty():
        artifact_bags.erase(army.tile)
    _evaluate_xs_crown()

func _recover_artifact(faction_id: int, recipient: Dictionary, artifact_id: String, heroes: Array,
        tile: Vector2i, loot := false) -> Dictionary:
    if loot:
        recipient.backpack.append(artifact_id)
    else:
        Artifacts.receive(recipient, artifact_id)
    _count(faction_id, "artifacts_found")
    _record_hero_event(recipient, "Artifact acquired", tile, Artifacts.ITEMS[artifact_id].name)
    var recovered: Dictionary = factions[faction_id].recovered_relics
    if not Artifacts.ITEMS[artifact_id].ultimate or recovered.has(artifact_id):
        return {}
    recovered[artifact_id] = true
    return _share_experience(heroes, CROWN_RELIC_XP)

func _discover_fragment(faction_id: int, army: Dictionary) -> void:
    var tile: Vector2i = army.tile
    var site: Dictionary = locations.get(tile, {})
    if not site.get("fragment", false) or Guardians.locked(locations, site) or has_fragment(faction_id, tile):
        return
    factions[faction_id].fragments[tile] = true
    _share_experience(army.heroes, FRAGMENT_XP)
    var discoverer := Artifacts.first_hero(army.heroes)
    _record_hero_event(discoverer, "Obelisk visited", tile)

## A gold pile goes to the treasury of whoever walks onto it (#745).
func _collect_gold(faction_id: int, tile: Vector2i) -> void:
    var site: Dictionary = locations.get(tile, {})
    if not site.has("gold") or Guardians.locked(locations, site):
        return
    factions[faction_id].gold += site.gold
    var untold: int = _gold_found.gold if _gold_found.get("faction") == faction_id else 0
    _gold_found = {"faction": faction_id, "gold": untold + site.gold}
    locations.erase(tile)

## The gold the acting player's hero has just picked up, told once; 0 when there is none.
func take_gold_found(acting_player: int) -> int:
    var found := _gold_found
    _gold_found = {}
    return found.gold if acting_player == player and found.get("faction") == acting_player else 0

## An Ancient Tome teaches every hero of the army that finds it, and is gone (#892).
func _read_tome(faction_id: int, army: Dictionary) -> void:
    var site: Dictionary = locations.get(army.tile, {})
    if not site.has("tome") or Guardians.locked(locations, site):
        return
    for hero: Dictionary in army.heroes:
        Heroes.add_experience(hero, site.tome, match_seed)
    _note_gain(faction_id, site.name, "+%d XP" % site.tome, "tome", army.heroes)
    locations.erase(army.tile)

## A place that improves heroes helps every hero of the army who has not been there, without a question (#892).
func _use_improvement(faction_id: int, army: Dictionary) -> void:
    var site: Dictionary = locations.get(army.tile, {})
    if not site.has("improvement") or Guardians.locked(locations, site):
        return
    var improved: Array = army.heroes.filter(func(hero: Dictionary) -> bool:
        return not hero.get("visited_improvements", {}).has(army.tile))
    if improved.is_empty():
        return
    for hero: Dictionary in improved:
        _improve_hero(hero, army.tile)
    _update_scouting(faction_id)
    _note_gain(faction_id, site.name, site.improvement.description,
        str(site.improvement.get("picture", site.improvement.attribute)), improved)

## A Town Hall or City Hall teaches each hero of its kingdom who comes to the gate, once in a lifetime for each city (#933). It is
## remembered with the places that improve a hero; no such place stands on a gate. Whoever is hired there has not arrived.
## A City Hall holds the Town Hall's lesson too. A hero who has had only that one is marked "Town Hall" here,
## one who has had both is marked true, as in saves from before the Town Hall taught anything (#966).
func _visit_hall(faction_id: int, tile: Vector2i, heroes: Array, residents := []) -> void:
    var city := settlement_at(tile)
    if city.is_empty() or city.owner != faction_id:
        return
    var hall := "City Hall" if city.buildings.has("City Hall") else "Town Hall"
    if not city.buildings.has(hall):
        return
    var taught := {}
    for hero: Dictionary in heroes:
        var visited: Dictionary = hero.get_or_add("visited_improvements", {})
        var lessons := (2 if hall == "City Hall" else 1) - (0 if not visited.has(tile) else 1 if visited[tile] is String else 2)
        if hero.id in residents or lessons <= 0:
            continue
        visited[tile] = true if hall == "City Hall" else hall
        Heroes.add_experience(hero, lessons * Construction.HALL_XP, match_seed)
        taught.get_or_add(lessons, []).append(hero)
    for lessons: int in taught:
        _note_gain(faction_id, settlement_name(city), "%s: +%d XP" % [hall, lessons * Construction.HALL_XP],
            hall.to_snake_case(), taught[lessons])

func _improve_hero(hero: Dictionary, tile: Vector2i) -> void:
    var improvement: Dictionary = locations[tile].improvement
    hero.get_or_add("visited_improvements", {})[tile] = true
    if improvement.attribute == "experience":
        Heroes.add_experience(hero, improvement.bonus, match_seed)
    else:
        hero[improvement.attribute] = hero.get(improvement.attribute, 0) + improvement.bonus

func _note_gain(faction_id: int, place: String, description: String, picture: String, heroes: Array) -> void:
    _site_gains.append({"faction": faction_id, "name": place, "description": description, "picture": picture,
        "heroes": heroes.map(func(hero: Dictionary) -> int: return hero.id)})

## What the acting player's heroes have just gained from places, told once.
func take_site_gains(acting_player: int) -> Array:
    var found := _site_gains.filter(func(gain: Dictionary) -> bool: return gain.faction == acting_player)
    _site_gains = []
    return found if acting_player == player else []

func _is_location_stop(faction_id: int, tile: Vector2i) -> bool:
    if _towers.has(tile) or footprint_cells.has(tile) or (buried_relic_recovered and tile == burial_tile):
        return true
    return artifact_bags.has(tile) or _has_fallen_hero(faction_id, tile) \
        or (locations.has(tile) and not has_fragment(faction_id, tile))

func _has_fallen_hero(faction_id: int, tile: Vector2i) -> bool:
    for marker: Dictionary in fallen_heroes.values():
        if marker.faction == faction_id and marker.tile == tile:
            return true
    return false

# People may end a move on their own army's square. The computer opponent never moves onto one.
func _shares_with(faction_id: int) -> int:
    return 0 if ai_difficulties.has(faction_id) else faction_id

func _legal_step(army: Dictionary, to: Vector2i) -> int:
    if _hostile_watch(player, to) or is_wall(to) or _is_hostile_settlement(player, to) or _army_faction_at(to, _shares_with(player)) != 0:
        return 0
    if locations.get(to, {}).get("guarded", false):
        return 0
    var cost := Movement.army_step_cost(terrain, army.tile, to, army, _wall_access)
    return cost if cost <= Movement.army_remaining(army) else 0

func _known_access(selected := selected_army(player), landmarks := scouted_landmarks(player), viewer := player) -> Dictionary:
    var access := {}
    var approaches := {}
    access[Movement.TOWER_APPROACH] = approaches
    for tile: Vector2i in _wall_access[Movement.TOWER_APPROACH]:
        if tile_visibility(viewer, tile) != Visibility.UNEXPLORED:
            approaches[tile] = _wall_access[Movement.TOWER_APPROACH][tile]
    for tile: Vector2i in known_towers(viewer):
        access[tile] = TileAccess.BLOCKED if tile_visibility(viewer, tile) == Visibility.VISIBLE and _hostile_watch(viewer, tile) else TileAccess.STOP
    for tile: Vector2i in landmarks:
        if landmarks[tile].guarded:
            access[tile] = TileAccess.BLOCKED
        elif not has_fragment(viewer, tile):
            access[tile] = TileAccess.STOP
    var forge := known_forge_tile(viewer)
    if forge != Vector2i(-1, -1) and not access.has(forge):
        access[forge] = TileAccess.STOP
    for tile: Vector2i in artifact_bags:
        if tile_visibility(viewer, tile) == Visibility.VISIBLE and not access.has(tile):
            access[tile] = TileAccess.STOP
    for marker: Dictionary in fallen_heroes.values():
        if marker.faction == viewer and tile_visibility(viewer, marker.tile) != Visibility.UNEXPLORED \
                and not access.has(marker.tile):
            access[marker.tile] = TileAccess.STOP
    for cell: Variant in _wall_access:
        if cell is Vector2i and tile_visibility(viewer, cell) != Visibility.UNEXPLORED:
            access[cell] = TileAccess.WALL
    var known_gates := {}
    access[Movement.GATE_FACING] = known_gates
    for settlement in settlements():
        if tile_visibility(viewer, settlement.tile) != Visibility.UNEXPLORED:
            var facing := settlement_gate_facing(settlement.tile)
            if facing != Vector2i.ZERO:
                known_gates[settlement.tile] = facing
            access[settlement.tile] = TileAccess.GATE
        if tile_visibility(viewer, settlement.tile) != Visibility.UNEXPLORED \
                and scouted_settlement_owner(viewer, settlement) != viewer:
            access[settlement.tile] = TileAccess.BLOCKED
    for faction_id: int in factions:
        if faction_id == viewer:
            continue
        for army: Dictionary in factions[faction_id].armies.values():
            if tile_visibility(viewer, army.tile) == Visibility.VISIBLE:
                access[army.tile] = TileAccess.BLOCKED
    for friendly: Dictionary in factions[viewer].armies.values():
        if friendly == selected:
            continue
        if _shares_with(viewer) == 0:
            access[friendly.tile] = TileAccess.BLOCKED
        elif access.get(friendly.tile) not in [TileAccess.BLOCKED, TileAccess.GATE, TileAccess.WALL]:
            access[friendly.tile] = TileAccess.STOP  # a move may end with a friend, not pass through
    return access

func _known_terrain(faction_id: int) -> Dictionary:
    var result := {}
    for tile: Vector2i in _explored[faction_id]:
        result[tile] = terrain[tile]
    return result

func _update_scouting(faction_id: int) -> void:
    var faction: Dictionary = factions[faction_id]
    var visible := {}
    for tile: Vector2i in _towers:
        if _towers[tile].owner == faction_id:
            Watch.reveal(visible, terrain, tile, Watch.WATCH)
    for settlement in settlements():
        if settlement.owner == faction_id:
            visible[settlement.tile] = true
            if _has_troops(settlement):
                _reveal_around_walls(visible, settlement.tile)
    for army: Dictionary in faction.armies.values():
        var center: Vector2i = army.tile
        var radius := Heroes.highest(army.heroes, "scouting") + (Watch.VIEW_BONUS if _towers.has(center) else 0)
        for y in range(center.y - radius, center.y + radius + 1):
            for x in range(center.x - radius, center.x + radius + 1):
                var tile := Vector2i(x, y)
                if terrain.has(tile):
                    visible[tile] = true
    # Forging the Crown cannot be hidden: every kingdom sees the heroes who hold the relics.
    for forger: Dictionary in crown_forgers(faction_id):
        for bearer: Dictionary in forger.bearers:
            visible[bearer.tile] = true
    _visible[faction_id] = visible
    _explored[faction_id].merge(visible, true)
    _observe_landmarks(faction.get_or_add("scouted_landmarks", {}), visible)
    var observed_owners: Dictionary = faction.get_or_add("scouted_owners", {})
    for settlement in settlements():
        if visible.has(settlement.tile):
            observed_owners[settlement.tile] = settlement.owner
    if buried_relic_recovered and visible.has(burial_tile):
        faction.forge_seen = true

## Any troop counts: in the garrison, or with an army of the owner at the gate.
func _has_troops(city: Dictionary) -> bool:
    return not city.garrison.is_empty() or factions[city.owner].armies.values().any(
        func(army: Dictionary) -> bool: return army.tile == city.tile and not army.troops.is_empty())

func _reveal_around_walls(visible: Dictionary, gate: Vector2i) -> void:
    var walls := Rect2i(gate, Vector2i.ONE)
    # No castle is wider than 3 squares, so all of its walls are within 2 squares of the gate.
    for y in range(gate.y - 2, gate.y + 3):
        for x in range(gate.x - 2, gate.x + 3):
            if footprint_cells.get(Vector2i(x, y)) == gate:
                walls = walls.merge(Rect2i(x, y, 1, 1))
    var area := walls.grow(CITY_SIGHT)
    for y in range(area.position.y, area.end.y):
        for x in range(area.position.x, area.end.x):
            var tile := Vector2i(x, y)
            if terrain.has(tile):
                visible[tile] = true

func army_power(actor: int, army_id: int) -> Dictionary:
    if actor != player or not factions[actor].armies.has(army_id):
        return {}
    return Battle.army_power(factions[actor].armies[army_id])

func garrison_power(actor: int, gate: Vector2i) -> Dictionary:
    var city := settlement_at(gate)
    if actor != player or city.get("owner") != actor:
        return {}
    return Battle.army_power({"troops": city.garrison, "heroes": []})

func known_army_power(actor: int, tile: Vector2i) -> Dictionary:
    var target := _observed_defense(actor, _known_settlement_gate(tile), true)
    if target.is_empty() or target.tier == CombatPrediction.Tier.POOR:
        return {}
    # Even Excellent scouting hides equipment. Never price a hidden hero.
    if not target.known.heroes.is_empty():
        return {}
    var bounds := []
    for index in [0, 1]:
        var counts := {}
        for troop: String in target.known.troops:
            counts[troop] = target.known.troops[troop][index]
        bounds.append(Battle.army_power({"troops": counts, "heroes": [],
            "lair": target.known.get("lair", false)}).total)
    return {"low": bounds[0], "high": bounds[1], "exact": bounds[0] == bounds[1], "remembered": false}

func known_towers(viewer: int) -> Dictionary:
    var known := {}
    for tile: Vector2i in _towers:
        var sight := tile_visibility(viewer, tile)
        if sight == Visibility.UNEXPLORED:
            continue
        var tower: Dictionary = _towers[tile]
        var bridge: Array[Vector2i] = []
        var spur: Array[Vector2i] = []
        var approach_tiles := bridge if tower.variant == "island" else spur
        for step in range(1, tower.length):
            var part: Vector2i = tile + tower.approach * step
            if tile_visibility(viewer, part) != Visibility.UNEXPLORED:
                approach_tiles.append(part)
        var owner: int = tower.owner if sight == Visibility.VISIBLE else -1
        known[tile] = {"owner": owner, "staffed": owner >= 0 and not tower.garrison.is_empty(), "variant": tower.variant, "bridge_tiles": bridge,
            "spur_tiles": spur,
            "surveyed": tower.surveyed.has(viewer), "defense": Watch.DEFENSE, "approach": tower.approach}
    return known

func _hostile_watch(actor: int, tile: Vector2i) -> bool:
    return _towers.has(tile) and _towers[tile].owner != actor and not _towers[tile].garrison.is_empty()

func tower_garrison(actor: int, tile: Vector2i) -> Dictionary:
    if not _can_act(actor) or not _towers.has(tile) or _hostile_watch(actor, tile):
        return {}
    var army := selected_army(actor)
    if army.is_empty() or army.tile != tile:
        return {}
    var tower: Dictionary = _towers[tile]
    var used := Watch.space_used(tower.garrison)
    var post := {}
    var retrieve := {}
    for troop: String in Movement.TROOPS:
        var cost: int = Movement.TROOPS[troop].get("leadership", 0)
        if cost > 0:
            @warning_ignore("integer_division")
            post[troop] = mini(army.troops.get(troop, 0), (Watch.CAPACITY - used) / mini(cost, Watch.CAPACITY))
            retrieve[troop] = mini(tower.garrison.get(troop, 0), room_for(army, troop))
    return {"stationed": tower.garrison.duplicate(), "available": army.troops.duplicate(),
        "used": used, "free": Watch.CAPACITY - used, "maximum": Watch.CAPACITY,
        "post_limits": post, "retrieve_limits": retrieve}

func transfer_at_tower(actor: int, tile: Vector2i, troop: String, quantity: int, to_army: bool) -> bool:
    var view := tower_garrison(actor, tile)
    if quantity < 1 or quantity > view.get("retrieve_limits" if to_army else "post_limits", {}).get(troop, 0):
        return false
    var site: Dictionary = _towers[tile]
    if not _transfer_garrison(actor, site, troop, quantity, to_army, true):
        return false
    site.owner = 0 if site.garrison.is_empty() else actor
    _update_scouting(actor)
    return true

func _clear_watch(tile: Vector2i) -> void:
    var tower: Dictionary = _towers[tile]
    var owner: int = tower.owner
    tower.owner = 0
    tower.garrison = {}
    tower.garrison_origins = {}
    tower.garrison_fatigue = {}
    if owner != 0:
        _update_scouting(owner)

func can_attack_tower(actor: int, tile: Vector2i) -> bool:
    return _can_attack_tile(actor, tile) and _hostile_watch(actor, tile) and _army_faction_at(tile) == 0

func attack_tower(actor: int, tile: Vector2i) -> Dictionary:
    if not can_attack_tower(actor, tile):
        return {}
    var tower: Dictionary = _towers[tile]
    var defense := {"troops": tower.garrison, "heroes": [], "troop_origins": garrison_origins(tower)}
    var result := _resolve_battle(tile, defense, tower.owner, Watch.DEFENSE, false, false, true)
    if result.is_empty():
        return {}
    if result.defender.troops.is_empty():
        _clear_watch(tile)
    else:
        for unit: String in tower.garrison:
            _take_garrison_batches(tower.garrison_fatigue, unit, tower.garrison[unit] - result.defender.troops.get(unit, 0), tower.garrison[unit])
        tower.garrison = result.defender.troops.duplicate()
        tower.garrison_origins = result.defender.troop_origins.duplicate(true)
    if result.defender_faction == 0:
        result.neutral_name = "Watchtower guard"
    _remember_battle(result, tile)
    _after_combat(tile, result)
    _update_scouting(player)
    return Battle.finalize_report(result)

func _watch_arrival(army: Dictionary, previous: Vector2i) -> void:
    var tile: Vector2i = army.tile
    if _towers.has(tile) and not _towers[tile].surveyed.has(player):
        _towers[tile].surveyed[player] = true
        Watch.reveal(_explored[player], terrain, tile, 4 if scenario_id == EXTRA_SMALL else 7)
    for center: Vector2i in _towers:
        if not _hostile_watch(player, center) or Watch.distance(center, tile) > Watch.WATCH:
            continue
        var owner: int = _towers[center].owner
        if owner == 0:
            continue
        var reports: Dictionary = _sightings.get_or_add(owner, {})
        var key := Vector2i(player, _selected_armies[player])
        var direction := Vector2i.ZERO
        if Watch.distance(center, previous) <= Watch.WATCH and Watch.distance(previous, tile) == 1:
            direction = tile - previous
        reports[key] = Watch.sighting(day, player, army, direction)
