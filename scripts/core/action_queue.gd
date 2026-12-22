extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Production = preload("res://scripts/core/production.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")

# Stable entity keys are army IDs and gate coordinates. Never retain game references.
var focus: Variant = null
var _done := {}
var _city_dismissals := {}
var _city_generations := {}
var _city_observed := {}

func reset() -> void:
    focus = null
    _done.clear()
    _city_dismissals.clear()
    _city_generations.clear()
    _city_observed.clear()

func snapshot() -> Dictionary:
    return {"focus": focus, "done": _done.keys(), "city_dismissals": _city_dismissals.duplicate(true),
        "city_generations": _city_generations.duplicate(true), "city_observed": _city_observed.duplicate(true)}

func restore(data: Variant) -> void:
    if data is Dictionary and data.get("done") is Array:
        if typeof(data.get("focus")) in [TYPE_INT, TYPE_VECTOR2I]:
            focus = data.focus
        for key in data.done:
            if typeof(key) in [TYPE_INT, TYPE_VECTOR2I]:
                _done[key] = true
        if data.get("city_dismissals") is Dictionary:
            _city_dismissals = data.city_dismissals.duplicate(true)
        if data.get("city_generations") is Dictionary:
            _city_generations = data.city_generations.duplicate(true)
        if data.get("city_observed") is Dictionary:
            _city_observed = data.city_observed.duplicate(true)

func record_city_event(tile: Vector2i, kind: String) -> void:
    if kind not in ["recruitment", "construction", "tavern", "visitor"] \
            and not kind.begins_with("stock:") and not kind.begins_with("action:"):
        return
    if not _city_generations.has(tile):
        _city_generations[tile] = {}
    _city_generations[tile][kind] = _city_generations[tile].get(kind, 0) + 1

func observe_cities(game, player: int) -> void:
    if not game._can_act(player):
        return
    for city: Dictionary in game.owned_settlements(player):
        if not _city_observed.has(city.tile):
            continue
        var before: Dictionary = _city_observed[city.tile]
        var after := _city_events(game, player, city)
        for key: String in after.legal:
            if not before.get("legal", {}).has(key):
                record_city_event(city.tile, "action:" + key)
        # Selecting another army already at the gate is not a new visit. Older saves hold one "visitor".
        var known: Array = before.get("visitors", [before.get("visitor", 0)])
        if after.visitors.any(func(id: int) -> bool: return not known.has(id)):
            record_city_event(city.tile, "visitor")
        for troop: String in after.reserves:
            if after.reserves[troop] > before.get("reserves", {}).get(troop, 0):
                record_city_event(city.tile, "stock:" + troop)
        _city_observed[city.tile] = after

# Snapshot the distinct legal actions and events present when a city is skipped.
# Querying the queue does not update this baseline, so redraws remain pure.
func _city_events(game, player: int, city: Dictionary) -> Dictionary:
    var legal := {}
    for building in Construction.BUILDINGS:
        if game.construction_restriction(player, city.tile, building).is_empty():
            legal["build:" + building] = true
    if game.hero_recruitment_restriction(player, city.tile).is_empty() \
            and not game.tavern_status(player, city.tile).candidates.is_empty():
        legal["tavern"] = true
    var visitors: Array[int] = game.army_ids_at(player, city.tile)
    visitors.sort()
    var reserves := {}
    for troop in city.production:
        reserves[troop] = city.production[troop].reserve
        if game.recruitment_quote(player, city.tile, troop, false).get("maximum", 0) > 0:
            legal["garrison:" + troop] = true
        if not game.Economy.is_occupied(city) and city.buildings.has(Production.LINES[troop].building) \
                and _visitor_can_recruit(game, player, visitors, troop, reserves[troop]):
            legal["visitor:" + troop] = true
    return {"owner": city.owner, "visitors": visitors, "reserves": reserves,
        "buildings": city.buildings.duplicate(), "legal": legal}

