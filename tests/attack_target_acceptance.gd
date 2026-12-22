extends RefCounted

const Tap = preload("res://tests/tap.gd")

const Game = preload("res://scripts/core/game_state.gd")
const FieldFixture = preload("res://tests/targeted_attack_acceptance.gd")

static func run(tree: SceneTree, check: Callable) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://attack-target-test.save"
    tree.root.add_child(instance)
    await tree.process_frame
    instance._start_tutorial()
    var game = instance.state
    var army: Dictionary = game.selected_army(1)
    army.tile = Vector2i(10, 16)
    var east: Vector2i = army.tile + Vector2i.RIGHT
    var west: Vector2i = army.tile + Vector2i.LEFT
    for target: Vector2i in [east, west]:
        game.terrain[target] = Game.Movement.Terrain.GRASSLAND
        game.locations[target] = {"name": "East Guard" if target == east else "West Guard",
            "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true}
    game._update_scouting(1)
    instance.board.selected = true
    instance._refresh()
    await tree.process_frame
    var before: Dictionary = game.snapshot()
    check.call(instance.direction_buttons[Vector2i.RIGHT].icon != null
        and instance.direction_buttons[Vector2i.LEFT].icon != null,
        "each adjacent hostile target marks its own direction control")
    instance.direction_buttons[Vector2i.RIGHT].pressed.emit()
    check.call(instance.attack_confirmation.visible and instance.attack_tile == east
        and instance.attack_confirmation.title_label.text.contains("East Guard") and game.snapshot() == before,
        "east direction opens its target-specific confirmation without changing the campaign")
    instance.attack_confirmation.cancel_button.pressed.emit()
    check.call(not instance.attack_confirmation.visible and game.snapshot() == before,
        "canceling a direction attack leaves the campaign unchanged")
    var north: Vector2i = army.tile + Vector2i.UP
    game.terrain[north] = Game.Movement.Terrain.GRASSLAND
    game.locations[north] = {"name": "North Guard", "guarded": true,
        "guardians": {"spearmen": 1}, "neutral_encounter": true}
    game._update_scouting(1)
    instance._refresh()
    var overlapping: Dictionary = game.snapshot()
    instance.direction_buttons[Vector2i.RIGHT].pressed.emit()
    check.call(game.snapshot() == overlapping and instance.attack_confirmation.confirm_button.disabled
        and instance.attack_confirmation.details.text.contains("known guardian"),
        "a named attack does not silently authorize another known overlapping guardian")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game.locations.erase(north)
    game._update_scouting(1)
    instance._refresh()
    before = game.snapshot()
    var allowance: int = Game.Movement.army_allowance(army)
    for spent: Vector2i in [Vector2i(1, 1), Vector2i(allowance - 1, allowance)]:
        army.movement_spent = spent
        instance._refresh()
        var no_movement: Dictionary = game.snapshot()
        check.call(instance.direction_buttons[Vector2i.LEFT].icon != null
            and not instance.direction_buttons[Vector2i.LEFT].disabled,
            "a visible adjacent neutral keeps its marker with insufficient movement")
        instance.direction_buttons[Vector2i.LEFT].pressed.emit()
        check.call(instance.attack_confirmation.visible and instance.attack_confirmation.confirm_button.disabled
            and (instance.attack_confirmation.details.text.contains("movement")
                or instance.attack_confirmation.details.text.contains("approach"))
            and game.snapshot() == no_movement,
            "an unaffordable adjacent attack explains why without spending movement")
        instance.attack_confirmation.cancel_button.pressed.emit()
    army.movement_spent = Vector2i(0, 1)
    instance._refresh()
    before = game.snapshot()
    instance.direction_buttons[Vector2i.LEFT].pressed.emit()
    check.call(instance.attack_confirmation.visible and instance.attack_tile == west
        and instance.attack_confirmation.title_label.text.contains("West Guard"),
        "another direction selects its own distinct hostile target")
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.snapshot() != before and game.locations.has(east) and not game.locations.has(west),
        "confirmation engages only the selected adjacent target")
    instance.free()
    await _unaffordable_settlement(tree, check)
    await _distant_field(tree, check)
    await _distant_neutral(tree, check)

static func _unaffordable_settlement(tree: SceneTree, check: Callable) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    tree.root.add_child(instance)
    await tree.process_frame
    instance._close_reward()
    var game = instance.state
    var army: Dictionary = game.selected_army(1)
    army.tile = Vector2i(10, 16)
    army.movement_spent = Vector2i(1, 1)
    var target: Vector2i = army.tile + Vector2i.RIGHT
    game.factions[2].capital.tile = target
    game._update_scouting(1)
    instance.board.selected = true
    instance._refresh()
    var before: Dictionary = game.snapshot()
    instance.direction_buttons[Vector2i.RIGHT].pressed.emit()
    check.call(instance.direction_buttons[Vector2i.RIGHT].icon != null and instance.attack_confirmation.visible
        and instance.attack_confirmation.confirm_button.disabled
        and instance.attack_confirmation.details.text.contains("movement") and game.snapshot() == before,
        "an unaffordable adjacent enemy settlement remains identifiable and explains the block")
    instance.free()

