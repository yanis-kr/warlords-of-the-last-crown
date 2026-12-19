extends RefCounted

const Scenario = preload("res://scripts/core/guided_scenario.gd")
const Game = Scenario.Game

var game: Game
var index := 0
var running := false
var finished := false
var _generation := 0
var _checkpoint := {}
var _report := {}
var _route := {}
var _offer := false
var _output := {}

func _init() -> void:
    restart()

func restart() -> void:
    game = Scenario.create()
    _generation += 1
    index = 0
    running = false
    finished = false
    _checkpoint = {}
    _route = {}
    _report = {}
    _output = {}
    _offer = false

## Replays the already-completed steps without any presentation so a lesson can resume.
func resume_to(step_index: int) -> bool:
    while index < step_index and not finished:
        var token := begin()
        if token.is_empty() or not execute(token).get("ok", false):
            return false
    return index == step_index

func exit_lesson() -> void:
    running = false
    finished = true
    _generation += 1
    game = null

func current() -> Dictionary:
    if finished or game == null:
        return {}
    var row: Array = Scenario.STEPS[index]
    var step := {"chapter": row[0], "id": row[1], "command": row[2], "camera": row[3],
        "highlight": row[4], "pointer": {"control": row[4], "tile": row[3]},
        "explanation": row[5], "expected": row[6], "number": index + 1,
        "total": Scenario.STEPS.size(), "generation": _generation}
    if step.id == "level":
        step.choice = game.selected_army(1).heroes.front().level_options.front()
    return step

# Reserve before animating the pointer. Execute at the actual activation event.
func begin() -> Dictionary:
    if running or finished or game == null:
        return {}
    running = true
    return current()

func execute(token: Dictionary) -> Dictionary:
    if not running or token != current():
        return {}
    var snapshot := game.snapshot()
    _output = {}
    if not _perform(token.id, token.camera):
        game.restore_snapshot(snapshot)
        running = false
        return {"id": token.id, "ok": false, "expected": token.expected}
    index += 1
    finished = index == Scenario.STEPS.size()
    running = false
    return {"id": token.id, "ok": true, "result": _output.duplicate(true), "finished": finished}

func _next_day() -> bool:
    var today := game.day
    return game.actions.request_end(game, 1, true).ended and game.player == 2 \
        and game.end_turn(2) and game.player == 1 and game.day == today + 1

func _travel(tile: Vector2i) -> bool:
    var order := game.commit_route(1, tile)
    _output = order
    return order.status == "arrived" and game.selected_army(1).tile == tile

