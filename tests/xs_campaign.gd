extends SceneTree
## On demand only. Keep wall-clock measurements outside deterministic state.
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const CAP := 60

class AuditGame extends Game:
    var commands := {1: {}, 2: {}}
    var rejected := {}

    func record(action: String, ok: bool, amount := 1) -> bool:
        var counts: Dictionary = commands[player] if ok else rejected
        counts[action] = counts.get(action, 0) + amount
        return ok

    func _record_fallen(faction_id: int, tile: Vector2i, original: Array, survivors: Array) -> void:
        super(faction_id, tile, original, survivors)
        if faction_id == 0:
            return
        var counts: Dictionary = commands[faction_id]
        counts.losses = counts.get("losses", 0) + original.size() - survivors.size()

    func recruit_troops(actor: int, tile: Vector2i, troop: String, quantity: int, into_army: bool) -> bool:
        var source := "site_" if locations.get(tile, {}).has("production") else ("army_" if into_army else "garrison_")
        var ok := super(actor, tile, troop, quantity, into_army)
        return record(source + troop, ok, quantity if ok else 1)

    func start_construction(acting_player: int, tile: Vector2i, building: String) -> bool:
        return record(building, super(acting_player, tile, building))

    func recruit_hero(acting_player: int, tile: Vector2i, candidate_id: int) -> bool:
        return record("recruit_hero", super(acting_player, tile, candidate_id))

    func claim_chest(acting_player: int, reward: ChestReward, hero_id: int = 0) -> bool:
        return record("claim_chest", super(acting_player, reward, hero_id))

    func collect_artifact(acting_player: int, hero_id: int) -> bool:
        return record("collect_artifact", super(acting_player, hero_id))

    func accept_neutral_offer(acting_player: int, tile: Vector2i) -> bool:
        return record("accept_neutral_offer", super(acting_player, tile))

    func level_up_hero(acting_player: int, hero_id: int, target_level: int, attribute: String) -> bool:
        return record("level_up_hero", super(acting_player, hero_id, target_level, attribute))

    func start_excavation(acting_player: int, hero_id: int) -> bool:
        return record("start_excavation", super(acting_player, hero_id))

    func forge_crown(acting_player: int, hero_id: int, artifact_id: String) -> bool:
        return record("forge_crown", super(acting_player, hero_id, artifact_id))

    func visit_improvement(acting_player: int, hero_id: int) -> bool:
        return record("visit_improvement", super(acting_player, hero_id))

    func resurrect_hero(acting_player: int, hero_id: int) -> bool:
        return record("resurrect_hero", super(acting_player, hero_id))

    func select_army(acting_player: int, army_id: int) -> bool:
        return record("select_army", super(acting_player, army_id))

    func merge_with_army(acting_player: int, target_id: int) -> bool:
        return record("merge_with_army", super(acting_player, target_id))

    func follow_route(actor: int, destination: Vector2i) -> Vector2i:
        var preview := preview_route(actor, destination)
        record("follow_route", preview.get("today", 0) > 0)
        return super(actor, destination)

    func move_direction(acting_player: int, direction: Vector2i) -> bool:
        return record("move_direction", super(acting_player, direction))

    func exchange_artifact(acting_player: int, from_id: int, to_id: int, artifact_id: String) -> bool:
        return record("exchange_artifact", super(acting_player, from_id, to_id, artifact_id))

    func split(actor: int, source_id: int, departing_hero_ids: Array, troop_origin_quantities: Dictionary,
            destination: Vector2i, accepted: Dictionary) -> Dictionary:
        var result := super(actor, source_id, departing_hero_ids, troop_origin_quantities, destination, accepted)
        record("split", result.success)
        return result

    func change_artifact(actor: int, from_id: int, from_place: String, to_id: int, to_place: String,
            artifact_id: String, accepted: Dictionary) -> Dictionary:
        var result := super(actor, from_id, from_place, to_id, to_place, artifact_id, accepted)
        record("change_artifact", result.success)
        return result

    func attack_army(acting_player: int, tile: Vector2i) -> Dictionary:
        var result := super(acting_player, tile)
        record("attack_army", not result.is_empty())
        return result

    func attack_neutral(acting_player: int, tile: Vector2i) -> Dictionary:
        var result := super(acting_player, tile)
        record("attack_neutral", not result.is_empty())
        return result

    func attack_settlement(acting_player: int, tile: Vector2i) -> Dictionary:
        var result := super(acting_player, tile)
        record("attack_settlement", not result.is_empty())
        return result

func _initialize() -> void:
    var failed := false
    var outcomes := {}
    for strategy in ["normal", "reverse", "mobilize", "muster", "raid", "pass", "fortify"]:
        # Include the paired Range counterattack from #588 (seed 31).
        for seed_value: int in [1, 7, 23, 31, 101, 4242]:
            var row := _run(seed_value, strategy)
            print(JSON.stringify(row))
            outcomes[row.outcome] = true
            if row.winner == 0 or row.stall or row.capped or not row.invalid.is_empty() or not row.resume:
                failed = true
    if not outcomes.has("STEEL") or not outcomes.has("CROWN"):
        printerr("Expected both victory paths across the matrix")
        failed = true
    quit(1 if failed else 0)

