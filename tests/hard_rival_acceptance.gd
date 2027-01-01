extends RefCounted

## Hard rivals keep their armies full and earn more, on every map but Extra Small (#730).
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")

static func run(check: Callable, _tree: SceneTree) -> void:
    for scenario: String in [Game.EXTRA_SMALL, Game.STANDARD]:
        var wide := scenario != Game.EXTRA_SMALL
        var game := Game.new(1, 3, scenario)
        var plain := game.daily_income(1)
        game.ai_difficulties[1] = Game.AiDifficulty.HARD
        var cities := 0
        for city: Dictionary in game.owned_settlements(1):
            cities += Game.Economy.settlement_income(city)
        check.call(game.daily_income(1) - plain == int(cities * (0.75 if wide else 0.25)), "%s: Hard income bonus" % scenario)
        var army: Dictionary = game.selected_army(1)
        var home: Vector2i = game.factions[1].capital.tile
        game.factions[1].capital.garrison = {"spearmen": 40}
        game.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts({"spearmen": 40}, game.factions[1].civilization)
        army.troops = {"spearmen": 4}
        army.troop_origins = Game.TroopRoster.from_counts(army.troops, game.factions[1].civilization)
        army.tile = home + Vector2i(4, 0)
        var goes_home := func() -> bool: return AI._scouted_goals(game).any(func(goal: Dictionary) -> bool: return goal.tile == home)
        check.call(goes_home.call() == wide, "%s: a depleted Hard army %s home for troops" % [scenario, "goes" if wide else "does not go"])
        game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
        check.call(not goes_home.call(), "%s: Normal is unchanged" % scenario)
        game.ai_difficulties[1] = Game.AiDifficulty.HARD
        game.factions[1].capital.garrison = {}
        game.factions[1].gold = 0
        check.call(not goes_home.call(), "%s: an empty city is no reason to return" % scenario)
        # Groups too small to leave the garrison would send the army home again and again.
        var few := {"cavalry": 7, "giant_eagles": 4, "heavy_shooters": 2}
        game.factions[1].capital.garrison = few
        game.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts(few, game.factions[1].civilization)
        check.call(not goes_home.call(), "%s: nor are troops the army may not take" % scenario)
    _trip(check)
    _home_command(check)
    _home_guard(check)
    _campaign_plan(check)
    _two_gates(check)

