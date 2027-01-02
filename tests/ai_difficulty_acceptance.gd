extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const Difficulty = GameState.AiDifficulty

static func run(check: Callable) -> void:
    _verify_resources(check)
    _verify_frontier(check)
    _verify_capital_reserve(check)
    _verify_strategy(check)
    _verify_frontier_defense(check)
    _verify_invasions(check)
    _verify_combat_decisions(check)
    _verify_rival_priority(check)
    _verify_rival_settlement_priority(check)
    _verify_opening_pressure(check)
    _verify_crown_goals(check)
    _verify_adjacent_relic_exchange(check)
    _verify_flying_detachment(check)

static func _verify_adjacent_relic_exchange(check: Callable) -> void:
    for equipped: bool in [false, true]:
        var game := GameState.new()
        var army: Dictionary = game.selected_army(1)
        var donor_army := GameState.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
        game.add_scenario_army(1, donor_army)
        var donor_id := game.army_id_at(1, donor_army.tile)
        donor_army = game.factions[1].armies[donor_id]
        army.heroes.append(GameState.Heroes.create(4, "Warlord", "Ally"))
        army.heroes.append(GameState.Heroes.create(5, "Warlord", "Ally"))
        donor_army.heroes.append(GameState.Heroes.create(6, "Warlord", "Ally"))
        donor_army.heroes.append(GameState.Heroes.create(7, "Warlord", "Ally"))
        game._next_hero_id = 8
        game._ensure_army_number(1, army)
        game._ensure_army_number(1, donor_army)
        army.movement_spent = Vector2i.ONE
        donor_army.movement_spent = Vector2i.ONE
        var carrier_hero: Dictionary = army.heroes[0]
        var donor_hero: Dictionary = donor_army.heroes[0]
        carrier_hero.equipment.helmet = GameState.Artifacts.HELM
        var relic: String = game._scenario_relics.filter(func(item): return item != GameState.Artifacts.HELM).front()
        var slot: String = GameState.Artifacts.ITEMS[relic].slot
        if equipped:
            donor_hero.equipment[slot] = relic
        else:
            donor_hero.backpack.append(relic)
        var carrier := {"army_id": game.army_id_at(1, army.tile), "hero_id": carrier_hero.id,
            "relics": game.carried_crown_relics(carrier_hero)}
        var donor := {"army_id": donor_id, "hero_id": donor_hero.id}
        var replay := GameState.new()
        var restored := replay.restore_snapshot(game.snapshot(), false)
        var moved := ComputerOpponent._bring_together(game, carrier, donor)
        var repeated := ComputerOpponent._bring_together(replay, carrier, donor) if restored else false
        check.call(moved and game.carried_crown_relics(carrier_hero).has(relic)
            and not game.carried_crown_relics(donor_hero).has(relic)
            and army.movement_spent == Vector2i.ONE and donor_army.movement_spent == Vector2i.ONE
            and army.heroes.size() == 3 and donor_army.heroes.size() == 3,
            "AI transfers an adjacent %s relic without merging or movement" % ("equipped" if equipped else "packed"))
        check.call(restored and repeated and replay.snapshot() == game.snapshot(),
            "adjacent relic consolidation replays from a valid saved state")
    var blocked := GameState.new()
    var original: Dictionary = blocked.selected_army(1)
    var remote := GameState.Scenario.create_warlord_army(3, Vector2i(8, 4), {})
    blocked.add_scenario_army(1, remote)
    var remote_id := blocked.army_id_at(1, remote.tile)
    remote = blocked.factions[1].armies[remote_id]
    original.movement_spent = Vector2i.ONE
    remote.movement_spent = Vector2i.ONE
    remote.heroes[0].backpack.append(blocked._scenario_relics.front())
    var before := blocked.snapshot()
    var no_exchange := ComputerOpponent._bring_together(blocked,
        {"army_id": 1, "hero_id": original.heroes[0].id, "relics": []},
        {"army_id": remote_id, "hero_id": remote.heroes[0].id})
    check.call(not no_exchange and blocked.snapshot() == before,
        "an unreachable exhausted donor leaves the entire campaign unchanged")



