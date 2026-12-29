extends RefCounted

## Rumors (#899): what changed in the other kingdoms while a player waited for their turn. They compare the public totals
## of the World screen (GameState.kingdom_status) and nothing else, so they tell no position, army or treasury.

## Most important first; the order in which the changes of one kingdom are told.
const KINDS: Array[String] = ["crown_relics", "cities", "heroes", "obelisks"]

## The totals of every kingdom, to compare with later: {kingdom: {kind: count}}.
static func observe(kingdoms: Array) -> Dictionary:
    var totals := {}
    for row: Dictionary in kingdoms:
        totals[row.faction] = {}
        for kind: String in KINDS:
            totals[row.faction][kind] = int(row[kind])
    return totals

## The changes since `before` as {"faction", "kind", "before", "now"}. The viewer knows their own kingdom, and the fall of
## another is proclaimed, not rumored.
static func changes(viewer: int, before: Dictionary, kingdoms: Array) -> Array:
    var found := []
    for row: Dictionary in kingdoms:
        if row.faction == viewer or row.eliminated or not before.has(row.faction):
            continue
        for kind: String in KINDS:
            var was: int = before[row.faction][kind]
            if was != int(row[kind]):
                found.append({"faction": row.faction, "kind": kind, "before": was, "now": int(row[kind])})
    return found

## Saves from before v0.23 have no totals; the first rumors then come a day later.
static func valid(data: Dictionary) -> bool:
    var known: Variant = data.get("known_kingdoms", {})
    if not known is Dictionary:
        return false
    for viewer: Variant in known:
        if not viewer is int or not data.factions.has(viewer) or not known[viewer] is Dictionary:
            return false
        for seat: Variant in known[viewer]:
            var totals: Variant = known[viewer][seat]
            if not seat is int or not data.factions.has(seat) or not totals is Dictionary or totals.size() != KINDS.size():
                return false
            for kind: String in KINDS:
                if not totals.get(kind) is int or totals[kind] < 0:
                    return false
    return true
