extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Battle = GameState.Battle
const Movement = GameState.Movement
const Heroes = GameState.Heroes
const Production = GameState.Production
const Economy = GameState.Economy
const Opponent = preload("res://scripts/core/computer_opponent.gd")
const TRIALS := 512
const OPENING_SIEGES := 64

static func run(check: Callable) -> void:
    var sites := GameState.SmallScenario.recruitment_site_types()
    check.call(sites[0].guardians == {"spearmen": 36, "archers": 18, "cavalry": 9}
        and sites[0].guardians == sites[1].guardians and sites[2].guardians == {"giant_eagles": 16}
        and sites[2].guardians == sites[3].guardians and sites[4].guardians == {"dragons": 3},
        "paired camps and nests have equal guards and a brood holds the lair")
    var game := GameState.new()
    for role: String in ["Warlord", "Warden", "Ranger"]:
        var hero := Heroes.create(1, role, "Leader")
        check.call(game.leadership({"heroes": [hero]}) < Movement.leadership_used({"dragons": 1}),
            "a starting %s cannot lead a Dragon alone" % role)
    _camps(check)
    _opening_balance(check)
    _recovery(check)
    _army_comparisons(check)
    _field_upgrades(check)

## Stronger camps (#930): the same guards on every map, saves keep theirs, and a rival attacks only when it is likely to win.
static func _camps(check: Callable) -> void:
    var guards := {"spearmen": 36, "archers": 18, "cavalry": 9}
    var reserves := {"spearmen": 16, "archers": 8, "cavalry": 4}
    for scenario: String in [GameState.EXTRA_SMALL, GameState.SMALL, GameState.SEEDED_SMALL, GameState.STANDARD, GameState.LARGE, GameState.CLASSIC]:
        var game := GameState.new(1, 5, scenario)
        var camps: Array = game.locations.values().filter(func(site: Dictionary) -> bool:
            return site.get("name") in ["Mercenary Camp", "Forest Encampment"])
        check.call((camps.is_empty() == (scenario == GameState.EXTRA_SMALL)) and camps.all(func(site: Dictionary) -> bool:
            return site.guardians == guards and reserves.keys().all(func(troop: String) -> bool: return site.production[troop].reserve == reserves[troop])), "%s: %d camps, each with the new guards and the old troops for hire" % [scenario, camps.size()])
    var game := GameState.new(1, 5, GameState.SMALL)
    var tile: Vector2i = game.locations.keys().filter(func(at: Vector2i) -> bool: return game.locations[at].get("name") == "Mercenary Camp").front()
    game.locations[tile].guardians = {"spearmen": 24, "archers": 12, "cavalry": 6}
    var loaded := GameState.new()
    check.call(loaded.restore_snapshot(game.snapshot()) and loaded.locations[tile].guardians == {"spearmen": 24, "archers": 12, "cavalry": 6},
        "an older save keeps its camp guards")
    # The army that used to take a camp every time leaves it alone now, on every difficulty; a larger one still takes it.
    var from := GameState.NO_TILE
    for way: Vector2i in Movement.DIRECTIONS:
        if Movement.is_ground_passable(game.terrain, tile + way) and Movement.army_step_cost(game.terrain, tile + way, tile, {"troops": {}, "heroes": []}, game._wall_access) > 0:
            from = tile + way
            break
    for difficulty: int in [GameState.AiDifficulty.EASY, GameState.AiDifficulty.NORMAL, GameState.AiDifficulty.HARD]:
        for troops: Dictionary in [{"spearmen": 40, "archers": 20}, {"spearmen": 80, "archers": 40}]:
            var trial := GameState.new()
            trial.restore_snapshot(game.snapshot())
            trial.locations[tile].guardians = guards.duplicate()
            trial.ai_difficulties = {1: difficulty}
            var army := trial.selected_army(1)
            army.troops = troops.duplicate()
            army.troop_origins = GameState.TroopRoster.from_counts(troops, "Human")
            army.tile = from
            army.movement_spent = Vector2i(0, 1)
            for at: Vector2i in trial.locations.keys():
                if at != tile:
                    trial.locations.erase(at)
            trial._update_scouting(1)
            var seen := trial.attack_estimate(1, tile)
            var fought := Opponent._engage_neighbor(trial, from)
            check.call(fought == (troops.spearmen == 80), "difficulty %d: %s before a camp (%s) %s" % [difficulty, troops, seen, "fights" if fought else "leaves it"])