## On Extra Small one of two Hard heroes stays at the capital for the whole campaign (#901, #957).
static func _home_command(check: Callable) -> void:
    for case: Array in [[Game.AiDifficulty.HARD, 4, true], [Game.AiDifficulty.HARD, 10, true],
            [Game.AiDifficulty.HARD, 30, true], [Game.AiDifficulty.NORMAL, 4, false]]:
        var game := _two_heroes(case[0], case[1])
        var home: Vector2i = game.factions[1].capital.tile
        var stock: int = game.factions[1].capital.production.spearmen.reserve
        AI.play_turn(game)
        var guards: Array = game.factions[1].armies.values().filter(func(army: Dictionary) -> bool: return army.tile == home)
        check.call(guards.is_empty() != case[2], "difficulty %d, day %d: a hero %s the capital" % [case[0], case[1], "leads at" if case[2] else "leaves"])
        if case[2]:
            check.call(guards[0].troops.get("spearmen", 0) >= stock and stock > 0, "and has the city's recruits there: %s" % [guards[0].troops])
    # Two armies on the gate: one holds it, the other goes.
    var shared := _two_heroes(Game.AiDifficulty.HARD, 4)
    var gate: Vector2i = shared.factions[1].capital.tile
    for army: Dictionary in shared.factions[1].armies.values():
        army.tile = gate
    shared._update_scouting(1)
    AI.play_turn(shared)
    var held: Array = shared.factions[1].armies.values().filter(func(army: Dictionary) -> bool: return army.tile == gate)
    check.call(shared.factions[1].armies.size() == 2 and held.size() == 1, "only one of two armies holds the gate: %d" % held.size())
    # A weak army beside the gate is beaten, and the commander stays.
    var raid := _two_heroes(Game.AiDifficulty.HARD, 4)
    var foe: Dictionary = raid.selected_army(2)
    foe.troops = {"spearmen": 1}
    foe.troop_origins = Game.TroopRoster.from_counts(foe.troops, raid.factions[2].civilization)
    foe.tile = gate + Vector2i(1, 0)
    raid._update_scouting(1)
    raid.player = 1
    var commander: int = raid.army_ids_at(1, gate).min()
    raid.select_army(1, commander)
    check.call(raid.can_attack_army(1, foe.tile), "the weak army is within reach of the gate")
    AI._hold_home(raid)
    check.call(raid.factions[2].armies.is_empty() and raid.factions[1].armies[commander].tile == gate, "the commander beats it and is back at the gate")
    # With a strong army on the other side of the gate, stepping back would start a second battle: no strike.
    var pincer := _two_heroes(Game.AiDifficulty.HARD, 4)
    var weak: Dictionary = pincer.selected_army(2)
    weak.troops = {"spearmen": 1}
    weak.troop_origins = Game.TroopRoster.from_counts(weak.troops, pincer.factions[2].civilization)
    weak.tile = gate + Vector2i(1, -1)
    pincer.add_scenario_army(2, Game.Scenario.create_warlord_army(8, gate + Vector2i(1, 1), {"spearmen": 40}))
    pincer._update_scouting(1)
    pincer.player = 1
    pincer.select_army(1, pincer.army_ids_at(1, gate).min())
    check.call(pincer.can_attack_army(1, weak.tile) and pincer.known_interceptors(1, weak.tile).is_empty() \
            and pincer.known_interceptors(1, gate).has(gate + Vector2i(1, 1)), "a weak and a strong army stand on both sides of the gate")
    AI._hold_home(pincer)
    check.call(pincer.attack_estimate(1, weak.tile) == "Favorable" and pincer.factions[2].armies.size() == 2 \
            and pincer.selected_army(1).tile == gate, "the commander does not strike between two armies")
    var alone := Game.new(1, 3, Game.EXTRA_SMALL)
    alone.ai_difficulties[1] = Game.AiDifficulty.HARD
    AI.play_turn(alone)
    check.call(alone.factions[1].armies.values()[0].tile != alone.factions[1].capital.tile, "a single hero still explores from the first day")

## On Extra Small Hard goes out only while its capital keeps a guard (#957).
static func _home_guard(check: Callable) -> void:
    for case: Array in [[Game.AiDifficulty.HARD, AI.HOME_GUARD_DAY - 1, false], [Game.AiDifficulty.HARD, AI.HOME_GUARD_DAY, true],
            [Game.AiDifficulty.NORMAL, AI.HOME_GUARD_DAY, false]]:
        var game := _one_hero(case[0], case[1], {"spearmen": 30}, {"spearmen": 5})
        check.call((AI._missing_guard(game, game._selected_armies[1]) == AI.HOME_GUARD - 5) == case[2],
            "difficulty %d, day %d: the capital %s a guard" % [case[0], case[1], "wants" if case[2] else "does not ask for"])
    var away := _one_hero(Game.AiDifficulty.HARD, AI.HOME_GUARD_DAY, {"spearmen": 30}, {"spearmen": 5})
    var gate: Vector2i = away.factions[1].capital.tile
    away.factions[1].capital.production.spearmen.reserve = 0
    away.selected_army(1).tile = gate + Vector2i(3, 0)
    away._update_scouting(1)
    AI.play_turn(away)
    check.call(away.factions[1].armies.values()[0].tile == gate, "an army comes back to a capital that is nearly empty: %s, gate %s" % [away.factions[1].armies.values()[0].tile, gate])
    # A large army leaves the guard and goes; a small one stays itself.
    for case: Array in [[{"spearmen": 60, "archers": 30}, true], [{"spearmen": 30}, false]]:
        var game := _one_hero(Game.AiDifficulty.HARD, 12, case[0], {"spearmen": 5})
        game.factions[1].capital.production.spearmen.reserve = 0
        game.factions[1].gold = 0
        AI.play_turn(game)
        var army: Dictionary = game.factions[1].armies.values()[0]
        var guard: int = Game.Movement.leadership_used(game.factions[1].capital.garrison)
        check.call((army.tile != gate) == case[1] and (guard >= AI.HOME_GUARD) == case[1],
            "an army of %s %s: garrison %d" % [case[0], "leaves a guard and goes" if case[1] else "is the guard", guard])
    # City Walls come before a second hero.
    var works := _one_hero(Game.AiDifficulty.HARD, 2, {"spearmen": 20}, {"spearmen": 10})
    works.factions[1].capital.buildings.append("Archery Range")
    works.factions[1].gold = 800
    works.select_army(1, works.factions[1].armies.keys()[0])
    AI._develop_kingdom(works)
    check.call(works.factions[1].capital.pending_construction.get("building") == "City Walls" and works.active_hero_count(1) == 1,
        "Hard starts City Walls before it hires: %s" % works.factions[1].capital.pending_construction)

