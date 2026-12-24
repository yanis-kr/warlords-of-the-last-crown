extends RefCounted

## Gold piles off the roads of Small, Standard and Large, some with a few guards (#745).
const Game = preload("res://scripts/core/game_state.gd")
const Opponent = preload("res://scripts/core/computer_opponent.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Footprints = preload("res://scripts/core/footprints.gd")
const Piles = preload("res://scripts/core/gold_piles.gd")
const Gains = preload("res://tests/gains_acceptance.gd")

static func piles(game: Game, guarded: bool) -> Array:
    return game.locations.keys().filter(func(tile: Vector2i) -> bool:
        return game.locations[tile].has("gold") and game.locations[tile].guarded == guarded)

static func _apart(a: Vector2i, b: Vector2i) -> int:
    return maxi(absi(a.x - b.x), absi(a.y - b.y))

static func run(check: Callable, tree: SceneTree) -> void:
    for scenario: String in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        var wrong := []
        for map_seed: int in range(1, 41) if scenario == Game.SEEDED_SMALL else range(1, 13) + ([48] if scenario == Game.STANDARD else []):  # 48 is a full map
            wrong.append_array(_faults(Game.new(1, map_seed, scenario)).map(func(fault: Variant) -> Array: return [map_seed, fault]))
        check.call(wrong.is_empty(), "%s: gold for every kingdom, off the roads, and guards block nothing: %s" % [scenario, wrong.slice(0, 5)])
    for scenario: String in [Game.EXTRA_SMALL, Game.SMALL]:
        var plain := Game.new(1, 3, scenario)
        check.call(piles(plain, false).is_empty() and piles(plain, true).is_empty(), "%s stays as it was" % scenario)
    var first := Game.new(1, 3, Game.STANDARD)
    check.call(first.locations == Game.new(1, 3, Game.STANDARD).locations and piles(first, false) != piles(Game.new(1, 4, Game.STANDARD), false),
        "the map number decides where the gold lies")
    _only_gold(check)
    _collect(check)
    _guards(check)
    _rivals(check)
    await _screen(check, tree)

static func _faults(game: Game) -> Array:
    var faults := []
    var rules = Game.SCENARIOS[game.scenario_id]
    var kingdoms: int = game.factions.size()
    var open := piles(game, false)
    var held := piles(game, true)
    # A full map may lack room for a guard or two; their gold then lies open.
    if open.size() + held.size() != (rules.GOLD_PILES.open + rules.GOLD_PILES.guarded) * kingdoms \
            or held.size() < (rules.GOLD_PILES.guarded - 2) * kingdoms:
        faults.append(["count", open.size(), held.size()])
    for tile: Vector2i in open + held:
        var site: Dictionary = game.locations[tile]
        if site.gold < 50 or site.gold > 200 or site.gold % 10 != 0:
            faults.append(["amount", tile, site.gold])
        if game.terrain[tile] == Movement.Terrain.ROAD or game.footprint_cells.has(tile) or tile == game.burial_tile:
            faults.append(["place", tile])
        for copy: Vector2i in _copies(rules, tile):
            if game.locations.get(copy, {}) != site:
                faults.append(["not the same for every kingdom", tile, copy])
        for other: Vector2i in game.locations.keys() + game.footprint_cells.values():
            if other != tile and _apart(tile, other) < 3:
                faults.append(["crowded", tile, other])
    # A peaceful traveller: every road, gate, site and open pile without entering the reach of a pile's guards.
    var land := game.terrain.duplicate()
    for tile: Vector2i in held:
        for y in range(-1, 2):
            for x in range(-1, 2):
                var near := tile + Vector2i(x, y)
                if land[near] == Movement.Terrain.ROAD:
                    faults.append(["guards on a road", tile])
                land[near] = Movement.Terrain.WATER
    var goals := game.locations.keys().filter(func(tile: Vector2i) -> bool: return tile not in held)
    if not Footprints.connected(land, game.footprint_cells, goals + [game.burial_tile]):
        faults.append("guards cut something off")
    return faults

static func _copies(rules, tile: Vector2i) -> Array:
    for y: int in rules.GOLD_REGION.y:
        for x: int in rules.GOLD_REGION.x:
            var copies: Array = rules.gold_copies(Vector2i(x, y))
            if tile in copies:
                return copies
    return []

## The gold comes last: terrain, roads and every other site are those of the same map without it.
static func _only_gold(check: Callable) -> void:
    var same := true
    for scenario: String in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        var game := Game.new(1, 5, scenario)
        var rules = Game.SCENARIOS[scenario]
        var layout: Dictionary = rules.create_map(5)
        var cells := Footprints.build(layout, scenario, rules.MAP_SIZE)
        Footprints.clear_perimeter(layout.terrain, cells)
        Footprints.connect_roads(layout.terrain, cells, layout.locations)
        var others := game.locations.duplicate()
        for tile: Vector2i in piles(game, false) + piles(game, true):
            others.erase(tile)
        same = same and layout.terrain == game.terrain and layout.locations == others and layout.burial_tile == game.burial_tile
    check.call(same, "the rest of a map is the same as without the gold")

## Puts the first army beside a pile, on a square from which it can step onto it.
static func _beside(game: Game, tile: Vector2i, distance := 1) -> bool:
    for side: Vector2i in Movement.DIRECTIONS:
        var from := tile + side * distance
        if Movement.is_ground_passable(game.terrain, from) and not game.locations.has(from) and not game.footprint_cells.has(from):
            game.selected_army(1).tile = from
            game._update_scouting(1)
            return true
    return false

static func _collect(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    var tile: Vector2i = piles(game, false).front()
    var amount: int = game.locations[tile].gold
    _beside(game, tile)
    var before: int = game.factions[1].gold
    var kind: int = game.scouted_landmarks(1)[tile].kind
    var copy := Game.new()
    var kept: bool = copy.restore_snapshot(game.snapshot()) and copy.locations[tile] == game.locations[tile]
    check.call(kind == Game.Landmark.GOLD and kept, "a pile in sight is known as gold and is saved with the campaign")
    game.follow_route(1, tile)
    check.call(game.selected_army(1).tile == tile and game.factions[1].gold == before + amount and not game.locations.has(tile)
        and not game.scouted_landmarks(1).has(tile), "walking onto a pile pays its gold and takes it off the map")
    check.call(game.take_gold_found(1) == amount and game.take_gold_found(1) == 0, "the screen hears of it once")
    var old := game.snapshot()
    old.generator_version = 4
    for left: Vector2i in piles(game, false) + piles(game, true):
        old.locations.erase(left)
    check.call(copy.restore_snapshot(old) and piles(copy, false).is_empty(), "a campaign saved before the gold loads and stays as it was")

static func _guards(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    var tile: Vector2i = piles(game, true).front()
    var amount: int = game.locations[tile].gold
    _beside(game, tile)
    var before: int = game.factions[1].gold
    var fight := game.attack_neutral(1, tile)
    check.call(fight.outcome == Game.Battle.Outcome.ATTACKER_WINS and game.factions[1].gold == before + amount + fight.rewards.gold
        and not game.locations.has(tile) and game.take_gold_found(1) == amount, "beating the guards wins their pile with the square")
    # A second hero needs few troops: two days' stock of the first city is more than this.
    var weakest := 1.0
    for guards: Dictionary in Piles.GUARDS:
        var won := 0
        for map_seed in 40:
            var trial := Game.new(1, map_seed + 1, Game.STANDARD)
            var goal: Vector2i = piles(trial, true).front()
            trial.locations[goal].guardians = guards.duplicate()
            var army: Dictionary = trial.selected_army(1)
            army.troops = {"spearmen": 6, "archers": 2}
            army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
            _beside(trial, goal)
            won += int(trial.attack_neutral(1, goal).outcome == Game.Battle.Outcome.ATTACKER_WINS)
        weakest = minf(weakest, won / 40.0)
        print("INFO: 6 spearmen and 2 archers beat %s in %d of 40" % [guards, won])
    check.call(weakest >= 0.9, "a new hero with 6 spearmen and 2 archers beats every kind of guard (at least %d%%)" % roundi(weakest * 100))

static func _rivals(check: Callable) -> void:
    var wanted := func(game: Game, tile: Vector2i) -> bool:
        return Opponent._scouted_goals(game).any(func(goal: Dictionary) -> bool: return goal.tile == tile)
    var game := Game.new(1, 3, Game.STANDARD)
    game.ai_difficulties = {1: Game.AiDifficulty.NORMAL}
    var tile: Vector2i = piles(game, false).front()
    var unseen: bool = wanted.call(game, tile)
    _beside(game, tile, 2)
    var seen: bool = wanted.call(game, tile)
    game.ai_difficulties[1] = Game.AiDifficulty.EASY
    var easy: bool = wanted.call(game, tile)
    check.call(not unseen and seen and not easy, "a rival seeks gold only once it has seen it; an Easy rival does not go out of its way")
    game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
    var amount: int = game.locations[tile].gold
    Opponent.play_turn(game)
    check.call(not game.locations.has(tile) and amount > 0, "and collects a pile two squares away the same day")
    game = Game.new(1, 3, Game.STANDARD)
    tile = piles(game, true).front()
    _beside(game, tile, 2)
    var strong: bool = wanted.call(game, tile)
    game.locations[tile].guardians = {"spearmen": 40}
    check.call(strong and not wanted.call(game, tile), "guarded gold is a goal only for an army that will clearly win")

static func _screen(check: Callable, tree: SceneTree) -> void:
    var previous := tree.root.size
    tree.root.size = Vector2i(390, 844)
    var instance = await Gains.campaign(tree)
    var state = instance.state
    var tile: Vector2i = state.selected_army(1).tile
    state.locations[tile] = Piles.site(120)
    state._collect_gold(1, tile)
    instance._after_movement("")
    var said: String = Gains.texts(Gains.gain(instance)) if Gains.gain(instance) != null else ""
    check.call(said.contains("+120 gold") and said.contains("Treasury %d" % state.factions[1].gold) and not instance.reward_panel.visible,
        "the screen says what was found and asks nothing: %s" % said)
    check.call(preload("res://scripts/ui/art_assets.gd").site("gold_pile") != null, "gold has its own picture on the map")
    instance.queue_free()
    tree.root.size = previous
    await tree.process_frame
