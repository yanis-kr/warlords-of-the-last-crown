extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Sites = Game.Scenario
const Save = preload("res://scripts/core/campaign_save.gd")
const Start := Vector2i(7, 8)
const Target := Vector2i(14, 8)

static func run(check: Callable) -> void:
    _knowledge_and_consent(check)
    _dig_stop(check)
    _approach_and_resume(check)
    _persistent_intent(check)
    _persistent_guardians(check)
    _guardians(check)
    _required_reward(check)
    _neutral_targets(check)
    _neutral_contact_terrain(check)

static func _fixture() -> Game:
    var game := Game.new(1, 42)
    game.locations.clear()
    game.factions[1].scouted_landmarks.clear()
    for tile in game.terrain:
        game.terrain[tile] = Game.Movement.Terrain.GRASSLAND
    for x in range(5, 21):
        for y in range(5, 12):
            game.terrain[Vector2i(x, y)] = Game.Movement.Terrain.MOUNTAINS
        var road := Vector2i(x, 8)
        game.terrain[road] = Game.Movement.Terrain.ROAD
        game._explored[1][road] = true
    var scout := Vector2i(17, 9)
    game.terrain[scout] = Game.Movement.Terrain.GRASSLAND
    game.selected_army(1).tile = Start
    game.selected_army(1).troops = {"dragons": 2}
    game.selected_army(1).heroes[0].scouting = 5
    game.selected_army(2).tile = Target
    game.selected_army(2).troops = {"spearmen": 3}
    game.add_scenario_army(1, Sites.create_warlord_army(3, scout, {}))
    game._update_scouting(1)
    return game

static func _knowledge_and_consent(check: Callable) -> void:
    var game := _fixture()
    var before := game.snapshot()
    var distant := game.preview_targeted_attack(1, Target, 13)
    check.call(game.tile_visibility(1, Target) == Game.Visibility.VISIBLE
        and distant.get("prediction", {}).get("tier", -1) == Game.CombatPrediction.Tier.POOR
        and distant.prediction.enemy == {"troops": {"unknown": [1, 20]}, "heroes": [{}]}
        and game.snapshot() == before, "another friendly scout reveals the target but grants only Poor disclosure")
    game.selected_army(2).troops = {"archers": 4}
    game.selected_army(2).heroes[0].level = 7
    check.call(game.preview_targeted_attack(1, Target, 13) == distant,
        "hidden composition and stats in the same disclosed band cannot change an order")
    var other := Vector2i(11, 8)
    check.call(game.add_scenario_army(2, Sites.create_warlord_army(4, other, {"spearmen": 1})),
        "the second named target was placed")
    var different := game.preview_targeted_attack(1, other, 13)
    before = game.snapshot()
    check.call(different.get("target", {}) != distant.target and different.prediction.tier == Game.CombatPrediction.Tier.EXCELLENT
        and game.commit_targeted_attack(1, other, distant).status == "stale"
        and game.commit_targeted_attack(1, other, {}).status == "unconfirmed" and game.snapshot() == before,
        "cancel and a confirmation for a different army cannot spend movement or advance RNG")
    game.selected_army(2).tile = Target + Vector2i.RIGHT
    game._update_scouting(1)
    before = game.snapshot()
    check.call(game.commit_targeted_attack(1, Target, distant).status == "stale"
        and game.snapshot() == before, "a moved target invalidates the confirmed identity without taking a step")
    game.factions[2].armies[different.target.army].troops = {"spearmen": 2}
    before = game.snapshot()
    check.call(game.commit_targeted_attack(1, other, different).status == "stale" and game.snapshot() == before,
        "a changed disclosed prediction requires renewed consent")

    var adjacent := _fixture()
    var attacker := adjacent.selected_army(1)
    attacker.tile = Target + Vector2i.LEFT
    attacker.heroes[0].scouting = 2
    adjacent._update_scouting(1)
    Game.Heroes.add_experience(attacker.heroes[0], 100, adjacent.match_seed)
    var consent := adjacent.preview_targeted_attack(1, Target)
    check.call(consent.status == "ready" and not attacker.heroes[0].level_options.is_empty(),
        "pending level choices allow a targeted attack preview")
    attacker.troops.dragons += 1
    before = adjacent.snapshot()
    check.call(consent.force.troops.dragons == 2
        and adjacent.attack_prediction(1, Target) == consent.prediction
        and adjacent.commit_targeted_attack(1, Target, consent).status == "stale"
        and adjacent.snapshot() == before, "a changed friendly army invalidates consent even within the same forecast bands")
    attacker.troops.dragons -= 1
    check.call(adjacent.commit_targeted_attack(1, Target, consent).status == "attacked",
        "pending level choices allow a confirmed targeted attack")