static func _verify_flying_detachment(check: Callable) -> void:
    for troops: Dictionary in [{"giant_eagles": 1}, {"spearmen": 12, "giant_eagles": 2}]:
        var game := GameState.new()
        var army: Dictionary = game.selected_army(1)
        army.tile = Vector2i(8, 8)
        army.heroes.append(GameState.Heroes.create(3, "Warlord", "Warlord 3"))
        game._next_hero_id = 4
        army.troops = troops.duplicate()
        army.troop_origins = GameState.TroopRoster.from_counts(troops, "Human")
        army.movement_spent = Vector2i(1, 4)
        for direction: Vector2i in GameState.Movement.DIRECTIONS:
            game.terrain[army.tile + direction] = GameState.Movement.Terrain.WATER
        game._update_scouting(1)
        var source_id := game.army_id_at(1, army.tile)
        var detached := ComputerOpponent._detach_hero(game, army, army.heroes[1])
        var ids: Array = game.factions[1].armies.keys()
        ids.erase(source_id)
        var new_army: Dictionary = game.factions[1].armies[ids[0]] if ids.size() == 1 else {}
        var departing_before := {"heroes": new_army.get("heroes", []), "troops": new_army.get("troops", {}),
            "movement_spent": Vector2i(1, 4)}
        var cost := GameState.Movement.army_step_cost(game.terrain, army.tile, new_army.get("tile", army.tile),
            departing_before, game._wall_access)
        check.call(detached and not new_army.is_empty() and GameState.Movement.can_fly(new_army.troops)
            and new_army.troop_origins.get("giant_eagles", {}).get("Human", 0) > 0
            and GameState.TroopRoster.combine(game.army_origins(army), game.army_origins(new_army))
                == GameState.TroopRoster.from_counts(troops, "Human")
            and army.movement_spent == Vector2i(1, 4)
            and new_army.movement_spent == GameState.Movement.spend(departing_before, cost)
            and game._selected_armies[1] == source_id,
            "AI detaches with legal flight, conserved origins, retained fatigue and charged movement")
    var capacity_game := GameState.new()
    var source: Dictionary = capacity_game.selected_army(1)
    source.tile = Vector2i(8, 8)
    source.heroes[0].leadership = 1
    var departing := GameState.Heroes.create(3, "Warlord", "Departing")
    departing.leadership = 2
    source.heroes.append(departing)
    capacity_game._next_hero_id = 4
    source.troops = {"archers": 1}
    source.troop_origins = GameState.TroopRoster.from_counts(source.troops, "Human")
    capacity_game._update_scouting(1)
    check.call(ComputerOpponent._detach_hero(capacity_game, source, departing)
        and source.troops.is_empty(), "AI finds a legal split when the proportional tie fails retained capacity")
    var proportion := GameState.new()
    source = proportion.selected_army(1)
    source.tile = Vector2i(8, 8)
    source.heroes[0].leadership = 3
    departing = GameState.Heroes.create(3, "Warlord", "Departing")
    departing.leadership = 2
    source.heroes.append(departing)
    proportion._next_hero_id = 4
    source.troops = {"spearmen": 4}
    source.troop_origins = GameState.TroopRoster.from_counts(source.troops, "Human")
    var proportional := proportion.suggest_split_distribution(1, 1, [3], source.tile + Vector2i.RIGHT)
    check.call(proportional.available and proportional.departing_troops.get("spearmen", 0) == 2,
        "split suggestion rounds the exact capacity proportion to the closest legal distribution")
    var speed_game := GameState.new()
    source = speed_game.selected_army(1)
    source.tile = Vector2i(8, 8)
    speed_game.terrain[source.tile] = GameState.Movement.Terrain.GRASSLAND
    source.heroes[0].leadership = 12
    departing = GameState.Heroes.create(3, "Warlord", "Departing")
    departing.leadership = 12
    source.heroes.append(departing)
    speed_game._next_hero_id = 4
    source.troops = {"spearmen": 12, "heavy_shooters": 1}
    source.troop_origins = GameState.TroopRoster.from_counts(source.troops, "Human")
    source.movement_spent = Vector2i(4, 5)
    for direction: Vector2i in GameState.Movement.DIRECTIONS:
        speed_game.terrain[source.tile + direction] = GameState.Movement.Terrain.WATER
    speed_game.terrain[source.tile + Vector2i(-1, -1)] = GameState.Movement.Terrain.GRASSLAND
    speed_game.terrain[source.tile + Vector2i(-1, 0)] = GameState.Movement.Terrain.GRASSLAND
    speed_game._update_scouting(1)
    check.call(ComputerOpponent._detach_hero(speed_game, source, departing)
        and source.troops == {"heavy_shooters": 1},
        "AI retains equal-weight alternatives with different movement allowances")

