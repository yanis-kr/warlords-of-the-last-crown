extends RefCounted

const Production = preload("res://scripts/core/production.gd")
const Economy = preload("res://scripts/core/economy.gd")

const BUILDINGS := {
    "Barracks": {"cost": 150, "days": 1, "requires": []},
    "Archery Range": {"cost": 200, "days": 1, "requires": ["Barracks"]},
    "Stables": {"cost": 350, "days": 2, "requires": ["Archery Range"]},
    "Aerie": {"cost": 650, "days": 4, "requires": ["Stables"]},
    "Siege Workshop": {"cost": 900, "days": 4, "requires": ["Stables", "Town Hall"]},
    "Tavern": {"cost": 400, "days": 2, "requires": []},
    "Market": {"cost": 250, "days": 2, "requires": []},
    "Town Hall": {"cost": 450, "days": 3, "requires": []},
    "City Hall": {"cost": 600, "days": 3, "requires": ["Town Hall"]},
    "City Walls": {"cost": 450, "days": 2, "requires": []},
}

## What each hero learns on the first visit to a Town Hall of their own kingdom, and again to a City Hall (#933, #966).
const HALL_XP := 100

static func restriction(capital: Dictionary, building: String, gold: int) -> String:
    if not BUILDINGS.has(building):
        return "Building unavailable."
    if Economy.is_occupied(capital):
        return "Construction paused during occupation."
    if _has_building(capital.buildings, building):
        return "Already built."
    if capital.has("pending_construction"):
        return "Construction already underway."
    var plan: Dictionary = BUILDINGS[building]
    for requirement: String in plan.requires:
        if not _has_building(capital.buildings, requirement):
            return "Requires %s." % requirement
    if gold < plan.cost:
        return "Insufficient gold."
    return ""

## Presentation-neutral status for one building (TAD 32.1). One construction slot
## exists per settlement and there is no queue, so "queued" is never a status.
## Priority: built, building, locked, busy, need_gold, available (occupied overrides all but built/building).
const STATUS_LABELS := {
    "built": "Built", "available": "Available", "building": "Building",
    "need_gold": "Need gold", "locked": "Locked", "busy": "Busy", "occupied": "Paused",
}

static func status(capital: Dictionary, building: String, gold: int) -> Dictionary:
    var id := "available"
    var reason := ""
    var pending: Dictionary = capital.get("pending_construction", {})
    if not BUILDINGS.has(building):
        return {"id": "locked", "label": STATUS_LABELS.locked, "reason": "Building unavailable."}
    var plan: Dictionary = BUILDINGS[building]
    var missing: Array = []
    for requirement: String in plan.requires:
        if not _has_building(capital.buildings, requirement):
            missing.append(requirement)
    if _has_building(capital.buildings, building):
        id = "built"
    elif not pending.is_empty() and pending.get("building", "") == building:
        id = "building"
    elif not missing.is_empty():
        id = "locked"
        reason = "Requires %s." % ", ".join(missing)
    elif Economy.is_occupied(capital):
        id = "occupied"
        reason = "Construction paused during occupation."
    elif not pending.is_empty():
        id = "busy"
        reason = "%s is already under construction." % pending.get("building", "A project")
    elif gold < plan.cost:
        id = "need_gold"
        reason = "Needs %d gold, you have %d." % [plan.cost, gold]
    return {"id": id, "label": STATUS_LABELS[id], "reason": reason, "missing": missing}

static func complete_due(capital: Dictionary, day: int) -> String:
    var pending: Dictionary = capital.get("pending_construction", {})
    if pending.is_empty() or pending.completes_day > day or Economy.is_occupied(capital):
        return ""
    var building: String = pending.building
    capital.erase("pending_construction")
    if building == "City Hall":
        capital.buildings.erase("Town Hall")
    capital.buildings.append(building)
    capital.garrison_capacity = _garrison_capacity(capital.buildings) + capital.get("capacity_bonus", 0)
    for troop: String in Production.LINES:
        if Production.LINES[troop].building == building:
            capital.production[troop] = {"reserve": Production.LINES[troop].batch, "days_remaining": Production.CYCLE_DAYS}
            var completion_days: Dictionary = capital.get_or_add("military_completion_days", {})
            completion_days[building] = day
            return troop
    return ""

static func _has_building(buildings: Array, building: String) -> bool:
    return building in buildings or (building == "Town Hall" and "City Hall" in buildings)

static func classification(buildings: Array) -> String:
    if "City Hall" in buildings:
        return "City"
    if "Town Hall" in buildings:
        return "Town"
    return "Hamlet"

static func _garrison_capacity(buildings: Array) -> int:
    var capacity := 20
    if "Tavern" in buildings:
        capacity += 10
    if "City Hall" in buildings:
        capacity += 30
    elif "Town Hall" in buildings:
        capacity += 10
    if "City Walls" in buildings:
        capacity += 20
    return mini(capacity, 80)
