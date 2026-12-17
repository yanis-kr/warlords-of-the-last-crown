extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")

static func run(check: Callable) -> void:
    var g := Game.new()
    var q := g.actions
    var army := g.selected_army(1)
    var city: Dictionary = g.factions[1].capital
    var gate: Vector2i = city.tile
    var before := g.snapshot()
    var forged: Dictionary = g.factions[2].capital.duplicate(true)
    forged.owner = 1
    check.call(q.city_opportunity_state(g, 1, forged) == {"available": false}
        and q.city_opportunities(g, 1, forged).is_empty(), "city opportunity queries reject forged enemy gates")
    q.dismiss_city(g, 1, forged)
    check.call(g.snapshot() == before, "forged city dismissal leaves state unchanged")
    check.call(q.status(g, 1).entries == [1, gate] and g.snapshot() == before,
        "queue reads start with the visitor and preserve the entire campaign")
    check.call(q.navigate(g, 2).blocked == "inactive" and not q.select(g, 1, g.factions[2].capital.tile),
        "queue rejects other players and foreign cities")
    check.call(q.navigate(g, 1).focus == 1 and q.navigate(g, 1, "next_city").focus == gate
        and q.navigate(g, 1, "next_hero").focus == 1, "typed navigation retains army selection")
    g.factions[1].gold = 0
    check.call(q.status(g, 1).entries == [1] and q.select(g, 1, gate),
        "unaffordable cities are skipped but manually selectable")
    g.factions[1].gold = 10
    city.garrison.spearmen = 30
    check.call(q.status(g, 1).entries == [1, gate], "visitor can recruit behind a full garrison")
    city.production.spearmen.reserve = 0
    check.call(q.status(g, 1).entries == [1], "depleted stock removes the last affordable action")
    city.production.spearmen.reserve = 1
    city.occupied_this_turn = true
    check.call(q.status(g, 1).entries == [1], "occupation prevents recruitment navigation")
    city.occupied_this_turn = false
    army.movement_spent = Vector2i.ONE
    q.select(g, 1, 1)
    check.call(q.navigate(g, 1).focus == gate and g.factions[1].gold == 10 and g.player == 1,
        "movement exhaustion advances to a city without spending or ending")
    check.call(q.navigate(g, 1, "wait").entries.is_empty() and g.player == 1 and q.select(g, 1, gate)
        and q.status(g, 1).entries.is_empty(), "Wait dismisses the city while allowing manual revisit")
    _multiple(check)
    _blocking(check)
    _deferred_level(check)
    _resume(check)
    _scoped_end_turn(check)
    _city_events(check)

