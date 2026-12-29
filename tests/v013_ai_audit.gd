extends RefCounted

## v0.13 V2: audit of the computer rival on the default Extra Small campaign. A passive human only ends turns, so the
## run isolates what the rival does by itself. Checks: every rival turn terminates and returns control, the rival develops
## (construction, recruitment, exploration), and its choices use only information the rival has (fog probe).

const GameState = preload("res://scripts/core/game_state.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const SEEDS := [1, 7, 23, 101, 4242]
const DAYS := 30
const RIVAL := 2

static func run(check: Callable) -> void:
    var report := []
    for seed_value: int in SEEDS:
        var game := GameState.new(1, seed_value)
        game.computer_faction = RIVAL
        var stalled := false
        var initial_sight := _explored(game, RIVAL)
        var initial_buildings := _built(game, RIVAL)
        var start_troops := _troops(game, RIVAL)
        var peak_settlements := 0
        var explored := 0
        var turns := 0
        while game.day <= DAYS and game.campaign_outcome == GameState.CampaignOutcome.ONGOING:
            if game.is_computer_turn():
                var player_before := game.player
                var finished := ComputerOpponent.play_turn(game)
                turns += 1
                if not finished or (game.player == player_before and game.campaign_outcome == GameState.CampaignOutcome.ONGOING):
                    stalled = true
                    break
            else:
                if not game.end_turn(game.player):
                    stalled = true
                    break
            peak_settlements = maxi(peak_settlements, game.settlements().filter(func(s): return s.owner == RIVAL).size())
        explored = _explored(game, RIVAL)
        report.append("seed %d: day %d outcome %d settlements %d troops %d->%d explored %d/%d" % [
            seed_value, game.day, game.campaign_outcome, peak_settlements, start_troops, _troops(game, RIVAL),
            explored, game.map_size.x * game.map_size.y])
        check.call(not stalled and turns > 0, "seed %d: every rival turn terminates and hands control back" % seed_value)
        check.call(explored > initial_sight and _built(game, RIVAL) > initial_buildings and game.winner == RIVAL,
            "seed %d: the rival explores, builds and wins within the audit window" % seed_value)
    print("AI AUDIT\n  ", "\n  ".join(report))
    _fog_probe(check)
    _observer_is_passive(check)
    _recovery(check)
    _lair(check)
    _excavation(check)
    _opening(check)
    _route_budget(check)
    _split_defense(check)

static func _troops(game: GameState, faction: int) -> int:
    var total := 0
    for army: Dictionary in game.factions[faction].armies.values():
        for count in army.get("troops", {}).values():
            total += int(count)
    return total

static func _built(game: GameState, faction: int) -> int:
    var total := 0
    for settlement: Dictionary in game.settlements():
        if settlement.owner != faction:
            continue
        total += settlement.buildings.size()
    return total

static func _explored(game: GameState, faction: int) -> int:
    var total := 0
    for y in range(game.map_size.y):
        for x in range(game.map_size.x):
            if game.tile_visibility(faction, Vector2i(x, y)) != GameState.Visibility.UNEXPLORED:
                total += 1
    return total

## Compare the complete acting faction and its observed actions after a hidden change.
static func _fog_probe(check: Callable) -> void:
    for seed_value: int in SEEDS:
        var a := GameState.new(1, seed_value)
        a.computer_faction = RIVAL
        a.end_turn(1)
        var b := GameState.new(1, seed_value)
        b.computer_faction = RIVAL
        b.end_turn(1)
        # Strengthen the local army in unexplored territory in b only; the rival must not react to it.
        var hidden_far := true
        for army: Dictionary in b.factions[1].armies.values():
            hidden_far = hidden_far and b.tile_visibility(RIVAL, army.tile) == GameState.Visibility.UNEXPLORED
            army.troops["spearmen"] += 8
            army.troop_origins = GameState.TroopRoster.from_counts(army.troops, "Human")
        var left := []
        var right := []
        ComputerOpponent.play_turn(a, func(kind, data): left.append([kind, data]))
        ComputerOpponent.play_turn(b, func(kind, data): right.append([kind, data]))
        var same: bool = left == right and a.factions[RIVAL] == b.factions[RIVAL]
        check.call(hidden_far and same, "seed %d: the rival ignores a hidden change in unexplored human territory" % seed_value)

## The presentation hook only watches: a turn played with an observer is identical to one without.
static func _observer_is_passive(check: Callable) -> void:
    for seed_value: int in SEEDS:
        var plain := GameState.new(1, seed_value)
        plain.computer_faction = RIVAL
        var watched := GameState.new(1, seed_value)
        watched.computer_faction = RIVAL
        var events := []
        var watcher := func(kind: String, data: Dictionary) -> void: events.append([kind, data])
        for _day in range(6):
            plain.end_turn(1)
            watched.end_turn(1)
            ComputerOpponent.play_turn(plain)
            ComputerOpponent.play_turn(watched, watcher)
        check.call(plain.snapshot() == watched.snapshot() and not events.is_empty(),
            "seed %d: watching the rival (%d events) never changes its turn" % [seed_value, events.size()])

static func _recovery(check: Callable) -> void:
    var game := GameState.new(RIVAL)
    game.computer_faction = RIVAL
    var capital: Dictionary = game.factions[RIVAL].capital
    var gate: Vector2i = capital.tile
    game.selected_army(1).tile = gate + Vector2i.LEFT
    game._update_scouting(RIVAL)
    ComputerOpponent._develop_kingdom(game)
    check.call(capital.garrison.spearmen == 22 and game.factions[RIVAL].gold == 80,
        "a visible incursion causes paid garrison reinforcement and lawful construction")
    game = GameState.new(RIVAL)
    game.computer_faction = RIVAL
    game.factions[RIVAL].armies.clear()
    game.factions[RIVAL].gold = 1000
    check.call(ComputerOpponent.play_turn(game) and game.active_hero_count(RIVAL) == 1,
        "a surviving kingdom replaces its last fallen hero through the tavern")
    game = GameState.new(RIVAL)
    game.computer_faction = RIVAL
    capital = game.factions[RIVAL].capital
    capital.owner = 1
    capital.garrison = {}
    capital.garrison_origins = {}
    game.selected_army(RIVAL).tile = gate + Vector2i.LEFT
    game._update_scouting(RIVAL)
    check.call(ComputerOpponent.play_turn(game) and capital.owner == RIVAL,
        "the rival retakes its lost home gate from another Human kingdom")
    game = GameState.new(RIVAL)
    game.computer_faction = RIVAL
    capital = game.factions[1].capital
    game.factions[1].armies.clear()
    capital.garrison = {}
    capital.garrison_origins = {}
    game.selected_army(RIVAL).tile = capital.tile + Vector2i.RIGHT
    game._update_scouting(RIVAL)
    check.call(ComputerOpponent.play_turn(game) and game.winner == RIVAL
        and game.campaign_outcome == GameState.CampaignOutcome.STEEL,
        "taking the last undefended capital ends the automatic turn with Steel")

static func _lair(check: Callable) -> void:
    var game := GameState.new(RIVAL)
    var tile := Vector2i(9, 15)
    var army := game.selected_army(RIVAL)
    army.tile = tile + Vector2i.RIGHT
    # Strong against one lair guardian, too weak against the midpoint of three.
    army.troops = {"cavalry": 30}
    army.troop_origins = GameState.TroopRoster.from_counts(army.troops, "Human")
    army.heroes[0].leadership = 400
    game.factions[RIVAL].gold = 1000
    game._update_scouting(RIVAL)
    var brood: Dictionary = game.locations[tile].guardians
    game.locations[tile].guardians = {"dragons": 1}  # A previous attacker killed two. The midpoint is still three.
    check.call(game.observed_estimate(RIVAL, tile) == "Risky", "a rival that knows only of one to five Dragons does not count on finding one (#795)")
    army.heroes[0].scouting = 5
    check.call(game.observed_estimate(RIVAL, tile) == "Favorable", "one that sees the single Dragon does")
    game.locations[tile].guardians = brood
    army.troops = {"cavalry": 110}
    army.troop_origins = GameState.TroopRoster.from_counts(army.troops, "Human")
    game._update_scouting(RIVAL)
    var goals := ComputerOpponent._scouted_goals(game)
    check.call(goals.any(func(goal): return goal.tile == tile), "a scouted affordable Dragon Lair is a goal")
    ComputerOpponent._play_army(game, RIVAL)
    check.call(army.troops.get("dragons", 0) == 1 and game.locations[tile].production.dragons.reserve == 0,
        "the rival defeats the guardian and buys a Dragon before moving on")

static func _excavation(check: Callable) -> void:
    var game := GameState.new(RIVAL)
    var army := game.selected_army(RIVAL)
    army.tile = game.burial_tile
    for site in GameState.Scenario.FRAGMENT_SITES:
        game.factions[RIVAL].fragments[site] = true
    army.movement_spent = Vector2i(1, 2)
    game._update_scouting(RIVAL)
    ComputerOpponent._play_army(game, RIVAL)
    check.call(army.tile == game.burial_tile and game.factions[RIVAL].excavations.is_empty(),
        "a carrier arriving after movement holds the revealed dig site")
    army.movement_spent = Vector2i(0, 1)
    ComputerOpponent._play_army(game, RIVAL)
    check.call(game.factions[RIVAL].excavations.has(RIVAL), "the rival excavates on a fresh turn")

static func _opening(check: Callable) -> void:
    for seat: int in [1, 2]:
        var game := GameState.new(seat, 31)
        game.computer_faction = seat
        var army := game.selected_army(seat)
        var home: Dictionary = game.factions[seat].capital
        check.call(ComputerOpponent.play_turn(game) and army.tile == home.tile
            and game.end_turn(3 - seat) and home.production.archers.reserve == 8,
            "a quiet Normal gate waits for the first ranged batch")
        ComputerOpponent._recruit_local(game)
        check.call(army.troops.archers == 16 and army.troops.spearmen == 25 and home.garrison.spearmen == 5,
            "the expedition can match a delayed Range army before leaving home")
        game = GameState.new(3 - seat, 31)
        game.computer_faction = seat
        check.call(game.end_turn(3 - seat) and ComputerOpponent.play_turn(game)
            and game.factions[seat].capital.garrison.spearmen == 10,
            "the second mover retains the full gate guard against an early raid")
        game = GameState.new(seat, 31)
        game.computer_faction = seat
        var gate: Vector2i = game.factions[seat].capital.tile
        game.selected_army(3 - seat).tile = gate + (Vector2i.RIGHT if seat == 1 else Vector2i.LEFT) * 2
        game._update_scouting(seat)
        check.call(not ComputerOpponent._mobilize(game),
            "a visible raider on the approach preempts the quiet opening")

## These cases need guards beside the roads, where they stood before 0.17.9 (#864).
static func _guards_by_the_road(game: GameState) -> void:
    for move: Array in [[Vector2i(14, 8), Vector2i(17, 6)], [Vector2i(9, 15), Vector2i(6, 17)], [Vector2i(11, 10), Vector2i(7, 9)],
            [Vector2i(12, 13), Vector2i(16, 14)], [Vector2i(14, 6), Vector2i(14, 5)], [Vector2i(9, 17), Vector2i(9, 18)]]:
        game.locations[move[1]] = game.locations[move[0]]
        game.locations.erase(move[0])

static func _route_budget(check: Callable) -> void:
    # Both shortcuts cross a guard zone. The preferred approach costs
    # 18 or 6 on its first step, with only 10 or 4 remaining.
    for i in 2:
        var game := GameState.new(2, [1, 4242][i])
        _guards_by_the_road(game)
        game.ai_difficulties[2] = GameState.AiDifficulty.HARD
        game.day = [9, 3][i]
        var army := game.selected_army(2)
        army.tile = [Vector2i(4, 16), Vector2i(17, 16)][i]
        army.heroes[0] = GameState.Heroes.create(2, ["Ranger", "Warden"][i], "Hero")
        army.troops = [{"archers": 8, "spearmen": 16, "cavalry": 4}, {"archers": 8}][i]
        army.troop_origins = GameState.TroopRoster.from_counts(army.troops, "Human")
        army.movement_spent = [Vector2i(13, 18), Vector2i(7, 8)][i]
        var blocked: Vector2i = [Vector2i(6, 16), Vector2i(17, 14)][i]
        game.artifact_bags[blocked] = [GameState.Artifacts.RING]
        game._update_scouting(2)
        var exhausted := game.reachable_tiles(2)
        exhausted.erase(blocked)
        check.call(ComputerOpponent._movement_destination(game, army, exhausted) == ComputerOpponent.NO_TARGET,
            "Hard finishes cleanly if only the unaffordable approach remains")
        var alternative := ComputerOpponent._movement_destination(game, army, {})
        check.call(game.reachable_tiles(2).has(blocked) and game.preview_route(2, blocked).today == 0
            and game.movement_left(2) == [10, 4][i] and alternative != blocked
            and game.preview_route(2, alternative).get("today", 0) > 0
            and alternative == ComputerOpponent._movement_destination(game, army, {}),
            "Hard skips an unaffordable approach to %s and selects a repeatable legal move" % blocked)

static func _split_defense(check: Callable) -> void:
    for distance in [3, 4]:
        var game := GameState.new(1, 1)
        _guards_by_the_road(game)
        game.ai_difficulties = {2: GameState.AiDifficulty.EASY}
        var guard := game.selected_army(2)
        var carrier := game.selected_army(1)
        carrier.tile = guard.tile + Vector2i.LEFT * distance
        carrier.troops = {}
        carrier.troop_origins = {}
        carrier.heroes[0].hp = 1
        GameState.Artifacts.receive(carrier.heroes[0], GameState.Artifacts.SWORD)
        GameState.Artifacts.receive(guard.heroes[0], GameState.Artifacts.HELM)
        guard.heroes[0].scouting = 4
        game._update_scouting(2)
        check.call(game.tile_visibility(2, carrier.tile) == GameState.Visibility.VISIBLE
            and game.end_turn(1) and ComputerOpponent.play_turn(game)
            and game.victory_progress(2).relics == (2 if distance == 3 else 1)
            and game.factions[1].armies.is_empty() == (distance == 3),
            "Easy contests the visible carrier only inside its defensive radius at distance %d" % distance)
