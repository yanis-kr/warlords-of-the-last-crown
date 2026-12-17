extends RefCounted
const Game = preload("res://scripts/core/game_state.gd")

static func run(check: Callable) -> void:
    var game := Game.new()
    var target := Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    check.call(game.add_scenario_army(1, target), "meeting fixture adds a nearby friendly army")
    var target_id := game.army_id_at(1, target.tile)
    var source_id: int = game.army_roster(1, 1).front()
    game.selected_army(1).movement_spent = Vector2i(1, 1)
    var before := game.snapshot()
    var preview := game.preview_meet(1, source_id, target_id)
    check.call(preview.available and preview.approaches.front().tile == Vector2i(4, 4)
        and preview.approaches.front().cost == 0 and preview.merge_reason == "insufficient_movement"
        and game.snapshot() == before,
        "adjacent exhausted armies can preview a free meeting without changing state")
    check.call(game.approach_meet(1, source_id, target_id, Vector2i(4, 4), preview).status == "meeting"
        and game.snapshot() == before, "meeting does not merge armies or spend movement")
    target = game.factions[1].armies[target_id]
    target.tile = Vector2i(6, 4)
    var changed := game.snapshot()
    check.call(game.approach_meet(1, source_id, target_id, Vector2i(4, 4), preview).status == "state_changed"
        and game.snapshot() == changed, "a changed target rejects the stale meeting atomically")
    check.call(not game.preview_meet(2, source_id, target_id).available,
        "another faction cannot inspect private meeting entities")
    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    check.call(game.add_scenario_army(1, target), "exchange fixture adds a neighboring army")
    target_id = game.army_id_at(1, target.tile)
    source_id = game.army_roster(1, 1).front()
    var source: Dictionary = game.factions[1].armies[source_id]
    source.movement_spent = Vector2i(3, 4)
    var batches := {"spearmen": {"Human": 2}}
    before = game.snapshot()
    var offer := game.preview_troops(1, source_id, target_id, batches)
    check.call(offer.available and game.snapshot() == before, "origin-aware troop preview is side-effect free")
    check.call(game.transfer_troops(1, source_id, target_id, batches, offer).success
        and game.factions[1].armies[source_id].troops.spearmen == 6
        and game.factions[1].armies[target_id].troops.spearmen == 2
        and game.army_origins(game.factions[1].armies[target_id]).spearmen == {"Human": 2}
        and game.factions[1].armies[target_id].movement_spent == Vector2i(3, 4),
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
    check.call(artifact.get("message", "") == "Cannot remove Helm of Sovereignty. Removing this artifact reduces leadership capacity to 30, but your army currently uses 36. Transfer troops out of the army to free at least 6 leadership capacity first.",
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
        and source.movement_spent == Vector2i(3, 4), "withdrawing fatigued troops cannot refresh movement")
    source.tile += Vector2i.RIGHT
    check.call(game.preview_garrison_transfer(1, source_id, gate, true, batches).reason == "not_local",
        "garrison transfers require a physically visiting army")
    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(8, 4), {})
    check.call(game.add_scenario_army(1, target), "distant meeting fixture adds the target")
    source_id = game.army_roster(1, 1).front()
    target_id = game.army_id_at(1, target.tile)
    preview = game.preview_meet(1, source_id, target_id)
    before = game.snapshot()
    check.call(preview.available and not preview.approaches.is_empty() and game.snapshot() == before,
        "distant meeting preview is deterministic and side-effect free")
    if preview.available:
        var contact: Vector2i = preview.approaches.front().tile
        var met := game.approach_meet(1, source_id, target_id, contact, preview)
        check.call(met.status == "meeting" and game.factions[1].armies[source_id].tile == contact
            and game.factions[1].armies[target_id].tile == target.tile
            and game.factions[1].armies.size() == 2,
            "explicit approach reaches an adjacent contact without entering or merging the target")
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
    check.call(game.preview_meet(1, source_id, target_id).merge_reason == "requires_contact"
        and game.preview_troops(1, source_id, target_id, {"giant_eagles": {"Human": 1}}).reason == "not_adjacent"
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
    target = Game.Scenario.create_warlord_army(3, Vector2i(8, 4), {})
    check.call(game.add_scenario_army(1, target), "persistent meeting fixture adds a distant target")
    source_id = game.army_roster(1, 1).front()
    target_id = game.army_id_at(1, target.tile)
    source = game.factions[1].armies[source_id]
    var allowance := Game.Movement.army_allowance(source)
    source.movement_spent = Vector2i(allowance - 4, allowance)
    preview = game.preview_meet(1, source_id, target_id)
    var first_contact: Vector2i = preview.approaches.front().tile
    var stopped := game.approach_meet(1, source_id, target_id, first_contact, preview)
    check.call(stopped.status == "day_stop" and game._meet_approaches.has(1),
        "unfinished approach stores the named meeting intent")
    var moved_and_returned := Game.new()
    check.call(moved_and_returned.restore_snapshot(game.snapshot()) and moved_and_returned.select_army(1, target_id)
        and moved_and_returned.move_direction(1, Vector2i.RIGHT) and moved_and_returned.move_direction(1, Vector2i.LEFT),
        "meeting target can move away and return before continuation")
    var moved_copy := Game.new()
    check.call(moved_copy.restore_snapshot(moved_and_returned.snapshot())
        and moved_copy.continue_meet(1).status == "reconfirm",
        "moving away and back remains invalidated after save-state restoration")
    var save_path := "user://meeting-intent-%d.save" % Time.get_ticks_usec()
    var saved := preload("res://scripts/core/campaign_save.gd").write(game, false, save_path)
    var loaded := preload("res://scripts/core/campaign_save.gd").read(save_path)
    DirAccess.remove_absolute(save_path)
    check.call(saved == OK and loaded.error == OK and loaded.state.snapshot() == game.snapshot(),
        "unfinished meeting intent survives a save round trip")
    if loaded.error == OK:
        var changed_target := Game.new()
        check.call(changed_target.restore_snapshot(game.snapshot()), "the pending meeting can be cloned")
        changed_target.end_turn(1)
        changed_target.end_turn(2)
        changed_target.factions[1].armies[target_id].tile += Vector2i.RIGHT
        var halted := changed_target.continue_meet(1)
        changed_target.factions[1].armies[target_id].tile -= Vector2i.RIGHT
        check.call(halted.status == "reconfirm" and changed_target.continue_meet(1).status == "reconfirm"
            and changed_target.cancel_meet(1), "a moved target requires renewed meeting even if it returns")
        var copy: Game = loaded.state
        game.end_turn(1)
        game.end_turn(2)
        copy.end_turn(1)
        copy.end_turn(2)
        var resumed := game.continue_meet(1)
        var resumed_copy := copy.continue_meet(1)
        check.call(resumed.status == "meeting" and resumed == resumed_copy and game.snapshot() == copy.snapshot(),
            "resumed meeting reaches the same contact after reload")
    game = preload("res://tests/guardian_acceptance.gd")._field()
    source = game.selected_army(1)
    source_id = game.army_roster(1, 1).front()
    for x in range(7, 15):
        for y in range(5, 12):
            game.terrain[Vector2i(x, y)] = Game.Movement.Terrain.GRASSLAND if y == 8 else Game.Movement.Terrain.MOUNTAINS
            game._explored[1][Vector2i(x, y)] = true
    var guard := Vector2i(11, 7)
    game.terrain[guard] = Game.Movement.Terrain.GRASSLAND
    game.locations[guard] = preload("res://tests/guardian_acceptance.gd")._guard()
    target = Game.Scenario.create_warlord_army(3, Vector2i(13, 8), {})
    check.call(game.add_scenario_army(1, target), "guardian meeting fixture adds the target")
    target_id = game.army_id_at(1, target.tile)
    game._update_scouting(1)
    preview = game.preview_meet(1, source_id, target_id)
    if preview.available:
        var guarded_contact: Vector2i = preview.approaches.front().tile
        before = game.snapshot()
        check.call(game.approach_meet(1, source_id, target_id, guarded_contact, preview).status == "encounter"
            and game.snapshot() == before, "known guardian requires consent before approach")
        var encounter := game.approach_meet(1, source_id, target_id, guarded_contact, preview, true)
        check.call(encounter.status == "intercepted" and game.battle_count == 1
            and game.factions[1].armies[target_id].tile == target.tile,
            "confirmed guardian encounter interrupts the meeting before contact")
    else:
        check.call(false, "guardian meeting route is available for preview")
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
        and game.factions[1].armies[third_id].movement_spent == Vector2i(3, 4),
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

    var visible := preload("res://tests/guardian_acceptance.gd")._field()
    var hidden := preload("res://tests/guardian_acceptance.gd")._field()
    for state: Game in [visible, hidden]:
        target = Game.Scenario.create_warlord_army(3, Vector2i(13, 8), {})
        state.add_scenario_army(1, target)
        state._explored[1][Vector2i(11, 8)] = true
        state._visible[1].erase(Vector2i(11, 8))
    hidden.selected_army(2).tile = Vector2i(11, 8)
    source_id = visible.army_roster(1, 1).front()
    target_id = visible.army_id_at(1, Vector2i(13, 8))
    check.call(visible.preview_meet(1, source_id, target_id) == hidden.preview_meet(1, source_id, target_id),
        "meeting previews do not reveal an unseen occupant")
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
    game = preload("res://tests/guardian_acceptance.gd")._field()
    source_id = game.army_roster(1, 1).front()
    target = Game.Scenario.create_warlord_army(3, Vector2i(11, 9), {})
    check.call(game.add_scenario_army(1, target), "contact revalidation fixture adds the target")
    target_id = game.army_id_at(1, target.tile)
    var wall := Vector2i(11, 8)
    var cells := game.footprint_cells.duplicate()
    cells[wall] = Vector2i(12, 8)
    game.footprint_cells = cells
    game._visible[1].erase(wall)
    game._explored[1].erase(wall)
    preview = game.preview_meet(1, source_id, target_id)
    var candidates: Array = preview.approaches.filter(func(option: Dictionary) -> bool: return option.tile == Vector2i(10, 8))
    check.call(not candidates.is_empty(), "unseen wall does not leak into the approach preview")
    if not candidates.is_empty():
        var arrived := game.approach_meet(1, source_id, target_id, Vector2i(10, 8), preview)
        check.call(arrived.status == "reconfirm", "arrival revalidates contact after discovering a wall")
    game = Game.new()
    target = Game.Scenario.create_warlord_army(3, Vector2i(5, 4), {})
    game.add_scenario_army(1, target)
    source_id = game.army_roster(1, 1).front()
    target_id = game.army_id_at(1, target.tile)
    game.selected_army(1).heroes[0].equipment.helmet = Game.Artifacts.HELM
    game.end_turn(1)
    before = game.snapshot()
    var inactive_meet := game.preview_meet(1, source_id, target_id, 1)
    var inactive_troops := game.preview_troops(1, source_id, target_id, {"spearmen": {"Human": 1}}, 1)
    var inactive_artifact := game.preview_artifact(1, 1, "helmet", 3, "backpack", Game.Artifacts.HELM, 1)
    check.call(inactive_meet.available and inactive_troops.available and inactive_artifact.available
        and not game.preview_meet(1, source_id, target_id, 2).available and game.snapshot() == before,
        "owner can inspect inactive entities without disclosing them to another viewer")
    check.call(not game.change_artifact(1, 1, "helmet", 3, "backpack", Game.Artifacts.HELM, inactive_artifact).success
        and game.snapshot() == before, "inactive inspection cannot authorize a mutation")
