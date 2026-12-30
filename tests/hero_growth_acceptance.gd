extends RefCounted

## Ranks that pay early, places that help the whole army at once, more chests and Ancient Tomes (#892).
const Game = preload("res://scripts/core/game_state.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Opponent = preload("res://scripts/core/computer_opponent.gd")
const Gains = preload("res://tests/gains_acceptance.gd")
const RoundPanel = preload("res://scripts/ui/battle_round_panel.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _treasures(check)
    _places(check)
    _tomes(check)
    _first_strike(check)
    _recovery(check)
    _wind(check)
    _old_saves(check)
    await _screen(check, tree)

static func _hero(id: int, kind: String, level: int) -> Dictionary:
    var hero := Heroes.create(id, kind, "%s %d" % [kind, id])
    hero.level = level
    return hero

static func _of(game: Game, key: String) -> Array:
    return game.locations.keys().filter(func(tile: Vector2i) -> bool: return game.locations[tile].has(key))

static func _apart(a: Vector2i, b: Vector2i) -> int:
    return maxi(absi(a.x - b.x), absi(a.y - b.y))

static func _treasures(check: Callable) -> void:
    var wanted := {Game.EXTRA_SMALL: [10, 6], Game.SMALL: [16, 8], Game.SEEDED_SMALL: [16, 8], Game.STANDARD: [20, 12], Game.LARGE: [24, 12]}
    for size: String in wanted:
        var wrong := []
        for map_seed in range(1, 3 if size in [Game.EXTRA_SMALL, Game.SMALL] else 31 if size == Game.SEEDED_SMALL else 5):
            var game := Game.new(1, map_seed, size)
            var tomes := _of(game, "tome")
            if [_of(game, "chest").size(), tomes.size()] != wanted[size]:
                wrong.append([map_seed, _of(game, "chest").size(), tomes.size()])
            # Every kingdom's part of the map holds the copies of the same squares.
            var fair := 0
            for y: int in game._scenario.GOLD_REGION.y:
                for x: int in game._scenario.GOLD_REGION.x:
                    var copies: Array[Vector2i] = game._scenario.gold_copies(Vector2i(x, y))
                    fair += int(copies.all(func(tile: Vector2i) -> bool: return tile in tomes))
            if fair * game.factions.size() != tomes.size():
                wrong.append([map_seed, "not the same for each kingdom", fair])
            for tile: Vector2i in tomes:
                if not Movement.is_ground_passable(game.terrain, tile) or game.terrain[tile] == Movement.Terrain.ROAD \
                        or Movement.route(game.terrain, game.factions[1].capital.tile, tile, {}).is_empty() \
                        or game.locations.keys().any(func(other: Vector2i) -> bool: return other != tile and _apart(other, tile) < 2):
                    wrong.append([map_seed, tile])
        check.call(wrong.is_empty(), "%s: %d chests and %d tomes, as many for each kingdom, on free ground off the roads: %s" % [size, wanted[size][0], wanted[size][1], wrong])
    var one := Game.new(1, 7, Game.STANDARD)
    var same := Game.new(1, 7, Game.STANDARD)
    check.call(one.locations == same.locations, "the same seed puts the treasures in the same places")

## The army of the first kingdom stands beside an empty square with this place on it.
static func _beside(site: Dictionary, heroes := 3) -> Array:
    var game := Game.new(1, 42)
    game.locations.clear()
    var army := game.selected_army(1)
    for id in range(50, 49 + heroes):
        army.heroes.append(_hero(id, "Warden", 1))
    var tile: Vector2i = army.tile + Vector2i(1, 0)
    game.locations[tile] = site
    return [game, army, tile]

static func _places(check: Callable) -> void:
    for place: String in Game.Scenario.IMPROVEMENT_SITES:
        var set_up := _beside(Game.Scenario.improvement_site(place))
        var game: Game = set_up[0]
        var army: Dictionary = set_up[1]
        var attribute: String = game.locations[set_up[2]].improvement.attribute
        var bonus: float = game.locations[set_up[2]].improvement.bonus
        var before: Array = army.heroes.map(func(hero: Dictionary) -> float: return hero.get(attribute, 0))
        var moved := game.move_direction(1, Vector2i.RIGHT)
        var gained := range(3).all(func(index: int) -> bool: return is_equal_approx(army.heroes[index].get(attribute, 0), before[index] + bonus))
        check.call(moved and gained and game.improvement_visit(1).heroes.is_empty(), "%s improves all three heroes on arrival" % place)
        var told := game.take_site_gains(1)
        check.call(told.size() == 1 and told[0].heroes.size() == 3 and told[0].name == place and game.take_site_gains(1).is_empty(), "%s: the screen hears of it once" % place)
        game.move_direction(1, Vector2i.LEFT)
        game.move_direction(1, Vector2i.RIGHT)
        check.call(range(3).all(func(index: int) -> bool: return is_equal_approx(army.heroes[index].get(attribute, 0), before[index] + bonus))
            and game.take_site_gains(1).is_empty(), "%s: a second visit gives nothing" % place)
        var late := _hero(60, "Ranger", 1)
        army.heroes[2] = late
        var fresh: float = late.get(attribute, 0)
        check.call(game.visit_with_all(1) and is_equal_approx(late.get(attribute, 0), fresh + bonus)
            and is_equal_approx(army.heroes[0].get(attribute, 0), before[0] + bonus) and not game.visit_with_all(1),
            "%s: a hero who joins there later benefits alone" % place)
    var locked := _beside(Game.Scenario.improvement_site("Library"), 1)
    locked[0].locations[locked[2]].protected_by = [Vector2i(15, 15)]
    locked[0].locations[Vector2i(15, 15)] = {"name": "Guards", "guarded": true, "neutral_encounter": true, "guardians": {"spearmen": 1}}
    locked[0].move_direction(1, Vector2i.RIGHT)
    check.call(locked[1].tile == locked[2] and locked[1].heroes[0].experience == 0, "a guarded place gives nothing")

static func _tomes(check: Callable) -> void:
    var set_up := _beside(Game.Treasures.tome_site())
    var game: Game = set_up[0]
    var army: Dictionary = set_up[1]
    game._update_scouting(1)
    check.call(game.scouted_landmarks(1)[set_up[2]].kind == Game.Landmark.TOME, "a tome in sight is known as one")
    var gold: int = game.factions[1].gold
    var moved := game.move_direction(1, Vector2i.RIGHT)
    check.call(moved and army.heroes.all(func(hero: Dictionary) -> bool: return hero.experience == Game.Treasures.TOME_EXPERIENCE)
        and not game.locations.has(set_up[2]) and game.factions[1].gold == gold, "a tome teaches every hero of the army, gives no gold and is gone")
    var rival := Game.new(1, 3, Game.EXTRA_SMALL)
    var tome: Vector2i = _of(rival, "tome").front()
    rival.ai_difficulties = {1: Game.AiDifficulty.NORMAL}
    rival.selected_army(1).tile = tome + Vector2i(0, 1)
    rival._update_scouting(1)
    check.call(Opponent._scouted_goals(rival).any(func(goal: Dictionary) -> bool: return goal.tile == tome), "a computer rival makes for a tome it sees")
    var copy := Game.new()
    check.call(copy.restore_snapshot(rival.snapshot()) and _of(copy, "tome").size() == 6, "a saved campaign keeps its tomes")

static func _first_strike(check: Callable) -> void:
    var commander := {"troops": {"spearmen": 20}, "heroes": [_hero(1, "Warlord", 20)]}
    var general := {"troops": {"spearmen": 20}, "heroes": [_hero(2, "Warlord", 15)]}
    var first := Battle.resolve(commander, general, 5, 0, false, true)
    check.call(first.rounds[0].attacker_loss.hp == 0.0 and first.rounds[0].defender_loss.hp > 0.0 and first.rounds[1].attacker_loss.hp > 0.0
        and first.rounds[0].first_strike == "attacker" and not first.rounds[1].has("first_strike"), "a Supreme Commander strikes first, in the first round only")
    var second := Battle.resolve(general, commander, 5, 0, false, true)
    check.call(second.rounds[0].defender_loss.hp == 0.0 and second.rounds[0].attacker_loss.hp > 0.0, "it works in defense too")
    var both := Battle.resolve(commander, {"troops": {"spearmen": 20}, "heroes": [_hero(3, "Warlord", 20)]}, 5)
    check.call(both.rounds[0].attacker_loss.hp > 0.0 and both.rounds[0].defender_loss.hp > 0.0 and not both.rounds[0].has("first_strike"), "two of them cancel each other out")
    var said := "\n".join(RoundPanel.source_lines(first, 1, 0, true))
    check.call(said.contains("First strike"), "the battle report explains it: %s" % said)
    # The forecast word has to know the rule: the same strength, once with and once without the first blow.
    var ranks: Array[Array] = [[1, 10.0, 100.0]]
    check.call(Battle._wins(ranks, ranks, 0.0, 1) and not Battle._wins(ranks, ranks, 0.0, -1), "the forecast counts the first strike")

static func _recovery(check: Callable) -> void:
    for level: int in {9: 0, 10: 20, 15: 20, 20: 50}:
        var share: int = {9: 0, 10: 20, 15: 20, 20: 50}[level]
        var wrong := []
        for lost in 41:
            var left := {"troops": {"spearmen": 40 - lost}, "heroes": [_hero(1, "Warden", level), _hero(2, "Warden", level)]}
            var saved := Battle.save_casualties({"troops": {"spearmen": 40}, "heroes": []}, left)
            @warning_ignore("integer_division")
            if saved.get("spearmen", 0) != lost * share / 100:
                wrong.append([lost, saved])
        check.call(wrong.is_empty(), "a Warden of level %d returns %d%% of the lost troops, once: %s" % [level, share, wrong])

static func _wind(check: Callable) -> void:
    var game := Game.new(1, 42)
    game.locations.clear()
    var army := game.selected_army(1)
    army.heroes = [_hero(1, "Ranger", 20), _hero(50, "Warden", 1)]
    army.troops = {"spearmen": 4, "giant_eagles": 1}
    army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
    army.erase("hero_troops")
    army.tile = Vector2i(9, 9)
    var kinds := Movement.Terrain
    for x in range(8, 12):
        for y in range(7, 12):
            game.terrain[Vector2i(x, y)] = kinds.WATER if x == 10 else kinds.MOUNTAINS if x == 11 else kinds.GRASSLAND
    game._update_scouting(1)
    check.call(game.direction_cost(1, Vector2i.RIGHT) == 4 and game.direction_cost(1, Vector2i(1, 1)) == 6, "a Master of the Wild crosses water at the price of grass")
    check.call(game.move_direction(1, Vector2i.RIGHT) and game.move_direction(1, Vector2i.RIGHT) and army.tile == Vector2i(11, 9), "and mountains, with walking troops")
    game.move_direction(1, Vector2i.LEFT)
    check.call(not game.preview_split(1, 1, [1], {}, army.tile).get("available", false), "over water the Ranger cannot leave the others behind")
    var alone := game.suggest_split_distribution(1, 1, [50], army.tile)
    check.call(alone.get("available", false) and alone.departing_troops.has("giant_eagles") and alone.retained_troops.has("spearmen"),
        "the suggested split gives the flyer to the others and leaves the walking troops with the Ranger: %s" % [alone.get("reason")])
    check.call(game.disband_troops(1, "giant_eagles", 1) and army.tile == Vector2i(10, 9), "the last flyer is not needed there")
    var road := {Vector2i.ZERO: kinds.GRASSLAND, Vector2i.RIGHT: kinds.ROAD}
    check.call(Movement.army_step_cost(road, Vector2i.ZERO, Vector2i.RIGHT, army) == 2, "roads stay as cheap as ever")
    army.heroes[0].level = 19
    check.call(Movement.army_step_cost(game.terrain, Vector2i(9, 9), Vector2i(10, 9), army) == 0, "one level lower the water still stops the army")
    var ranger := {"troops": {"spearmen": 5}, "heroes": [_hero(1, "Ranger", 20)]}
    var eagle := {"troops": {"giant_eagles": 1}, "heroes": []}
    var fight := Battle.resolve_encounter(ranger, eagle, 3, 0, false, false)
    check.call(fight.outcome == Battle.Outcome.ATTACKER_WINS and fight.attacker.heroes.size() == 1, "the army is not lost in a fight over water")

static func _old_saves(check: Callable) -> void:
    var game := Game.new(1, 42)
    var hero: Dictionary = game.selected_army(1).heroes[0]
    hero.experience = 80  # not enough when a second level took 100
    var copy := Game.new()
    check.call(copy.restore_snapshot(game.snapshot()) and copy.selected_army(1).heroes[0].level_options.size() == 3,
        "a hero of an older save who has enough experience by the new table can choose at once")
    var again := Game.new()
    check.call(again.restore_snapshot(copy.snapshot()) and again.selected_army(1).heroes[0].level_options == copy.selected_army(1).heroes[0].level_options,
        "loading again offers the same choice")

static func _screen(check: Callable, tree: SceneTree) -> void:
    for heroes in [1, 3]:
        var instance = await Gains.campaign(tree)
        var game: Game = instance.state
        game.locations.clear()
        var army := game.selected_army(1)
        for id in range(50, 49 + heroes):
            army.heroes.append(_hero(id, "Warden", 1))
        game.locations[army.tile + Vector2i.RIGHT] = Game.Scenario.improvement_site("Warrior's Academy")
        instance.board.selected = true
        instance._refresh()
        var held := game.leadership(army)
        instance._step_direction(Vector2i.RIGHT)
        for frame in 3:
            await tree.process_frame
        var notice = Gains.Notice.current(instance.map_shell)
        check.call(game.leadership(army) == held + 10 * heroes and not instance.reward_panel.visible and not instance.visit_button.visible,
            "%d heroes: walking onto a place asks nothing" % heroes)
        check.call(notice != null and notice.heading.text == "Warrior's Academy" and notice.lines.text.contains("+10 leadership")
            and army.heroes.all(func(hero: Dictionary) -> bool: return notice.lines.text.contains(hero.name)), "%d heroes: a card says who gained what" % heroes)
        instance.free()
        await tree.process_frame
