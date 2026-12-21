extends RefCounted

## TAD v0.12 Milestone A regression (#522 construction status, #527 movement formatting).

const Construction = preload("res://scripts/core/construction.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")

static func run(check: Callable) -> void:
    _construction_status(check)
    _movement_format(check)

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
        and "400" in Construction.status(idle, "Market", 100).reason, "v0.12 status: unaffordable building is Need gold and says the price")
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