static func _configured_game(seed_value: int, difficulty: int) -> GameState:
    var game := GameState.new(1, seed_value)
    game.reset(1, GameState.STANDARD, [
        {"color": "Blue", "civilization": "Human"},
        {"color": "Orange", "civilization": "Human", "ai_difficulty": difficulty},
        {"color": "Purple", "civilization": "Human"},
        {"color": "Green", "civilization": "Human"},
    ])
    return game

static func _verify_capital_reserve(check: Callable) -> void:
    var game := GameState.new(1, 8902)  # the hero is away on day four, so the hire stays as a guard
    check.call(game.reset(1, GameState.SEEDED_SMALL, [
        {"color": "Blue", "civilization": "Human"},
        {"color": "Orange", "civilization": "Human", "ai_difficulty": Difficulty.HARD},
    ]), "set up the early invasion corridor")
    var home: Dictionary = game.factions[2].capital
    for day in range(1, 7):
        check.call(game.end_turn(1) and ComputerOpponent.play_turn(game), "capital defense day %d" % day)
        if day == 4:
            check.call(home.garrison.get("cavalry", 0) >= GameState.Production.LINES.cavalry.batch
                and home.production.cavalry.reserve == 0 and home.production.spearmen.days_remaining > 0,
                "Hard buys the first cavalry batch before the next spear cycle")
    check.call(home.buildings.has("City Walls") and home.garrison.get("cavalry", 0) > 0,
        "the cavalry guard has walls by day six")

static func _verify_frontier(check: Callable) -> void:
    var game := GameState.new(1, 42)
    game.computer_faction = 2
    check.call(game.reset(1, GameState.SEEDED_SMALL) and game.factions[1].capital.garrison_capacity == 56,
        "the two-seat seeded setup applies Normal defenses")
    var hard := _configured_game(42, Difficulty.HARD)
    var home: Vector2i = hard.factions[1].capital.tile
    check.call(hard.recruit_troops(1, home, "spearmen", 12, true)
        and hard.transfer_at_capital(1, "spearmen", 10, true), "the full spear rush remains legal")
    var rush := hard.selected_army(1).duplicate(true)
    check.call(hard.transfer_at_capital(1, "spearmen", 2, false)
        and hard.start_construction(1, home, "Archery Range"), "reserve room and invest in ranged recruits")
    for p in [1, 2, 3, 4]:
        check.call(hard.end_turn(p), "advance to ranged completion")
    check.call(hard.recruit_troops(1, home, "archers", 8, true), "a mixed force is affordable on day two")
    var wins := [0, 0]
    for city: Dictionary in hard.hamlets.values():
        var defender := {"troops": city.garrison, "heroes": []}
        for roll in range(8):
            for strategy in 2:
                var force := rush if strategy == 0 else hard.selected_army(1)
                var battle := GameState.Battle.resolve(force, defender, roll, 0, true)
                wins[strategy] += int(battle.outcome == GameState.Battle.Outcome.ATTACKER_WINS)
    var trials := hard.hamlets.size() * 8
    check.call(wins[0] * 2 < trials and wins[1] * 10 >= trials * 9,
        "Hard siege wins with rush and ranged development %s of %d" % [wins, trials])