static func _city_events(check: Callable) -> void:
    var g := Game.new()
    var q := g.actions
    var city: Dictionary = g.factions[1].capital
    var gate: Vector2i = city.tile
    q.select(g, 1, gate)
    q.navigate(g, 1, "done")
    check.call(q.select(g, 1, gate) and q.city_opportunities(g, 1, city).is_empty()
        and not q.status(g, 1).entries.has(gate), "manual city selection preserves dismissal")
    var dismissed := g.snapshot()
    check.call(not q.status(g, 1).entries.has(gate) and g.snapshot() == dismissed,
        "city dismissal survives repeated pure queries")
    var loaded := Game.new()
    check.call(loaded.restore_snapshot(dismissed) and not loaded.actions.status(loaded, 1).entries.has(gate),
        "city event dismissal survives snapshot restoration")
    check.call(loaded.actions.select(loaded, 1, gate)
        and loaded.actions.city_opportunities(loaded, 1, loaded.settlement_at(gate)).is_empty(),
        "manual selection after restore preserves dismissal")
    var ending := Game.new()
    var ending_gate: Vector2i = ending.factions[1].capital.tile
    ending.actions.select(ending, 1, 1)
    ending.actions.navigate(ending, 1, "done")
    ending.actions.select(ending, 1, ending_gate)
    ending.actions.navigate(ending, 1, "done")
    ending.actions.select(ending, 1, ending_gate)
    var end_result: Dictionary = ending.actions.request_end(ending, 1)
    check.call(not end_result.warning and end_result.ended,
        "manual revisit does not revive a dismissed end-turn warning")
    check.call(ending.end_turn(2) and ending.player == 1
        and ending.actions.status(ending, 1).entries.has(ending_gate),
        "the next faction turn reopens actionable city opportunities")
    city.production.spearmen.reserve += 1
    q.record_city_event(gate, "stock:spearmen")
    check.call(q.status(g, 1).entries.has(gate), "new reserve event restores a dismissed city")
    var reopened: Array = q.city_opportunities(g, 1, city)
    check.call(reopened.has("garrison:spearmen") and not reopened.has("tavern"),
        "new recruitment event leaves unrelated dismissed opportunity types suppressed")
    q.dismiss_city(g, 1, city)
    var save := g.snapshot()
    q.record_city_event(gate, "visitor")
    check.call(q.city_opportunities(g, 1, city).has("visitor:spearmen"),
        "new visitor generation reopens visitor recruitment")
    check.call(g.restore_snapshot(save) and g.actions.city_opportunities(g, 1, g.settlement_at(gate)).is_empty(),
        "restoring saved generations restores dismissals")
    const CITY_PATH := "user://city-opportunities-test.save"
    var write_result := Save.write(g, false, CITY_PATH)
    var read_result := Save.read(CITY_PATH)
    DirAccess.remove_absolute(CITY_PATH)
    check.call(write_result == OK and read_result.error == OK
        and read_result.state.actions.city_opportunities(read_result.state, 1,
            read_result.state.settlement_at(gate)).is_empty(), "city dismissal survives binary save and reload")
    city = g.settlement_at(gate)
    var original_gold: int = g.factions[1].gold
    g.factions[1].gold = 0
    q.observe_cities(g, 1)
    g.factions[1].gold = original_gold
    q.observe_cities(g, 1)
    check.call(q.city_opportunities(g, 1, city).has("garrison:spearmen"),
        "a legal action reappears after becoming unaffordable and affordable again")
    var real := Game.new()
    var real_city: Dictionary = real.factions[1].capital
    real.factions[1].gold = 10
    real.actions.dismiss_city(real, 1, real_city)
    var bought := real.recruit_troops(1, real_city.tile, "spearmen", 1, false)
    var army_tile: Vector2i = real.selected_army(1).tile
    real.locations[army_tile] = {"guarded": false, "chest": {"gold": 100, "experience": 10}}
    var claimed := real.claim_chest(1, Game.ChestReward.GOLD)
    check.call(bought and claimed and real.actions.city_opportunities(real, 1, real_city).has("garrison:spearmen"),
        "a chest restores an action made unaffordable by actual recruitment")
    var moving := Game.new()
    var moving_city: Dictionary = moving.factions[1].capital
    moving.actions.dismiss_city(moving, 1, moving_city)
    var left := moving.move_direction(1, Vector2i.RIGHT)
    var returned := moving.move_direction(1, Vector2i.LEFT)
    var return_options: Array = moving.actions.city_opportunities(moving, 1, moving_city)
    check.call(left and returned and return_options.has("visitor:spearmen")
        and not return_options.has("garrison:spearmen"),
        "visitor departure and return reopens visitor recruitment without reopening garrison")
    var production := Game.new()
    var producing_city: Dictionary = production.factions[1].capital
    production.factions[1].gold = 10000
    producing_city.production.spearmen.reserve = 1
    producing_city.production.spearmen.days_remaining = 1
    production.actions.dismiss_city(production, 1, producing_city)
    production.day = 2
    production._process_settlement_turns([producing_city])
    var restock_options: Array = production.actions.city_opportunities(production, 1, producing_city)
    check.call(producing_city.production.spearmen.reserve > 1 and restock_options.has("garrison:spearmen")
        and not restock_options.has("tavern"), "production replenishment reopens only its recruitment opportunity")
    var capacity_game := Game.new()
    var capacity_city: Dictionary = capacity_game.factions[1].capital
    var visitor: Dictionary = capacity_game.selected_army(1)
    visitor.heroes[0].leadership = Game.Movement.leadership_used(visitor.troops) + 2
    capacity_game.factions[1].gold = 1000
    capacity_game.actions.dismiss_city(capacity_game, 1, capacity_city)
    var filled := capacity_game.recruit_troops(1, capacity_city.tile, "spearmen", 2, true)
    var freed := capacity_game.disband_troops(1, "spearmen", 1)
    check.call(filled and freed and capacity_game.actions.city_opportunities(capacity_game, 1, capacity_city).has("visitor:spearmen"),
        "disbanding troops reopens a dismissed recruitment opportunity when capacity returns")

static func _blocking(check: Callable) -> void:
    var g := Game.new()
    var q := g.actions
    var army := g.selected_army(1)
    var gate: Vector2i = army.tile
    q.navigate(g, 1)
    for modal in ["playback", "choice", "reward"]:
        check.call(q.navigate(g, 1, "done", modal).focus == 1 and not q.select(g, 1, gate, modal)
            and not q.request_end(g, 1, true, modal).ended, "%s blocks even confirmed advancement" % modal)
    g.locations[gate] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    army.movement_spent = Vector2i.ONE
    check.call(q.navigate(g, 1).blocked == "reward" and g.claim_chest(1, Game.ChestReward.GOLD)
        and q.navigate(g, 1).focus == gate, "an exhausted visitor resolves the chest before advancement")

static func _resume(check: Callable) -> void:
    const PATH := "user://queue-test.save"
    var g := Game.new()
    var legacy := g.snapshot()
    legacy.erase("action_navigation")
    var q := g.actions
    q.navigate(g, 1)
    q.navigate(g, 1, "done")
    var warning := q.request_end(g, 1)
    check.call(warning.warning and not warning.ended and g.player == 1, "explicit end warns about remaining cities")
    var saved := Save.write(g, false, PATH)
    var loaded := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(saved == OK and loaded.error == OK and loaded.state.actions.status(loaded.state, 1) == q.status(g, 1),
        "mid-turn save preserves Done and focus")
    check.call(q.request_end(g, 1, true).ended and g.player == 2 and q.focus == null
        and g.end_turn(2) and q.status(g, 1).entries.has(1), "confirmation advances once and clears Done")
    q.navigate(g, 1)
    check.call(g.restore_snapshot(legacy) and q.focus == null and q.status(g, 1).entries.has(1),
        "old snapshots restore with fresh navigation")