static func _one_hero(level: int, day: int, troops: Dictionary, garrison: Dictionary) -> Game:
    var game := Game.new(1, 3, Game.EXTRA_SMALL)
    game.ai_difficulties[1] = level
    game.day = day
    var army := game.selected_army(1)
    army.heroes[0].leadership = 200
    army.troops = troops.duplicate()
    army.troop_origins = Game.TroopRoster.from_counts(troops, "Human")
    var capital: Dictionary = game.factions[1].capital
    army.tile = capital.tile
    capital.garrison = garrison.duplicate()
    capital.garrison_origins = Game.TroopRoster.from_counts(garrison, "Human")
    game._update_scouting(1)
    return game

static func _two_heroes(level: int, day: int) -> Game:
    var game := Game.new(1, 3, Game.EXTRA_SMALL)
    game.ai_difficulties[1] = level
    game.day = day
    var home: Vector2i = game.factions[1].capital.tile
    game.selected_army(1).tile = home + Vector2i(4, 0)
    game.add_scenario_army(1, Game.Scenario.create_warlord_army(7, home, {"archers": 2}))
    game._update_scouting(1)
    return game

## A whole turn: the army arrives and is fuller, by what the goal promised or more.
static func _trip(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    var army: Dictionary = game.selected_army(1)
    var capital: Dictionary = game.factions[1].capital
    capital.garrison = {"spearmen": 40}
    capital.garrison_origins = Game.TroopRoster.from_counts(capital.garrison, game.factions[1].civilization)
    army.troops = {"spearmen": 4}
    army.troop_origins = Game.TroopRoster.from_counts(army.troops, game.factions[1].civilization)
    for reach in [2, 3]:
        for side: Vector2i in Game.Movement.DIRECTIONS:
            if army.tile == capital.tile and not game._movement_plan(1).route(capital.tile + side * reach).is_empty():
                army.tile = capital.tile + side * reach
    game._update_scouting(1)
    var id: int = game._selected_armies[1]
    var away: bool = army.tile != capital.tile
    var promised := AI._refill_gain(game, army, capital, AI._visible_rivals(game))
    for day in 3:
        if game.player == 1:
            AI.play_turn(game)
        while game.player != 1:
            game.end_turn(game.player)
    var now: int = Game.Movement.leadership_used(game.factions[1].armies[id].troops)
    check.call(away and promised > 0 and now >= 4 * int(Game.Movement.TROOPS.spearmen.leadership) + promised,
        "a depleted army comes home and leaves fuller: %d promised, %d now" % [promised, now])

## Before a capital too strong for it, a champion that remembers another one waits instead of pacing between them (#908).
static func _two_gates(check: Callable) -> void:
    var game := Game.new(1, 12)
    game.reset(1, Game.STANDARD, [{"color": "Blue", "civilization": "Human", "ai_difficulty": Game.AiDifficulty.HARD},
        {"color": "Orange", "civilization": "Human"}, {"color": "Purple", "civilization": "Human"}, {"color": "Green", "civilization": "Human"}])
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    var strong: Dictionary = game.factions[2].capital
    strong.garrison = {"spearmen": 900}
    strong.garrison_origins = Game.TroopRoster.from_counts(strong.garrison, "Human")
    var army := game.selected_army(1)
    army.troops = {"spearmen": 100}
    army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
    for tile: Vector2i in game.terrain:
        game._explored[1][tile] = true
    for direction: Vector2i in Game.Movement.DIRECTIONS:
        var beside: Vector2i = strong.tile + direction * 3
        if Game.Movement.is_ground_passable(game.terrain, beside) and not game.is_wall(beside) and not game.locations.has(beside):
            army.tile = beside
            break
    game._update_scouting(1)
    var order := func() -> Dictionary:
        return AI._march(game, game._movement_plan(1), army, game.owned_settlements(1), {})
    check.call(game.tile_visibility(1, strong.tile) == Game.Visibility.VISIBLE and order.call() == {"hold": true},
        "the champion waits before a capital too strong for it")
    var other: Vector2i = game.factions[3].capital.tile
    game.factions[1].get_or_add("scouted_owners", {})[other] = 3
    check.call(game.tile_visibility(1, other) != Game.Visibility.VISIBLE and order.call() == {"hold": true},
        "and does not leave for another it remembers: %s" % order.call())
    strong.garrison = {"spearmen": 1}
    strong.garrison_origins = Game.TroopRoster.from_counts(strong.garrison, "Human")
    check.call(order.call().has("move"), "a capital it can take is stormed: %s" % order.call())

## The owner's plan for Hard on larger maps: gather near home, one champion, villages, then the march (#908).
static func _campaign_plan(check: Callable) -> void:
    for map_seed in [101, 105, 107]:
        var game := Game.new(1, map_seed)
        game.reset(1, Game.SEEDED_SMALL, [{"color": "Blue", "civilization": "Human"},
            {"color": "Orange", "civilization": "Human", "ai_difficulty": Game.AiDifficulty.HARD}])
        var fortress: Dictionary = game.factions[1].capital
        fortress.garrison = {"spearmen": 600}
        fortress.garrison_origins = Game.TroopRoster.from_counts(fortress.garrison, "Human")
        var home: Vector2i = game.factions[2].capital.tile
        var near := func() -> int:
            return game.locations.keys().filter(func(tile: Vector2i) -> bool:
                var site: Dictionary = game.locations[tile]
                return AI._range(tile, home) <= 15 and (site.has("chest") or site.has("tome") or (site.has("artifact") and not site.guarded))).size()
        var at_first: int = near.call()
        while game.day <= 18:
            if game.player == 1:
                game.end_turn(1)
            else:
                AI.play_turn(game)
        var cities := game.settlements().filter(func(city: Dictionary) -> bool: return city.owner == 2).size()
        var strongest := 0
        for army: Dictionary in game.factions[2].armies.values():
            strongest = maxi(strongest, Game.Movement.leadership_used(army.troops))
        check.call(cities >= 3, "map %d: a Hard rival holds three cities by day 18: %d" % [map_seed, cities])
        check.call(near.call() * 2 <= at_first, "map %d: most treasures near its home are gone: %d of %d left" % [map_seed, near.call(), at_first])
        check.call(strongest >= 90, "map %d: one strong army, not several small ones: %d" % [map_seed, strongest])
        if map_seed == 105:
            continue
        # The fortress is too strong for it. The champion waits or fetches troops, but does not pace to and fro.
        var trail: Array[Vector2i] = []
        var turned := 0
        while game.day <= 30:
            if game.player == 1:
                game.end_turn(1)
                continue
            AI.play_turn(game)
            var armies: Dictionary = game.factions[2].armies
            if armies.is_empty():
                continue
            var tile: Vector2i = armies.values().reduce(func(a: Dictionary, b: Dictionary) -> Dictionary:
                return b if Game.Movement.leadership_used(b.troops) > Game.Movement.leadership_used(a.troops) else a).tile
            if trail.size() > 1 and trail[-2] == tile and trail[-1] != tile:
                turned += 1
            trail.append(tile)
        check.call(turned <= 2, "map %d: before a city too strong the champion does not pace: %d times back" % [map_seed, turned])
    var calm := Game.new(1, 101, Game.SEEDED_SMALL)
    check.call(not AI._presses(calm), "Normal does not follow the plan")
