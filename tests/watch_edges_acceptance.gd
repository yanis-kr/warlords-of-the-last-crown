extends RefCounted
## The open edges of the Watchtower acceptance (#755): overlapping watches, objectives before and after the towers are
## placed, and what a Hard rival does first.

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const Movement = Game.Movement
const LAYOUTS := [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]
const SEED := 42  # its generated Small map has the longest way round a tower but one of the 42 maps in docs/evidence/watch/acceptance.md
const FAR := 4000
const DETOUR := 2 * Movement.UNITS_PER_POINT

static func run(check: Callable) -> void:
    _overlapping_watches(check)
    _two_kingdoms_watch(check)
    for layout: String in LAYOUTS:
        _objectives(check, layout, SEED)
    _first_things_first(check)

## The map as it was before the towers: the same steps as GameState.reset up to their placement.
static func _before_towers(layout: String, seed_value: int) -> Dictionary:
    var rules = Game.SCENARIOS[layout]
    var map: Dictionary = rules.create_map(seed_value)
    var cells: Dictionary = Game.Footprints.build(map, layout, rules.MAP_SIZE)
    if layout in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        Game.Footprints.clear_perimeter(map.terrain, cells)
    Game.Footprints.connect_roads(map.terrain, cells, map.locations)
    if layout in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        Game.LairMountains.raise(map, cells)
    return map

static func _objectives(check: Callable, layout: String, seed_value: int) -> void:
    var game := Game.new(1, seed_value, layout)
    var map := _before_towers(layout, seed_value)
    var open: Dictionary = game._wall_access.duplicate()
    open.erase(Movement.TOWER_APPROACH)
    var closed: Dictionary = game._wall_access.duplicate()
    for tile: Vector2i in game._towers:
        closed[tile] = Movement.TileAccess.BLOCKED
    var goals: Array = map.locations.keys() + map.hamlets.keys() + [map.burial_tile]
    for faction: Dictionary in map.factions.values():
        goals.append(faction.capital.tile)
    var lost := []
    var longer := []
    for faction: Dictionary in map.factions.values():
        var start: Vector2i = faction.capital.tile
        var before := Movement.reachable(map.terrain, start, FAR, open)
        var after := Movement.reachable(game.terrain, start, FAR, closed)
        for goal: Vector2i in goals:
            if goal == start:
                continue
            if not before.has(goal) or not after.has(goal):
                lost.append(goal)
            elif after[goal] > before[goal] + DETOUR:
                longer.append(goal)
    check.call(lost.is_empty(), "%s %d: every objective is within reach of every capital, before the towers and past hostile ones %s" % [layout, seed_value, lost])
    check.call(longer.is_empty(), "%s %d: hostile towers make no way to an objective more than 2 movement points longer %s" % [layout, seed_value, longer])
    # Whoever starts, the map and its towers are the same.
    var same := true
    var last := Game.new(game.factions.size(), seed_value, layout)
    same = last.terrain == game.terrain and last._towers == game._towers
    check.call(same, "%s %d: the first player changes nothing about the towers" % [layout, seed_value])

static func _tower(owner: int, approach: Vector2i) -> Dictionary:
    return {"owner": owner, "surveyed": {}, "approach": approach, "length": 2, "variant": "mountain",
        "garrison": {"spearmen": 1}, "garrison_origins": Game.TroopRoster.from_counts({"spearmen": 1}, "Human"),
        "garrison_fatigue": {}, "garrison_capacity": Game.Watch.CAPACITY}

