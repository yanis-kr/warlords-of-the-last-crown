extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")

# TAD v0.11 #503: a tapped square that would trigger combat previews crossed swords (first tap) and only the
# second tap acts. Combat is decided by the engine; hidden enemies are never revealed. With #562 the first tap names
# the forecast, and a second tap attacks at once unless that forecast is a defeat or unknown.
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
    game.locations[guard] = {"name": "East Guard", "guarded": true, "guardians": {"dragons": 40}, "neutral_encounter": true}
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
    check.call(instance.board.forecasts == [game.battle_forecast(game.player, guard)]
        and instance.board.forecasts[0].category == "crushing_defeat"
        and instance.move_hint.text.begins_with("Crushing Defeat"),
        "the first tap already shows the forecast")
    instance._on_tile_pressed(guard)
    check.call(instance.attack_confirmation.visible and instance.attack_tile == guard,
        "second tap on the same enemy opens the attack confirmation")
    check.call(instance.attack_confirmation.confirm_button.text == "Attack Anyway" and game.battle_count == 0,
        "attacking into a defeat needs a deliberate Attack Anyway")
    instance.attack_confirmation.cancel_button.pressed.emit()
    instance._clear_selection()
    instance.board.selected = true
    game.locations.erase(guard)
    # A hostile settlement out of reach: the second tap walks to its gate and opens the attack confirmation there.
    var data: Dictionary = game.snapshot()
    var gate: Vector2i = home + Vector2i(4, 0)
    for dx in range(1, 9):
        for dy in range(-2, 3):
            data.terrain[home + Vector2i(dx, dy)] = Game.Movement.Terrain.GRASSLAND
            data.locations.erase(home + Vector2i(dx, dy))
    data.hamlets[gate] = load("res://scripts/core/settlement.gd").create(gate, "Human", 2, {"spearmen": 1})
    check.call(game.restore_snapshot(data), "combat preview: a rival hamlet stands near the hero")
    for tile: Vector2i in game.footprint_cells:
        if game.footprint_cells[tile] == gate:
            game._explored[game.player][tile] = true
            game._visible[game.player][tile] = true
    army = game.selected_army(game.player)
    instance._refresh()
    var siege: Dictionary = game.preview_combat_route(game.player, gate)
    check.call(siege.get("siege", false) and siege.reachable and siege.path.size() > 1, "the siege preview has a road to walk")
    instance.reward_panel.hide()  # the title menu, still open in this test
    var beside: Vector2i = siege.path[-2]
    instance._on_tile_pressed(gate)
    check.call(army.tile == home and instance.combat_preview_tile == gate and not instance.attack_confirmation.visible,
        "the first tap on a distant hostile settlement only previews the attack")
    instance._on_tile_pressed(gate)
    check.call(game.selected_army(game.player).tile == beside, "the second tap walks to the settlement's gate")
    check.call(instance.attack_confirmation.visible and instance.attack_tile == gate
        and game.settlement_at(gate).owner == 2, "and opens the attack confirmation there, before any battle")
    instance.attack_confirmation.cancel_button.pressed.emit()
    instance._clear_selection()
    # Arriving too tired to attack, or on a chest that asks for a choice, never opens the attack.
    for case: String in ["tired", "chest"]:
        army = game.selected_army(game.player)
        army.tile = home
        army.movement_spent = Vector2i(57, 100) if case == "tired" else Vector2i(0, 1)
        if case == "chest":
            game.locations[beside] = {"name": "Chest", "guarded": false, "chest": {"gold": 10, "experience": 10}}
        instance.board.selected = true
        instance._refresh()
        instance._on_tile_pressed(gate)
        instance._on_tile_pressed(gate)
        check.call(game.selected_army(game.player).tile == beside and game.settlement_at(gate).owner == 2
            and not instance.attack_confirmation.visible, "%s: the hero reaches the gate and no attack opens" % case)
        if case == "tired":
            check.call(instance.move_hint.text.contains("not enough movement left to attack"),
                "tired: the hint says why the attack did not open")
        else:
            check.call(instance.reward_panel.visible, "chest: the reward choice is on screen")
        instance._clear_selection()
    instance.reward_panel.hide()
    instance.board_and_controls.show()
    game.locations.erase(beside)
    game.selected_army(game.player).movement_spent = Vector2i(0, 1)
    data = game.snapshot()
    data.hamlets.erase(gate)
    game.restore_snapshot(data)
    game.selected_army(game.player).tile = home
    instance.board.selected = true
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
    game.locations.erase(hidden)
    _second_tap(instance, check, home)
    instance.free()

