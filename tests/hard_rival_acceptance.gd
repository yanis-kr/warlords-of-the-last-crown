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
    _strong_armies_march(check)
    _head_start(check)
    _war_build(check)
    _one_army(check)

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
    shared.factions[1].capital.garrison = {"spearmen": 40}
    shared.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts({"spearmen": 40}, "Human")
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
    works.factions[1].gold = 1100  # enough for the walls or a hero, and then not for both with the recruits
    works.select_army(1, works.factions[1].armies.keys()[0])
    AI._develop_kingdom(works)
    check.call(works.factions[1].capital.pending_construction.get("building") == "City Walls" and works.active_hero_count(1) == 1,
        "Hard starts City Walls before it hires: %s" % works.factions[1].capital.pending_construction)

    # With gold for both, the hero comes as soon as the walls are begun.
    var rich := _one_hero(Game.AiDifficulty.HARD, 2, {"spearmen": 20}, {"spearmen": 10})
    rich.factions[1].capital.buildings.append("Archery Range")
    rich.factions[1].capital.pending_construction = {"building": "Market", "remaining_days": 2}
    rich.factions[1].gold = 2000
    AI._develop_kingdom(rich)
    check.call(rich.active_hero_count(1) == 1, "no second hero while the walls are not begun")
    # The garrison keeps its 40; only the rest joins an army.
    var store := _one_hero(Game.AiDifficulty.HARD, 5, {"spearmen": 10}, {"spearmen": 60})
    check.call(AI._deployable(store, store.factions[1].capital) == 60 - AI.HOME_GUARD, "only what is beyond the guard may leave")
    # Too few for the guard and the field: nobody is posted.
    var few := _one_hero(Game.AiDifficulty.HARD, 5, {"spearmen": 60}, {"spearmen": 5})
    AI._post_guard(few, few._selected_armies[1])
    check.call(few.selected_army(1).troops.spearmen == 60, "an army that would keep less than %d posts no guard" % AI.GUARD_FIELD_FORCE)
    # The commander is the hero with the lower limit, whichever came first.
    for first_limit: int in [50, 200]:
        var pair := _two_heroes(Game.AiDifficulty.HARD, 5)
        for army: Dictionary in pair.factions[1].armies.values():
            army.tile = gate
        var ids: Array = pair.factions[1].armies.keys()
        pair.factions[1].armies[ids[0]].heroes[0].leadership = first_limit
        pair.factions[1].armies[ids[1]].heroes[0].leadership = 250 - first_limit
        check.call(AI._commands_home(pair, ids[0]) == (first_limit == 50) and AI._commands_home(pair, ids[1]) == (first_limit == 200),
            "the hero with the lowest limit holds the gate (%d)" % first_limit)
    # A strong commander is released once the garrison is the guard, a weak one or one without a guard is not.
    for case: Array in [[AI.HOME_RELEASE_DAY, 50, 40, false], [AI.HOME_RELEASE_DAY - 1, 50, 40, true],
            [AI.HOME_RELEASE_DAY, 30, 40, true], [AI.HOME_RELEASE_DAY, 50, 30, true]]:
        var late := _two_heroes(Game.AiDifficulty.HARD, case[0])
        var home: Dictionary = late.factions[1].capital
        home.garrison = {"spearmen": case[2]}
        home.garrison_origins = Game.TroopRoster.from_counts(home.garrison, "Human")
        var commander: int = late.army_ids_at(1, gate)[0]
        late.factions[1].armies[commander].troops = {"spearmen": case[1]}
        check.call(AI._commands_home(late, commander) == case[3], "day %d, %d troops, garrison %d: the commander %s" % [case[0], case[1], case[2],
            "stays" if case[3] else "goes out"])
    # A rival in sight keeps the commander only when it is near the capital.
    for near: bool in [true, false]:
        var watched := _two_heroes(Game.AiDifficulty.HARD, AI.HOME_RELEASE_DAY)
        watched.factions[1].capital.garrison = {"spearmen": 40}
        watched.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts({"spearmen": 40}, "Human")
        var leader: int = watched.army_ids_at(1, gate)[0]
        watched.factions[1].armies[leader].troops = {"spearmen": 50}
        var scout: Dictionary = watched.selected_army(2)
        scout.tile = gate + (Vector2i(6, 0) if near else Vector2i(14, 0))
        for army: Dictionary in watched.factions[1].armies.values():
            if army.tile != gate:
                army.tile = scout.tile + Vector2i(-2, 0)
        watched._update_scouting(1)
        check.call(AI._visible_rivals(watched).has(scout.tile) and AI._commands_home(watched, leader) == near,
            "a rival %s the capital %s the commander" % ["near" if near else "far from", "keeps" if near else "does not keep"])
    # While a rival forges, the commander and an army far from a bare capital both go for the bearer.
    for at_gate: bool in [true, false]:
        var crisis := _two_heroes(Game.AiDifficulty.HARD, 12) if at_gate else _one_hero(Game.AiDifficulty.HARD, 12, {"spearmen": 50}, {"spearmen": 5})
        var striker: int = crisis.army_ids_at(1, gate)[0]
        crisis.factions[1].armies[striker].heroes[0].leadership = 300
        crisis.factions[1].armies[striker].troops = {"spearmen": 120, "archers": 40}
        crisis.factions[1].armies[striker].troop_origins = Game.TroopRoster.from_counts({"spearmen": 120, "archers": 40}, "Human")
        if at_gate:
            crisis.factions[1].capital.garrison = {"spearmen": 40}
            crisis.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts({"spearmen": 40}, "Human")
        else:
            crisis.factions[1].armies[striker].tile = Vector2i(17, 9)
        for tile: Vector2i in crisis.terrain:
            crisis._explored[1][tile] = true
        var bearer: Dictionary = crisis.selected_army(2)
        bearer.troops = {"spearmen": 5}
        bearer.troop_origins = Game.TroopRoster.from_counts(bearer.troops, "Human")
        bearer.heroes[0].backpack.append_array([Game.Artifacts.HELM, Game.Artifacts.SWORD, Game.Artifacts.RING])
        bearer.tile = gate + Vector2i(3, 0) if at_gate else Vector2i(17, 10)
        crisis._forging[2] = {}
        crisis._update_scouting(1)
        AI.play_turn(crisis)
        check.call(crisis.factions[2].armies.is_empty(), "an army %s stops a rival who forges the Crown" % ["at the gate" if at_gate else "away from a bare capital"])
    # Weak armies go home for troops; relic carriers take no even fight unless a rival forges; hungry heroes learn to fight.
    var weak := _one_hero(Game.AiDifficulty.HARD, 5, {"spearmen": 10}, {"spearmen": 50})
    weak.selected_army(1).tile = gate + Vector2i(3, 0)
    weak._update_scouting(1)
    check.call(AI._return_for_troops(weak, weak.selected_army(1), {}).get("move") == gate, "a weak army goes home for troops")
    check.call(AI._level_choices(weak, weak.selected_army(1).heroes[0].id) == AI.FIGHTING_CHOICES, "a hero with few troops learns to fight")
    check.call(AI._dares(weak), "Hard takes an even fight")
    weak.selected_army(1).heroes[0].backpack.append(Game.Artifacts.HELM)
    check.call(not AI._dares(weak), "but not with a Crown Relic")
    weak._forging[2] = {}
    check.call(AI._dares(weak), "unless a rival is forging the Crown")
    weak.selected_army(1).troops = {"spearmen": 180}
    check.call(AI._level_choices(weak, weak.selected_army(1).heroes[0].id) == AI.LEVEL_CHOICES, "a full army's hero learns to lead")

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
    var held := 0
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
        # An early blow passes villages (#965), so one map alone can have fewer.
        held += cities
        check.call(cities >= 2, "map %d: a Hard rival holds a second city by day 18: %d" % [map_seed, cities])
        # With its head start (#961) an army is ready to march sooner, and then leaves what lies out of its way.
        check.call(near.call() * 4 <= at_first * 3, "map %d: treasures near its home are gathered: %d of %d left" % [map_seed, near.call(), at_first])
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
    check.call(held >= 8, "most of these rivals hold three cities: %d on three maps" % held)
    var calm := Game.new(1, 101, Game.SEEDED_SMALL)
    check.call(not AI._presses(calm), "Normal does not follow the plan")

