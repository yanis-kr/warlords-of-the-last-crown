extends RefCounted

## Every kingdom of Small, Standard and Large has the same places that improve a hero, some near home (#720, #729).
const Game = preload("res://scripts/core/game_state.gd")
const Opponent = preload("res://scripts/core/computer_opponent.gd")
const Movement = preload("res://scripts/core/movement.gd")

const PLACES := ["Fountain of Endurance", "Library", "Ranger's Lodge", "Raven Shrine", "Warrior's Academy"]
const NEAR := 12

static func _steps(from: Vector2i, to: Vector2i) -> int:
    return maxi(absi(from.x - to.x), absi(from.y - to.y))

## The places by the kingdom whose capital is nearest, as {faction: {name: steps from the capital}}.
static func places(game: Game) -> Dictionary:
    var found := {}
    for tile: Vector2i in game.locations:
        if not game.locations[tile].has("improvement"):
            continue
        var ids := game.factions.keys()
        ids.sort_custom(func(a: int, b: int) -> bool:
            return _steps(game.factions[a].capital.tile, tile) < _steps(game.factions[b].capital.tile, tile))
        found.get_or_add(ids[0], {})[game.locations[tile].name] = _steps(game.factions[ids[0]].capital.tile, tile)
    return found

static func run(check: Callable, _tree: SceneTree = null) -> void:
    for scenario: String in [Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        var wrong := []
        for map_seed in range(1, 2 if scenario == Game.SMALL else 41 if scenario == Game.SEEDED_SMALL else 7):
            var game := Game.new(1, map_seed, scenario)
            var found := places(game)
            if game.locations.values().filter(func(site: Dictionary) -> bool: return site.has("improvement")).size() != PLACES.size() * game.factions.size():
                wrong.append([map_seed, "not five for each kingdom"])
            var first: Dictionary = found.get(1, {})
            for faction: int in game.factions:
                var names: Array = found.get(faction, {}).keys()
                names.sort()
                if names != PLACES or found[faction] != first or first.values().filter(func(far: int) -> bool: return far <= NEAR).size() < 3 \
                        or first.values().max() <= NEAR:
                    wrong.append([map_seed, faction, found.get(faction, {})])
        check.call(wrong.is_empty(), "%s: five places for every kingdom, as far for each, three near home: %s" % [scenario, wrong])
    _rivals(check)
    _shrine(check)

## The Raven Shrine gives half as much as a Library, drawn as itself, once for each hero, and absent from Extra Small (#729).
static func _shrine(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    var army: Dictionary = game.selected_army(1)
    army.tile = game.locations.keys().filter(func(tile: Vector2i) -> bool: return game.locations[tile].name == "Raven Shrine").front()
    game._update_scouting(1)
    var id: int = army.heroes[0].id
    check.call(str(game.scouted_landmarks(1)[army.tile].improves) == "shrine"
        and preload("res://scripts/ui/art_assets.gd").site(preload("res://scripts/ui/terrain_board.gd").IMPROVEMENT_SITE_KEYS.shrine) != null,
        "the Raven Shrine has its own picture on the map")
    check.call(game.visit_improvement(1, id) and army.heroes[0].experience == 100 and not game.visit_improvement(1, id), "it gives 100 XP, once for each hero")
    check.call(army.heroes[0].level_options.size() == 3, "which takes a new hero straight to level 2 (#931)")
    var copy := Game.new()
    check.call(copy.restore_snapshot(game.snapshot()) and copy.locations[army.tile] == game.locations[army.tile], "a saved campaign keeps it")
    _older_values(check)
    check.call(not Game.new(1, 3, Game.EXTRA_SMALL).locations.values().any(func(site: Dictionary) -> bool: return site.name == "Raven Shrine"), "Extra Small stays as measured")

## The Academy gave 5 leadership and the Shrine 50 XP before 1.0.0 (#931). A campaign keeps the values it was started with.
static func _older_values(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    var tiles := {}
    for tile: Vector2i in game.locations:
        if game.locations[tile].name in ["Raven Shrine", "Warrior's Academy"]:
            tiles[game.locations[tile].name] = tile
    game.locations[tiles["Raven Shrine"]].improvement.merge({"bonus": 50, "description": "+50 XP"}, true)
    game.locations[tiles["Warrior's Academy"]].improvement.merge({"bonus": 5, "description": "+5 leadership"}, true)
    var army: Dictionary = game.selected_army(1)
    army.tile = tiles["Raven Shrine"]
    game.visit_improvement(1, army.heroes[0].id)
    var copy := Game.new()
    var loaded := copy.restore_snapshot(game.snapshot())
    army = copy.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    check.call(loaded and hero.experience == 50 and not copy.visit_improvement(1, hero.id) and hero.experience == 50,
        "an older save loads and its Shrine does not pay the same hero again")
    army.tile = tiles["Warrior's Academy"]
    var led: int = hero.leadership
    check.call(copy.improvement_visit(1).description == "+5 leadership" and copy.visit_improvement(1, hero.id) and hero.leadership == led + 5,
        "its Academy still gives the 5 leadership it names")

static func _goal(game: Game, tile: Vector2i) -> bool:
    return Opponent._scouted_goals(game).any(func(goal: Dictionary) -> bool: return goal.tile == tile)

## A computer rival makes for a place it has scouted, uses it once, and then leaves it alone.
static func _rivals(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    var army: Dictionary = game.selected_army(1)
    var library: Vector2i = game.locations.keys().filter(func(tile: Vector2i) -> bool:
        return game.locations[tile].name == "Library" and _steps(tile, army.tile) <= NEAR).front()
    var unseen := _goal(game, library)
    army.tile = library
    game._update_scouting(1)
    var wanted := _goal(game, library)
    Opponent._claim_here(game, army)
    check.call(not unseen and wanted and army.heroes[0].experience == 200 and not _goal(game, library),
        "a rival seeks a Library only once it has seen it, and only until it has been there")
    game = Game.new(1, 3, Game.STANDARD)
    game.ai_difficulties = {1: Game.AiDifficulty.NORMAL}
    army = game.selected_army(1)
    army.tile = library + Vector2i(3, 0)
    game._update_scouting(1)
    var seen := _goal(game, library)
    Opponent.play_turn(game)
    check.call(seen and game.factions[1].armies.values().any(func(own: Dictionary) -> bool:
        return own.heroes.any(func(hero: Dictionary) -> bool: return hero.get("visited_improvements", {}).has(library))),
        "a rival walks to a Library three squares away and uses it the same day")
    game = Game.new(1, 3, Game.EXTRA_SMALL)
    var place: Vector2i = game.locations.keys().filter(func(tile: Vector2i) -> bool: return game.locations[tile].has("improvement")).front()
    game.selected_army(1).tile = place + Vector2i(0, 1)
    game._update_scouting(1)
    check.call(game.scouted_landmarks(1).has(place) and not _goal(game, place), "Extra Small's rivals keep their measured behaviour")