func _visitor_can_recruit(game, player: int, visitors: Array[int], troop: String, reserve: int) -> bool:
    return visitors.any(func(id: int) -> bool:
        var army: Dictionary = game.factions[player].armies[id]
        return game._recruitment_capacity(troop, army.troops, game.leadership(army),
            reserve, Production.LINES[troop].price).maximum > 0)

func city_opportunities(game, player: int, city: Dictionary) -> Array:
    if not game._can_act(player) or not city.get("tile") is Vector2i:
        return []
    var actual: Dictionary = game.settlement_at(city.tile)
    if actual.get("owner") != player or not is_same(actual, city):
        return []
    var now := _city_events(game, player, city)
    var result := []
    var dismissed: Dictionary = _city_dismissals.get(city.tile, {})
    var generations: Dictionary = _city_generations.get(city.tile, {})
    var keys: Array = now.legal.keys()
    keys.sort()
    for key: String in keys:
        var kind := "recruitment" if key.begins_with("garrison:") or key.begins_with("visitor:") \
            else ("construction" if key.begins_with("build:") else "tavern")
        var version: int = generations.get(kind, 0)
        version += int(generations.get("action:" + key, 0))
        if kind == "recruitment":
            version += int(generations.get("stock:" + key.get_slice(":", 1), 0))
        if key.begins_with("visitor:"):
            version += int(generations.get("visitor", 0))
        if not _done.has(city.tile) or (_city_dismissals.has(city.tile) and dismissed.get(key, -1) != version):
            result.append(key)
    return result

func city_opportunity_state(game, player: int, city: Dictionary) -> Dictionary:
    if not game._can_act(player) or not city.get("tile") is Vector2i:
        return {"available": false}
    var actual: Dictionary = game.settlement_at(city.tile)
    if actual.get("owner") != player or not is_same(actual, city):
        return {"available": false}
    var visitor: int = game.visiting_army_id(city.tile)
    return {"available": true, "actionable": city_opportunities(game, player, city),
        "generations": _city_generations.get(city.tile, {}).duplicate(true),
        "dismissed": _city_dismissals.get(city.tile, {}).duplicate(true),
        "visitor": visitor, "empty_garrison": city.garrison.is_empty(),
        "updates": city.get("turn_updates", {}).duplicate(true)}

func dismiss_city(game, player: int, city: Dictionary) -> void:
    if not game._can_act(player) or not city.get("tile") is Vector2i:
        return
    var actual: Dictionary = game.settlement_at(city.tile)
    if actual.get("owner") != player or not is_same(actual, city):
        return
    var generations: Dictionary = _city_generations.get(city.tile, {})
    var dismissed := {}
    for key: String in _city_events(game, player, city).legal:
        var kind := "recruitment" if key.begins_with("garrison:") or key.begins_with("visitor:") \
            else ("construction" if key.begins_with("build:") else "tavern")
        dismissed[key] = int(generations.get(kind, 0)) \
            + int(generations.get("action:" + key, 0)) \
            + (int(generations.get("stock:" + key.get_slice(":", 1), 0)) if kind == "recruitment" else 0) \
            + (int(generations.get("visitor", 0)) if key.begins_with("visitor:") else 0)
    _done[city.tile] = true
    _city_dismissals[city.tile] = dismissed
    _city_observed[city.tile] = _city_events(game, player, city)

func city_dismissed(game, player: int, city: Dictionary) -> bool:
    return city_opportunities(game, player, city).is_empty()

func _city(game, player: int, city: Dictionary) -> bool:
    for building in Construction.BUILDINGS:
        if game.construction_restriction(player, city.tile, building).is_empty():
            return true
    if game.hero_recruitment_restriction(player, city.tile).is_empty() \
            and not game.tavern_status(player, city.tile).candidates.is_empty():
        return true
    var visitors: Array[int] = game.army_ids_at(player, city.tile)
    for troop in city.production:
        var quote: Dictionary = game.recruitment_quote(player, city.tile, troop, false)
        if quote.get("maximum", 0) > 0:
            return true
        # A full garrison can still recruit directly into an unselected visitor.
        if quote.get("affordable", 0) > 0 and quote.reserve > 0 \
                and _visitor_can_recruit(game, player, visitors, troop, quote.reserve):
            return true
    return false

