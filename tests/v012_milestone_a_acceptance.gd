extends RefCounted

## TAD v0.12 Milestone A regression (#522 construction status, #527 movement formatting).

const Construction = preload("res://scripts/core/construction.gd")
const Game = preload("res://scripts/core/game_state.gd")
const ReportProjection = preload("res://scripts/core/report_projection.gd")
const Economy = preload("res://scripts/core/economy.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")

static func run(check: Callable) -> void:
    _construction_status(check)
    _movement_format(check)
    _occupation(check)
    _notices(check)
    _end_turn(check)
    _chest(check)
    _queue_reasons(check)
    _attack_movement(check)
    _kingdom_report(check)
    _site_visits(check)
    _army_artifacts(check)

static func _capital(buildings: Array, pending: Dictionary = {}) -> Dictionary:
    var capital := {"buildings": buildings, "occupation_turns": 0, "occupied_this_turn": false}
    if not pending.is_empty():
        capital.pending_construction = pending
    return capital

static func _construction_status(check: Callable) -> void:
    var idle := _capital(["Barracks"])
    check.call(Construction.status(idle, "Barracks", 1000).id == "built", "v0.12 status: owned building is Built")
    check.call(Construction.status(idle, "Market", 1000).id == "available", "v0.12 status: affordable unlocked building is Available")
    check.call(Construction.status(idle, "Market", 100).id == "need_gold"
        and "250" in Construction.status(idle, "Market", 100).reason, "v0.12 status: unaffordable building is Need gold and says the price")
    check.call(Construction.status(idle, "Stables", 1000).id == "locked"
        and Construction.status(idle, "Stables", 1000).reason == "Requires Archery Range.",
        "v0.12 status: missing prerequisite is Locked with the requirement stated once")
    var market := _capital(["Barracks"], {"building": "Market", "completes_day": 5})
    check.call(Construction.status(market, "Market", 1000).id == "building", "v0.12 status: the active project is Building")
    check.call(Construction.status(market, "Tavern", 1000).id == "busy"
        and Construction.status(market, "Tavern", 1000).label == "Busy",
        "v0.12 status: other available buildings are Busy while the slot is occupied, never Queued")
    check.call(Construction.status(market, "Stables", 1000).id == "locked",
        "v0.12 status: a locked building stays Locked (not Busy) while a project is underway")
    for building: String in Construction.BUILDINGS:
        check.call(Construction.status(market, building, 1000).label != "Queued", "v0.12 status: %s never reads Queued" % building)
    var occupied := _capital(["Barracks"])
    occupied.occupation_turns = 1
    check.call(Construction.status(occupied, "Market", 1000).id == "occupied",
        "v0.12 status: construction is shown as paused during occupation (TAD 18.2)")

static func _movement_format(check: Callable) -> void:
    check.call(MovementFormat.remaining_of_max(3, 40) == "0.75 / 10 MP", "v0.12 movement: 0.75 / 10 MP")
    check.call(MovementFormat.remaining_of_max(6, 32) == "1.5 / 8 MP", "v0.12 movement: 1.5 / 8 MP")
    check.call(MovementFormat.remaining_of_max(28, 48) == "7 / 12 MP", "v0.12 movement: whole points have no decimals")
    check.call(MovementFormat.fraction_points(7, 1) == "1.75", "v0.12 movement: the old '7/4' fraction reads 1.75")
    check.call(MovementFormat.fraction_points(1, 2) == "0.13" or MovementFormat.fraction_points(1, 2) == "0.12",
        "v0.12 movement: a tiny fraction rounds to two decimals")
    check.call(MovementFormat.shortfall("Attack", 4, 3) == "Attack requires 1 MP. You have 0.75 MP remaining.",
        "v0.12 movement: refusal states required and remaining MP")

static func _occupation(check: Callable) -> void:
    # TAD 18.2 worked example: captured on Day 3, nothing on Day 4, normal on Day 5.
    var city := {"buildings": ["Market"], "occupation_turns": 1, "occupied_this_turn": false,
        "production": {}, "civilization": "Human"}
    var normal: int = Economy.normal_income(city)
    check.call(normal > 0 and Economy.settlement_income(city) == 0, "v0.12 occupation: income is 0 while normal income stays known")
    check.call(Economy.resume_day(city, 3) == 5, "v0.12 occupation: captured on Day 3 resumes on Day 5")
    var lines := SettlementSummary.development(city, 3)
    check.call(lines[0] == "Under occupation" and lines[1] == "Normal income · +%d gold/day" % normal
        and lines[2] == "Current income · 0" and lines[3] == "Income and production resume · Day 5",
        "v0.12 occupation: summary shows normal income, current income and resume day")
    Economy.begin_turn(city)
    check.call(Economy.settlement_income(city) == 0 and Economy.resume_day(city, 4) == 5,
        "v0.12 occupation: Day 4 is still occupied and still resumes on Day 5")
    Economy.begin_turn(city)
    check.call(Economy.settlement_income(city) == normal and Economy.resume_day(city, 5) == 0,
        "v0.12 occupation: income resumes on Day 5 automatically")
    check.call(SettlementSummary.development(city, 5)[0] == "Income · %d gold/day" % normal,
        "v0.12 occupation: no occupation text once income resumes")

