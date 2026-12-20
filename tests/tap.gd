extends RefCounted

# A tap on a battle target first previews the fight with crossed swords (TAD v0.11 #503) and the next tap on the same
# tile opens the confirmation. Tests that exercise the confirmation use this to tap exactly like the player does.
static func press(instance, tile: Vector2i) -> void:
    instance._on_tile_pressed(tile)
    if instance.combat_preview_tile != Vector2i(-1, -1):
        instance._on_tile_pressed(tile)
