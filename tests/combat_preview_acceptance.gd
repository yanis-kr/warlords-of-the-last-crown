extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")

# TAD v0.11 #503: a tapped square that would trigger combat previews crossed swords (first tap) and only the
# second tap opens the attack confirmation. Combat is decided by the engine; hidden enemies are never revealed.
static func run(tree: SceneTree, check: Callable) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://combat-preview-test.save"
    tree.root.add_child(instance)
    await tree.process_frame
    var game = instance.state
    var army: Dictionary = game.selected_army(game.player)
    check.call(not army.is_empty(), "combat preview: a campaign hero exists")
    var home: Vector2i = army.tile
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            var cell := home + Vector2i(dx, dy)
            if game.terrain.has(cell):
                game.terrain[cell] = Game.Movement.Terrain.GRASSLAND
                game.locations.erase(cell)
    # Ordinary movement: no crossed swords.
    game._update_scouting(game.player)
    instance.board.selected = true
    instance._refresh()
    var plain: Vector2i = home + Vector2i(0, 2)
    check.call(game.preview_combat_route(game.player, plain).is_empty(), "ordinary movement does not preview combat")
    instance._on_tile_pressed(plain)
    check.call(instance.board.combat_preview.is_empty() and not instance.board.preview.is_empty(),
        "ordinary movement keeps the normal route marker")
    instance._clear_selection()
    instance.board.selected = true
    # Direct attack on a visible guarding enemy two tiles away: path then crossed swords on the target.
    var guard: Vector2i = home + Vector2i(2, 0)
    game.locations[guard] = {"name": "East Guard", "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true}
    game._update_scouting(game.player)
    instance._refresh()
    var direct: Dictionary = game.preview_combat_route(game.player, guard)
    check.call(direct.get("combat", false) and direct.battle_tile == direct.path.back()
        and maxi(absi(direct.battle_tile.x - guard.x), absi(direct.battle_tile.y - guard.y)) <= 1,
        "the engine reports combat for a visible guarding enemy and the route ends where the battle starts")
    var before: Dictionary = game.snapshot()
    instance._on_tile_pressed(guard)
    check.call(instance.combat_preview_tile == guard and not instance.board.combat_preview.is_empty()
        and not instance.attack_confirmation.visible and game.snapshot() == before,
        "first tap previews the battle without opening the confirmation or changing the campaign")
    instance._on_tile_pressed(guard)
    check.call(instance.attack_confirmation.visible and instance.attack_tile == guard,
        "second tap on the same enemy opens the attack confirmation")
    instance.attack_confirmation.cancel_button.pressed.emit()
    instance._clear_selection()
    instance.board.selected = true
    game.locations.erase(guard)
    # Adjacent square inside a guardian zone: the route stops there and combat is marked on that square.
    var watcher: Vector2i = home + Vector2i(0, -3)
    game.locations[watcher] = {"name": "North Guard", "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true}
    game._update_scouting(game.player)
    var zone: Dictionary = game.preview_combat_route(game.player, home + Vector2i(0, -2))
    check.call(zone.get("kind", "") == "zone" and zone.battle_tile == home + Vector2i(0, -2),
        "entering a guardian zone square previews combat on that square")
    var longer: Dictionary = game.preview_combat_route(game.player, home + Vector2i(0, -4))
    check.call(longer.is_empty() or longer.get("interrupted", false) or longer.battle_tile != home + Vector2i(0, -4)
        or longer.get("kind", "") == "target", "a longer route is interrupted where combat occurs, not beyond it")
    # Fog: an enemy nobody has scouted never produces a marker.
    var hidden: Vector2i = home + Vector2i(3, 3)
    game.locations[hidden] = {"name": "Hidden", "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true}
    game._visible[game.player].erase(hidden)
    game._explored[game.player].erase(hidden)
    game.factions[game.player].get("scouted_landmarks", {}).erase(hidden)
    check.call(game.preview_combat_route(game.player, hidden).is_empty(), "an unseen enemy is not revealed by the preview")
    instance.free()
