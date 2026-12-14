extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const Difficulty = GameState.AiDifficulty

static func run(check: Callable) -> void:
    _verify_resources(check)
    _verify_combat_decisions(check)
    _verify_opening_pressure(check)
    _verify_crown_goals(check)

static func _configured_game(seed_value: int, difficulty: int) -> GameState:
    var game := GameState.new(1, seed_value)
    game.reset(1, GameState.STANDARD, [
        {"color": "Blue", "civilization": "Human"},
        {"color": "Orange", "civilization": "Orc", "ai_difficulty": difficulty},
        {"color": "Purple", "civilization": "Human"},
        {"color": "Green", "civilization": "Orc"},
    ])
    return game

static func _verify_resources(check: Callable) -> void:
    var easy := _configured_game(42, Difficulty.EASY)
    var normal := _configured_game(42, Difficulty.NORMAL)
    var hard := _configured_game(42, Difficulty.HARD)
    check.call(easy.factions[2].gold == 400 and normal.factions[2].gold == 400
        and easy.selected_army(2).troops == normal.selected_army(2).troops
        and hard.factions[2].gold == 1000 and hard.factions[1].gold == 400,
        "Hard starts with 1,000 gold while Easy, Normal and Human use the baseline 400")
    var army := hard.selected_army(2)
    check.call(army.troops.spearmen == 20 and hard.army_origins(army).spearmen == {"Orc": 20}
        and GameState.Movement.leadership_used(army.troops) <= hard.leadership(army)
        and hard.factions[2].capital.garrison == normal.factions[2].capital.garrison,
        "Hard opening adds twelve legal reinforcements with the faction origin and intact garrison")
    for game: GameState in [easy, normal, hard]:
        game.end_turn(1)
    check.call(easy.daily_income(2) == 200 and normal.daily_income(2) == 200 and hard.daily_income(2) == 218,
        "Hard adds floor(75 × 25%) to the capital revenue and leaves the faction stipend unchanged")
    var path := "user://hard-profile-%d.save" % Time.get_ticks_usec()
    check.call(CampaignSave.write(hard, true, path) == OK, "Hard opening resources can be saved")
    var saved := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(saved.error == OK and saved.state.snapshot() == hard.snapshot()
        and saved.state.daily_income(2) == 218,
        "restored Hard retains difficulty and income without repeating the opening benefits")
    var hamlet: Dictionary = hard.hamlets.values().front()
    hamlet.owner = 2
    check.call(hard.daily_income(2) == 312,
        "Hard rounds down the bonus once on the combined revenue of both settlements")
    hamlet.occupation_turns = 1
    check.call(hard.daily_income(2) == 218, "an occupied hamlet contributes no Hard income bonus")
    GameState.Artifacts.receive(army.heroes[0], GameState.Artifacts.RING)
    check.call(hard.daily_income(2) == 268, "Hard receives economic relic income without a difficulty bonus")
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
        var normal_troops: Dictionary = normal.factions[2].armies.get(2, {}).get("troops", {})
        var hard_troops: Dictionary = hard.factions[2].armies.get(2, {}).get("troops", {})
        if hard.hamlets[near].owner == 2 and hard_troops.get("spearmen", 0) > normal_troops.get("spearmen", 0):
            strong_openings += 1
    check.call(strong_openings == 12,
        "by Day 3 Hard has the nearest hamlet and more opening infantry than Normal in %d/12 trials" % strong_openings)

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
        var legal_turns := ComputerOpponent.play_turn(game)
        # The unseen Forge can lie opposite the first scouting destination.
        # Let the carrier explore across turns, with passive rivals and no intervening orders.
        for turn in 11:
            if not legal_turns or game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
                break
            for seat in [3, 4, 1]:
                legal_turns = legal_turns and game.end_turn(seat)
            legal_turns = legal_turns and ComputerOpponent.play_turn(game)
        check.call(legal_turns and game.battle_count == 0 and game.winner == 2
            and game.campaign_outcome == GameState.CampaignOutcome.CROWN
            and army.tile == game.burial_tile and game.known_forge_tile(2) == army.tile,
            "the carrier scouts past a rival distraction, discovers the Forge and confirms there")
