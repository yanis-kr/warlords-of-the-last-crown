extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")

static func run(check: Callable) -> void:
    _production_updates(check)
    _occupation_capture(check)

static func _occupation_capture(check: Callable) -> void:
    var game := Game.new()
    var city: Dictionary = game.factions[2].capital
    city.garrison.clear()
    city.production.spearmen.days_remaining = 2
    game.selected_army(1).tile = city.tile + Vector2i.LEFT
    game.selected_army(2).tile = city.tile + Vector2i(-2, 0)
    game._update_scouting(1)
    var result := game.attack_settlement(1, city.tile)
    var gate: Vector2i = city.tile
    var before := game.snapshot()
    var visitor_id := game.visiting_army_id(gate)
    var visitor: Dictionary = game.factions[1].armies[visitor_id]
    var quote := game.preview_recruit_split(1, gate, visitor_id)
    check.call(result.captured and not quote.available and quote.reason == "occupation"
        and quote.gold == game.factions[1].gold and quote.gold_remaining == quote.gold
        and quote.garrison.capacity == city.garrison_capacity and quote.garrison.capacity_used == 0
        and quote.hero.capacity == game.leadership(visitor)
        and quote.hero.capacity_used == Game.Movement.leadership_used(visitor.troops),
        "a captured city still occupied reports the treasury and the room on both sides")
    check.call(not game.recruit_split(1, gate, visitor_id, quote).success and game.snapshot() == before,
        "an occupied city sells nothing and nothing changes")
    check.call(game.actions.city_opportunities(game, 1, city).is_empty(),
        "occupation suppresses city recruitment and construction opportunities")
    const PATH := "user://occupation-recruit-test.save"
    var written := Save.write(game, false, PATH)
    var loaded := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(written == OK and loaded.error == OK, "captured occupied city survives binary save")
    if loaded.error != OK:
        return
    game = loaded.state
    city = game.settlement_at(gate)
    check.call(game.preview_recruit_split(1, gate, 0).reason == "occupation",
        "occupation restriction survives reload")
    game.end_turn(1)
    game.end_turn(2)
    check.call(game.preview_recruit_split(1, gate, 0).reason == "occupation"
        and city.production.spearmen.days_remaining == 2, "occupation pauses production for the next owner turn")
    game.end_turn(1)
    game.end_turn(2)
    check.call(game.preview_recruit_split(1, gate, 0).available
        and city.production.spearmen.days_remaining == 1, "recruitment resumes with production after occupation")

static func _production_updates(check: Callable) -> void:
    for prior_reserve: int in [16, 31, 32]:
        var game := Game.new(1, 1, Game.SMALL)
        game.day = 5
        var city: Dictionary = game.factions[1].capital
        var enemy_city: Dictionary = game.factions[2].capital
        city.production.spearmen = {"reserve": prior_reserve, "days_remaining": 1}
        city.pending_construction = {"building": "Archery Range", "completes_day": 6}
        var hamlet: Dictionary = game.hamlets.values().front()
        hamlet.owner = 1
        if "Barracks" not in hamlet.buildings:
            hamlet.buildings.append("Barracks")
        hamlet.production.spearmen = {"reserve": 30, "days_remaining": 1}
        var army := game.selected_army(1)
        army.movement_spent = Vector2i(1, 4)
        var restored_units := Game.Movement.army_allowance(army) - Game.Movement.army_remaining(army)
        var army_id := game.army_id_at(1, army.tile)
        var incoming_scope := Vector2i(2, 5)
        var garrison: Dictionary = city.garrison.duplicate()
        check.call(game.end_turn(1) and game.end_turn(2) and game.day == 6,
            "new-day production fixture crosses the weekly boundary")
        var scope := game.turn_scope()
        check.call(game.daily_report(1, true).is_empty() and game.daily_report(2, false).is_empty(),
            "daily report is hidden behind handoff and from the previous faction")
        var receipt := game.daily_report(1, false)
        var treasury: int = game.factions[1].gold
        check.call(receipt.turn == scope and receipt.gold_received == game.daily_income(1)
            and receipt.treasury == treasury and receipt.movement_restored == {army_id: restored_units},
            "daily receipt records actual income and exact restored movement")
        var updates: Dictionary = game.actions.city_opportunity_state(game, 1, city).updates
        var expected := {"archers": 8}
        if prior_reserve < 32:
            expected.spearmen = 32 - prior_reserve
        check.call(updates.get("produced", {}) == expected
            and updates.restocked == PackedStringArray(["spearmen", "archers"] if prior_reserve < 32 else ["archers"])
            and updates.building == "Archery Range" and city.garrison == garrison,
            "new-day updates record exact capped and first-batch reserve increases without recruiting")
        check.call(game.actions.city_opportunity_state(game, 2, city) == {"available": false}
            and game.actions.city_opportunity_state(game, 1, enemy_city) == {"available": false},
            "new-day production is available only to the active settlement owner")

        const PATH := "user://production-updates-test.save"
        var saved := Save.write(game, true, PATH)
        var read := Save.read(PATH)
        DirAccess.remove_absolute(PATH)
        check.call(saved == OK and read.error == OK and read.awaiting_handoff
            and read.state.factions[1].capital.turn_updates.produced == expected,
            "exact production survives a save made before handoff acknowledgment")
        check.call(receipt.settlements[city.tile].produced == expected
            and receipt.settlements[city.tile].building == "Archery Range"
            and receipt.settlements[hamlet.tile].produced == {"spearmen": 2},
            "daily receipt captures exact production and construction")
        if read.error == OK:
            check.call(read.state.daily_report(1, true).is_empty() and read.state.daily_report(1, false) == receipt,
                "saved handoff preserves the actual receipt behind the privacy curtain")
        var stale := game.actions.request_end_for_turn(game, incoming_scope, true)
        check.call(stale.blocked == "stale_turn" and game.daily_report(1, false) == receipt,
            "a repeated scoped end turn cannot overwrite the incoming receipt")
        receipt.settlements.clear()
        check.call(not game.daily_report(1, false).settlements.is_empty(),
            "reader mutation cannot change the daily receipt")
        var legacy := game.snapshot()
        legacy.factions[1].capital.turn_updates.erase("produced")
        check.call(game.restore_snapshot(legacy)
            and not game.factions[1].capital.turn_updates.has("produced"),
            "older snapshots without the additive production receipt still load")
