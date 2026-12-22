extends RefCounted

## City carousel badges (TAD v0.13 4.1, #554). One alert slot, highest priority wins:
## under attack > construction complete (unacknowledged) > construction actionable > construction in progress.
## The visitor badge is independent of it. Everything here is derived from the game state each time and never stored;
## the only saved fact is the engine's own completion notice, which it clears when City Details opens or at the owner's
## next turn.

const Construction = preload("res://scripts/core/construction.gd")
const Economy = preload("res://scripts/core/economy.gd")

const NONE := ""
const ATTACK := "attack"
const COMPLETE := "complete"
const ACTIONABLE := "actionable"
const IN_PROGRESS := "in_progress"
## The StatusBadge glyph of each alert: shape and colour differ, so colour is never the only signal.
const GLYPHS := {ATTACK: "battle", COMPLETE: "built", ACTIONABLE: "available", IN_PROGRESS: "building"}
const MAX_VISITORS := 9

## The alert for one combination of facts: the pure priority rule.
static func resolve(under_attack: bool, complete: bool, actionable: bool, in_progress: bool) -> String:
    if under_attack:
        return ATTACK
    if complete:
        return COMPLETE
    if actionable:
        return ACTIONABLE
    return IN_PROGRESS if in_progress else NONE

## Everything the city card shows, for a settlement `player` owns. `reports` is that player's report history.
static func describe(state, player: int, settlement: Dictionary, reports: Array) -> Dictionary:
    var tile: Vector2i = settlement.tile
    var updates: Dictionary = {} if settlement.get("notices_acknowledged", false) else settlement.get("turn_updates", {})
    var pending: Dictionary = settlement.get("pending_construction", {})
    var alert := resolve(is_under_attack(state, player, tile, reports), updates.has("building"),
        is_actionable(state, player, tile), not pending.is_empty())
    var days := maxi(0, int(pending.get("completes_day", state.day)) - int(state.day))
    var text := ""
    match alert:
        ATTACK:
            text = "Under attack"
        COMPLETE:
            text = "%s completed" % updates.building
        ACTIONABLE:
            text = "Construction available"
        IN_PROGRESS:
            text = "%s, %d day%s left" % [pending.building, days, "" if days == 1 else "s"]
    var visitor: Dictionary = state.factions[player].armies.get(state.visiting_army_id(tile), {})
    return {"alert": alert, "text": text, "days": days, "visitors": visitor.get("heroes", []).size(),
        "reserve": reserve_ready(settlement)}

## Troops waiting in the settlement's reserves; none while it is occupied, because they cannot be recruited then.
static func reserve_ready(settlement: Dictionary) -> int:
    if Economy.is_occupied(settlement):
        return 0
    var total := 0
    for troop: String in settlement.get("production", {}):
        total += int(settlement.production[troop].get("reserve", 0))
    return total

static func visitor_count_text(count: int) -> String:
    return "%d+" % MAX_VISITORS if count > MAX_VISITORS else str(count)

static func is_actionable(state, player: int, tile: Vector2i) -> bool:
    for building: String in Construction.BUILDINGS:
        if state.construction_restriction(player, tile, building).is_empty():
            return true
    return false

## A rival army the player can see stands next to the settlement, or it was attacked since the player's previous turn.
static func is_under_attack(state, player: int, tile: Vector2i, reports: Array) -> bool:
    return _hostile_adjacent(state, player, tile) or _attacked_recently(state, player, tile, reports)

static func _hostile_adjacent(state, player: int, tile: Vector2i) -> bool:
    var cells: Array[Vector2i] = [tile]
    for cell: Vector2i in state.footprint_cells:
        if state.footprint_cells[cell] == tile:
            cells.append(cell)
    for faction_id: int in state.factions:
        if faction_id == player:
            continue
        for army: Dictionary in state.factions[faction_id].armies.values():
            if state.tile_visibility(player, army.tile) != state.Visibility.VISIBLE:
                continue
            for cell: Vector2i in cells:
                var offset: Vector2i = (army.tile - cell).abs()
                if maxi(offset.x, offset.y) <= 1:
                    return true
    return false

## Rivals strike between two of the player's turns, so the notice of the current day is every battle recorded after the
## previous daily report: the newest daily report opened this turn and the one before it opened the last.
static func _attacked_recently(state, player: int, tile: Vector2i, reports: Array) -> bool:
    var mornings := 0
    for index in range(reports.size() - 1, -1, -1):
        var report: Dictionary = reports[index]
        if report.kind == "daily":
            mornings += 1
            if mornings == 2:
                return false
        elif report.kind == "battle" and report.payload.get("defender_faction", 0) == player:
            var place: Vector2i = report.payload.get("tile", Vector2i(-1, -1))
            if state.footprint_cells.get(place, place) == tile:
                return true
    return false