static func _scoped_end_turn(check: Callable) -> void:
    var g := Game.new()
    var q := g.actions
    q.navigate(g, g.player)
    var outgoing := g.turn_scope()
    var warning := q.request_end_for_turn(g, outgoing)
    check.call(warning.warning and not warning.ended and g.turn_scope() == outgoing,
        "scoped End Turn warns without advancing")
    check.call(q.request_end_for_turn(g, outgoing, true, "playback").blocked == "playback"
        and g.turn_scope() == outgoing, "scoped confirmation still respects mandatory blockers")
    check.call(q.request_end_for_turn(g, outgoing, true).ended and g.player != outgoing.x
        and g.day == outgoing.y, "scoped confirmation advances to the incoming faction once")

    q.navigate(g, g.player)
    var incoming := g.turn_scope()
    var before := g.snapshot()
    var duplicate := q.request_end_for_turn(g, outgoing, true)
    check.call(duplicate == {"entries": [], "blocked": "stale_turn", "required": null,
        "focus": null, "ended": false, "warning": false} and g.snapshot() == before,
        "duplicate confirmation neither advances nor leaks the incoming faction's queue")

    check.call(q.request_end_for_turn(g, incoming, true).ended and g.player == outgoing.x
        and g.day == outgoing.y + 1, "the incoming faction can advance using its own scope")
    before = g.snapshot()
    check.call(q.request_end_for_turn(g, outgoing, true).blocked == "stale_turn"
        and g.snapshot() == before, "delayed confirmation is stale even after the original faction returns")
    check.call(q.request_end_for_turn(g, g.turn_scope(), true).ended,
        "a fresh confirmation for the original faction succeeds on its new day")

static func _multiple(check: Callable) -> void:
    var g := Game.new()
    var q := g.actions
    var visitor := g.selected_army(1)
    var other := visitor.duplicate(true)
    other.heroes[0].id = 100
    other.tile += Vector2i.RIGHT
    check.call(g.add_scenario_army(1, other), "scenario adds another mobile army")
    var id := g.army_id_at(1, other.tile)
    check.call(q.navigate(g, 1).entries == [1, id, visitor.tile] and q.navigate(g, 1, "next_hero").focus == id
        and g.selected_army(1).tile == other.tile, "Next Hero cycles stable IDs before the city")
    check.call(q.navigate(g, 1, "next_city").focus == visitor.tile and g.selected_army(1) == visitor,
        "Next City reselects its visitor")
    g.locations[other.tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    check.call(q.navigate(g, 1).required == id and q.select(g, 1, id)
        and g.selected_army(1).tile == other.tile, "a decision on another army permits focusing that army")

static func _deferred_level(check: Callable) -> void:
    const PATH := "user://deferred-level-test.save"
    var g := Game.new(1, 42)
    var army := g.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    var gate: Vector2i = army.tile
    var stats := hero.duplicate(true)
    Game.Heroes.add_experience(hero, 100, g.match_seed)
    stats.experience = hero.experience
    stats.level_options = hero.level_options.duplicate()
    check.call(not stats.level_options.is_empty() and hero == stats
        and g.actions.status(g, 1).blocked.is_empty() and g.actions.select(g, 1, gate),
        "pending level choices leave applied stats and queue navigation unchanged")
    check.call(g.recruit_troops(1, gate, "spearmen", 1, true),
        "a visitor with pending level choices can recruit")
    var destination := gate + Vector2i.RIGHT
    g.locations[destination] = {"guarded": false, "artifact": Game.Artifacts.IRON_HELM}
    check.call(g.move_direction(1, Vector2i.RIGHT) and army.tile == destination
        and g.collect_artifact(1, hero.id), "pending level choices allow movement and artifact pickup")
    check.call(g.actions.request_end_for_turn(g, g.turn_scope(), true).ended
        and g.actions.request_end_for_turn(g, g.turn_scope(), true).ended and g.day == 2,
        "pending level choices survive confirmed End Turn and the next day")
    var saved := Save.write(g, false, PATH)
    var loaded := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    var ready: Array[Dictionary] = []
    if loaded.error == OK:
        ready = loaded.state.level_up_heroes(1)
    check.call(saved == OK and ready.size() == 1 and ready[0].id == hero.id
        and ready[0].level == stats.level and ready[0].level_options == stats.level_options,
        "save and resume restore the same hero's pending upgrade choices")
    if ready.size() == 1:
        var restored: Dictionary = ready.front()
        var option: String = restored.level_options.front()
        var previous := float(restored[option])
        check.call(loaded.state.level_up_hero(1, restored.id, 2, option) and restored.level == 2
            and is_equal_approx(float(restored[option]), previous + Game.Heroes.IMPROVEMENTS[option].amount),
            "only an explicit legal choice applies the deferred upgrade")