static func _verify_resources(check: Callable) -> void:
    var easy := _configured_game(42, Difficulty.EASY)
    var normal := _configured_game(42, Difficulty.NORMAL)
    var hard := _configured_game(42, Difficulty.HARD)
    check.call(easy.factions[2].gold == 400 and normal.factions[2].gold == 400
        and easy.selected_army(2).troops == normal.selected_army(2).troops
        and hard.factions[2].gold == 1900 and hard.factions[1].gold == 400,
        "Hard starts with 1,900 gold while Easy, Normal and Human use the baseline 400")
    var army := hard.selected_army(2)
    check.call(army.troops.spearmen == 20 and hard.army_origins(army).spearmen == {"Human": 20}
        and GameState.Movement.leadership_used(army.troops) <= hard.leadership(army)
        and normal.factions[2].capital.garrison == {"spearmen": 10}
        and hard.factions[2].capital.garrison == {"spearmen": 34, "archers": 36, "cavalry": 10},
        "Hard opening adds twelve legal reinforcements with the faction origin and a guard in the capital: %s" % hard.factions[2].capital.garrison)
    for game: GameState in [easy, normal, hard]:
        var capacity: int = [20, 36, 56][game.ai_difficulty(2)]
        var city: Dictionary = game.hamlets.values().front()
        check.call(city.garrison_capacity == capacity and GameState.Movement.leadership_used(city.garrison) == capacity
            and game.factions[1].capital.garrison_capacity == capacity + 20
            and game.factions[2].capital.garrison_capacity == capacity + 20 + (126 if capacity == 56 else 0),
            "frontier and capital capacities match the shared difficulty %d" % capacity)
        var copy := GameState.new()
        check.call(copy.restore_snapshot(game.snapshot()) and copy.hamlets[city.tile].garrison == city.garrison,
            "frontier defenders survive a save round trip")
        var capital: Dictionary = copy.factions[1].capital
        capital.pending_construction = {"building": "City Walls", "completes_day": 3}
        GameState.Construction.complete_due(capital, 3)
        check.call(capital.garrison_capacity == capacity + 40, "walls preserve the saved frontier allowance and the room of a starting capital")
        game.end_turn(1)
    check.call(easy.daily_income(2) == 200 and normal.daily_income(2) == 200 and hard.daily_income(2) == 256,
        "Hard adds floor(75 × 75%) to the capital revenue and leaves the faction stipend unchanged")
    var path := "user://hard-profile-%d.save" % Time.get_ticks_usec()
    check.call(CampaignSave.write(hard, true, path) == OK, "Hard opening resources can be saved")
    var saved := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(saved.error == OK and saved.state.snapshot() == hard.snapshot()
        and saved.state.daily_income(2) == 256,
        "restored Hard retains difficulty and income without repeating the opening benefits")
    var hamlet: Dictionary = hard.hamlets.values().front()
    hamlet.owner = 2
    check.call(hard.daily_income(2) == 387,
        "Hard rounds down the bonus once on the combined revenue of both settlements")
    hamlet.occupation_turns = 1
    check.call(hard.daily_income(2) == 256, "an occupied hamlet contributes no Hard income bonus")
    GameState.Artifacts.receive(army.heroes[0], GameState.Artifacts.RING)
    check.call(hard.daily_income(2) == 306, "Hard receives economic relic income without a difficulty bonus")
    hard.factions[2].capital.occupation_turns = 1
    check.call(hard.daily_income(2) == 50, "Hard with no operational settlements receives only relic income")

static func _verify_combat_decisions(check: Callable) -> void:
    var approach := Vector2i(24, 8)
    var target := approach + Vector2i.RIGHT
    for difficulty: int in Difficulty.values():
        var game := _configured_game(42, difficulty)
        game.end_turn(1)
        var attacker := game.selected_army(2)
        var defender := game.selected_army(1)
        attacker.tile = approach
        defender.tile = target
        attacker.troops = defender.troops.duplicate()
        game.terrain[approach] = GameState.Movement.Terrain.ROAD
        game.terrain[target] = GameState.Movement.Terrain.ROAD
        game._update_scouting(2)
        var rivals := ComputerOpponent._scouted_goals(game).filter(
            func(goal: Dictionary) -> bool: return goal.tile == target)
        var priorities := [3, 11, 16]
        check.call(rivals.size() == 1 and rivals[0].priority == priorities[difficulty]
            and game.attack_estimate(2, target) == "Even"
            and ComputerOpponent._engage_neighbor(game, approach) == (difficulty == Difficulty.HARD),
            "difficulty %d applies the correct pursuit priority and only Hard takes the even fight" % difficulty)
        if difficulty != Difficulty.EASY:
            continue
        defender.troops = {}
        defender.heroes[0].hp = 1
        check.call(game.attack_estimate(2, target) == "Favorable"
            and not ComputerOpponent._engage_neighbor(game, approach),
            "Easy avoids an offensive field fight away from its settlements")
        approach = game.factions[2].capital.tile
        attacker.tile = approach
        defender.tile = approach + Vector2i.LEFT
        game.terrain[defender.tile] = GameState.Movement.Terrain.ROAD
        game._update_scouting(2)
        check.call(ComputerOpponent._engage_neighbor(game, approach),
            "Easy fights a favorable field battle near its capital")
        approach = Vector2i(24, 8)

