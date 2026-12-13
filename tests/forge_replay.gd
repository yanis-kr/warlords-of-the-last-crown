extends SceneTree

# Selected Large replays from #213. Run one process per seed in sequence.
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const SEATS := {9201: 3, 9202: 4, 9205: 4}
const COLORS := ["Blue", "Orange", "Purple", "Green", "Rose", "Yellow"]

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() == 1 and args[0] == "profile":
        _profile()
        quit()
        return
    if args.size() != 1 or not SEATS.has(int(args[0])):
        printerr("Expected -- 9201, 9202 or 9205")
        quit(1)
        return
    quit(_replay(int(args[0])))

func _replay(seed_id: int) -> int:
    var start := Time.get_ticks_msec()
    var hard: int = SEATS[seed_id]
    var seats := []
    for index in COLORS.size():
        var seat := {"color": COLORS[index], "civilization": ["Human", "Orc"][index % 2]}
        if index != 0:
            seat.ai_difficulty = Game.AiDifficulty.HARD if index + 1 == hard else Game.AiDifficulty.NORMAL
        seats.append(seat)
    var g := Game.new(1, seed_id)
    if not g.reset(1, Game.LARGE, seats) or g.ai_difficulties.has(1) or g.player != 1:
        return 2
    # The menu needs a human starter. Convert only after ordinary setup.
    g.ai_difficulties[1] = Game.AiDifficulty.NORMAL
    var turns := 0
    var day := 0
    var searching_turns := 0
    var checkpoints := []
    while g.day <= 180 and g.campaign_outcome == Game.CampaignOutcome.ONGOING:
        day = g.day
        turns += 1
        if g.known_forge_tile(g.player) == AI.NO_TARGET and g.buried_relic_recovered:
            var carrier := AI._crown_carrier(g)
            if not carrier.is_empty() and carrier.relics.size() == g._scenario_relics.size():
                searching_turns += 1
        if turns > 1080 or not AI.play_turn(g):
            return 3
        if g.day != day and day in [40, 80, 120, 160]:
            checkpoints.append(_progress(g, day))
    print(JSON.stringify({"seed": seed_id, "hard": hard, "turns": turns, "day": day,
        "outcome": Game.CampaignOutcome.keys()[g.campaign_outcome], "winner": g.winner,
        "searching_turns": searching_turns, "checkpoints": checkpoints, "final": _progress(g, day), "elapsed_ms": Time.get_ticks_msec() - start}))
    return 0

func _progress(g: Game, day: int) -> Dictionary:
    var factions := []
    for id in range(1, 7):
        var best := 0
        for army in g.factions[id].armies.values():
            for hero in army.heroes:
                best = maxi(best, g.carried_crown_relics(hero).size())
        var held := 0
        var rivals := 0
        for settlement in g.settlements():
            held += int(settlement.owner == id)
        for other in g.factions:
            rivals += int(other != id and g.factions[other].capital.owner == id)
        factions.append([id, g._faction_survives(id), held, rivals, best, g.known_forge_tile(id) != AI.NO_TARGET])
    return {"day": day, "factions": factions, "battles": g.battle_count, "bags": g.artifact_bags.size()}

func _profile() -> void:
    var g := Game.new(1, 9201, Game.LARGE)
    var army := g.selected_army(1)
    g.buried_relic_recovered = true
    for item in g._scenario_relics:
        Game.Artifacts.receive(army.heroes[0], item)
    for tile in g.terrain:
        if tile.x < 88:
            g._explored[1][tile] = true
    var times := []
    var result := Vector2i.ZERO
    for _repeat in 5:
        var now := Time.get_ticks_usec()
        result = AI._movement_destination(g, army, {army.tile: true}, true)
        times.append(Time.get_ticks_usec()-now)
    print(JSON.stringify({"explored": g._explored[1].size(), "target": str(result), "usec": times}))
