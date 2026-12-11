extends RefCounted

const UNKNOWN := "Unknown"
const NEUTRAL := "Neutral"
const ORIGINS := ["Human", "Orc", NEUTRAL, UNKNOWN]

static func from_counts(counts: Dictionary, origin: String) -> Dictionary:
    var roster := {}
    for troop: String in counts:
        if counts[troop] > 0:
            roster[troop] = {origin: counts[troop]}
    return roster

static func from_pool(counts: Dictionary, origins: Dictionary) -> Dictionary:
    # Old saves have counts but no source data. Do not infer a troop's
    # civilization from the current owner of its army or garrison.
    var roster := {}
    for troop: String in counts:
        var remaining: int = counts[troop]
        for origin: String in ORIGINS:
            var supplied: int = origins.get(troop, {}).get(origin, 0)
            var count := mini(remaining, supplied)
            add(roster, troop, origin, count)
            remaining -= count
        add(roster, troop, UNKNOWN, remaining)
    return roster

static func add(roster: Dictionary, troop: String, origin: String, quantity: int) -> void:
    if quantity > 0:
        var cohort: Dictionary = roster.get_or_add(troop, {})
        cohort[origin] = cohort.get(origin, 0) + quantity

static func combine(first: Dictionary, second: Dictionary) -> Dictionary:
    var total := first.duplicate(true)
    for troop: String in second:
        for origin: String in second[troop]:
            add(total, troop, origin, second[troop][origin])
    return total

static func remove(roster: Dictionary, removed: Dictionary) -> void:
    for troop: String in removed:
        var cohort: Dictionary = roster[troop]
        for origin: String in removed[troop]:
            cohort[origin] -= removed[troop][origin]
            if cohort[origin] == 0:
                cohort.erase(origin)
        if cohort.is_empty():
            roster.erase(troop)

static func select_counts(roster: Dictionary, counts: Dictionary) -> Dictionary:
    var selected := {}
    for troop: String in counts:
        var cohort := apportion(roster.get(troop, {}), counts[troop])
        if not cohort.is_empty():
            selected[troop] = cohort
    return selected

static func apportion(cohort: Dictionary, quantity: int) -> Dictionary:
    var total := 0
    for count: int in cohort.values():
        total += count
    if total == 0 or quantity == 0:
        return {}
    var selected := {}
    var remainders: Array[Dictionary] = []
    var left := mini(quantity, total)
    for origin: String in ORIGINS:
        var available: int = cohort.get(origin, 0)
        if available == 0:
            continue
        var share := available * mini(quantity, total)
        @warning_ignore("integer_division")
        var whole := share / total
        if whole > 0:
            selected[origin] = whole
        left -= whole
        remainders.append({"origin": origin, "remainder": share % total, "order": remainders.size()})
    remainders.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return a.order < b.order if a.remainder == b.remainder else a.remainder > b.remainder)
    for index in range(left):
        var origin: String = remainders[index].origin
        selected[origin] = selected.get(origin, 0) + 1
    return selected

static func stationed_survivors(survivors: Dictionary, garrison: Dictionary,
        visiting: Dictionary, desired: int) -> Dictionary:
    var stationed := {}
    var flexible := {}
    var minimum := 0
    var maximum := 0
    for origin: String in ORIGINS:
        var alive: int = survivors.get(origin, 0)
        var lower := maxi(0, alive - visiting.get(origin, 0))
        var upper := mini(alive, garrison.get(origin, 0))
        if lower > 0:
            stationed[origin] = lower
        if upper > lower:
            flexible[origin] = upper - lower
        minimum += lower
        maximum += upper
    var allocation := apportion(flexible, clampi(desired, minimum, maximum) - minimum)
    for origin: String in allocation:
        stationed[origin] = stationed.get(origin, 0) + allocation[origin]
    return stationed
