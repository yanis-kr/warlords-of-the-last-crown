extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")

static func run(check: Callable) -> void:
    _production_updates(check)
    var game := Game.new()
    var city: Dictionary = game.factions[1].capital
    city.buildings = ["Barracks", "Archery Range", "Stables", "Aerie", "Siege Workshop"]
    for troop: String in Game.Production.RECRUIT_ALL_ORDER:
        city.production[troop] = {"reserve": 2, "days_remaining": 1}
    city.garrison = {}
    city.garrison_origins = {}
    city.garrison_capacity = 100
    game.factions[1].gold = 400
    var before := game.snapshot()
    var proposal := game.preview_recruit_all(1, city.tile, 0)
    check.call(proposal.available and proposal.quantities.heavy_shooters == 1
        and proposal.quantities.archers == 1 and proposal.total_cost == 400,
        "Recruit All proposes highest tiers within gold and capacity")
    check.call(proposal.lines[0].excluded == 1 and proposal.lines[0].exclusions.has("gold"),
        "Recruit All explains a partially affordable troop line")
    check.call(game.snapshot() == before, "Recruit All preview does not mutate state")
    var stale := proposal.duplicate(true)
    game.factions[1].gold = 401
    var stale_before := game.snapshot()
    check.call(not game.recruit_all(1, city.tile, 0, stale).success and game.snapshot() == stale_before,
        "Recruit All rejects a stale preview atomically")
    game.factions[1].gold = 400
    var result := game.recruit_all(1, city.tile, 0, proposal)
    check.call(result.success and city.garrison.heavy_shooters == 1 and city.garrison.archers == 1
        and city.garrison_origins.heavy_shooters[city.civilization] == 1 and game.factions[1].gold == 0,
        "Recruit All commits garrison quantities, cost and origin")
    check.call(not game.preview_recruit_all(1, city.tile, 999).available,
        "Recruit All rejects a remote or unknown army")
    game.factions[1].gold = 1000
    var manual := game.preview_recruit_all(1, city.tile, 0, {"spearmen": 2})
    check.call(manual.available and manual.total_cost == 20 and manual.quantities.spearmen == 2,
        "Recruit All supports manual quantities")
    check.call(not game.preview_recruit_all(1, city.tile, 0, {"spearmen": -1}).available
        and not game.preview_recruit_all(1, city.tile, 0, {"spearmen": 99}).available,
        "Recruit All rejects invalid quantities")
    var visitor_game := Game.new()
    var visitor_city: Dictionary = visitor_game.factions[1].capital
    var visitor_id := visitor_game.visiting_army_id(visitor_city.tile)
    var visitor_before: Dictionary = visitor_game.factions[1].armies[visitor_id].troops.duplicate(true)
    var visitor_quote := visitor_game.preview_recruit_all(1, visitor_city.tile, visitor_id, {"spearmen": 1})
    var visitor_result := visitor_game.recruit_all(1, visitor_city.tile, visitor_id, visitor_quote)
    check.call(visitor_result.success and visitor_game.factions[1].armies[visitor_id].troops.spearmen
        == visitor_before.spearmen + 1, "Recruit All commits to the specified visiting army")
    var blocked := Game.new()
    var blocked_city: Dictionary = blocked.factions[1].capital
    blocked_city.occupied_this_turn = true
    check.call(not blocked.preview_recruit_all(1, blocked_city.tile, 0).available,
        "Recruit All rejects occupied settlements")
    blocked_city.occupied_this_turn = false
    var blocked_quote := blocked.preview_recruit_all(1, blocked_city.tile, 0, {"spearmen": 1})
    blocked.locations[blocked_city.tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    var blocked_before := blocked.snapshot()
    var blocked_result := blocked.recruit_all(1, blocked_city.tile, 0, blocked_quote)
    check.call(not blocked_result.success and blocked_result.reason == "mandatory_decision"
        and blocked.snapshot() == blocked_before, "Recruit All preserves mandatory decisions atomically")
    var empty_quote := game.preview_recruit_all(1, city.tile, 0, {})
    check.call(game.recruit_all(1, city.tile, 0, empty_quote).reason == "empty_allocation",
        "Recruit All rejects a no-op commit")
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
    var quote := game.preview_recruit_all(1, gate, 0)
    check.call(result.captured and not quote.available and quote.reason == "occupation"
        and quote.gold == game.factions[1].gold and quote.gold_remaining == quote.gold
        and quote.capacity == city.garrison_capacity and quote.capacity_used == 0
        and quote.capacity_remaining == city.garrison_capacity and game.snapshot() == before,
        "captured occupied city reports owner treasury and capacity without mutation")
    check.call(game.actions.city_opportunities(game, 1, city).is_empty(),
        "occupation suppresses city recruitment and construction opportunities")
    var visitor_id := game.visiting_army_id(gate)
    var visitor_quote := game.preview_recruit_all(1, gate, visitor_id)
    var visitor: Dictionary = game.factions[1].armies[visitor_id]
    check.call(visitor_quote.reason == "occupation" and visitor_quote.capacity == game.leadership(visitor)
        and visitor_quote.capacity_used == Game.Movement.leadership_used(visitor.troops)
        and not game.recruit_all(1, gate, visitor_id, visitor_quote).success and game.snapshot() == before,
        "occupied visitor capacity is accurate and recruitment cannot mutate state")
    var previous_leadership: int = visitor.heroes[0].leadership
    visitor.heroes[0].leadership = 0
    var overflow := game.preview_recruit_all(1, gate, visitor_id)
    check.call(overflow.reason == "occupation" and overflow.capacity_used > overflow.capacity
        and overflow.capacity_remaining == overflow.capacity - overflow.capacity_used,
        "occupation reports the actual shortfall for an over-capacity visitor")
    visitor.heroes[0].leadership = previous_leadership
    const PATH := "user://occupation-recruit-test.save"
    var written := Save.write(game, false, PATH)
    var loaded := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(written == OK and loaded.error == OK, "captured occupied city survives binary save")
    if loaded.error != OK:
        return
    game = loaded.state
    city = game.settlement_at(gate)
    check.call(game.preview_recruit_all(1, gate, 0).reason == "occupation",
        "occupation restriction survives reload")
    game.end_turn(1)
    game.end_turn(2)
    check.call(game.preview_recruit_all(1, gate, 0).reason == "occupation"
        and city.production.spearmen.days_remaining == 2, "occupation pauses production for the next owner turn")
    game.end_turn(1)
    game.end_turn(2)
    check.call(game.preview_recruit_all(1, gate, 0).available
        and city.production.spearmen.days_remaining == 1, "recruitment resumes with production after occupation")
    var enemy: Vector2i = game.factions[2].capital.tile
    var foreign := Game.new().preview_recruit_all(1, enemy, 0)
    var unknown := Game.new().preview_recruit_all(1, Vector2i(-1, -1), 0)
    foreign.tile = unknown.tile
    check.call(foreign == unknown, "foreign and unknown settlements share generic disclosure")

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