static func _verify_rival_priority(check: Callable) -> void:
    const FROM := Vector2i(10, 8)
    const NEUTRAL := FROM + Vector2i(-1, -1)
    const RIVAL := FROM + Vector2i.RIGHT
    for difficulty: int in Difficulty.values():
        var game := GameState.new(1, 42)
        game.locations.clear()
        game.ai_difficulties[1] = difficulty
        for tile: Vector2i in [FROM, NEUTRAL, RIVAL]:
            game.terrain[tile] = GameState.Movement.Terrain.GRASSLAND
        var army := game.selected_army(1)
        army.tile = FROM
        army.troops = {"dragons": 2}
        army.heroes[0].scouting = 9
        game.selected_army(2).tile = RIVAL
        game.selected_army(2).troops = {"spearmen": 1}
        game.locations[NEUTRAL] = {"name": "Band", "guarded": true,
            "neutral_encounter": true, "guardians": {"spearmen": 1}}
        game._update_scouting(1)
        var before := game.snapshot()
        var took_rival := difficulty == Difficulty.HARD
        check.call(game.can_attack_neutral(1, NEUTRAL) and game.attack_estimate(1, NEUTRAL) == "Favorable"
            and game.can_attack_army(1, RIVAL) and game.attack_estimate(1, RIVAL) == "Favorable"
            and ComputerOpponent._engage_neighbor(game, FROM)
            and game.locations.has(NEUTRAL) == took_rival and game.battle_count == 1,
            "difficulty %d selects the expected battle when a neutral is first in scan order" % difficulty)
        if not took_rival:
            continue
        check.call(game.restore_snapshot(before), "the priority fixture can be reset for the fallback case")
        game.selected_army(1).troops = {"spearmen": 2}
        game.selected_army(2).troops = {"spearmen": 46}
        check.call(game.attack_estimate(1, RIVAL) == "Risky"
            and ComputerOpponent._engage_neighbor(game, FROM)
            and not game.locations.has(NEUTRAL) and game.army_id_at(2, RIVAL) != 0,
            "Hard falls back to the favorable neutral when the visible rival fight is unfavorable")

static func _verify_rival_settlement_priority(check: Callable) -> void:
    var game := GameState.new(1, 42, GameState.SMALL)
    game.locations.clear()
    game.ai_difficulties[1] = Difficulty.HARD
    var gate: Vector2i = game.hamlets.keys().front()
    var from := gate + Vector2i.LEFT
    var neutral := from + Vector2i(-1, -1)
    for tile: Vector2i in [from, neutral, gate]:
        game.terrain[tile] = GameState.Movement.Terrain.GRASSLAND
    game.selected_army(1).tile = from
    game.selected_army(1).troops = {"dragons": 2}
    game.hamlets[gate].owner = 2
    game.hamlets[gate].garrison.clear()
    game.locations[neutral] = {"name": "Band", "guarded": true, "neutral_encounter": true,
        "guardians": {"spearmen": 1}}
    game._update_scouting(1)
    check.call(not game.is_wall(from) and not game.is_wall(neutral)
        and game.can_attack_neutral(1, neutral) and game.attack_estimate(1, neutral) == "Favorable"
        and game.can_attack_settlement(1, gate) and game.attack_estimate(1, gate) == "Undefended"
        and ComputerOpponent._engage_neighbor(game, from) and game.hamlets[gate].owner == 1
        and game.locations.has(neutral), "Hard captures a legal rival gate before an earlier neutral battle")

