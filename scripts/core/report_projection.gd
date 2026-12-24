extends RefCounted

static func valid_daily(payload: Dictionary, audience: int, current_day: int) -> bool:
    # Receipts written before v0.12 carry exactly the five base keys; later ones add optional Kingdom Report keys.
    for key: Variant in payload:
        if key not in ["turn", "gold_received", "treasury", "settlements", "movement_restored", "previous_treasury",
                "income", "other_income", "expenses", "occupation", "levelups", "events", "income_rows", "city_names", "sightings"]:
            return false
    if not payload.get("sightings", []) is Array:
        return false
    for sighting: Variant in payload.get("sightings", []):
        if not preload("res://scripts/core/scout_towers.gd").valid_sighting(sighting, current_day) or sighting.faction == audience:
            return false
    if not valid_report_extras(payload) or not _valid_income(payload):
        return false
    if payload.size() < 5 or not payload.get("turn") is Vector2i \
            or payload.turn.x != audience or payload.turn.y < 1 or payload.turn.y > current_day \
            or not payload.get("gold_received") is int or payload.gold_received < 0 \
            or not payload.get("treasury") is int or payload.treasury < 0 \
            or not payload.get("settlements") is Dictionary \
            or not payload.get("movement_restored") is Dictionary:
        return false
    for army_id: Variant in payload.movement_restored:
        if not army_id is int or army_id <= 0 or not payload.movement_restored[army_id] is int \
                or payload.movement_restored[army_id] <= 0:
            return false
    for tile: Variant in payload.settlements:
        var update: Variant = payload.settlements[tile]
        if not tile is Vector2i or not update is Dictionary:
            return false
        for key: Variant in update:
            if key not in ["building", "recruit", "restocked", "produced"]:
                return false
        for key in ["building", "recruit"]:
            if update.has(key) and not update[key] is String:
                return false
        if update.has("restocked") and not update.restocked is PackedStringArray:
            return false
        if update.has("produced"):
            if not update.produced is Dictionary:
                return false
            for troop: Variant in update.produced:
                if not troop is String or not update.produced[troop] is int or update.produced[troop] < 0:
                    return false
    return true

static func valid_report_extras(payload: Dictionary) -> bool:
    for key in ["previous_treasury", "other_income", "expenses"]:
        if payload.has(key) and not payload[key] is int:
            return false
    for key in ["income", "occupation"]:
        if payload.has(key):
            if not payload[key] is Dictionary:
                return false
            for tile: Variant in payload[key]:
                if not tile is Vector2i:
                    return false
                var value: Variant = payload[key][tile]
                if key == "income" and not value is int:
                    return false
                if key == "occupation" and (not value is Dictionary or not value.get("state") is String
                        or not value.get("normal") is int or not value.get("resumes") is int):
                    return false
    if payload.has("levelups"):
        if not payload.levelups is Array:
            return false
        for id: Variant in payload.levelups:
            if not id is int:
                return false
    if payload.has("events"):
        if not payload.events is Array:
            return false
        for event: Variant in payload.events:
            if not event is Dictionary or not event.get("tile") is Vector2i or not event.get("id") is int:
                return false
    return true