static func _approach_and_resume(check: Callable) -> void:
    var game := _fixture()
    var army := game.selected_army(1)
    army.movement_spent = Vector2i(1, 1)
    var before := game.snapshot()
    var insufficient := game.preview_targeted_attack(1, Target)
    check.call(insufficient.status == "insufficient" and game.commit_targeted_attack(1, Target, insufficient).status == "insufficient"
        and game.snapshot() == before, "an unaffordable first step leaves the state unchanged")
    var allowance := Game.Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    var long_route := game.preview_targeted_attack(1, Target)
    var result := game.commit_targeted_attack(1, Target, long_route)
    check.call(result.status == "day_stop" and game.battle_count == 0
        and army.tile == long_route.route.stops.front().tile, "the approach stops on its scheduled turn boundary")
    const PATH := "user://targeted-attack-acceptance.save"
    var written := Save.write(game, true, PATH)
    var restored := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(written == OK and restored.error == OK and restored.state.snapshot() == game.snapshot(),
        "save and resume preserves the approach stopping tile and movement")
    if restored.error != OK:
        return
    var copy: Game = restored.state
    var legacy := game.snapshot()
    legacy.erase("targeted_attacks")
    var payload := var_to_bytes({"campaign": legacy, "awaiting_handoff": true,
        "footprint_cells": Game.Footprints.build(legacy, game.scenario_id, game.map_size, true)})
    var file := FileAccess.open(PATH, FileAccess.WRITE)
    file.store_32(Save.MAGIC)
    file.store_32(Save.FOOTPRINT_VERSION)
    file.store_buffer(Save._digest(payload))
    file.store_buffer(payload)
    file.close()
    var old := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(old.error == OK and old.state.targeted_attack_intent(1).is_empty(),
        "a version seven save resumes without a targeted intent")
    for g in [game, copy]:
        g.end_turn(1)
        g.end_turn(2)
    before = game.snapshot()
    check.call(game.commit_targeted_attack(1, Target, long_route).status == "stale" and game.snapshot() == before,
        "an earlier day's confirmation cannot execute after handoff")
    var next := game.preview_targeted_attack(1, Target, 13)
    var resumed := copy.preview_targeted_attack(1, Target, 13)
    var first := game.commit_targeted_attack(1, Target, next)
    var second := copy.commit_targeted_attack(1, Target, resumed)
    check.call(next == resumed and first == second and first.status == "reconfirm" and game.battle_count == 0
        and first.preview.prediction.tier == Game.CombatPrediction.Tier.EXCELLENT,
        "both approaches reach contact and pause when increased disclosure changes the forecast")
    if first.status != "reconfirm":
        return
    first = game.commit_targeted_attack(1, Target, first.preview)
    second = copy.commit_targeted_attack(1, Target, second.preview)
    check.call(first.status == "attacked" and first == second and game.battle_count == 1
        and game.snapshot() == copy.snapshot(), "confirmed contact resolves through the same deterministic battle RNG after resume")