func _run(seed_value: int, strategy: String) -> Dictionary:
    var game := AuditGame.new(2 if strategy == "reverse" else 1, seed_value)
    game.computer_faction = 2
    if strategy in ["normal", "reverse"]:
        game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
    var row := {"seed": seed_value, "strategy": strategy, "turns": 0, "stall": false,
        "resume": false, "max_us": 0, "total_us": 0, "ai_turns": 0, "growth": [], "captures": [0, 0]}
    _sample(game, row)
    while game.campaign_outcome == Game.CampaignOutcome.ONGOING and row.turns < CAP * 2:
        var actor := game.player
        var day := game.day
        var before := game.settlements().map(func(s): return s.owner)
        var replay: Game
        if actor == 2 and day == 3:
            replay = _reload(game)
            if replay == null:
                break
        if game.forge_xs_crown(actor):  # the scripted player says yes at once
            break
        var ok: bool
        if game.is_computer_turn():
            var start := Time.get_ticks_usec()
            ok = AI.play_turn(game)
            var elapsed := Time.get_ticks_usec() - start
            row.total_us += elapsed
            row.max_us = maxi(row.max_us, elapsed)
            row.ai_turns += 1
        elif strategy == "raid":
            ok = _raid(game)
        elif strategy == "muster":
            if day == 1:
                ok = game.start_construction(1, game.factions[1].capital.tile, "Archery Range") and game.end_turn(1)
            else:
                ok = AI._play_turn(game)
        elif strategy == "mobilize":
            if day == 1 and not game.record("transfer", game.transfer_at_capital(1, "spearmen", 10, true)):
                break
            ok = AI._play_turn(game)
        else:
            if strategy == "fortify":
                var gate: Vector2i = game.factions[1].capital.tile
                for troop: String in ["archers", "spearmen"]:
                    var count := game.recruitment_limit(1, gate, troop, false)
                    if count > 0:
                        game.recruit_troops(1, gate, troop, count, false)
                if game.construction_restriction(1, gate, "Archery Range").is_empty():
                    game.start_construction(1, gate, "Archery Range")
            ok = game.end_turn(1)
        row.turns += 1
        if replay != null:
            row.resume = AI.play_turn(replay) and replay.snapshot() == game.snapshot() \
                and _reload(game) != null
        if not ok or (game.campaign_outcome == Game.CampaignOutcome.ONGOING and game.player == actor):
            row.stall = true
            break
        var sites := game.settlements()
        for i in sites.size():
            if before[i] != sites[i].owner and sites[i].owner != 0:
                row.captures[sites[i].owner - 1] += 1
        if row.turns % 10 == 0:
            _sample(game, row)
    _sample(game, row)
    row.capped = game.campaign_outcome == Game.CampaignOutcome.ONGOING
    row.outcome = Game.CampaignOutcome.keys()[game.campaign_outcome]
    row.winner = game.winner
    row.battles = game.battle_count
    row.day = game.day
    row.invalid = game.rejected
    row.commands = game.commands
    return row

func _reload(game: Game) -> Game:
    var path := "user://xs-%d.save" % OS.get_process_id()
    if Save.write(game, false, path) != OK:
        return null
    var loaded := Save.read(path)
    DirAccess.remove_absolute(path)
    if loaded.error != OK or loaded.state.snapshot() != game.snapshot():
        return null
    return loaded.state

func _sample(game: Game, row: Dictionary) -> void:
    var sample := [row.turns]
    for p in [1, 2]:
        var troops := 0
        for army: Dictionary in game.factions[p].armies.values():
            troops += Game.Movement.leadership_used(army.troops)
        sample.append([game.factions[p].gold, troops, game.victory_progress(p).relics])
    row.growth.append(sample)

# Scripted local opening along the fixed eastern road. No reads of rival positions.
func _raid(game: AuditGame) -> bool:
    if game.day == 1 and not game.record("transfer", game.transfer_at_capital(1, "spearmen", 10, true)):
        return false
    var army := game.selected_army(1)
    if army.is_empty() or game.day > 5:
        return AI._play_turn(game)
    AI._recruit_local(game)
    for step in 24:
        if game.campaign_outcome != Game.CampaignOutcome.ONGOING:
            return true
        if game.selected_army(1).is_empty() or game.movement_left(1) == 0:
            break
        var tile: Vector2i = army.tile
        if AI._engage_neighbor(game, tile):
            continue
        var direction := Vector2i.RIGHT if tile.x < 17 or tile.y >= 19 else Vector2i.DOWN
        if game.direction_cost(1, direction) == 0:
            break
        if not game.move_direction(1, direction):
            return false
    AI._develop_kingdom(game)
    return game.end_turn(1)