## Every strong army goes to war, past small finds, and two join before a gate too strong for one (#959).
static func _strong_armies_march(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    game.day = 12
    var home: Vector2i = game.factions[1].capital.tile
    for tile: Vector2i in game.terrain:
        game._explored[1][tile] = true
    var open: Array[Vector2i] = []
    for tile: Vector2i in game.terrain:
        if AI._range(tile, home) in [4, 5] and Game.Movement.is_ground_passable(game.terrain, tile) \
                and not game.is_wall(tile) and not game.locations.has(tile):
            open.append(tile)
    open.sort()
    var lead: int = game._selected_armies[1]
    var champion: Dictionary = game.selected_army(1)
    champion.tile = open[0]
    champion.heroes[0].leadership = 400
    check.call(game.add_scenario_army(1, Game.Scenario.create_warlord_army(7, open[1], {"archers": 2})), "a second army stands in the field")
    var second: int = game.army_id_at(1, open[1])
    var helper: Dictionary = game.factions[1].armies[second]
    helper.heroes[0].leadership = 200
    var arm := func(army: Dictionary, count: int) -> void:
        army.troops = {"spearmen": count}
        army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
    # The champion has no room for these troops, so the second army does not join it.
    arm.call(champion, 380)
    arm.call(helper, 120)
    game._update_scouting(1)
    game.select_army(1, second)
    var cities := game.owned_settlements(1)
    check.call(AI._champion(game) == lead and AI._ready_to_march(game, helper, cities), "a strong second army is ready to march")
    # Nothing to fetch at home.
    game.factions[1].gold = 0
    game.factions[1].capital.garrison = {}
    game.factions[1].capital.garrison_origins = {}
    var target: Vector2i = game.factions[2].capital.tile
    game.factions[1].get_or_add("scouted_owners", {})[target] = 2
    game.factions[1].scouted_landmarks = {}
    var steps := func(order: Dictionary) -> int: return AI._range(order.get("move", helper.tile), target)
    # A find right beside it still comes first, so here it has been there already.
    var been := {}
    for goal: Dictionary in AI._realm_goals(game, helper, second, false, true, cities, game._movement_plan(1), AI._quiet_ways(game._movement_plan(1), AI.PLAN_DAYS)):
        if goal.cost <= 0:
            been[goal.tile] = true
    var order := AI._campaign_order(game, second, been)
    check.call(steps.call(order) <= 1, "and goes for the rival city it knows, like the champion: %s" % order)
    arm.call(helper, 20)
    order = AI._campaign_order(game, second, been)
    check.call(steps.call(order) > 1, "a weak one does not: %s" % order)

    # A way counts more for an army that is ready.
    arm.call(helper, 120)
    var plan := game._movement_plan(1)
    var near := AI._quiet_ways(plan, AI.PLAN_DAYS)
    var costs := func(ready: bool) -> Dictionary:
        var found := {}
        for goal: Dictionary in AI._realm_goals(game, helper, second, false, ready, cities, plan, near):
            found[goal.tile] = goal.cost
        return found
    var find: Vector2i = AI.NO_TARGET
    for tile: Vector2i in near:
        if near[tile] > AI.WORTH.fragment and near[tile] < AI.WORTH.artifact and near[tile] * 3 > AI.WORTH.artifact \
                and AI._range(tile, open[1]) < AI._range(tile, open[0]) and (find == AI.NO_TARGET or tile < find):
            find = tile
    game.factions[1].scouted_landmarks = {find: {"kind": Game.Landmark.ARTIFACT, "hostile": false, "guarded": false}}
    game._visible[1].erase(find)
    var idle: int = costs.call(false).get(find, 9999)
    var ready_cost: int = costs.call(true).get(find, -9999)
    check.call(find != AI.NO_TARGET and idle <= 0, "a gathering army fetches a find: %d" % idle)
    check.call(ready_cost > 0, "one that is ready to march leaves it: %d" % ready_cost)

    # Before a gate too strong for one.
    check.call(AI._siege_partner(game, helper) == lead, "the smaller army joins the larger")
    check.call(AI._siege_partner(game, champion) == 0, "not the other way round")
    arm.call(champion, 120)
    var older := mini(lead, second)
    var newer := maxi(lead, second)
    var armies: Dictionary = game.factions[1].armies
    check.call(AI._siege_partner(game, armies[newer]) == older and AI._siege_partner(game, armies[older]) == 0, "of two equal ones only the newer")
    arm.call(champion, 380)
    helper.tile = champion.tile + Vector2i(AI.SIEGE_RANGE + 1, 0)
    check.call(AI._siege_partner(game, helper) == 0, "a distant army is no partner")
    helper.tile = open[1]
    var crowd: Array = champion.heroes.duplicate()
    while champion.heroes.size() < Game.ARMY_HERO_LIMIT:
        champion.heroes.append(crowd[0])
    check.call(AI._siege_partner(game, helper) == 0, "nor is one without room for its hero")
    champion.heroes.assign(crowd)
    var fortress: Dictionary = game.factions[2].capital
    fortress.garrison = {"spearmen": 900}
    fortress.garrison_origins = Game.TroopRoster.from_counts(fortress.garrison, "Human")
    var beside: Array[Vector2i] = []
    for tile: Vector2i in game.terrain:
        if AI._range(tile, target) in [2, 3] and Game.Movement.is_ground_passable(game.terrain, tile) \
                and not game.is_wall(tile) and not game.locations.has(tile):
            beside.append(tile)
    beside.sort()
    champion.tile = beside[0]
    helper.tile = beside[1]
    game._update_scouting(1)
    game.select_army(1, second)
    check.call(AI._march(game, game._movement_plan(1), helper, cities, {}) == {"join": lead}, "two armies before such a gate join")
    # A weak city in sight comes first, and a strong one far away is no reason to join.
    var weak: Dictionary = game.factions[3].capital
    weak.garrison = {}
    weak.garrison_origins = {}
    game._visible[1][weak.tile] = true
    check.call(not AI._march(game, game._movement_plan(1), helper, cities, {}).has("join"), "a weak city in sight comes before joining")
    game._visible[1].erase(weak.tile)
    champion.tile = open[0]
    helper.tile = open[1]
    game._visible[1][target] = true
    check.call(AI._siege_partner(game, helper) == lead and not AI._march(game, game._movement_plan(1), helper, cities, {}).has("join"),
        "a strong gate far away is no reason to join")
    champion.tile = beside[0]
    helper.tile = beside[1]
    game._update_scouting(1)
    fortress.garrison = {}
    fortress.garrison_origins = {}
    check.call(not AI._march(game, game._movement_plan(1), helper, cities, {}).has("join"), "before a weak one each attacks")

    arm.call(helper, 20)
    check.call(AI._level_choices(game, helper.heroes[0].id) == AI.LEVEL_CHOICES, "on larger maps heroes learn to lead (#961)")
    _siege_join(check, arm)

## A whole turn: from the gate an army walks to its partner and becomes part of it, instead of pacing between the two.
static func _siege_join(check: Callable, arm: Callable) -> void:
    for map_seed: int in [12, 21]:
        var game := Game.new(1, map_seed)
        game.reset(1, Game.STANDARD, [{"color": "Blue", "civilization": "Human", "ai_difficulty": Game.AiDifficulty.HARD},
            {"color": "Orange", "civilization": "Human"}, {"color": "Purple", "civilization": "Human"}, {"color": "Green", "civilization": "Human"}])
        game.ai_difficulties[1] = Game.AiDifficulty.HARD
        game.day = 12
        for tile: Vector2i in game.terrain:
            game._explored[1][tile] = true
        game.factions[1].gold = 0
        game.factions[1].capital.garrison = {}
        game.factions[1].capital.garrison_origins = {}
        var fortress: Dictionary = game.factions[2].capital
        fortress.garrison = {"spearmen": 900}
        fortress.garrison_origins = Game.TroopRoster.from_counts(fortress.garrison, "Human")
        var lead: int = game._selected_armies[1]
        var champion: Dictionary = game.selected_army(1)
        champion.tile = Vector2i(48, 1 if map_seed == 21 else 6)
        champion.heroes[0].leadership = 400
        var post := Vector2i(53, 6)
        var placed := game.add_scenario_army(1, Game.Scenario.create_warlord_army(7, post, {"archers": 2}))
        var second := game.army_id_at(1, post)
        var helper: Dictionary = game.factions[1].armies[second]
        helper.heroes[0].leadership = 200
        arm.call(champion, 380)
        arm.call(helper, 120)
        game._update_scouting(1)
        game.select_army(1, second)
        AI._play_army(game, second)
        var armies: Dictionary = game.factions[1].armies
        check.call(placed and fortress.tile == Vector2i(55, 8) and armies.keys() == [lead] and champion.heroes.size() == 2 \
            and champion.troops == {"spearmen": 500}, "map %d: two armies at a strong gate become one in a turn" % map_seed)

## Only Hard rivals get a head start, the capital has room for it, and the menu names the numbers (#961).
static func _head_start(check: Callable) -> void:
    for scenario: String in [Game.EXTRA_SMALL, Game.SEEDED_SMALL, Game.CLASSIC]:
        var made := {}
        for level: int in [Game.AiDifficulty.NORMAL, Game.AiDifficulty.HARD]:
            var game := Game.new(1, 5)
            var seats: Array[Dictionary] = []
            for color: String in ["Blue", "Orange", "Purple", "Green", "Rose", "Yellow"].slice(0, 6 if scenario == Game.CLASSIC else 2):
                seats.append({"color": color, "civilization": "Human"})
            seats[1].ai_difficulty = level
            check.call(game.reset(1, scenario, seats), "%s: the campaign starts" % scenario)
            made[level] = game
        var hard: Dictionary = made[Game.AiDifficulty.HARD].factions[2]
        var normal: Dictionary = made[Game.AiDifficulty.NORMAL].factions[2]
        var count := func(faction: Dictionary) -> int:
            var sum := 0
            for army: Dictionary in faction.armies.values():
                sum += army.troops.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
            return sum + faction.capital.garrison.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
        check.call(hard.gold - normal.gold == 1500 and count.call(hard) - count.call(normal) == 82 and Game.hard_opening_troops() == 82,
            "%s: Hard starts with 1,500 more gold and 82 more troops" % scenario)
        # Hard neutral cities, and with them every city, have more room than Normal ones; the guard comes on top.
        check.call(Game.Movement.leadership_used(hard.capital.garrison) <= hard.capital.garrison_capacity \
            and hard.capital.garrison_origins.keys().size() == hard.capital.garrison.size(), "%s: the capital has room for the guard" % scenario)
        var person: Dictionary = made[Game.AiDifficulty.HARD].factions[1]
        check.call(person.gold == made[Game.AiDifficulty.NORMAL].factions[1].gold, "%s: a person gets nothing extra" % scenario)
        var words: String = preload("res://scripts/ui/ai_help.gd").hard_advantage(scenario)
        check.call(words.contains("1,500") and words.contains("82") and words.contains("25%" if scenario == Game.EXTRA_SMALL else "75%"),
            "%s: the menu names the advantage: %s" % [scenario, words])

## Against a single kingdom troops come before trade (#961).
static func _war_build(check: Callable) -> void:
    var game := Game.new(1, 101)
    game.reset(1, Game.SEEDED_SMALL, [{"color": "Blue", "civilization": "Human"},
        {"color": "Orange", "civilization": "Human"}])
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    check.call(AI._duels(game) and not AI._duels(Game.new(1, 3, Game.EXTRA_SMALL)), "this is for larger maps with two kingdoms")
    game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
    check.call(not AI._duels(game), "and for Hard only")
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    var capital: Dictionary = game.factions[1].capital
    capital.buildings = ["Tavern", "Barracks", "Archery Range"]
    capital.erase("pending_construction")
    game.factions[1].gold = 5000
    AI._develop_kingdom(game)
    check.call(capital.get("pending_construction", {}).get("building") == "Stables", "stables come before a market")
    var crowd := Game.new(1, 3, Game.STANDARD)
    crowd.ai_difficulties[1] = Game.AiDifficulty.HARD
    check.call(not AI._duels(crowd), "with more rivals trade comes first")

## Against a single kingdom the armies join before they march, and a strong one does not stop for villages (#965).
static func _one_army(check: Callable) -> void:
    var game := Game.new(1, 101)
    game.reset(1, Game.SEEDED_SMALL, [{"color": "Blue", "civilization": "Human"},
        {"color": "Orange", "civilization": "Human"}])
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    game.day = 6
    game.factions[1].gold = 0
    for tile: Vector2i in game.terrain:
        game._explored[1][tile] = true
    var home: Vector2i = game.factions[1].capital.tile
    var lead: int = game._selected_armies[1]
    var champion: Dictionary = game.selected_army(1)
    champion.heroes[0].leadership = 400
    var field: Array[Vector2i] = []
    for tile: Vector2i in AI._quiet_ways(game._movement_plan(1), 2):
        if AI._range(tile, home) in range(2, 8) and not game.is_wall(tile) and not game.locations.has(tile) \
                and game.settlement_at(tile).is_empty():
            field.append(tile)
    field.sort()
    champion.tile = field[0]
    var spot: Vector2i = field.filter(func(tile: Vector2i) -> bool: return AI._range(tile, field[0]) in range(4, 9)).front()
    check.call(game.add_scenario_army(1, Game.Scenario.create_warlord_army(7, spot, {"archers": 2})), "a second army stands apart")
    var helper: Dictionary = game.factions[1].armies[game.army_id_at(1, spot)]
    var arm := func(army: Dictionary, count: int) -> void:
        army.troops = {"spearmen": count}
        army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
    arm.call(champion, 90)
    arm.call(helper, 40)
    game._update_scouting(1)
    game.select_army(1, lead)
    var meet := func() -> Dictionary: return AI._muster_order(game, game._movement_plan(1), lead, {})
    var order: Dictionary = meet.call()
    check.call(order.has("move") and AI._range(order.move, spot) < AI._range(champion.tile, spot), "the champion goes to meet it: %s" % order)
    arm.call(helper, 20)
    check.call(meet.call().is_empty(), "not for less than a quarter of its own troops")
    arm.call(helper, 40)
    champion.heroes[0].leadership = 100
    check.call(meet.call().is_empty(), "nor when it has no room for them")
    champion.heroes[0].leadership = 400
    champion.tile = field.filter(func(tile: Vector2i) -> bool: return AI._range(tile, spot) == 1).front()
    check.call(meet.call() == {"join": game.army_id_at(1, spot)}, "side by side they join")
    check.call(not AI._strikes(game, champion), "90 is not enough to leave at once")
    arm.call(champion, 110)
    check.call(AI._strikes(game, champion) and not AI._strikes(game, helper), "110 is, for the champion")
    game.day = 15
    check.call(not AI._strikes(game, champion), "but only early in the campaign")
    game.day = 6

    # The same through the campaign plan: 74 is ready on day 6, but goes to meet the other army first.
    champion.tile = field[0]
    arm.call(champion, 74)
    game.factions[1].scouted_landmarks = {}
    var been := {Vector2i(0, 2): true}  # an artifact there comes first
    game.factions[1].capital.garrison = {}  # nothing to fetch there
    game.factions[1].capital.garrison_origins = {}
    var plan_order := func() -> Dictionary: return AI._campaign_order(game, lead, been)
    order = plan_order.call()
    check.call(AI._ready_to_march(game, champion, game.owned_settlements(1)) and order == meet.call() and order.has("move"),
        "the plan meets the other army before the march: %s" % order)
    var target: Vector2i = game.factions[2].capital.tile
    var owners: Dictionary = game.factions[1].get_or_add("scouted_owners", {})
    var village: Dictionary = game.hamlets.values()[0]
    var village_tile: Vector2i = village.tile
    var beside: Array = game.terrain.keys().filter(func(tile: Vector2i) -> bool:
        return AI._range(tile, village_tile) == 3 and Game.Movement.is_ground_passable(game.terrain, tile) \
            and not game.is_wall(tile) and not game.locations.has(tile))
    beside.sort()
    champion.tile = beside.front()
    helper.tile = beside.filter(func(tile: Vector2i) -> bool: return AI._range(tile, champion.tile) > 3).front()
    check.call(meet.call().has("move"), "it meets an army away from home too: %s" % meet.call())
    owners[village.tile] = 2
    check.call(meet.call().is_empty(), "it does not turn back from a rival city that is nearer")
    owners.erase(village.tile)

    # A strong early army leaves villages and recruits alone; later they count again.
    helper.tile = spot
    arm.call(helper, 5)
    arm.call(champion, 110)
    village.garrison = {"spearmen": 1}
    village.garrison_origins = Game.TroopRoster.from_counts(village.garrison, "Human")
    owners[target] = 2
    game._update_scouting(1)
    var toward := func(at: Vector2i) -> bool:
        var move: Vector2i = plan_order.call().get("move", champion.tile)
        return AI._range(move, at) < AI._range(champion.tile, at)
    game.day = 15
    order = plan_order.call()
    check.call(AI._range(order.get("move", champion.tile), village.tile) <= 1, "after two weeks a weak village beside it is taken: %s" % order)
    game.day = 6
    order = plan_order.call()
    check.call(order.has("move") and AI._range(order.move, village.tile) > 1 and toward.call(target), "an early blow passes it: %s" % order)
    champion.tile = field[0]
    game.factions[1].capital.garrison = {"spearmen": 250}
    game.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts(game.factions[1].capital.garrison, "Human")
    game._update_scouting(1)
    var march := func() -> Dictionary: return AI._march(game, game._movement_plan(1), champion, game.owned_settlements(1), {})
    game.day = 15
    check.call(march.call().get("move") == home, "after two weeks it fetches the recruits first: %s" % march.call())
    game.day = 6
    check.call(march.call().has("move") and march.call().move != home, "an early blow does not wait for them: %s" % march.call())

    # A find beside the army counts far from home; gold there does not.
    var cities := game.owned_settlements(1)
    var far: Array[Vector2i] = []
    for tile: Vector2i in game.terrain:
        if not AI._within(cities, tile, AI.REALM_RANGE + AI.HELPER_RANGE + 4) and Game.Movement.is_ground_passable(game.terrain, tile) \
                and not game.is_wall(tile) and not game.locations.has(tile) and game.settlement_at(tile).is_empty():
            far.append(tile)
    far.sort()
    var chest := Vector2i.ZERO
    for tile in far:
        champion.tile = tile
        for side: Vector2i in Game.Movement.DIRECTIONS:
            if far.has(tile + side) and AI._quiet_ways(game._movement_plan(1), 1).has(tile + side):
                chest = tile + side
        if chest != Vector2i.ZERO:
            break
    var finds := func(kind: int) -> Array:
        game.factions[1].scouted_landmarks = {chest: {"kind": kind, "hostile": false, "guarded": false, "ultimate": false}}
        var plan := game._movement_plan(1)
        return AI._realm_goals(game, champion, lead, true, true, cities, plan, AI._quiet_ways(plan, AI.PLAN_DAYS)) \
            .filter(func(goal: Dictionary) -> bool: return goal.tile == chest)
    var found: Array = finds.call(Game.Landmark.CHEST)
    check.call(found.size() == 1 and found[0].cost < 0 and found[0].find, "a chest beside a marching army is worth the step: %s" % [found])
    check.call(finds.call(Game.Landmark.GOLD).is_empty(), "a little gold is not")
