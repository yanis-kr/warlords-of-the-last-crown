extends RefCounted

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
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.snapshot() == overlapping and instance.move_hint.text.contains("Another known guardian"),
        "a named attack does not silently authorize another known overlapping guardian")
    game.locations.erase(north)
    game._update_scouting(1)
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
    await _distant_field(tree, check)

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
    instance._on_tile_pressed(FieldFixture.Target)
    check.call(instance.attack_confirmation.visible and instance.targeted_attack_order.get("target", {}).get("tile") == FieldFixture.Target
        and instance.targeted_attack_order.get("prediction", {}).get("tier", -1) == Game.CombatPrediction.Tier.POOR
        and instance.attack_confirmation.details.text.contains("Unknown: 1–20") and game.snapshot() == before,
        "a distant visible field army opens a Poor-tier target-specific preview without moving")
    instance.attack_confirmation.cancel_button.pressed.emit()
    check.call(game.snapshot() == before, "canceling a distant order leaves movement and combat unchanged")
    instance._on_tile_pressed(FieldFixture.Target)
    game.selected_army(1).troops.dragons += 1
    var changed: Dictionary = game.snapshot()
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.snapshot() == changed and instance.attack_confirmation.visible,
        "a changed attacking force refreshes the confirmation without spending movement")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game.selected_army(1).troops.dragons -= 1
    instance._on_tile_pressed(FieldFixture.Target)
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.selected_army(1).tile != FieldFixture.Start and game.battle_count == 0
        and instance.attack_confirmation.visible,
        "confirming a distant field order approaches and stops for fresh contact consent")
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.battle_count == 1 and instance.battle_report.visible,
        "confirming the refreshed contact engages the named distant army")
    instance.free()


