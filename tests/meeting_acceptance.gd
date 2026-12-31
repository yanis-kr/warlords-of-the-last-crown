extends RefCounted
const Game = preload("res://scripts/core/game_state.gd")

static func run(check: Callable) -> void:
    var game := Game.new()
    var target := Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    check.call(game.add_scenario_army(1, target), "exchange fixture adds a neighboring army")
    var target_id := game.army_id_at(1, target.tile)
    var source_id: int = game.army_roster(1, 1).front()
    var source: Dictionary = game.factions[1].armies[source_id]
    source.movement_spent = Vector2i(3, 4)
    var batches := {"spearmen": {"Human": 2}}
    var before := game.snapshot()
    var offer := game.preview_troops(1, source_id, target_id, batches)
    check.call(offer.available and game.snapshot() == before, "origin-aware troop preview is side-effect free")
    check.call(game.transfer_troops(1, source_id, target_id, batches, offer).success
        and game.factions[1].armies[source_id].troops.spearmen == 6
        and game.factions[1].armies[target_id].troops.spearmen == 2
        and game.army_origins(game.factions[1].armies[target_id]).spearmen == {"Human": 2}
        and Game.Movement.stack_spent(game.factions[1].armies[target_id], "spearmen") == Vector2i(3, 4),
        "exchange conserves origins and transfers the worse fatigue without movement")
    var after := game.snapshot()
    check.call(game.transfer_troops(1, source_id, target_id, batches, offer).reason == "state_changed"
        and game.snapshot() == after, "stale troop preview fails atomically")
    game.factions[1].armies[target_id].tile = Vector2i(8, 4)
    check.call(game.preview_troops(1, source_id, target_id, batches).reason == "not_adjacent",
        "remote troop transfer is unavailable")
    game = Game.new()
    source = game.selected_army(1)
    source.heroes[0].leadership = 30
    source.heroes[0].equipment.helmet = Game.Artifacts.HELM
    source.troops = {"spearmen": 36}
    source.troop_origins = {"spearmen": {"Human": 36}}
    before = game.snapshot()
    var artifact := game.preview_artifact(1, 1, "helmet", 1, "backpack", Game.Artifacts.HELM)
    check.call(not artifact.available and artifact.reason == "capacity" and artifact.capacity == 30
        and artifact.used == 36 and artifact.shortfall == 6 and game.snapshot() == before,
        "Helm removal reports the exact leadership shortfall without mutation")
    check.call(artifact.get("message", "") == "Cannot remove Helm of Sovereignty. Removing this artifact reduces %s's leadership to 30, but their troops currently use 36. Move troops away to free at least 6 leadership first." % source.heroes[0].name,
        "Helm capacity error carries the prescribed explanation")
    source.troops.spearmen = 30
    artifact = game.preview_artifact(1, 1, "helmet", 1, "backpack", Game.Artifacts.HELM)
    check.call(artifact.available and game.change_artifact(1, 1, "helmet", 1, "backpack", Game.Artifacts.HELM, artifact).success
        and not source.heroes[0].equipment.has("helmet") and source.heroes[0].backpack.has(Game.Artifacts.HELM),
        "legal artifact unequip preserves the Crown Relic")
    after = game.snapshot()
    check.call(game.change_artifact(1, 1, "helmet", 1, "backpack", Game.Artifacts.HELM, artifact).reason == "state_changed"
        and game.snapshot() == after, "artifact confirmation rejects a stale preview atomically")
    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    check.call(game.add_scenario_army(1, target), "artifact exchange fixture has adjacent armies")
    var source_hero: Dictionary = game.selected_army(1).heroes[0]
    source_hero.equipment.helmet = Game.Artifacts.HELM
    var target_army: Dictionary = game.factions[1].armies[game.army_id_at(1, target.tile)]
    target_army.heroes[0].equipment.helmet = Game.Artifacts.IRON_HELM
    artifact = game.preview_artifact(1, 1, "helmet", 3, "helmet", Game.Artifacts.HELM)
    check.call(artifact.available and game.change_artifact(1, 1, "helmet", 3, "helmet", Game.Artifacts.HELM, artifact).success
        and target_army.heroes[0].equipment.helmet == Game.Artifacts.HELM
        and target_army.heroes[0].backpack.has(Game.Artifacts.IRON_HELM)
        and not source_hero.equipment.has("helmet"), "adjacent heroes can exchange and replace artifacts atomically")
    target_army.tile = Vector2i(8, 4)
    check.call(game.preview_artifact(1, 3, "helmet", 1, "backpack", Game.Artifacts.HELM).reason == "not_adjacent",
        "remote artifact exchange is unavailable")
    var test_hero := Game.Heroes.create(99, "Warlord", "Test")
    Game.Artifacts.receive(test_hero, Game.Artifacts.IRON_HELM)
    Game.Artifacts.receive(test_hero, Game.Artifacts.HELM)
    check.call(test_hero.equipment.helmet == Game.Artifacts.IRON_HELM and test_hero.backpack.has(Game.Artifacts.HELM),
        "incomparable artifact bonuses do not auto-replace by rarity")
    Game.Artifacts.receive(test_hero, "guard_shield")
    Game.Artifacts.receive(test_hero, Game.Artifacts.SHIELD)
    check.call(test_hero.equipment.shield == Game.Artifacts.SHIELD and test_hero.backpack.has("guard_shield"),
        "a strictly better bonus vector auto-equips")
    game = Game.new()
    source = game.selected_army(1)
    var gate: Vector2i = game.factions[1].capital.tile
    game.factions[1].capital.garrison = {}
    game.factions[1].capital.garrison_origins = {}
    source_id = game.army_roster(1, 1).front()
    source.movement_spent = Vector2i(3, 4)
    batches = {"spearmen": {"Human": 2}}
    before = game.snapshot()
    var deposit := game.preview_garrison_transfer(1, source_id, gate, false, batches)
    check.call(deposit.available and game.snapshot() == before
        and game.transfer_garrison(1, source_id, gate, false, batches, deposit).success,
        "visiting army can deposit origin batches atomically")
    source.movement_spent = Vector2i(0, 1)
    var withdraw := game.preview_garrison_transfer(1, source_id, gate, true, batches)
    check.call(withdraw.available and game.transfer_garrison(1, source_id, gate, true, batches, withdraw).success
        and Game.Movement.stack_spent(source, "spearmen") == Vector2i(3, 4), "withdrawing fatigued troops cannot refresh movement")
    source.tile += Vector2i.RIGHT
    check.call(game.preview_garrison_transfer(1, source_id, gate, true, batches).reason == "not_local",
        "garrison transfers require a physically visiting army")
    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(5, 5), {})
    check.call(game.add_scenario_army(1, target), "wall contact fixture has a diagonal army")
    source_id = game.army_roster(1, 1).front()
    target_id = game.army_id_at(1, target.tile)
    source = game.selected_army(1)
    source.tile = Vector2i(6, 4)
    source.troops = {"giant_eagles": 1}
    source.troop_origins = {"giant_eagles": {"Human": 1}}
    game._wall_access[Vector2i(5, 4)] = Game.TileAccess.WALL
    var wall_before := game.snapshot()
    check.call(game.preview_troops(1, source_id, target_id, {"giant_eagles": {"Human": 1}}).reason == "not_adjacent"
        and game.preview_artifact(1, 1, "backpack", 3, "backpack", Game.Artifacts.HELM).reason == "not_adjacent"
        and game.snapshot() == wall_before, "flight cannot exchange troops or artifacts through a wall corner")
    game = Game.new()
    source = game.selected_army(1)
    source.heroes[0].leadership = 30
    source.heroes[0].equipment.helmet = Game.Artifacts.HELM
    source.heroes[0].backpack = [Game.Artifacts.IRON_HELM]
    source.troops = {"spearmen": 36}
    artifact = game.preview_artifact(1, 1, "backpack", 1, "helmet", Game.Artifacts.IRON_HELM)
    check.call(not artifact.available and artifact.get("artifact") == Game.Artifacts.HELM
        and artifact.get("shortfall") == 6 and artifact.get("message", "").contains("Helm of Sovereignty"),
        "replacement identifies the displaced Helm in the capacity error")
    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    check.call(game.add_scenario_army(1, target) and game.add_scenario_army(1,
        Game.Scenario.create_warlord_army(4, Vector2i(6, 4), {})), "fatigue relay fixture has three armies")
    source_id = game.army_roster(1, 1)[0]
    target_id = game.army_id_at(1, Vector2i(5, 4))
    var third_id := game.army_id_at(1, Vector2i(6, 4))
    source = game.factions[1].armies[source_id]
    source.movement_spent = Vector2i(3, 4)
    game._targeted_attacks[1] = {"army": source_id, "target": {"kind": "neutral"}}
    batches = {"spearmen": {"Human": 2}}
    offer = game.preview_troops(1, source_id, target_id, batches)
    var first_transfer := game.transfer_troops(1, source_id, target_id, batches, offer)
    offer = game.preview_troops(1, target_id, third_id, batches)
    var second_transfer := game.transfer_troops(1, target_id, third_id, batches, offer)
    check.call(first_transfer.success and second_transfer.success
        and first_transfer.invalidated_orders == ["targeted_attack"]
        and first_transfer.selection_successor == source_id and first_transfer.refreshed.has(target_id)
        and Game.Movement.stack_spent(game.factions[1].armies[third_id], "spearmen") == Vector2i(3, 4),
        "a relay of transferred troops retains the worst fatigue")
    source.troops = {"spearmen": 50}
    source.troop_origins = {"spearmen": {"Human": 50}}
    offer = game.preview_troops(1, source_id, target_id, batches)
    check.call(offer.available, "an overcapacity army may transfer troops out to reduce overflow")
    game.locations[source.tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    offer = game.preview_troops(1, source_id, target_id, batches)
    before = game.snapshot()
    check.call(game.transfer_troops(1, source_id, target_id, batches, offer).reason == "mandatory_decision"
        and game.snapshot() == before, "a mandatory decision blocks an otherwise legal exchange atomically")

    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    game.add_scenario_army(1, target)
    source = game.selected_army(1)
    source.heroes[0].leadership = 30
    source.heroes[0].equipment.helmet = Game.Artifacts.HELM
    source.troops = {"spearmen": 36}
    game.factions[1].armies[game.army_id_at(1, target.tile)].heroes[0].equipment.helmet = Game.Artifacts.IRON_HELM
    artifact = game.preview_artifact(1, 1, "helmet", 3, "helmet", Game.Artifacts.HELM)
    check.call(not artifact.available and artifact.get("artifact") == Game.Artifacts.HELM
        and artifact.get("shortfall") == 6, "cross-army capacity errors identify the source Helm")
    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    game.add_scenario_army(1, target)
    source_id = game.army_roster(1, 1).front()
    target_id = game.army_id_at(1, target.tile)
    game.selected_army(1).heroes[0].equipment.helmet = Game.Artifacts.HELM
    game.end_turn(1)
    before = game.snapshot()
    var inactive_troops := game.preview_troops(1, source_id, target_id, {"spearmen": {"Human": 1}}, 1)
    var inactive_artifact := game.preview_artifact(1, 1, "helmet", 3, "backpack", Game.Artifacts.HELM, 1)
    check.call(inactive_troops.available and inactive_artifact.available
        and not game.preview_troops(1, source_id, target_id, {"spearmen": {"Human": 1}}, 2).available
        and game.snapshot() == before,
        "owner can inspect inactive entities without disclosing them to another viewer")
    check.call(not game.change_artifact(1, 1, "helmet", 3, "backpack", Game.Artifacts.HELM, inactive_artifact).success
        and game.snapshot() == before, "inactive inspection cannot authorize a mutation")
    var old_save := game.snapshot()
    old_save.meet_approaches = {1: {"source": source_id, "target": target_id, "target_tile": target.tile,
        "contact": Vector2i(4, 4), "route": {}, "needs_confirmation": false}}
    var restored := Game.new()
    check.call(restored.restore_snapshot(old_save) and restored.snapshot() == game.snapshot(),
        "a save with an unfinished meeting order loads, and the order is forgotten")