## Why a settlement is listed, as {text, actionable} rows (TAD v0.12 3.3). Actionable rows are
## decisions that can be lost by ending the turn; the rest is optional advice that never blocks.
func city_reasons(game, player: int, city: Dictionary) -> Array:
    var reasons := []
    if not city.get("pending_construction", {}).is_empty():
        return _optional_city_reasons(game, player, city)
    var buildable := []
    for building in Construction.BUILDINGS:
        if game.construction_restriction(player, city.tile, building).is_empty():
            buildable.append(building)
    if not buildable.is_empty():
        reasons.append({"text": "No construction underway · can build %s" % buildable[0]
            + ("" if buildable.size() == 1 else " and %d more" % (buildable.size() - 1)), "actionable": true})
    reasons.append_array(_optional_city_reasons(game, player, city))
    return reasons

func _optional_city_reasons(game, player: int, city: Dictionary) -> Array:
    var reasons := []
    if game.hero_recruitment_restriction(player, city.tile).is_empty()             and not game.tavern_status(player, city.tile).candidates.is_empty():
        reasons.append({"text": "A hero can be hired", "actionable": false})
    for troop in city.production:
        var quote: Dictionary = game.recruitment_quote(player, city.tile, troop, false)
        if quote.get("maximum", 0) > 0:
            reasons.append({"text": "Can recruit %d %s" % [quote.maximum, str(troop).capitalize()], "actionable": false})
    return reasons

func city_actionable(game, player: int, city: Dictionary) -> bool:
    for reason: Dictionary in city_reasons(game, player, city):
        if reason.actionable:
            return true
    return false

func army_decision(game, army: Dictionary) -> String:
    var site: Dictionary = game.locations.get(army.tile, {})
    if not game.Guardians.locked(game.locations, site) and not site.get("chest", {}).is_empty():
        return "reward"
    return ""

func _army(game, player: int, army: Dictionary) -> bool:
    return not _army_reason(game, player, army).is_empty()

## Why an army still wants attention, in the words the player sees; "" when nothing is left to do.
## The text names the real cause (a visit, a pickup, a hire) rather than always claiming the army can move.
func _army_reason(game, player: int, army: Dictionary) -> String:
    var site: Dictionary = game.locations.get(army.tile, {})
    if not game.Guardians.locked(game.locations, site):
        if not site.get("artifact", "").is_empty():
            return "An artifact here can be picked up"
        for hero in army.heroes:
            if site.has("improvement") and not hero.get("visited_improvements", {}).has(army.tile):
                return "This site can be visited for its benefit"
            if game.buried_relic_recovered and army.tile == game.burial_tile \
                    and game.carried_crown_relics(hero).size() == game._scenario_relics.size():
                return "The relics can be buried here"
        for troop in site.get("production", {}):
            if game._recruitment_capacity(troop, army.troops, game.leadership(army),
                    site.production[troop].reserve, Production.NEUTRAL_LINES[troop].price).maximum > 0:
                return "Troops can be hired here"
    for marker in game.fallen_heroes.values():
        if marker.faction == player and marker.tile == army.tile and game._resurrection_restriction(
                army, game.Heroes.resurrection_price(marker.hero)).is_empty():
            return "A fallen hero can be resurrected here"
    var budget := Movement.army_remaining(army)
    var moving := "Can still move · %s MP left" % MovementFormat.from_units(budget)
    if budget <= 0:
        return ""
    for direction in Movement.DIRECTIONS:
        var tile: Vector2i = army.tile + direction
        if game.tile_visibility(player, tile) != game.Visibility.VISIBLE or game.is_wall(tile):
            continue
        var cost := Movement.army_step_cost(game.terrain, army.tile, tile, army, game._wall_access)
        if cost > 0 and cost <= budget:
            return moving
    # A flyer can cross a wall without being able to stop on its first step.
    if Movement.can_fly(army.troops) and not Movement.reachable(game._known_terrain(player),
            army.tile, budget, game._known_access(army), true, Movement.terrain_relief(army.heroes)).is_empty():
        return moving
    return ""