static func _verify_opening_pressure(check: Callable) -> void:
    var strong_openings := 0
    for seed_value in range(1, 13):
        var normal := _configured_game(seed_value, Difficulty.NORMAL)
        var hard := _configured_game(seed_value, Difficulty.HARD)
        normal.end_turn(1)
        hard.end_turn(1)
        for day in range(3):
            if day > 0:
                for seat in [3, 4, 1]:
                    normal.end_turn(seat)
                    hard.end_turn(seat)
            ComputerOpponent.play_turn(normal)
            ComputerOpponent.play_turn(hard)
        var near := GameState.StandardScenario._region_tile(
            GameState.StandardScenario.EARLY_HAMLET, GameState.StandardScenario.REGIONS[1])
        # Hard pays more infantry casualties against a larger mixed garrison.
        # Compare the actual field forces, including the second ranged batch.
        var normal_power: int = normal.army_strength(2, 2, 2).get("value", 0)
        var hard_power: int = hard.army_strength(2, 2, 2).get("value", 0)
        if hard.hamlets[near].owner == 2 and hard_power > normal_power:
            strong_openings += 1
    check.call(strong_openings == 12,
        "by Day 3 Hard has the nearest hamlet and a stronger field army than Normal in %d/12 trials" % strong_openings)

static func _contested_road() -> GameState:
    var game := _configured_game(42, Difficulty.HARD)
    game.end_turn(1)
    var center := Vector2i(24, 24)
    game.selected_army(2).tile = center
    game.selected_army(1).tile = center + Vector2i(3, 0)
    for x in range(16, 33):
        for y in range(16, 33):
            var tile := Vector2i(x, y)
            game.terrain[tile] = GameState.Movement.Terrain.ROAD
            game.locations.erase(tile)
    game._update_scouting(2)
    return game

static func _verify_crown_goals(check: Callable) -> void:
    var game := _contested_road()
    var army := game.selected_army(2)
    var free_site: Vector2i = army.tile + Vector2i.LEFT
    game.locations[free_site] = {"artifact": GameState.Artifacts.RING}
    game._update_scouting(2)
    check.call(ComputerOpponent._movement_destination(game, army, {}) == free_site
        and ComputerOpponent.play_turn(game) and not game.locations.has(free_site),
        "Hard collects a visible free artifact despite a rival in the opposite direction")
    game = _contested_road()
    army = game.selected_army(2)
    var bag: Vector2i = army.tile + Vector2i.LEFT
    var hidden: Vector2i = army.tile + Vector2i(0, 4)
    game._explored[2][hidden] = true
    var normal := ComputerOpponent._movement_destination(game, army, {})
    game.artifact_bags[hidden] = [GameState.Artifacts.RING]
    check.call(game.tile_visibility(2, hidden) == GameState.Visibility.EXPLORED
        and game.reachable_tiles(2).has(hidden)
        and ComputerOpponent._movement_destination(game, army, {}) == normal,
        "a reachable bag hidden by fog does not change AI movement")
    for item in ["guard_shield", GameState.Artifacts.SHIELD]:
        game.artifact_bags[bag] = [item]
        check.call(ComputerOpponent._movement_destination(game, army, {}) == bag,
            "the visible bag marker takes priority regardless of its contents: %s" % item)
    check.call(ComputerOpponent.play_turn(game) and not game.artifact_bags.has(bag)
        and game.victory_progress(2).relics == 1, "a real AI turn recovers the dropped Crown Relic")

    for offset in [Vector2i(-6, -6), Vector2i(6, 6)]:
        game = _contested_road()
        army = game.selected_army(2)
        game.buried_relic_recovered = true
        game.burial_tile = army.tile + offset
        for item: String in GameState.StandardScenario.crown_relics():
            GameState.Artifacts.receive(army.heroes[0], item)
        game._update_scouting(2)
        check.call(game.known_forge_tile(2) == ComputerOpponent.NO_TARGET,
            "the complete carrier starts without Forge knowledge")
        check.call(ComputerOpponent._movement_destination(game, army, {}, true) == Vector2i(21, 21),
            "moving the hidden Forge does not change the first scouting destination")
        check.call(ComputerOpponent.play_turn(game) and game.winner == 2
            and game.campaign_outcome == GameState.CampaignOutcome.CROWN
            and army.tile == game.burial_tile and game.known_forge_tile(2) == army.tile,
            "the carrier scouts past a rival distraction, discovers the Forge and confirms there")

