extends RefCounted

# A tap on a battle target first previews the fight with crossed swords (TAD 12.6, #503) and the next tap on the same
# tile attacks, or opens the confirmation when the forecast is a defeat or unknown (#562). Tests use this to tap
# exactly like the player does.
# Every call is a tap of its own, never the second one of a double tap, however fast the test runs.
static func press(instance, tile: Vector2i) -> void:
    instance._last_tap_msec = -100000
    instance._last_tap_frame = -100000
    instance._on_tile_pressed(tile)
    if instance.combat_preview_tile != Vector2i(-1, -1):
        instance._on_tile_pressed(tile)

# Fight the enemy on this tile, for tests about what follows the battle.
static func attack(instance, tile: Vector2i) -> void:
    press(instance, tile)
    if instance.attack_confirmation.visible:
        instance.attack_confirmation.confirm_button.pressed.emit()