## Two watches of one kingdom see the same road: one report for one army, and sight ends only with the last of them.
static func _overlapping_watches(check: Callable) -> void:
    var game := Game.new()
    var upper := Vector2i(3, 9)
    var lower := Vector2i(3, 11)
    game._towers = {upper: _tower(1, Vector2i.RIGHT), lower: _tower(1, Vector2i.RIGHT)}
    game.selected_army(1).tile = game.factions[1].capital.tile
    game._update_scouting(1)
    game.end_turn(1)
    var walker := game.selected_army(2)
    walker.tile = Vector2i(6, 15)
    game._update_scouting(2)
    for _step in 5:
        game.move_direction(2, Vector2i.UP)
    check.call(walker.tile == Vector2i(6, 10), "the army walks the road past both watches")
    var rows: Array = game._sightings.get(1, {}).values()
    check.call(rows.size() == 1 and rows[0].tile == walker.tile and rows[0].direction == Vector2i.UP,
        "two overlapping watches make one report, with the last place and direction %s" % [rows])
    var shared := Vector2i(5, 10)
    game._update_scouting(1)
    check.call(game.tile_visibility(1, shared) == Game.Visibility.VISIBLE, "both watches see the place between them")
    game._towers[upper].owner = 0
    game._towers[upper].garrison = {}
    game._update_scouting(1)
    check.call(game.tile_visibility(1, shared) == Game.Visibility.VISIBLE, "the second watch still sees it after the first falls")
    game._towers[lower].owner = 0
    game._towers[lower].garrison = {}
    game._update_scouting(1)
    check.call(game.tile_visibility(1, shared) == Game.Visibility.EXPLORED, "with the last watch gone, sight ends")
    game.end_turn(2)
    check.call(game.daily_report(1, false).get("sightings", []).size() == 1, "the report outlives both watches")

## Watches of two kingdoms see the same army: each owner gets its own report, the walker none.
static func _two_kingdoms_watch(check: Callable) -> void:
    var game := Game.new(1, 42, Game.STANDARD)
    var walker := game.selected_army(1)
    var path := Vector2i.ZERO
    for side: Vector2i in Movement.DIRECTIONS:
        if game.reachable_tiles(1).has(walker.tile + side):
            path = side
            break
    var near: Vector2i = walker.tile + path
    game._towers = {near + Vector2i(2, 0): _tower(2, Vector2i.LEFT), near + Vector2i(-2, 0): _tower(3, Vector2i.RIGHT)}
    check.call(path != Vector2i.ZERO and game.move_direction(1, path), "the army takes a step between two hostile watches")
    check.call(game._sightings.get(2, {}).size() == 1 and game._sightings.get(3, {}).size() == 1
        and not game._sightings.has(1) and not game._sightings.has(4), "each kingdom that watches gets one report, nobody else")

## A Hard rival takes a free relic, or an open capital beside it, before it bothers with a watch.
static func _first_things_first(check: Callable) -> void:
    var game := Game.new()
    game.ai_difficulties = {1: Game.AiDifficulty.HARD}
    var army := game.selected_army(1)
    var tower := Vector2i(3, 11)
    game._clear_watch(tower)
    game.factions[1].capital.garrison = {}  # its walls would show better things (#922)
    game.factions[1].scouted_landmarks.clear()
    army.tile = Vector2i(6, 11)
    army.movement_spent = Vector2i(0, 1)
    game._update_scouting(1)
    game.day = 5
    check.call(AI._movement_destination(game, army, {}) == tower, "with nothing better near, an empty watch is worth the way")
    var relic: Vector2i = army.tile + Vector2i(0, 2)
    game.artifact_bags[relic] = [Game.Artifacts.SWORD]
    check.call(AI._movement_destination(game, army, {}) == relic, "a relic in sight comes before the watch")
    game.artifact_bags.clear()
    game.selected_army(2).tile = Vector2i(9, 9)
    game.factions[2].capital.garrison.clear()
    army.tile = game.factions[2].capital.tile + Game.Footprints.orientations(game.footprint_cells)[game.factions[2].capital.tile]
    game._towers = {army.tile + Vector2i(2, 0): _tower(0, Vector2i.LEFT)}
    game._towers.values()[0].garrison = {}
    game._update_scouting(1)
    check.call(AI.play_turn(game) and game.factions[2].capital.owner == 1, "an open capital falls before the watch is visited")
