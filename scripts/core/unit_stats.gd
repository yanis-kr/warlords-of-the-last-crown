extends RefCounted

## Read-only view model behind the unit statistics panel (TAD v0.12 4.3, #531).
## Movement stays one fraction per army (TAD 6.3): every stack travels at the slowest stack's allowance,
## so this reports the stack's own base pace next to the army's effective pace and names the limiting stack.

const Battle = preload("res://scripts/core/battle.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")

static func describe(army: Dictionary, troop: String) -> Dictionary:
    var troops: Dictionary = army.get("troops", {})
    if not troops.has(troop) or not Battle.TROOPS.has(troop):
        return {}
    var stats: Dictionary = Battle.TROOPS[troop]
    var movement: Dictionary = Movement.TROOPS.get(troop, {})
    var base_units: int = int(movement.get("points", 0)) * Movement.UNITS_PER_POINT
    var army_units: int = Movement.army_allowance(army)
    var remaining_units: int = Movement.army_remaining(army)
    var limiting := limiting_stacks(troops)
    return {"troop": troop, "quantity": int(troops[troop]), "attack": int(stats.attack), "defense": int(stats.defense),
        "hp": int(stats.hp), "flies": bool(movement.get("flies", false)),
        "leadership_each": int(movement.get("leadership", 0)),
        "leadership_total": int(movement.get("leadership", 0)) * int(troops[troop]),
        "base_units": base_units, "army_units": army_units, "remaining_units": remaining_units,
        "base_text": MovementFormat.from_units(base_units) + " MP",
        "movement_text": MovementFormat.remaining_of_max(remaining_units, army_units),
        "limiting": limiting, "is_limiting": troop in limiting and troops.size() > 1,
        "explanation": _explain(troop, base_units, army_units, limiting, troops.size() > 1, army)}

## The text of the unit card, shared by Hero Details and the map ribbon so both always agree (#551). Garrisoned troops
## belong to no army, so only their own pace applies.
static func summary_lines(army: Dictionary, troop: String, troop_name: String, garrisoned := false) -> PackedStringArray:
    var stats := describe(army, troop)
    var lines := PackedStringArray()
    if stats.is_empty():
        return lines
    lines.append("%s x%d" % [troop_name, stats.quantity])
    lines.append("ATK %d  DEF %d  HP %d  ·  %s" % [stats.attack, stats.defense, stats.hp, "Flies" if stats.flies else "Walks"])
    lines.append("Own pace %s" % stats.base_text if garrisoned
        else "Own pace %s  ·  Army %s" % [stats.base_text, stats.movement_text])
    lines.append("Leadership %d (%d each)" % [stats.leadership_total, stats.leadership_each])
    lines.append("In the garrison: moves only with a hero's army." if garrisoned else str(stats.explanation))
    return lines

## Stacks whose pace sets the whole army's pace (all share the minimum).
static func limiting_stacks(troops: Dictionary) -> Array[String]:
    var slowest := 0
    for troop: String in troops:
        if int(troops[troop]) > 0:
            var points: int = int(Movement.TROOPS[troop].points)
            slowest = points if slowest == 0 else mini(slowest, points)
    var result: Array[String] = []
    for troop: String in troops:
        if int(troops[troop]) > 0 and int(Movement.TROOPS[troop].points) == slowest:
            result.append(troop)
    result.sort()
    return result

static func _explain(troop: String, base_units: int, army_units: int, limiting: Array[String], mixed: bool, army: Dictionary) -> String:
    var bonus := army_units - Movement.allowance(army.get("troops", {}))
    var text := ""
    if not mixed:
        text = "Moves at its own pace."
    elif troop in limiting:
        text = "Slowest stack: the whole army moves at %s." % MovementFormat.from_units(Movement.allowance(army.troops))
    else:
        text = "Could move %s alone, but the army is held to %s by %s." % [
            MovementFormat.from_units(base_units), MovementFormat.from_units(Movement.allowance(army.troops)),
            ", ".join(PackedStringArray(limiting.map(func(id: String) -> String: return SettlementSummary.troop_name(id, "")))) ]
    if bonus > 0:
        text += " A hero bonus adds %s." % MovementFormat.from_units(bonus)
    return text
