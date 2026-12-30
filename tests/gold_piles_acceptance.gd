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
        Game.LairMountains.raise(layout, cells)
        var watches := Game.Watch.place(layout, cells, rules.MAP_SIZE)
        Game.Watch.guard(watches, 5)
        same = same and watches == game._towers
        var others := game.locations.duplicate()
        for tile: Vector2i in piles(game, false) + piles(game, true):
            others.erase(tile)
        for tile: Vector2i in game.locations:  # the treasures come even later (#892)
            if not layout.locations.has(tile) and (game.locations[tile].has("tome") or game.locations[tile].has("chest")):
                others.erase(tile)
        same = same and layout.locations == others and layout.burial_tile == game.burial_tile
        # Grass lanes lead to the gold and the treasures as well, so they are laid with those in place (#909).
        layout.locations = game.locations
        Game.OpenLanes.lay(layout, rules, 5)
        same = same and layout.terrain == game.terrain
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
        and not game.locations.has(tile) and game.take_gold_found(1) == amount, "an attack that ends on the square itself takes its pile")
    # What a player does: attack from outside the guards' reach. They strike beside the pile, and the next step takes it.
    var early := 0
    var paid := 0
    var tried := 0
    for map_seed in range(1, 9):
        var walk := Game.new(1, map_seed, Game.STANDARD)
        for goal: Vector2i in piles(walk, true).slice(0, 3):
            if not _beside(walk, goal, 2):
                continue
            walk.selected_army(1).movement_spent = Vector2i(0, 1)
            var worth: int = walk.locations[goal].gold
            var result := walk.commit_targeted_attack(1, goal, walk.preview_targeted_attack(1, goal, 7))
            if result.status != "attacked" or walk.selected_army(1).is_empty() or walk.selected_army(1).tile == goal:
                continue
            tried += 1
            early += walk.take_gold_found(1)
            var held: int = walk.factions[1].gold
            walk.selected_army(1).movement_spent = Vector2i(0, 1)
            walk.follow_route(1, goal)
            paid += int(walk.factions[1].gold == held + worth and walk.take_gold_found(1) == worth and not walk.locations.has(goal))
    check.call(tried >= 12 and early == 0 and paid == tried, "after a fight beside the pile the next step pays it exactly (%d of %d)" % [paid, tried])
    _strength(check)
    _told_in_time(check)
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

## The owner's measure for the guards: how a new hero fares alone and with one Cavalry.
static func _strength(check: Callable) -> void:
    var hero: Dictionary = Game.new(1, 3, Game.STANDARD).selected_army(1).heroes[0]
    var alone := []
    var cavalry_won := 0
    var cavalry_kept := []
    for guards: Dictionary in Piles.GUARDS:
        var won := 0
        var kept := 0
        for kind: String in ["Warlord", "Warden", "Ranger"]:
            for battle_seed in 20:
                var leader := hero.duplicate(true)
                leader["class"] = kind
                var enemy := {"heroes": [], "troops": guards}
                var solo := Game.Battle.resolve_encounter({"heroes": [leader], "troops": {}}, enemy, battle_seed * 7919 + 13, 0, false, true)
                var mounted := Game.Battle.resolve_encounter({"heroes": [leader], "troops": {"cavalry": 1}}, enemy, battle_seed * 7919 + 13, 0, false, true)
                won += int(solo.outcome == Game.Battle.Outcome.ATTACKER_WINS)
                cavalry_won += int(mounted.outcome == Game.Battle.Outcome.ATTACKER_WINS)
                kept += int(mounted.attacker.troops.get("cavalry", 0) > 0)
        alone.append(roundi(won / 0.6))
        cavalry_kept.append(roundi(kept / 0.6))
    print("INFO: alone wins %s%%, one Cavalry survives %s%%" % [alone, cavalry_kept])
    check.call(alone.slice(0, 3).min() >= 95 and alone[3] <= 10, "only the last group kills a new hero who comes alone: %s%%" % [alone])
    check.call(cavalry_won >= 228 and cavalry_kept[0] >= 90 and cavalry_kept[1] >= 30 and cavalry_kept[1] <= 75 and cavalry_kept[2] <= 5 and cavalry_kept[3] <= 5,
        "a hero with one Cavalry wins (%d of 240) and keeps it in %s%% of the fights" % [cavalry_won, cavalry_kept])

## Gold that no screen has told yet is not told on a later day.
static func _told_in_time(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    var tile: Vector2i = piles(game, false).front()
    _beside(game, tile)
    game.follow_route(1, tile)
    var waiting: bool = not game._gold_found.is_empty()
    game.end_turn(1)
    check.call(waiting and game._gold_found.is_empty(), "gold found today is not announced on a later turn")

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
    var here: Vector2i = game.selected_army(1).tile
    var near := piles(game, false).filter(func(pile: Vector2i) -> bool: return maxi(absi(pile.x - here.x), absi(pile.y - here.y)) == 2)
    Opponent.play_turn(game)
    check.call(near.any(func(pile: Vector2i) -> bool: return not game.locations.has(pile)), "and collects a pile two squares away the same day")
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
    var from: Vector2i = state.selected_army(1).tile
    var near := Movement.DIRECTIONS.map(func(side: Vector2i) -> Vector2i: return from + side).filter(func(square: Vector2i) -> bool:
        return Movement.is_ground_passable(state.terrain, square) and not state.locations.has(square) and not state.footprint_cells.has(square))
    var tile: Vector2i = near.front()
    state.locations[tile] = Piles.site(120)
    state.move_direction(1, tile - from)
    instance._after_movement("")
    check.call(state.selected_army(1).tile == tile and not state.locations.has(tile), "the hero has walked onto the gold")
    var said: String = Gains.texts(Gains.gain(instance)) if Gains.gain(instance) != null else ""
    check.call(said.contains("+120 gold") and said.contains("Treasury %d" % state.factions[1].gold) and not instance.reward_panel.visible,
        "the screen says what was found and asks nothing: %s" % said)
    check.call(preload("res://scripts/ui/art_assets.gd").site("gold_pile") != null, "gold has its own picture on the map")
    # An attack order that has to be confirmed again covers the map: the news waits until the window is closed.
    Gains.gain(instance).free()
    state._gold_found = {"faction": 1, "gold": 70}
    instance.board.selected = true
    instance.attack_tile = tile
    instance._handle_targeted_attack_result({"status": "reconfirm", "preview": {"target": {"tile": tile, "kind": "neutral"}, "status": "blocked",
        "route": {}, "prediction": {}}})
    var covered: bool = not instance.board_and_controls.visible and Gains.gain(instance) == null
    instance._cancel_attack_confirmation()
    var later: String = Gains.texts(Gains.gain(instance)) if Gains.gain(instance) != null else ""
    check.call(covered and later.contains("+70 gold"), "gold found before a second confirmation is told after it: %s" % later)
    Gains.gain(instance).free()
    state.take_gold_found(1)
    for amount: int in [60, 80]:
        state.locations[tile] = Piles.site(amount)
        state._collect_gold(1, tile)
    instance.board_and_controls.hide()
    instance._show_gold_found()
    var waits: bool = Gains.gain(instance) == null
    instance._cancel_neutral_confirmation()
    later = Gains.texts(Gains.gain(instance)) if Gains.gain(instance) != null else ""
    check.call(waits and later.contains("+140 gold"), "two piles found behind the offer of a band are told together after it: %s" % later)
    instance.queue_free()
    tree.root.size = previous
    await tree.process_frame