static func _opening_balance(check: Callable) -> void:
    var game := GameState.new()
    var maximum := {"spearmen": 30, "archers": 8}
    for hero_class: String in ["Warlord", "Warden", "Ranger"]:
        var force := _army(maximum, [hero_class])
        check.call(Movement.leadership_used(force.troops) == 46 and game.leadership(force) >= 46,
            "%s can command the 46-leadership maximum starting army" % hero_class)

    var individual := _duel("Level-one Ranger vs ten Spearmen", _army({}, ["Ranger"]), _army({"spearmen": 10}, []))
    check.call(individual.attack * 100 >= TRIALS * 35 and individual.attack * 100 <= TRIALS * 70
        and individual.defense > 0, "ten Spearmen remain approximately comparable to an independent level-one hero")
    var unreinforced := _rush("Unreinforced opening army", false, false)
    var reinforced := _rush("Reinforced opening army", true, false)
    var maximum_rush := _rush("Maximum opening army", true, true)
    check.call(unreinforced.legal == OPENING_SIEGES and reinforced.legal == OPENING_SIEGES and maximum_rush.legal == OPENING_SIEGES
        and maximum_rush.captures >= reinforced.captures and reinforced.captures >= unreinforced.captures,
        "both reinforced openings use the normal siege rules and garrison troops improve capture chances")

    var tile := Vector2i(5, 4)
    game.factions[2].capital.tile = tile
    game.factions[2].capital.garrison.clear()
    game.selected_army(1).troops.clear()
    var captured := game.attack_settlement(1, tile)
    check.call(captured.get("captured", false) and captured.rounds.is_empty(),
        "an independent hero captures an undefended capital without a combat round")

static func _rush(label: String, reinforce: bool, withdraw: bool) -> Dictionary:
    var counts := {"legal": 0, "captures": 0}
    var tile := Vector2i(5, 4)
    for battle_seed in range(1, OPENING_SIEGES + 1):
        var game := GameState.new(1, battle_seed)
        var home: Vector2i = game.factions[1].capital.tile
        game.factions[2].capital.tile = tile
        game.selected_army(2).tile = tile
        if reinforce and not game.recruit_troops(1, home, "spearmen", 12, true):
            continue
        if withdraw and not game.transfer_at_capital(1, "spearmen", 10, true):
            continue
        var result := game.attack_settlement(1, tile)
        counts.legal += int(not result.is_empty())
        counts.captures += int(result.get("captured", false))
    print("TAD balance: %s vs defended capital: %d/%d captures" % [label, counts.captures, counts.legal])
    return counts

static func _army(troops: Dictionary, classes: Array) -> Dictionary:
    var heroes: Array[Dictionary] = []
    for hero_class: String in classes:
        heroes.append(Heroes.create(heroes.size() + 1, hero_class, hero_class))
    return {"troops": troops, "heroes": heroes}

static func _duel(label: String, attacker: Dictionary, defender: Dictionary) -> Dictionary:
    var outcomes := {"attack": 0, "defense": 0, "mutual": 0}
    for battle_seed in range(1, TRIALS + 1):
        var result := Battle.resolve(attacker, defender, battle_seed)
        match result.outcome:
            Battle.Outcome.ATTACKER_WINS:
                outcomes.attack += 1
            Battle.Outcome.DEFENDER_WINS:
                outcomes.defense += 1
            Battle.Outcome.MUTUAL_ELIMINATION:
                outcomes.mutual += 1
    print("TAD balance: %s (%d trials): %s" % [label, TRIALS, outcomes])
    return outcomes

static func _recovery(check: Callable) -> void:
    var game := GameState.new()
    var capital: Dictionary = game.factions[1].capital
    _advance_to_day(game, 2)
    var army := game.selected_army(1)
    army.troops = {"spearmen": 1}
    check.call(game.recruit_troops(1, capital.tile, "spearmen", 12, true)
        and army.troops.spearmen == 13, "stored reserves can replace most early losses immediately on Day 2")
    army.troops = {"spearmen": 1}
    check.call(game.recruitment_limit(1, capital.tile, "spearmen", true) == 0
        and game.start_construction(1, capital.tile, "Archery Range"),
        "an empty Barracks does not create emergency reinforcements")
    _advance_to_day(game, 3)
    check.call(game.recruit_troops(1, capital.tile, "archers", 8, true) and army.troops.archers == 8
        and capital.production.spearmen.reserve == 0, "a new military building can support a separate recovery on Day 3")
    _advance_to_day(game, 5)
    army.troops = {"spearmen": 1}
    check.call(capital.production.spearmen.days_remaining == 1 and capital.production.spearmen.reserve == 0,
        "an army reduced just before the production cycle waits one owner turn for the batch")
    _advance_to_day(game, 6)
    check.call(game.recruit_troops(1, capital.tile, "spearmen", 16, true) and army.troops.spearmen == 17,
        "Day 6 replenishment supplies the normal sixteen-Spearman recovery batch")
    var nest_tile := Vector2i(14, 8)
    game.locations[nest_tile].guarded = false
    army.tile = nest_tile
    army.troops.clear()
    var before: int = game.factions[1].gold
    check.call(game.recruit_troops(1, nest_tile, "giant_eagles", 2, true)
        and game.factions[1].gold == before - 400 and Movement.can_fly(army.troops),
        "neutral Eagle recruitment can reconstitute a mobile army using ordinary payment and capacity rules")
    var city := {"occupation_turns": 0, "occupied_this_turn": false, "buildings": ["Market", "City Hall"]}
    var regular_batch := 0
    for line: Dictionary in Production.LINES.values():
        regular_batch += int(line.price) * int(line.batch)
    check.call(Economy.settlement_income(city) * Production.CYCLE_DAYS == regular_batch,
        "a fully developed city funds all five-day troop batches independently of faction income")