static func _persistent_intent(check: Callable) -> void:
    var game := _fixture()
    var army := game.selected_army(1)
    army.heroes[0].scouting = 9
    var allowance := Game.Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    var order := game.preview_targeted_attack(1, Target, 13)
    var stopped := game.commit_targeted_attack(1, Target, order)
    check.call(stopped.status == "day_stop" and game.player == 1 and game.day == 1
        and game.targeted_attack_intent(1) == {"army": order.army, "target": order.target},
        "confirmed approach stores the named intent without ending the turn")
    const PATH := "user://persistent-targeted-attack.save"
    var written := Save.write(game, true, PATH)
    var restored := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(written == OK and restored.error == OK, "saved intent can be reloaded")
    if restored.error != OK:
        return
    var copy: Game = restored.state
    for state: Game in [game, copy]:
        state.end_turn(1)
        check.call(state.continue_targeted_attack(1).status == "inactive"
            and not state.cancel_targeted_attack(1), "the next faction cannot execute or cancel this order")
        state.end_turn(2)
        check.call(state.selected_army(1).tile == stopped.tile and state.battle_count == 0,
            "turn handoff gives control back before the confirmed approach can advance")
    var changed := Game.new()
    changed.restore_snapshot(game.snapshot())
    changed.selected_army(2).tile += Vector2i.RIGHT
    changed._update_scouting(1)
    var invalid := changed.continue_targeted_attack(1)
    check.call(invalid.status == "reconfirm" and invalid.preview.status == "missing"
        and changed.selected_army(1).tile == stopped.tile and changed.battle_count == 0,
        "a moved target needs fresh consent without revealing its new location")
    changed.selected_army(2).tile = Target
    changed._update_scouting(1)
    check.call(changed.continue_targeted_attack(1).status == "reconfirm",
        "restoring the original position cannot reactivate consent after a material change")
    check.call(changed.cancel_targeted_attack(1) and changed.targeted_attack_intent(1).is_empty()
        and changed.continue_targeted_attack(1).status == "no_intent" and changed.battle_count == 0,
        "explicit cancellation prevents further progress")
    for change in ["missing", "forecast", "force", "selection", "route"]:
        changed.restore_snapshot(game.snapshot())
        match change:
            "missing":
                changed.factions[2].armies.erase(order.target.army)
            "forecast":
                changed.selected_army(2).troops = {"spearmen": 80}
            "force":
                changed.selected_army(1).troops.dragons += 1
            "selection":
                changed.select_army(1, changed.factions[1].armies.keys().back())
            "route":
                var stop: Vector2i = order.route.path[order.route.today]
                changed.locations[stop] = {"name": "New reward stop", "guarded": false,
                    "chest": {"gold": 25, "experience": 10}}
        var halted := changed.continue_targeted_attack(1)
        check.call(halted.status == "reconfirm" and changed.factions[1].armies[order.army].tile == stopped.tile
            and changed.battle_count == 0, "persistent intent pauses after a change to %s" % change)
    var live := game.continue_targeted_attack(1)
    var resumed := copy.continue_targeted_attack(1)
    check.call(live.status == "attacked" and live == resumed and game.battle_count == 1
        and game.snapshot() == copy.snapshot() and game.targeted_attack_intent(1).is_empty(),
        "unchanged consent reaches combat explicitly and preserves battle RNG across reload")

static func _persistent_guardians(check: Callable) -> void:
    var game := _fixture()
    var army := game.selected_army(1)
    army.heroes[0].scouting = 0
    army.troops = {"spearmen": 26}
    var allowance := Game.Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    var order := game.preview_targeted_attack(1, Target)
    var stopped := game.commit_targeted_attack(1, Target, order)
    check.call(stopped.status == "day_stop", "the guardian fixture starts with a confirmed day stop")
    if stopped.status != "day_stop":
        return
    game.end_turn(1)
    game.end_turn(2)
    var guard: Vector2i = stopped.tile + Vector2i(1, -1)
    game.terrain[guard] = Game.Movement.Terrain.GRASSLAND
    game.locations[guard] = _hostile_guard("Patrol")
    var known := Game.new()
    known.restore_snapshot(game.snapshot())
    known._explored[1][guard] = true
    known.factions[1].scouted_landmarks[guard] = {"kind": Game.Landmark.OTHER,
        "guarded": true, "hostile": true, "flying": false}
    var paused := known.continue_targeted_attack(1)
    check.call(paused.status == "reconfirm" and known.selected_army(1).tile == stopped.tile
        and known.battle_count == 0, "known intervening guardian requires separate permission")
    var surprised := game.continue_targeted_attack(1)
    check.call(surprised.status == "intercepted" and surprised.reports[0].guardian_tile == guard
        and game.battle_count == 1 and game.targeted_attack_intent(1).is_empty(),
        "unseen intervening guardian engages through the normal mandatory interception")