func _decision_text(decision: String) -> String:
    return "A chest here is waiting: open it or leave it" if decision == "reward" else "A %s decision is waiting" % decision

func status(game, player: int, modal := "") -> Dictionary:
    var result := {"entries": [], "blocked": modal, "required": null, "focus": focus,
        "reasons": {}, "blocking": []}
    if not game._can_act(player):
        result.blocked = "inactive"
        return result
    var armies: Dictionary = game.factions[player].armies
    var ids := armies.keys()
    ids.sort()
    for id in ids:
        var decision := army_decision(game, armies[id])
        if not decision.is_empty() and result.blocked == "":
            result.blocked = decision
            result.required = id
        if not decision.is_empty() or (not _done.has(id) and _army(game, player, armies[id])):
            result.entries.append(id)
            result.blocking.append(id)
            result.reasons[id] = [_decision_text(decision) if not decision.is_empty() else _army_reason(game, player, armies[id])]
    var gates := []
    for city in game.owned_settlements(player):
        if not city_dismissed(game, player, city) and _city(game, player, city):
            gates.append(city.tile)
            var texts := PackedStringArray()
            for reason: Dictionary in city_reasons(game, player, city):
                texts.append(reason.text)
            result.reasons[city.tile] = texts
            if city_actionable(game, player, city):
                result.blocking.append(city.tile)
    gates.sort()
    result.entries.append_array(gates)
    return result

func _select(game, player: int, key: Variant) -> bool:
    if key is int:
        if not game.select_army(player, key):
            return false
    elif key is Vector2i and game.settlement_at(key).get("owner") == player:
        var visitor: int = game.visiting_army_id(key)
        if visitor:
            game.select_army(player, visitor)
    else:
        return false
    focus = key
    return true

func select(game, player: int, key: Variant, modal := "") -> bool:
    var state := status(game, player, modal)
    if state.blocked != "" and not is_same(state.required, key):
        return false
    if not _select(game, player, key):
        return false
    if key is int:
        _done.erase(key)
    return true

func navigate(game, player: int, command := "refresh", modal := "") -> Dictionary:
    var state := status(game, player, modal)
    if state.blocked != "":
        return state
    var entries: Array = state.entries
    if command == "next_hero" or command == "next_city":
        var choices := entries.filter(func(key): return (key is int) == (command == "next_hero"))
        if not choices.is_empty():
            _select(game, player, choices[(choices.find(focus) + 1) % choices.size()])
    elif command in ["done", "wait", "refresh"]:
        if command != "refresh" and focus != null:
            _done[focus] = true
            if focus is Vector2i:
                dismiss_city(game, player, game.settlement_at(focus))
            entries.erase(focus)
            focus = null
        if not entries.has(focus):
            focus = null
            if not entries.is_empty():
                _select(game, player, entries.front())
    state.focus = focus
    return state

func request_end_for_turn(game, scope: Vector2i, confirmed := false, modal := "") -> Dictionary:
    if scope != game.turn_scope():
        return {"entries": [], "blocked": "stale_turn", "required": null, "focus": null,
            "ended": false, "warning": false}
    return request_end(game, scope.x, confirmed, modal)

func request_end(game, player: int, confirmed := false, modal := "") -> Dictionary:
    var state := status(game, player, modal)
    state.ended = false
    state.warning = state.blocked == "" and not state.blocking.is_empty()
    if state.blocked == "" and (confirmed or not state.warning):
        state.ended = game.end_turn(player)
    return state