static func _notices(check: Callable) -> void:
    var g := Game.new()
    var city: Dictionary = g.factions[1].capital
    city.turn_updates = {"building": "Market"}
    check.call("Market completed" in g.settlement_notices(city), "v0.12 marker: a completed building raises a notice")
    g.acknowledge_settlement_notices(city.tile)
    check.call(not ("Market completed" in g.settlement_notices(city)), "v0.12 marker: opening the settlement clears the completed notice")
    var restored := Game.new()
    check.call(restored.restore_snapshot(g.snapshot(), false), "v0.12 marker: snapshot restores")
    check.call(not ("Market completed" in restored.settlement_notices(restored.factions[1].capital)),
        "v0.12 marker: acknowledgement survives save and resume")
    city.garrison = {}
    g.factions[1].armies.clear()
    check.call("Undefended" in g.settlement_notices(city), "v0.12 marker: Undefended persists after acknowledgement")

static func _end_turn(check: Callable) -> void:
    var g := Game.new()
    var q := g.actions
    var city: Dictionary = g.factions[1].capital
    # Move the army out of the way of the check: exhaust every hero so only the city matters.
    for army: Dictionary in g.factions[1].armies.values():
        army.movement_spent = Vector2i(1, 1)
    g.factions[1].gold = 1000
    var open := q.request_end(g, 1)
    check.call(open.warning and city.tile in open.blocking and not open.reasons[city.tile].is_empty()
        and "No construction underway" in open.reasons[city.tile][0],
        "v0.12 end turn: an idle construction slot with an affordable building is a justified warning with its reason")
    city.pending_construction = {"building": "Market", "completes_day": g.day + 2}
    var covered := q.status(g, 1)
    check.call(city.tile not in covered.blocking, "v0.12 end turn: a project already underway is not an unfinished action")
    var ended := q.request_end(g, 1)
    check.call(not ended.warning and ended.ended, "v0.12 end turn: ends without a warning when only optional recruiting advice remains")

static func _chest(check: Callable) -> void:
    var g := Game.new()
    var tile: Vector2i = g.selected_army(1).tile
    var guard := Vector2i(0, 0)
    g.locations[guard] = {"name": "Rival Camp", "guardians": {"spearmen": 5}}
    g.locations[tile] = {"name": "Small Treasure Chest", "chest": {"gold": 100, "experience": 10}, "protected_by": [guard]}
    var locked := g.chest_status(1)
    check.call(locked.present and not locked.available and locked.reason.begins_with("Guarded by")
        and g.chest_rewards(1).is_empty() and not g.claim_chest(1, Game.ChestReward.GOLD),
        "v0.12 chest: a guarded chest explains the guards and refuses the reward")
    var gold: int = g.factions[1].gold
    g.locations[guard].erase("guardians")
    var open := g.chest_status(1)
    check.call(open.present and open.available, "v0.12 chest: defeating the guard opens the chest")
    check.call(g.claim_chest(1, Game.ChestReward.GOLD) and g.factions[1].gold == gold + 100, "v0.12 chest: claiming grants the gold")
    check.call(not g.claim_chest(1, Game.ChestReward.GOLD) and g.factions[1].gold == gold + 100
        and not g.chest_status(1).present, "v0.12 chest: no duplicate reward and the chest is spent")

## The End Turn explanation names the real reason an army is listed, not always "can still move".
static func _queue_reasons(check: Callable) -> void:
    var g := Game.new()
    var army: Dictionary = g.selected_army(1)
    var army_id: int = g.factions[1].armies.keys()[0]
    var tile: Vector2i = army.tile
    g.locations[tile] = {"name": "Small Treasure Chest", "chest": {"gold": 100, "experience": 10}}
    var chest := g.actions.status(g, 1)
    check.call(chest.blocked == "reward" and "chest" in str(chest.reasons[army_id][0]).to_lower() and "move" not in str(chest.reasons[army_id][0]).to_lower(),
        "v0.12 end turn: a pending chest decision is explained as a chest, not as movement")
    g.locations[tile] = {"name": "Library", "improvement": {"kind": "library"}}
    army.heroes[0].erase("visited_improvements")
    var visit: Dictionary = g.actions.status(g, 1)
    check.call(not visit.reasons.is_empty() and "visited" in str(visit.reasons[army_id][0]),
        "v0.12 end turn: an unvisited improvement is explained as a visit")
    g.locations.erase(tile)
    var moving := g.actions.status(g, 1)
    check.call(str(moving.reasons.get(army_id, [""])[0]).begins_with("Can still move"),
        "v0.12 end turn: an army that can only move is explained by its remaining movement")