static func _second_tap(instance, check: Callable, home: Vector2i) -> void:
    var game = instance.state
    var guard := home + Vector2i(0, -3)
    var zone := guard + Vector2i.DOWN
    # A dangerous zone square: the hero stops in front of it and the player decides.
    game.selected_army(game.player).tile = home
    game.selected_army(game.player).movement_spent = Vector2i(0, 1)
    game.locations[guard].guardians = {"dragons": 40}
    game._update_scouting(game.player)
    instance._clear_selection()
    instance.board.selected = true
    instance._refresh()
    instance._on_tile_pressed(zone)
    check.call(instance.board.forecasts.size() == 1 and instance.board.forecasts[0].tile == guard
        and instance.move_hint.text.contains("Crushing Defeat") and not instance.board.preview.is_empty()
        and game.selected_army(game.player).tile == home,
        "a square next to an enemy shows the route and that enemy's forecast together")
    instance._on_tile_pressed(zone)
    var stop: Vector2i = game.selected_army(game.player).tile
    check.call(instance.attack_confirmation.visible and game.battle_count == 0 and stop != zone
        and instance.attack_confirmation.confirm_button.text == "Attack Anyway",
        "walking into a defeat stops one square short and asks")
    instance.attack_confirmation.cancel_button.pressed.emit()
    check.call(game.selected_army(game.player).tile == stop and game.battle_count == 0
        and game.locations.has(guard), "declining keeps the hero in front of the zone")
    instance._on_tile_pressed(zone)
    instance._on_tile_pressed(zone)
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.battle_count == 1, "Attack Anyway enters the zone and fights")
    if instance.battle_report.visible:
        instance.battle_report.done.pressed.emit()
    # A favorable fight starts with the second tap; the first one never does.
    game.locations.erase(guard)
    game.locations[home + Vector2i(2, 0)] = {"name": "East Guard", "guarded": true, "guardians": {"spearmen": 1},
        "neutral_encounter": true}
    check.call(game.add_scenario_army(game.player, Game.Scenario.create_warlord_army(90, home, {"spearmen": 16}))
        and game.select_army(game.player, game.army_id_at(game.player, home)), "a strong hero faces a single spearman")
    game._update_scouting(game.player)
    instance.reward_panel.hide()
    instance.board_and_controls.show()
    instance._clear_selection()
    instance.board.selected = true
    instance._refresh()
    var target := home + Vector2i(2, 0)
    instance._on_tile_pressed(target)
    check.call(instance.board.forecasts[0].category == "decisive_victory" and game.battle_count == 1
        and instance.move_hint.text.contains("Tap again to attack"), "the first tap on a weak enemy still only previews")
    # The picture changed since the first tap, so the next tap previews again.
    game.locations[target].guardians = {"dragons": 40}
    instance._on_tile_pressed(target)
    check.call(game.battle_count == 1 and not instance.attack_confirmation.visible
        and instance.board.forecasts[0].category == "crushing_defeat", "a changed forecast is shown before anything happens")
    game.locations[target].guardians = {"spearmen": 1}
    instance._on_tile_pressed(target)
    instance._on_tile_pressed(target)
    check.call(game.battle_count == 2 and instance.battle_report.visible and not game.locations.has(target),
        "the second tap on a weak enemy attacks without another question")
    if instance.battle_report.visible:
        instance.battle_report.done.pressed.emit()
    _zones(instance, check, home)

static func _guard(game, tile: Vector2i, troops: Dictionary) -> void:
    game.locations[tile] = {"name": "Guard", "guarded": true, "guardians": troops, "neutral_encounter": true}

static func _ready_hero(instance, home: Vector2i) -> void:
    var game = instance.state
    var army: Dictionary = game.selected_army(game.player)
    army.tile = home
    army.movement_spent = Vector2i(0, 1)
    army.troops = {"spearmen": 16}
    game._update_scouting(game.player)
    instance.reward_panel.hide()
    instance.board_and_controls.show()
    instance._clear_selection()
    instance.board.selected = true
    instance._refresh()

static func _zones(instance, check: Callable, home: Vector2i) -> void:
    var game = instance.state
    var guard := home + Vector2i(2, 0)
    var beside := home + Vector2i.RIGHT
    var battles: int = game.battle_count
    # The direction pad follows the same rule as a tap.
    _guard(game, guard, {"dragons": 40})
    _ready_hero(instance, home)
    instance._step_direction(Vector2i.RIGHT)
    check.call(instance.attack_confirmation.visible and game.battle_count == battles
        and game.selected_army(game.player).tile == home
        and instance.attack_confirmation.confirm_button.text == "Attack Anyway",
        "the direction pad asks before walking into a defeat")
    instance.attack_confirmation.cancel_button.pressed.emit()
    # A stronger enemy that would not fight there is not named as the battle.
    _guard(game, guard, {"spearmen": 1})
    var bystander := home + Vector2i(1, 1)
    check.call(game.add_scenario_army(2, Game.Scenario.create_warlord_army(91, bystander, {"spearmen": 1})),
        "a rival army stands next to the square")
    for rival: Dictionary in game.factions[2].armies.values():
        if rival.tile == bystander:
            rival.troops = {"dragons": 40}
    _ready_hero(instance, home)
    instance._on_tile_pressed(beside)
    check.call(instance.board.forecasts.size() == 2 and instance._worst_forecast() == "crushing_defeat"
        and instance.move_hint.text.contains("Battle there: Decisive Victory"),
        "the hint names the fight that will happen, not a stronger neighbor")
    for id: int in game.factions[2].armies.keys():
        if game.factions[2].armies[id].tile == bystander:
            game.factions[2].armies.erase(id)
    # Two weak guards fight in turn: each is favorable alone, but the player is asked about both.
    _guard(game, home + Vector2i(2, 1), {"spearmen": 1})
    _ready_hero(instance, home)
    instance._on_tile_pressed(beside)
    check.call(instance.move_hint.text.contains("2 battles there"), "two guards are announced as two battles")
    instance._on_tile_pressed(beside)
    check.call(instance.attack_confirmation.visible and game.battle_count == battles,
        "two guards ask before the first battle")
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(instance.attack_confirmation.visible and game.battle_count == battles, "and ask about the second guard")
    instance.attack_confirmation.confirm_button.pressed.emit()
    check.call(game.battle_count == battles + 2 and game.selected_army(game.player).tile == beside,
        "both battles then follow each other")