static func valid_battle(payload: Dictionary, audience: int) -> bool:
    var allowed := ["attacker_faction", "defender_faction", "attacker_power", "defender_power", "outcome", "rounds", "initial",
        "captured", "capture_target", "neutral_name", "saved_troops", "artifact_drop",
        "playback_version", "detailed_rounds", "attacker", "defender", "rewards",
        "reward_experience_by_hero", "reward_faction", "attacker_movement",
        "capture_experience", "capture_experience_by_hero", "artifact_recovery", "rounds_unavailable", "day", "tile", "own_participants"]
    for key: Variant in payload:
        if key not in allowed:
            return false
    var attacker: Variant = payload.get("attacker_faction")
    var defender: Variant = payload.get("defender_faction")
    if not attacker is int or not defender is int or audience not in [attacker, defender] \
            or not payload.get("day") is int or payload.day < 1 or not payload.get("tile") is Vector2i \
            or not payload.get("outcome") is int or payload.outcome not in [0, 1, 2] \
            or not payload.get("rounds") is Array \
            or not payload.get("initial") is Array or payload.initial.size() != 2 \
            or not payload.get("own_participants") is Array:
        return false
    for hero: Variant in payload.own_participants:
        if not hero is Dictionary or hero.size() != 2 or not hero.get("id") is int \
                or not hero.get("name") is String:
            return false
    if (payload.has("rewards") or payload.has("reward_experience_by_hero")) \
            and payload.get("reward_faction") != audience:
        return false
    if payload.has("reward_faction") and payload.reward_faction != audience:
        return false
    if payload.has("rewards") and (not payload.rewards is Dictionary \
            or not payload.rewards.get("gold") is int or not payload.rewards.get("experience") is int):
        return false
    for field in ["reward_experience_by_hero", "capture_experience_by_hero"]:
        if payload.has(field) and not _valid_awards(payload[field]):
            return false
    if payload.has("capture_experience") and not payload.capture_experience is int:
        return false
    if payload.has("saved_troops") and (not payload.saved_troops is Dictionary or not _valid_counts(payload.saved_troops)):
        return false
    if payload.has("attacker_movement") and (not payload.attacker_movement is Dictionary \
            or payload.attacker_movement.get("faction") != attacker \
            or not payload.attacker_movement.get("units") is int):
        return false
    if payload.has("artifact_drop") and not _valid_items(payload.artifact_drop):
        return false
    if payload.has("rounds_unavailable") and not payload.rounds_unavailable is bool:
        return false
    if payload.has("captured") and not payload.captured is bool:
        return false
    for field in ["capture_target", "neutral_name"]:
        if payload.has(field) and not payload[field] is String:
            return false
    if audience != attacker and (payload.has("attacker_movement") or payload.has("capture_experience") \
            or payload.has("capture_experience_by_hero")):
        return false
    for initial: Variant in payload.initial:
        if not initial is Dictionary or not initial.get("troops") is Dictionary \
                or not _valid_counts(initial.troops) or not initial.get("heroes") is int or initial.heroes < 0 \
                or not _valid_origins(initial.get("troop_origins", {})):
            return false
    for key in ["attacker_power", "defender_power"]:
        if payload.has(key) and (not payload[key] is int or payload[key] < 0 \
                or not _power_visible(payload, key, attacker, audience)):
            return false
    var remaining: Array = payload.initial.duplicate(true)
    for round: Variant in payload.rounds:
        if not round is Dictionary:
            return false
        for side in 2:
            var key: String = "attacker_loss" if side == 0 else "defender_loss"
            var loss: Variant = round.get(key)
            if not loss is Dictionary or not loss.get("troops") is Dictionary \
                    or not _valid_counts(loss.troops) \
                    or not loss.get("hero_ids") is Array \
                    or typeof(loss.get("hp")) not in [TYPE_FLOAT, TYPE_INT]:
                return false
            if loss.hero_ids.size() > remaining[side].heroes:
                return false
            remaining[side].heroes -= loss.hero_ids.size()
            for troop: String in loss.troops:
                if not remaining[side].troops.has(troop) or loss.troops[troop] > remaining[side].troops[troop]:
                    return false
                remaining[side].troops[troop] -= loss.troops[troop]
            for hero_id: Variant in loss.hero_ids:
                if not hero_id is int:
                    return false
    for side in ["attacker", "defender"]:
        var force: Variant = payload.get(side)
        if not force is Dictionary or force.size() != 3 or not force.get("troops") is Dictionary \
                or not _valid_counts(force.troops) or not _valid_origins(force.get("troop_origins")) \
                or not force.get("heroes") is Array:
            return false
        var own: bool = (side == "attacker" and audience == attacker) or (side == "defender" and audience == defender)
        for hero: Variant in force.heroes:
            if not hero is Dictionary or (not own and not hero.is_empty()):
                return false
            for field: Variant in hero:
                if field not in ["id", "name", "level", "experience", "level_options"]:
                    return false
            if hero.has("level_options") and not hero.level_options is Array:
                return false
    if payload.has("artifact_recovery"):
        if not _valid_items(payload.artifact_recovery) \
                or not _valid_awards(payload.artifact_recovery.get("experience_by_relic", {}), true):
            return false
        var own_force: Dictionary = payload.attacker if audience == attacker else payload.defender
        if not own_force.heroes.any(func(hero: Dictionary) -> bool:
                return hero.get("id", -1) == payload.artifact_recovery.get("hero_id", -2)):
            return false
    return true

static func _valid_counts(counts: Dictionary) -> bool:
    for key: Variant in counts:
        if not key is String or not counts[key] is int or counts[key] < 0:
            return false
    return true