static func _verify_frontier_defense(check: Callable) -> void:
    for visible in [false, true]:
        var game := GameState.new(1, 8901, GameState.SMALL)
        game.ai_difficulties[1] = Difficulty.HARD
        game.factions[1].gold = 5000
        var gate: Vector2i = game.hamlets.keys()[2]
        var city: Dictionary = game.hamlets[gate]
        city.owner = 1
        city.garrison.clear()
        city.garrison_origins.clear()
        city.buildings.append("Barracks")
        city.production.spearmen = {"reserve": 12, "days_remaining": 1}
        var approach := gate + game.settlement_gate_facing(gate)
        game.selected_army(2).tile = approach
        if visible:
            game.selected_army(1).tile = approach + game.settlement_gate_facing(gate)
        game._update_scouting(1)
        check.call((game.tile_visibility(1, approach) == GameState.Visibility.VISIBLE) == visible, "scouting fixture")
        check.call(game.recruitment_limit(1, gate, "spearmen", false) == 12, "frontier reserve can legally defend")
        ComputerOpponent._develop_kingdom(game)
        check.call(city.garrison.get("spearmen", 0) == (12 if visible else 0),
            "defend an exposed hamlet only against a visible rival, visible=%s" % visible)

static func _verify_invasions(check: Callable) -> void:
    for level in [Difficulty.NORMAL, Difficulty.HARD]:
        var game := GameState.new(1, 8901)
        game.ai_difficulties[1] = level
        var army := game.selected_army(1)
        var home: Dictionary = game.factions[1].capital
        var enemy := game.selected_army(2)
        army.tile = Vector2i(8, 4)
        enemy.tile = Vector2i(10, 4)
        enemy.troops = {}
        enemy.troop_origins = {}
        game.locations.clear()
        game._update_scouting(1)
        var gold: int = game.factions[1].gold
        ComputerOpponent._reinforce(game)
        check.call(home.garrison.spearmen == 22 and game.factions[1].gold == gold - 120,
            "level %d pays for defenders before an approaching road army reaches radius three" % level)
        var actions := []
        check.call(ComputerOpponent.play_turn(game, func(kind, data):
            if kind == "attack": actions.append(data.tile)) and actions.has(Vector2i(10, 4)),
            "level %d moves into contact and intercepts a weaker invader" % level)

        game = GameState.new(1, 42)
        game.ai_difficulties[1] = level
        home = game.factions[1].capital
        game.locations.clear()
        home.owner = 2
        home.garrison.clear()
        home.garrison_origins.clear()
        game.factions[1].scouted_owners[home.tile] = 2
        army = game.selected_army(1)
        army.tile = Vector2i(10, 4)
        game._update_scouting(1)
        var known := game.tile_visibility(1, home.tile) == GameState.Visibility.EXPLORED
        var order := ComputerOpponent._response(game, army, {})
        home.garrison = {"dragons": 2}
        check.call(known and order.has("move") and order == ComputerOpponent._response(game, army, {}),
            "level %d remembers the lost gate without reading hidden reinforcements" % level)
        home.garrison.clear()
        check.call(ComputerOpponent.play_turn(game) and home.owner == 1 and army.tile == home.tile,
            "level %d uses the legal gate approach and retakes the empty city" % level)

        game = GameState.new(1, 42)
        game.ai_difficulties[1] = level
        game.locations.clear()
        var rear: Dictionary = game.factions[2].capital
        rear.garrison.clear()
        rear.garrison_origins.clear()
        game.selected_army(2).tile = Vector2i(8, 4)
        game.selected_army(1).tile = Vector2i(16, 19)
        game._update_scouting(1)
        check.call(ComputerOpponent.play_turn(game) and rear.owner == 1,
            "level %d exploits a visible exposed capital while the rival hero survives" % level)

    var siege := GameState.new(1, 42)
    siege.ai_difficulties[1] = Difficulty.HARD
    var gate: Vector2i = siege.factions[1].capital.tile
    siege.selected_army(2).tile = gate + 2 * Vector2i.RIGHT
    siege.add_scenario_army(1, GameState.Scenario.create_warlord_army(3, gate + Vector2i.RIGHT, {}))
    siege._update_scouting(1)
    siege.select_army(1, 1)
    ComputerOpponent._form_column(siege, 1)
    check.call(siege.factions[1].armies.size() == 1 and siege.selected_army(1).heroes.size() == 2
        and siege.factions[1].capital.garrison.spearmen == 10,
        "a fresh adjacent reserve joins the threatened gate without draining the guard")