static func _distant_field(tree: SceneTree, check: Callable) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.state = FieldFixture._fixture()
    instance.campaign_path = "user://distant-target-test.save"
    tree.root.add_child(instance)
    await tree.process_frame
    instance._close_reward()
    instance.board.selected = true
    instance._refresh()
    var game = instance.state
    var before: Dictionary = game.snapshot()
    Tap.press(instance, FieldFixture.Target)
    check.call(instance.attack_confirmation.visible and instance.targeted_attack_order.get("target", {}).get("tile") == FieldFixture.Target
        and instance.targeted_attack_order.get("prediction", {}).get("tier", -1) == Game.CombatPrediction.Tier.POOR
        and instance.attack_confirmation.visible_text().contains("1–20\nUnknown troops") and game.snapshot() == before,
        "a distant visible field army opens a Poor-tier target-specific preview without moving")
    var visible_details: String = instance.attack_confirmation.visible_text()
    instance.attack_confirmation.cancel_button.pressed.emit()
    check.call(game.snapshot() == before, "canceling a distant order leaves movement and combat unchanged")
    var enemy: Dictionary = game.selected_army(2)
    var original_troops: Dictionary = enemy.troops.duplicate(true)
    var original_level: int = enemy.heroes[0].level
    enemy.troops = {"archers": 4}
    enemy.heroes[0].level = 7
    Tap.press(instance, FieldFixture.Target)
    check.call(instance.attack_confirmation.visible_text() == visible_details,
        "undisclosed field composition and hero levels cannot change the rendered Poor-tier preview")
    instance.attack_confirmation.cancel_button.pressed.emit()
    enemy.troops = original_troops
    enemy.heroes[0].level = original_level
    Tap.press(instance, FieldFixture.Target)
    game.selected_army(1).troops.dragons += 1
    var changed: Dictionary = game.snapshot()
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.snapshot() == changed and instance.attack_confirmation.visible,
        "a changed attacking force refreshes the confirmation without spending movement")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game.selected_army(1).troops.dragons -= 1
    Tap.press(instance, FieldFixture.Target)
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.selected_army(1).tile != FieldFixture.Start and game.battle_count == 0
        and instance.attack_confirmation.visible,
        "confirming a distant field order approaches and stops for fresh contact consent")
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.battle_count == 1 and instance.battle_report.visible,
        "confirming the refreshed contact engages the named distant army")
    instance.free()

static func _distant_neutral(tree: SceneTree, check: Callable) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    var game = FieldFixture._fixture()
    game.selected_army(2).tile += Vector2i.RIGHT * 4
    game.locations[FieldFixture.Target] = FieldFixture._hostile_guard("Distant guard")
    game._update_scouting(1)
    instance.state = game
    tree.root.add_child(instance)
    await tree.process_frame
    instance._close_reward()
    instance.board.selected = true
    instance._refresh()
    var before: Dictionary = game.snapshot()
    Tap.press(instance, FieldFixture.Target)
    if not instance.attack_confirmation.visible or not instance.attack_confirmation.title_label.text.contains("Neutral army") \
            or instance.targeted_attack_order.get("prediction", {}).get("tier", -1) != Game.CombatPrediction.Tier.POOR \
            or game.snapshot() != before:
        print("Distant neutral diagnostic: visible=", instance.attack_confirmation.visible,
            " title=", instance.attack_confirmation.title_label.text,
            " tier=", instance.targeted_attack_order.get("prediction", {}).get("tier", -1),
            " state unchanged=", game.snapshot() == before)
    check.call(instance.attack_confirmation.visible and instance.attack_confirmation.title_label.text.contains("Neutral army")
        and instance.targeted_attack_order.get("prediction", {}).get("tier", -1) == Game.CombatPrediction.Tier.POOR
        and game.snapshot() == before,
        "a distant hostile neutral opens its own Poor-tier confirmation")
    var visible_details: String = instance.attack_confirmation.visible_text()
    var visible_heading: String = instance.attack_confirmation.title_label.text
    instance.attack_confirmation.cancel_button.pressed.emit()
    game.locations[FieldFixture.Target].guardians = {"archers": 2}
    game.locations[FieldFixture.Target].name = "Hidden archer band"
    Tap.press(instance, FieldFixture.Target)
    check.call(instance.attack_confirmation.visible_text() == visible_details
        and instance.attack_confirmation.title_label.text == visible_heading,
        "undisclosed neutral composition and name cannot change the rendered Poor-tier preview")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game.locations[FieldFixture.Target].guardians = {"spearmen": 1}
    game.locations[FieldFixture.Target].name = "Distant guard"
    Tap.press(instance, FieldFixture.Target)
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(instance.attack_confirmation.visible and game.battle_count == 0,
        "a changed distant neutral forecast requests fresh consent before zone entry")
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.battle_count == 1 and instance.battle_report.visible
        and not game.locations.has(FieldFixture.Target),
        "renewed consent engages the named distant neutral")
    instance.free()


