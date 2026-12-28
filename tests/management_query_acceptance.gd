extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Movement = preload("res://scripts/core/movement.gd")

static func run(check: Callable) -> void:
    var game := GameState.new()
    var id: int = game.factions[1].armies.keys()[0]
    var army: Dictionary = game.factions[1].armies[id]
    var before := game.snapshot()
    var strength := game.army_strength(1, id, 1)
    var expected: int = game.army_power(1, id).total
    check.call(strength.available and strength.value == expected and strength.scale == 1,
        "explicit army strength uses field combat power")
    check.call(game.army_strength(1, id, 2) == game.army_strength(1, -1, 2),
        "strength query does not expose hidden army existence")
    army.movement_spent = Vector2i(1000, 1001)
    var movement := game.army_movement(1, id, 1)
    check.call(movement.remaining_numerator == Movement.army_allowance(army)
        and movement.remaining_denominator == 1001 and movement.spendable_units == 0,
        "movement query preserves positive unspendable fractions")
    army.movement_spent = Vector2i(0, 1)
    check.call(game.snapshot() == before, "management queries do not mutate campaign state")

    var legacy := game.snapshot()
    var legacy_army: Dictionary = legacy.factions[1].armies[id]
    legacy_army.heroes.append(GameState.Heroes.create(1000, "Warlord", "Legacy"))
    legacy._next_hero_id = 1001
    var migrated := GameState.new()
    check.call(migrated.restore_snapshot(legacy) and migrated.factions[1].armies[id].combined_number == 1
        and not legacy_army.has("combined_number"), "legacy identity migrates without mutating input")
    var once := migrated.snapshot()
    check.call(migrated.restore_snapshot(once) and migrated.snapshot() == once,
        "army identity migration is idempotent")
    var invalid := once.duplicate(true)
    invalid.factions[1].armies[id].combined_number = 0
    check.call(not migrated.restore_snapshot(invalid) and migrated.snapshot() == once,
        "invalid identity is rejected atomically")
    invalid = once.duplicate(true)
    invalid.factions[1].armies[id].erase("combined_number")
    check.call(not migrated.restore_snapshot(invalid, false) and migrated.snapshot() == once,
        "current saves reject missing combined identity")
    invalid = once.duplicate(true)
    invalid.factions[1].armies[id] = "invalid"
    check.call(not migrated.restore_snapshot(invalid) and migrated.snapshot() == once,
        "malformed army data is rejected without changing state")
    var capital: Dictionary = game.factions[1].capital
    var defense := game._settlement_defense(capital, game.visiting_army_id(capital.tile))
    var displayed := game.settlement_defense_strength(1, capital.tile, 1)
    var defense_expected := int(floor(Battle._power(Battle._combatants(defense.force), defense.walls, false, true) / 10.0 + 0.5))
    check.call(displayed.available and displayed.value == defense_expected,
        "settlement strength uses actual battle defenders and wall context")
    check.call(game.settlement_defense_strength(1, capital.tile, 2)
        == game.settlement_defense_strength(1, Vector2i(-1, -1), 2),
        "settlement strength cannot disclose hidden settlement state")
    var save_path := "user://identity-migration-%d.save" % Time.get_ticks_usec()
    var payload := var_to_bytes({"campaign": legacy, "awaiting_handoff": false, "footprint_cells": GameState.Footprints.build(legacy, game.scenario_id, game.map_size, true)})
    var file := FileAccess.open(save_path, FileAccess.WRITE)
    file.store_32(preload("res://scripts/core/campaign_save.gd").MAGIC)
    file.store_32(8)
    file.store_buffer(preload("res://scripts/core/campaign_save.gd")._digest(payload))
    file.store_buffer(payload)
    file.close()
    var saved: Dictionary = preload("res://scripts/core/campaign_save.gd").read(save_path)
    check.call(saved.error == OK and saved.state.factions[1].armies[id].combined_number == 1,
        "version eight save migrates a combined army")
    check.call(preload("res://scripts/core/campaign_save.gd").write(saved.state, false, save_path) == OK
        and preload("res://scripts/core/campaign_save.gd").read(save_path).state.snapshot() == saved.state.snapshot(),
        "migrated identity survives a current-version binary round trip")
    DirAccess.remove_absolute(save_path)
    check.call(game.army_roster(1, 1) == [id] and game.army_roster(1, 2).is_empty()
        and game.navigate_army(1, id, 1) == id and game.navigate_army(1, id, -1) == id,
        "owned roster navigation wraps in stable ID order")
    army.movement_spent = Vector2i(1, 1)
    check.call(not game.army_can_move(1, id) and game.navigate_army(1, id, 1, true) == 0,
        "exhausted armies are excluded from movement navigation")
    army.movement_spent = Vector2i(0, 1)
    invalid = once.duplicate(true)
    invalid._next_hero_id = 1000
    check.call(not migrated.restore_snapshot(invalid) and migrated.snapshot() == once,
        "snapshot rejects a next hero ID that would collide")
    invalid = once.duplicate(true)
    invalid.factions[1].armies[id].heroes[1].id = invalid.factions[1].armies[id].heroes[0].id
    check.call(not migrated.restore_snapshot(invalid) and migrated.snapshot() == once,
        "snapshot rejects duplicate living hero membership")
    check.call(game.army_display_name(1, id, 2).is_empty(), "army names are hidden from other viewers")
    check.call(game.settlement_roster(1, 1).has(capital.tile)
        and game.settlement_roster(1, 2).is_empty()
        and game.navigate_settlement(1, capital.tile, 1) == capital.tile,
        "owned settlement navigation uses stable gate coordinates")
    game._targeted_attacks = {
        1: {"army": id, "target": {"kind": "neutral"}},
        2: {"army": 999, "target": {"kind": "field", "faction": 1, "army": id}},
        3: {"army": 998, "target": {"kind": "neutral"}},
    }
    game._invalidate_army_orders(1, [id])
    check.call(not game._targeted_attacks.has(1) and not game._targeted_attacks.has(2)
        and game._targeted_attacks.has(3), "composition changes invalidate affected attacks and preserve unrelated orders")
    game._targeted_attacks = {1: {"army": id, "target": {"kind": "neutral"}}}
    var pre_failure := game.snapshot()
    check.call(not game.disband_troops(1, "spearmen", 9999) and game.snapshot() == pre_failure,
        "a rejected composition change preserves pending orders and state")
    check.call(game.disband_troops(1, "spearmen", 1) and game._targeted_attacks.is_empty(),
        "successful troop disband invalidates the affected attack")
    var route_game := GameState.new()
    var route_army := route_game.selected_army(1)
    var route := {}
    var goal := Vector2i.ZERO
    for tile: Vector2i in route_game.reachable_tiles(1):
        goal = tile
        route = route_game.preview_route(1, tile)
        if not route.is_empty():
            break
    if not route.is_empty():
        route_army.troops.spearmen -= 1
        var changed := route_game.snapshot()
        check.call(route_game.commit_route(1, goal, route).status == "stale" and route_game.snapshot() == changed,
            "a composition change invalidates an accepted route atomically")
    else:
        check.call(false, "the route fixture has an accessible destination")
    var revision_game := GameState.new()
    var revision_army := revision_game.selected_army(1)
    var revision_goal: Vector2i = revision_game.reachable_tiles(1).keys().front()
    var old_route := revision_game.preview_route(1, revision_goal)
    var old_troops: Dictionary = revision_army.troops.duplicate(true)
    var old_origins := revision_game.army_origins(revision_army)
    check.call(revision_game.disband_troops(1, "spearmen", 1), "route revision fixture changes composition")
    revision_army.troops = old_troops
    revision_army.troop_origins = old_origins
    check.call(revision_game.commit_route(1, revision_goal, old_route).status == "stale",
        "restoring the old composition does not revive an invalidated route")
    var inspect_game := GameState.new()
    var inspect_goal: Vector2i = inspect_game.reachable_tiles(1).keys().front()
    var inspected := inspect_game.inspect_destination(1, inspect_goal)
    check.call(inspected.has("route") and inspect_game.commit_route(1, inspect_goal, inspected.route).status != "stale",
        "an unchanged inspected route can be confirmed")
    game.actions._done[capital.tile] = true
    check.call(game.navigate_settlement(1, capital.tile, 1, true) == null,
        "dismissed settlement is excluded from actionable navigation")
    var identity := GameState.new()
    var pair := GameState.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    pair.heroes.append(GameState.Heroes.create(4, "Ranger", "Third"))
    check.call(identity.add_scenario_army(1, pair), "identity fixture adds a combined army")
    var pair_id := identity.army_id_at(1, Vector2i(5, 4))
    check.call(identity.factions[1].armies[pair_id].combined_number == 1
        and identity.merge_with_army(1, pair_id)
        and identity.factions[1].armies[pair_id].combined_number == 1,
        "adding a third hero preserves the combined number and destination ID")
    check.call(identity.split_army(1, 1, {}, Vector2i(5, 5))
        and identity.factions[1].armies[pair_id].combined_number == 1,
        "a two-hero split remainder retains the combined number")
    var survivors: Dictionary = identity.factions[1].armies[pair_id].duplicate(true)
    survivors.heroes.pop_back()
    survivors.troop_origins = identity.army_origins(survivors)
    identity._apply_survivors(1, pair_id, survivors)
    check.call(not identity.factions[1].armies[pair_id].has("combined_number"),
        "a death leaving one hero releases the combined number")
    var detached_id := identity.army_id_at(1, Vector2i(5, 5))
    check.call(identity.select_army(1, detached_id) and identity.merge_with_army(1, pair_id)
        and identity.factions[1].armies[pair_id].combined_number == 1,
        "a released number is reused by the next combined army")
    var moving_pair := GameState.new()
    var source_pair := GameState.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    source_pair.heroes.append(GameState.Heroes.create(4, "Ranger", "Third"))
    var added := moving_pair.add_scenario_army(1, source_pair)
    var source_pair_id := moving_pair.army_id_at(1, Vector2i(5, 4))
    check.call(added and moving_pair.select_army(1, source_pair_id) and moving_pair.merge_with_army(1, 1)
        and not moving_pair.factions[1].armies.has(source_pair_id)
        and moving_pair.factions[1].armies[1].combined_number == 1,
        "a moving combined army transfers its number to the surviving destination ID")
    var three := GameState.new()
    var triple := three.selected_army(1)
    triple.heroes.append(GameState.Heroes.create(3, "Ranger", "Second"))
    triple.heroes.append(GameState.Heroes.create(4, "Warden", "Third"))
    three._next_hero_id = 5
    three._ensure_army_number(1, triple)
    var triple_id: int = three.army_roster(1, 1)[0]
    var two_survivors := triple.duplicate(true)
    two_survivors.heroes.pop_back()
    two_survivors.troop_origins = three.army_origins(two_survivors)
    three._apply_survivors(1, triple_id, two_survivors)
    check.call(three.factions[1].armies[triple_id].combined_number == 1,
        "a death leaving two heroes retains their number")

    var many := GameState.new(1, 42, GameState.STANDARD)
    var visitor: Dictionary = many.selected_army(1)
    visitor.heroes.append(GameState.Heroes.create(100, "Ranger", "Visitor"))
    many._next_hero_id = 101
    many._ensure_army_number(1, visitor)
    var free := Vector2i(-1, -1)
    for tile: Vector2i in many.terrain:
        if many._is_free_army_tile(1, tile, {}):
            free = tile
            break
    var other_pair := GameState.Scenario.create_warlord_army(101, free, {})
    other_pair.heroes.append(GameState.Heroes.create(102, "Warden", "Other"))
    check.call(many.add_scenario_army(1, other_pair), "multi-army migration fixture is legal")
    var other_id := many.army_id_at(1, free)
    check.call(many.factions[1].armies[other_id].combined_number == 2,
        "multiple combined armies have unique faction-local numbers")
    visitor.movement_spent = Vector2i(1, 3)
    var multi_old := many.snapshot()
    var multi_first: int = many.army_roster(1, 1)[0]
    multi_old.factions[1].armies[multi_first].erase("combined_number")
    multi_old.factions[1].armies[other_id].erase("combined_number")
    var reversed_armies := {}
    reversed_armies[other_id] = multi_old.factions[1].armies[other_id]
    reversed_armies[multi_first] = multi_old.factions[1].armies[multi_first]
    multi_old.factions[1].armies = reversed_armies
    multi_old.factions[1].capital.pending_recruits = [{"hero": GameState.Heroes.create(103, "Ranger", "Pending"), "completes_day": 2}]
    multi_old._next_hero_id = 104
    multi_old.targeted_attacks = {1: {"army": multi_first, "target": {"kind": "field", "tile": Vector2i(1, 1)},
        "seed": 7, "start": visitor.tile, "route": {}, "force": {}, "prediction": {}, "needs_confirmation": false}}
    payload = var_to_bytes({"campaign": multi_old, "awaiting_handoff": false, "footprint_cells": GameState.Footprints.build(multi_old, many.scenario_id, many.map_size, true)})
    file = FileAccess.open(save_path, FileAccess.WRITE)
    file.store_32(preload("res://scripts/core/campaign_save.gd").MAGIC)
    file.store_32(8)
    file.store_buffer(preload("res://scripts/core/campaign_save.gd")._digest(payload))
    file.store_buffer(payload)
    file.close()
    var multi_loaded: Dictionary = preload("res://scripts/core/campaign_save.gd").read(save_path)
    check.call(multi_loaded.error == OK, "version eight multi-army and pending state loads")
    if multi_loaded.error == OK:
        var multi_state: GameState = multi_loaded.state
        var multi_snapshot := multi_state.snapshot()
        check.call(multi_state.factions[1].armies[multi_first].combined_number == 1
            and multi_state.factions[1].armies[other_id].combined_number == 2
            and multi_snapshot.targeted_attacks == multi_old.targeted_attacks
            and multi_snapshot._selected_armies == multi_old._selected_armies
            and multi_snapshot.match_seed == multi_old.match_seed
            and multi_snapshot.factions[1].armies[multi_first].movement_spent == Vector2i(1, 3)
            and multi_snapshot.factions[1].capital.pending_recruits == multi_old.factions[1].capital.pending_recruits
            and multi_state.visiting_army_id(multi_state.factions[1].capital.tile) == multi_first,
            "migration orders combined IDs and preserves visitor, pending recruit and targeted order")
        check.call(preload("res://scripts/core/campaign_save.gd").write(multi_state, false, save_path) == OK
            and preload("res://scripts/core/campaign_save.gd").read(save_path).state.snapshot() == multi_snapshot,
            "complex migrated save round trips without further changes")
    DirAccess.remove_absolute(save_path)
    var collision := multi_old.duplicate(true)
    collision.factions[1].armies[multi_first].combined_number = 1
    collision.factions[1].armies[other_id].combined_number = 1
    var collision_copy := GameState.new()
    var unchanged := collision_copy.snapshot()
    check.call(not collision_copy.restore_snapshot(collision) and collision_copy.snapshot() == unchanged,
        "duplicate faction-local combined numbers are rejected atomically")
    var opposing := many.selected_army(2)
    opposing.heroes.append(GameState.Heroes.create(103, "Ranger", "Opponent"))
    many._ensure_army_number(2, opposing)
    check.call(opposing.combined_number == 1 and many.factions[1].armies[multi_first].combined_number == 1,
        "different factions may independently use the same number")

    var mobility := GameState.new()
    mobility.locations.erase(Vector2i(11, 10))  # a band beside the square used here
    var mobile := mobility.selected_army(1)
    var mobile_id: int = mobility.army_roster(1, 1)[0]
    check.call(mobility.visiting_army_id(mobility.factions[1].capital.tile) == mobile_id
        and mobility.army_can_move(1, mobile_id), "an eligible visiting army can leave its gate")
    mobile.tile = Vector2i(10, 10)
    for direction: Vector2i in Movement.DIRECTIONS:
        mobility.terrain[mobile.tile + direction] = Movement.Terrain.MOUNTAINS
    mobility.terrain[mobile.tile] = Movement.Terrain.GRASSLAND
    mobility._update_scouting(1)
    check.call(not mobility.army_can_move(1, mobile_id), "positive movement is unavailable when all known steps are blocked")
    var open_tile: Vector2i = mobile.tile + Vector2i.RIGHT
    mobility.terrain[open_tile] = Movement.Terrain.GRASSLAND
    var allowance := Movement.army_allowance(mobile)
    mobile.movement_spent = Vector2i(allowance - 3, allowance)
    check.call(not mobility.army_can_move(1, mobile_id), "three quarter-units cannot afford a four-unit step")
    mobile.movement_spent = Vector2i(allowance - 4, allowance)
    check.call(mobility.army_can_move(1, mobile_id), "exactly four quarter-units afford a cardinal step")
    mobility._visible[1].erase(open_tile)
    var known_available := mobility.army_can_move(1, mobile_id)
    mobility.selected_army(2).tile = open_tile
    check.call(mobility.army_can_move(1, mobile_id) == known_available,
        "an unseen occupant cannot change known-state movement availability")