static func _attack_movement(check: Callable) -> void:
    var g := Game.new()
    var army := g.selected_army(1)
    var target: Vector2i = army.tile + Vector2i(1, 0)
    var full := g.attack_movement(1, target)
    check.call(full.required_units > 0 and full.remaining_units >= full.required_units and full.enough and full.reason.is_empty(),
        "v0.12 attack movement: a fresh army can afford the adjacent step")
    army.movement_spent = Vector2i(1, 1)
    var spent := g.attack_movement(1, target)
    check.call(not spent.enough and spent.reason.begins_with("Attack requires ") and " MP remaining." in spent.reason,
        "v0.12 attack movement: an exhausted army gets an explicit requirement-versus-remaining reason")
    var before := g.snapshot()
    g.attack_movement(1, target)
    check.call(g.snapshot() == before, "v0.12 attack movement: the query never changes state")

static func _kingdom_report(check: Callable) -> void:
    var g := Game.new()
    for turn in 4:
        g.end_turn(g.player)
    var receipt: Dictionary = g.daily_report(g.player, false)
    check.call(not receipt.is_empty() and receipt.has("previous_treasury") and receipt.has("income"),
        "v0.12 report: the start-of-turn receipt carries previous treasury and income by settlement")
    var income_total := 0
    for tile: Vector2i in receipt.income:
        income_total += receipt.income[tile]
    check.call(receipt.previous_treasury + income_total + receipt.other_income - receipt.expenses == receipt.treasury
        and receipt.gold_received == receipt.treasury - receipt.previous_treasury,
        "v0.12 report: previous treasury + income - expenses reconciles with the new treasury")
    check.call(ReportProjection.valid_daily(receipt, g.player, g.day), "v0.12 report: the extended receipt validates")
    var legacy := {"turn": receipt.turn, "gold_received": receipt.gold_received, "treasury": receipt.treasury,
        "settlements": {}, "movement_restored": {}}
    check.call(ReportProjection.valid_daily(legacy, g.player, g.day), "v0.12 report: a pre-v0.12 receipt still validates")
    var restored := Game.new()
    var saved_history: Array = g.report_history(g.player, false)
    var restored_history: Array = restored.report_history(g.player, false) if restored.restore_snapshot(g.snapshot(), false) else []
    check.call(not saved_history.is_empty() and restored_history == saved_history
        and restored_history.back().kind == "daily" and restored_history.back().payload == receipt,
        "v0.12 report: the receipt survives save and resume through the report history")
    # Capture/occupation rows: an occupied capital reports its normal income and resume day.
    var city: Dictionary = g.factions[g.player].capital
    check.call(not receipt.occupation.has(city.tile), "v0.12 report: an unoccupied city has no occupation row")

static func _site_visits(check: Callable) -> void:
    var g := Game.new()
    var army: Dictionary = g.selected_army(g.player)
    if army.is_empty():
        g.actions.select(g, g.player, g.factions[g.player].armies.keys()[0], "")
        army = g.selected_army(g.player)
    var tile: Vector2i = army.tile
    g.locations[tile] = {"name": "Library", "guarded": false,
        "improvement": {"attribute": "experience", "bonus": 200, "description": "+200 XP"}}
    check.call(not g.improvement_visit(g.player).get("heroes", []).is_empty() and g.site_feedback(g.player).is_empty(),
        "v0.12 sites: an unused Library offers a visit and needs no explanation")
    for hero: Dictionary in army.heroes:
        g.visit_improvement(g.player, hero.id)
    check.call(g.site_feedback(g.player).contains("already visited"),
        "v0.12 sites: a used Library says why nothing happens")
    g.locations[tile] = {"name": "Mercenary Camp", "guarded": false,
        "production": {"spearmen": {"reserve": 4, "days_remaining": 3}}}
    check.call(not g.neutral_recruitment_site(g.player).is_empty(),
        "v0.12 sites: a cleared Mercenary Camp offers recruitment (the UI now opens it on arrival)")
    g.locations[tile].guarded = true
    check.call(g.neutral_recruitment_site(g.player).is_empty(), "v0.12 sites: a guarded camp stays closed")

static func _army_artifacts(check: Callable) -> void:
    var personal := ["attack", "defense"]
    var offenders := []
    for id: String in Game.Artifacts.ITEMS:
        for key: String in Game.Artifacts.ITEMS[id].bonuses:
            if key in personal:
                offenders.append(id)
    check.call(offenders.is_empty(), "v0.12 artifacts: no artifact grants personal hero attack or defense")
    check.call(Game.Artifacts.ITEMS["steel_blade"].bonuses.has("attack_bonus")
        and Game.Artifacts.ITEMS[Game.Artifacts.ARMOR].bonuses.has("defense_bonus")
        and Game.Artifacts.ITEMS[Game.Artifacts.IRON_HELM].bonuses.has("defense_bonus"),
        "v0.12 artifacts: the former personal-bonus items now give army (troop) bonuses")