static func _guardians(check: Callable) -> void:
    const GUARD := Vector2i(8, 7)
    var game := _fixture()
    game.selected_army(1).troops = {"spearmen": 26}
    var order := game.preview_targeted_attack(1, Target)
    game.terrain[GUARD] = Game.Movement.Terrain.GRASSLAND
    game.locations[GUARD] = {"name": "Patrol", "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true}
    game._update_scouting(1)
    var before := game.snapshot()
    var blocked := game.preview_targeted_attack(1, Target)
    check.call(order.status in ["ready", "approach"] and blocked.status == "blocked"
        and game.commit_targeted_attack(1, Target, order).status == "stale" and game.snapshot() == before,
        "a newly known guardian blocks the approach without authorizing the unrelated encounter")
    game.selected_army(1).heroes[0].scouting = 0
    game.factions[1].scouted_landmarks.erase(GUARD)
    game._explored[1].erase(GUARD)
    game._update_scouting(1)
    order = game.preview_targeted_attack(1, Target)
    var intercepted := game.commit_targeted_attack(1, Target, order)
    check.call(intercepted.status == "intercepted" and intercepted.reports.size() == 1
        and intercepted.reports[0].guardian_tile == GUARD and game.battle_count == 1
        and game.selected_army(2).tile == Target, "a surprise interception occurs and never chains into the named attack")

    game = _fixture()
    var landing_guard := Target + Vector2i.DOWN
    game.terrain[landing_guard] = Game.Movement.Terrain.GRASSLAND
    game.locations[landing_guard] = {"name": "Patrol", "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true}
    game._update_scouting(1)
    var landing := game.preview_targeted_attack(1, Target)
    before = game.snapshot()
    check.call(landing.status == "blocked" and game.commit_targeted_attack(1, Target, landing).status == "blocked"
        and game.snapshot() == before, "attacking the named army cannot authorize a known guardian at its landing tile")

static func _required_reward(check: Callable) -> void:
    var game := _fixture()
    var army := game.selected_army(1)
    army.troops = {"spearmen": 20}
    army.tile = Target + Vector2i.LEFT * 2
    var chest := Target + Vector2i.LEFT
    game.locations[chest] = {"name": "Treasure", "guarded": false, "chest": {"gold": 25, "experience": 10}}
    game._update_scouting(1)
    var fight := Game.new()
    fight.restore_snapshot(game.snapshot())
    check.call(fight.commit_targeted_attack(1, Target, fight.preview_targeted_attack(1, Target)).status == "attacked"
        and fight.battle_count == 1 and fight.selected_army(1).tile == chest and not fight.chest_rewards(1).is_empty(),
        "a chest beside a rival army waits until its battle is over")
    # Troops posted in a tower have no zone, so there the chest comes first.
    game.selected_army(2).tile += Vector2i.RIGHT * 4
    game._towers[Target] = preload("res://tests/watch_edges_acceptance.gd")._tower(2, Vector2i.DOWN)
    game._update_scouting(1)
    var order := game.preview_targeted_attack(1, Target)
    var reached := game.commit_targeted_attack(1, Target, order)
    var before := game.snapshot()
    check.call(reached.status == "pending" and reached.reason == "reward" and army.tile == chest
        and game.battle_count == 0 and not game.chest_rewards(1).is_empty()
        and game.commit_targeted_attack(1, Target, reached.preview).status == "pending"
        and game.snapshot() == before, "an approach stops for a mandatory chest choice before the named battle")
    check.call(game.claim_chest(1, Game.ChestReward.GOLD)
        and game.commit_targeted_attack(1, Target, reached.preview).status == "stale",
        "the resolved reward needs fresh combat consent")

static func _neutral_targets(check: Callable) -> void:
    var game := _fixture()
    game.selected_army(2).tile += Vector2i.RIGHT * 4
    game.locations[Target] = _hostile_guard("Named guard")
    game._update_scouting(1)
    var order := game.preview_targeted_attack(1, Target, 13)
    check.call(order.get("target", {}) == {"kind": "neutral", "tile": Target, "name": "Named guard"}
        and order.prediction.tier == Game.CombatPrediction.Tier.POOR and order.enters_zone
        and order.route.encounters == [Target], "a distant neutral can be named with a fog-safe forecast and zone approach")
    if order.status not in ["ready", "approach"]:
        return
    var result := game.commit_targeted_attack(1, Target, order)
    check.call(result.status == "reconfirm" and game.battle_count == 0
        and result.preview.prediction.tier == Game.CombatPrediction.Tier.EXCELLENT,
        "a distant neutral approach pauses before entering the named zone when disclosure changes")
    if result.status != "reconfirm":
        return
    result = game.commit_targeted_attack(1, Target, result.preview)
    check.call(result.status == "attacked" and result.battle.guardian_tile == Target
        and game.battle_count == 1 and not game.locations.has(Target),
        "renewed consent engages only the named neutral through ordinary zone rules")
    _overlapping_neutrals(check, true)
    _overlapping_neutrals(check, false)
    game = _fixture()
    game.selected_army(2).tile += Vector2i.RIGHT * 4
    game.locations[Target] = _hostile_guard("Recruitable")
    game.locations[Target].join_offer = "free"
    game._update_scouting(1)
    check.call(game.preview_targeted_attack(1, Target).status == "missing",
        "a nonhostile neutral recruitment offer is ineligible for targeted attack")

static func _overlapping_neutrals(check: Callable, known: bool) -> void:
    const SIDE := Target + Vector2i(-1, -1)
    var game := _fixture()
    game.selected_army(2).tile += Vector2i.RIGHT * 4
    var army := game.selected_army(1)
    army.tile = Target + Vector2i.LEFT
    game.terrain[SIDE] = Game.Movement.Terrain.GRASSLAND
    game.locations[Target] = _hostile_guard("Named guard")
    game.locations[SIDE] = _hostile_guard("Other guard")
    game._update_scouting(1)
    if not known:
        game._visible[1].erase(SIDE)
        game._explored[1].erase(SIDE)
        game.factions[1].scouted_landmarks.erase(SIDE)
    var before := game.snapshot()
    var order := game.preview_targeted_attack(1, Target)
    var result := game.commit_targeted_attack(1, Target, order)
    if known:
        check.call(order.status == "blocked" and order.reason == "guardian" and order.guardians == [SIDE]
            and result.status == "blocked" and not game.can_attack_neutral(1, Target) and game.attack_neutral(1, Target).is_empty()
            and game.snapshot() == before, "an adjacent named attack cannot authorize a known overlapping guardian")
        game.locations.erase(SIDE)
        game._update_scouting(1)
        check.call(game.commit_targeted_attack(1, Target, order).status == "stale" and game.battle_count == 0,
            "clearing an unrelated guardian requires a fresh confirmation")
    else:
        check.call(result.status == "attacked" and result.battle.interceptions.size() == 1
            and result.battle.interceptions[0].guardian_tile == SIDE and game.battle_count == 2,
            "an unseen overlapping guardian still intercepts after the named adjacent attack")

static func _hostile_guard(label: String) -> Dictionary:
    return {"name": label, "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true}

static func _neutral_contact_terrain(check: Callable) -> void:
    var game := _fixture()
    game.selected_army(2).tile += Vector2i.RIGHT * 4
    var attacker := game.selected_army(1)
    attacker.troops = {"giant_eagles": 1}
    game.locations[Target] = _hostile_guard("Flying guard")
    game.locations[Target].guardians = {"giant_eagles": 6}
    for direction: Vector2i in Game.Movement.DIRECTIONS:
        game.terrain[Target + direction] = Game.Movement.Terrain.WATER
    game._update_scouting(1)
    var order := game.preview_targeted_attack(1, Target, 13)
    var expected := Game.CombatPrediction.predict(attacker, {"troops": {"unknown": [1, 20]}, "heroes": []},
        Game.CombatPrediction.Tier.POOR, 13, 0, false, false)
    check.call(order.get("enters_zone", false) and game.terrain[order.approach] == Game.Movement.Terrain.WATER
        and order.prediction == expected and order.prediction != game.attack_prediction(1, Target, 13),
        "zone forecasts use the aerial trigger terrain instead of the guardian's ground tile")

static func _dig_stop(check: Callable) -> void:
    for resume in [true, false]:
        var game := _fixture()
        game.burial_tile = Start + Vector2i.RIGHT
        for index in game.fragment_total():
            game.factions[1].fragments[Vector2i(index, 0)] = true
        var preview := game.preview_targeted_attack(1, Target, 13)
        var result := game.commit_targeted_attack(1, Target, preview)
        check.call(result.status == "dig_stop" and game.selected_army(1).tile == game.burial_tile
            and game.battle_count == 0, "a targeted attack pauses on a revealed excavation site")
        if resume:
            var next := game.continue_targeted_attack(1)
            check.call(next.status in ["reconfirm", "attacked", "day_stop"]
                and next.status != "dig_stop", "resuming preserves attack consent and does not prompt twice")
        else:
            check.call(game.cancel_targeted_attack(1) and game.targeted_attack_intent(1).is_empty(),
                "Stop Here discards the pending attack")