static func _advance_to_day(game: GameState, day: int) -> void:
    while game.day < day:
        game.end_turn(game.player)

static func _army_comparisons(check: Callable) -> void:
    var opponent := _army({"spearmen": 20, "archers": 8}, ["Warlord"])
    var hero_stack := _army({}, ["Warlord", "Warden", "Ranger"])
    var mixed_stack := _army({"spearmen": 20, "archers": 8}, ["Warlord", "Warden", "Ranger"])
    var solo_result := _duel("Three heroes only vs a reinforced starting army", hero_stack, opponent)
    var mixed_result := _duel("Mixed three-hero stack vs a reinforced starting army", mixed_stack, opponent)
    check.call(mixed_result.attack > solo_result.attack and solo_result.defense > 0,
        "ordinary troops still materially improve the effectiveness of a three-hero stack")

    _duel("375 gold ranged troops: Ballista vs fifteen Archers",
        _army({"heavy_shooters": 1}, ["Ranger"]), _army({"archers": 15}, ["Ranger"]))
    _duel("60 gold frontline troops: Cavalry vs six Spearmen",
        _army({"cavalry": 1}, ["Ranger"]), _army({"spearmen": 6}, ["Ranger"]))
    _duel("200 gold troops: Giant Eagle vs twenty Spearmen",
        _army({"giant_eagles": 1}, ["Ranger"]), _army({"spearmen": 20}, ["Ranger"]))
    _duel("1,000 gold flying troops: Dragon vs five Giant Eagles",
        _army({"dragons": 1}, ["Ranger"]), _army({"giant_eagles": 5}, ["Ranger"]))
    _duel("12-leadership ranged troops: Ballista vs six Archers",
        _army({"heavy_shooters": 1}, ["Ranger"]), _army({"archers": 6}, ["Ranger"]))
    _duel("3-leadership frontline troops: Cavalry vs three Spearmen",
        _army({"cavalry": 1}, ["Ranger"]), _army({"spearmen": 3}, ["Ranger"]))
    _duel("4-leadership troops: Giant Eagle vs four Spearmen",
        _army({"giant_eagles": 1}, ["Ranger"]), _army({"spearmen": 4}, ["Ranger"]))
    for unit: String in ["spearmen", "archers", "cavalry", "heavy_shooters", "giant_eagles", "dragons"]:
        var model: Dictionary = Movement.TROOPS[unit]
        var supply: Dictionary = Production.LINES.get(unit, Production.NEUTRAL_LINES.get(unit, {}))
        print("TAD balance: %s costs %d gold and %d leadership, %d MP, flies=%s" %
            [unit, supply.price, model.leadership, model.points, str(model.flies)])
    check.call(Movement.allowance({"cavalry": 1}) > Movement.allowance({"spearmen": 1})
        and Movement.can_fly({"giant_eagles": 1}) and Movement.can_fly({"dragons": 1})
        and not Movement.can_fly({"dragons": 1, "spearmen": 1})
        and Production.NEUTRAL_LINES.dragons.price == 1000,
        "cavalry and flying creatures retain their mobility advantages and dragon cost under ordinary rules")

# #819: compare full armies in both directions. Count mutual elimination as a win for neither side.
static func _field_upgrades(check: Callable) -> void:
    var baseline := _army({"spearmen": 36, "archers": 12}, ["Warlord"])
    for troops: Dictionary in [
        {"cavalry": 20}, {"giant_eagles": 15}, {"heavy_shooters": 5},
        {"spearmen": 33, "archers": 12, "cavalry": 1},
        {"spearmen": 36, "archers": 10, "giant_eagles": 1},
        {"spearmen": 36, "archers": 6, "heavy_shooters": 1},
    ]:
        var upgrade := _army(troops, ["Warlord"])
        upgrade.heroes[0].id = 2
        var wins := 0
        var losses := 0
        for roll in 128:
            var forward := Battle.resolve(upgrade, baseline, roll)
            var reverse := Battle.resolve(baseline, upgrade, roll)
            wins += int(forward.outcome == Battle.Outcome.ATTACKER_WINS) + int(reverse.outcome == Battle.Outcome.DEFENDER_WINS)
            losses += int(forward.outcome == Battle.Outcome.DEFENDER_WINS) + int(reverse.outcome == Battle.Outcome.ATTACKER_WINS)
        var competitive := wins >= 96 and losses >= 24 if troops.size() == 1 else wins > losses
        check.call(Movement.leadership_used(troops) == Movement.leadership_used(baseline.troops)
            and Battle.army_power(upgrade).total > Battle.army_power(baseline).total and competitive,
            "60 leadership: %s vs 36 Spears and 12 Archers, %d wins and %d losses in 256" % [troops, wins, losses])