static func _verify_strategy(check: Callable) -> void:
    for difficulty in Difficulty.values():
        var game := _configured_game(42, difficulty)
        game.end_turn(1)
        var army := game.selected_army(2)
        var gate: Vector2i = army.tile
        game.locations[gate] = {"name": "Small Treasure Chest", "chest": {"gold": 100, "experience": 10}}
        game._update_scouting(2)
        var gold: int = game.factions[2].gold
        ComputerOpponent._claim_here(game, army)
        var easy: bool = difficulty == Difficulty.EASY
        # The strongest hero of a Hard rival learns from a chest instead (#908).
        var paid := 100 if difficulty == Difficulty.NORMAL else 0
        check.call(game.chest_rewards(2).is_empty() != easy and game.factions[2].gold == gold + paid,
            "only Easy leaves a chest for the player")
        army.troops = {"spearmen": 20}
        game.day = 3
        var destination := ComputerOpponent._expedition(game, army)
        check.call((destination != ComputerOpponent.NO_TARGET) == (difficulty == Difficulty.HARD),
            "only a ready Hard force starts a distant expedition in the first week")
        game.day = 9
        check.call((ComputerOpponent._expedition(game, army) != ComputerOpponent.NO_TARGET) != easy,
            "Normal joins distant scouting in week two")
        army.troops.clear()
        check.call(ComputerOpponent._expedition(game, army) == ComputerOpponent.NO_TARGET,
            "a depleted army does not launch a distant expedition")
    var game := GameState.new()
    var city: Dictionary = game.factions[1].capital
    for plan in [["Market", 250, 50], ["Town Hall", 450, 75], ["City Hall", 600, 75]]:
        game.factions[1].gold = plan[1]
        var income := game.daily_income(1)
        var started := game.start_construction(1, city.tile, plan[0])
        check.call(started and game.factions[1].gold == 0 and game.daily_income(1) == income,
            "%s charges the exact investment before any yield" % plan[0])
        if started:
            GameState.Construction.complete_due(city, city.pending_construction.completes_day)
            check.call(game.daily_income(1) == income + plan[2], "%s pays its incremental yield" % plan[0])
    var stranded := _configured_game(42, Difficulty.HARD)
    stranded.end_turn(1)
    stranded.factions[2].capital.owner = 1
    stranded.factions[2].gold = 4000
    var outpost: Dictionary = stranded.hamlets.values().front()
    outpost.owner = 2
    ComputerOpponent._develop_kingdom(stranded)
    check.call(outpost.get("pending_construction", {}).get("building") == "Tavern",
        "a wealthy displaced kingdom restores hiring while its last hero is still alive")
    var pending := GameState.new()
    var home: Dictionary = pending.factions[1].capital
    # Legacy day-one order already paid 400. Repricing cannot refund or rebill it.
    pending.factions[1].gold = 0
    home.pending_construction = {"building": "Market", "completes_day": 3}
    var restored := GameState.new()
    check.call(restored.restore_snapshot(pending.snapshot()) and restored.end_turn(1) and restored.end_turn(2)
        and restored.end_turn(1) and restored.end_turn(2) and restored.factions[1].gold == 450
        and restored.factions[1].capital.buildings.has("Market"), "legacy prepaid Market completes without repricing")
    var blocked := GameState.new()
    blocked.ai_difficulties[1] = Difficulty.EASY
    var carrier := blocked.selected_army(1)
    blocked.locations[carrier.tile] = {"name": "Chest", "chest": {"gold": 100, "experience": 10}}
    var donor := GameState.Scenario.create_warlord_army(3, carrier.tile + Vector2i.RIGHT, {})
    blocked.add_scenario_army(1, donor)
    var before := blocked.snapshot()
    check.call(not ComputerOpponent._bring_together(blocked, {"army_id": 1, "relics": []},
        {"army_id": blocked.army_id_at(1, donor.tile), "hero_id": 3}) and blocked.snapshot() == before,
        "an unresolved chest prevents even selecting a donor for a blocked merge")