static func _valid_origins(origins: Variant) -> bool:
    if not origins is Dictionary:
        return false
    for troop: Variant in origins:
        if not troop is String or not origins[troop] is Dictionary or not _valid_counts(origins[troop]):
            return false
    return true

static func _valid_awards(awards: Variant, nested := false) -> bool:
    if not awards is Dictionary:
        return false
    for key: Variant in awards:
        if nested:
            if not key is String or not _valid_awards(awards[key]):
                return false
        elif not key is int or not awards[key] is int:
            return false
    return true

static func _valid_items(value: Variant) -> bool:
    if not value is Dictionary or not value.get("items", []) is Array:
        return false
    for item: Variant in value.get("items", []):
        if not item is String:
            return false
    return true

# Keep a deliberate allowlist: combat builders contain private army state and
# may acquire new internal fields independently of the history contract.
# Use initial presence, even if the opposing hero died. An exact total
# could otherwise reveal equipment hidden by every scouting tier.
static func _power_visible(report: Dictionary, key: String, attacker: int, viewer: int) -> bool:
    var attacking := key == "attacker_power"
    var owner: int = attacker if attacking else report.defender_faction
    return viewer == owner or report.initial[0 if attacking else 1].heroes == 0

# Only call on a mutable audience copy or the live attacker's builder
# after the two independent history projections have been made.
static func filter_power(report: Dictionary, attacker: int, viewer: int) -> void:
    for key in ["attacker_power", "defender_power"]:
        if report.has(key) and not _power_visible(report, key, attacker, viewer):
            report.erase(key)

static func battle(result: Dictionary, attacker_faction: int, viewer: int) -> Dictionary:
    var defender_faction: int = result.get("defender_faction", 0)
    if viewer != attacker_faction and (viewer != defender_faction or viewer == 0):
        return {}
    var own_side := "attacker" if viewer == attacker_faction else "defender"
    var projected := {"attacker_faction": attacker_faction, "defender_faction": defender_faction}
    projected.own_participants = result.report_initial_heroes[0 if own_side == "attacker" else 1]
    for key in ["attacker_power", "defender_power", "outcome", "rounds", "initial", "captured", "capture_target", "neutral_name", "saved_troops", "artifact_drop", "playback_version", "detailed_rounds"]:
        if result.has(key):
            projected[key] = result[key]
    for side in ["attacker", "defender"]:
        var source: Dictionary = result[side]
        var heroes := []
        for hero: Dictionary in source.heroes:
            if side == own_side:
                var own := {}
                for field in ["id", "name", "level", "experience", "level_options"]:
                    if hero.has(field):
                        own[field] = hero[field]
                heroes.append(own)
            else:
                heroes.append({})
        projected[side] = {"troops": source.troops, "troop_origins": source.get("troop_origins", {}), "heroes": heroes}
    if result.get("reward_faction", 0) == viewer:
        for key in ["rewards", "reward_experience_by_hero", "reward_faction"]:
            if result.has(key):
                projected[key] = result[key]
    if own_side == "attacker":
        for key in ["attacker_movement", "capture_experience", "capture_experience_by_hero"]:
            if result.has(key):
                projected[key] = result[key]
    var recovery: Dictionary = result.get("artifact_recovery", {})
    for hero: Dictionary in result[own_side].heroes:
        if hero.get("id") == recovery.get("hero_id"):
            projected.artifact_recovery = recovery
            break
    filter_power(projected, attacker_faction, viewer)
    return projected.duplicate(true)

static func _valid_income(payload: Dictionary) -> bool:
    if not payload.has("income_rows"):
        return not payload.has("city_names")
    if not payload.income_rows is Array or not payload.get("city_names") is Dictionary:
        return false
    for tile: Variant in payload.city_names:
        if not tile is Vector2i or not payload.city_names[tile] is String:
            return false
    var total := 0
    for row: Variant in payload.income_rows:
        if not row is Dictionary or not row.get("amount") is int or row.amount == 0:
            return false
        match row.get("kind"):
            "stipend", "adjustment":
                if row.size() != 2:
                    return false
            "settlement":
                if row.size() != 4 or not row.get("tile") is Vector2i or not row.get("name") is String \
                        or payload.city_names.get(row.tile) != row.name:
                    return false
            "artifact":
                if row.size() != 4 or not row.get("name") is String or not row.get("bearer") is String:
                    return false
            _:
                return false
        total += row.amount
    return total == payload.get("gold_received") and payload.get("previous_treasury") is int \
        and payload.previous_treasury + total == payload.get("treasury")