func _perform(id: String, tile: Vector2i) -> bool:
    var capital: Dictionary = game.factions[1].capital
    var army := game.selected_army(1)
    var hero: Dictionary = army.heroes.front()
    var gold: int = game.factions[1].gold
    var queue := game.actions
    match id:
        "kingdom":
            return capital.owner == 1 and gold == 650 and game.player == 1 and army.tile == tile
        "hero":
            return queue.select(game, 1, 1) and game.visiting_army_id(tile) == 1
        "range":
            _output = game.movement_range(1)
            return _output.safe.has(Scenario.CHEST)
        "pan", "zoom":
            _output = {"target": tile, "gesture": current().command}
            return game.tile_visibility(1, tile) == Game.Visibility.VISIBLE
        "preview":
            _route = game.preview_route(1, tile)
            _output = _route
            return not _route.is_empty() and _route.encounters.is_empty() and army.movement_spent.x == 0
        "move":
            return game.commit_route(1, tile, _route).status == "arrived" and not game.chest_rewards(1).is_empty()
        "gold":
            return game.claim_chest(1, Game.ChestReward.GOLD) and game.factions[1].gold == gold + 150
        "scout":
            _route = game.preview_route(1, Scenario.CONTACT)
            _output = game.movement_range(1)
            return game.tile_visibility(1, tile) == Game.Visibility.VISIBLE and _route.get("encounters") == [tile]
        "forecast":
            _output = game.attack_prediction(1, tile, 38)
            return _output.get("estimate", false) and game.battle_count == 0
        "battle":
            _output = game.commit_route(1, tile, _route)
            if _output.status != "intercepted" or _output.reports.size() != 1:
                return false
            _report = _output.reports.front()
            return _report.outcome == Game.Battle.Outcome.ATTACKER_WINS and not game.locations.has(Scenario.BAND)
        "losses":
            _output = _report
            return _report.initial[1].troops.spearmen == 4 and _report.defender.troops.is_empty() \
                and _report.rewards.experience == 40 and not hero.level_options.is_empty()
        "level":
            return game.level_up_hero(1, hero.id, 15, current().choice) and hero.level == 15
        "gate":
            return _travel(tile) and game.visiting_army_id(tile) == 1
        "build":
            return game.start_construction(1, tile, "Archery Range") and game.factions[1].gold == gold - 200
        "complete":
            return _next_day() and capital.buildings.has("Archery Range") and capital.production.archers.reserve == 8
        "hire":
            return game.recruit_troops(1, tile, "archers", 4, false) and capital.garrison.archers == 4
        "transfer":
            return game.transfer_at_capital(1, "archers", 4, true) and army.troops.archers == 4 \
                and Game.Movement.leadership_used(army.troops) <= game.leadership(army)
        "next_hero":
            return queue.select(game, 1, 1) and queue.navigate(game, 1, id).focus == game.army_id_at(1, tile)
        "wait", "done":
            return queue.navigate(game, 1, id).focus == 1
        "next_city":
            return queue.navigate(game, 1, id).focus == tile
        "warning":
            _output = queue.request_end(game, 1)
            return _output.warning and not _output.ended and game.player == 1
        "confirm_end":
            return _next_day() and game.day == 3
        "find_sword", "find_ring":
            return _travel(tile) and game.available_artifact(1) == (Game.Artifacts.SWORD if id == "find_sword" else Game.Artifacts.RING)
        "equip":
            return game.collect_artifact(1, hero.id) and hero.equipment.weapon == Game.Artifacts.SWORD
        "obelisk", "fragment_2", "fragment_3", "fragment_4":
            return _travel(tile) and game.has_fragment(1, tile) and game.fragment_count(1) == Scenario.OBELISKS.find(tile) + 1
        "fork":
            if not _next_day():
                return false
            _checkpoint = game.snapshot()
            return true
        "road":
            return _travel(tile) and game.tile_visibility(1, Scenario.RIVAL) == Game.Visibility.VISIBLE
        "approach":
            return _travel(tile) and game.can_attack_settlement(1, Scenario.RIVAL)
        "steel":
            _output = game.attack_settlement(1, tile)
            return _output.get("captured", false) and game.winner == 1 and game.campaign_outcome == Game.CampaignOutcome.STEEL
        "return":
            return game.restore_snapshot(_checkpoint) and game.snapshot() == _checkpoint
        "ring":
            return game.collect_artifact(1, hero.id) and game.carried_crown_relics(hero).size() == 2
        "burial":
            return game.revealed_burial_tile(1) == tile and _travel(tile)
        "rest":
            return _next_day() and game.can_excavate(1)
        "dig":
            return game.start_excavation(1, hero.id) and game.movement_left(1) == 0
        "assembly":
            return _next_day() and game.carried_crown_relics(hero).size() == 3 \
                and game.campaign_outcome == Game.CampaignOutcome.ONGOING and game.known_forge_tile(1) == tile
        "offer":
            _offer = game.can_forge_crown(1, hero.id, Game.Artifacts.SWORD)
            return _offer
        "crown":
            return _offer and game.forge_crown(1, hero.id, Game.Artifacts.SWORD) and game.winner == 1 \
                and game.campaign_outcome == Game.CampaignOutcome.CROWN
    return false
