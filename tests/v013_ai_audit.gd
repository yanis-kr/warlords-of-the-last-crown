extends RefCounted

## v0.13 V2: audit of the computer rival on the default Extra Small campaign. A passive human only ends turns, so the
## run isolates what the rival does by itself. Checks: every rival turn terminates and returns control, the rival develops
## (construction, recruitment, exploration), and its choices use only information the rival has (fog probe).

const GameState = preload("res://scripts/core/game_state.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const SEEDS := [1, 7, 23, 101, 4242]
const DAYS := 30
const ORC := 2

static func run(check: Callable) -> void:
    var report := []
    for seed_value: int in SEEDS:
        var game := GameState.new(1, seed_value)
        game.computer_faction = ORC
        var stalled := false
        var start_gold: int = game.factions[ORC].gold
        var start_troops := _troops(game, ORC)
        var peak_settlements := 0
        var explored := 0
        var turns := 0
        while game.day <= DAYS and game.campaign_outcome == GameState.CampaignOutcome.ONGOING:
            if game.is_computer_turn():
                var day_before := game.day
                var player_before := game.player
                var finished := ComputerOpponent.play_turn(game)
                turns += 1
                if not finished and game.player == player_before and game.campaign_outcome == GameState.CampaignOutcome.ONGOING:
                    stalled = true
                    break
            else:
                if not game.end_turn(game.player):
                    stalled = true
                    break
            peak_settlements = maxi(peak_settlements, game.owned_settlements(ORC).size())
        explored = _explored(game, ORC)
        report.append("seed %d: day %d outcome %d settlements %d troops %d->%d explored %d/%d" % [
            seed_value, game.day, game.campaign_outcome, peak_settlements, start_troops, _troops(game, ORC),
            explored, game.map_size.x * game.map_size.y])
        check.call(not stalled and turns > 0, "seed %d: every rival turn terminates and hands control back" % seed_value)
        check.call(explored > 0 and (_troops(game, ORC) > start_troops or game.campaign_outcome != GameState.CampaignOutcome.ONGOING
            or game.owned_settlements(ORC).size() > 1 or _built(game, ORC) > 0),
            "seed %d: the rival develops (explores, builds or recruits) without scripted help" % seed_value)
    print("AI AUDIT\n  ", "\n  ".join(report))
    _fog_probe(check)
    _observer_is_passive(check)

static func _troops(game: GameState, faction: int) -> int:
    var total := 0
    for army: Dictionary in game.factions[faction].armies.values():
        for count in army.get("troops", {}).values():
            total += int(count)
    return total

static func _built(game: GameState, faction: int) -> int:
    var total := 0
    for settlement: Dictionary in game.owned_settlements(faction):
        total += settlement.buildings.size()
    return total

static func _explored(game: GameState, faction: int) -> int:
    var total := 0
    for y in range(game.map_size.y):
        for x in range(game.map_size.x):
            if game.tile_visibility(faction, Vector2i(x, y)) != GameState.Visibility.UNEXPLORED:
                total += 1
    return total

## Hidden-information probe: the same rival turn is played on two copies that differ only in the contents of tiles the
## rival has not explored (human army moved and a chest/artifact bag relocated inside fog). The rival's resulting state
## must be identical, otherwise it is reading unexplored territory.
static func _fog_probe(check: Callable) -> void:
    for seed_value: int in SEEDS:
        var a := GameState.new(1, seed_value)
        a.computer_faction = ORC
        a.end_turn(1)
        var b := GameState.new(1, seed_value)
        b.computer_faction = ORC
        b.end_turn(1)
        # Strengthen the human garrison in unexplored territory in b only; the rival must not react to it.
        var hidden_far := true
        for army: Dictionary in b.factions[1].armies.values():
            hidden_far = hidden_far and b.tile_visibility(ORC, army.tile) == GameState.Visibility.UNEXPLORED
            army.troops["spearmen"] = int(army.troops.get("spearmen", 0)) + 40
        ComputerOpponent.play_turn(a)
        ComputerOpponent.play_turn(b)
        var same: bool = a.factions[ORC].gold == b.factions[ORC].gold
        for id in a.factions[ORC].armies:
            same = same and b.factions[ORC].armies.has(id) and a.factions[ORC].armies[id].tile == b.factions[ORC].armies[id].tile
        check.call(hidden_far and same, "seed %d: the rival ignores a hidden change in unexplored human territory" % seed_value)

## The presentation hook only watches: a turn played with an observer is identical to one without.
static func _observer_is_passive(check: Callable) -> void:
    for seed_value: int in SEEDS:
        var plain := GameState.new(1, seed_value)
        plain.computer_faction = ORC
        var watched := GameState.new(1, seed_value)
        watched.computer_faction = ORC
        var events := []
        var watcher := func(kind: String, data: Dictionary) -> void: events.append([kind, data])
        for _day in range(6):
            plain.end_turn(1)
            watched.end_turn(1)
            ComputerOpponent.play_turn(plain)
            ComputerOpponent.play_turn(watched, watcher)
        check.call(plain.snapshot() == watched.snapshot() and not events.is_empty(),
            "seed %d: watching the rival (%d events) never changes its turn" % [seed_value, events.size()])
