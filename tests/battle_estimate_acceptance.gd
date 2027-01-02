extends RefCounted

## Holding an enemy hero opens the battle estimate for the selected army: what a tap would forecast, no more than
## scouting tells, and never an order (TAD 31.4, #969). With real pointer input.
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Door = preload("res://tests/city_door_acceptance.gd")
const Game = preload("res://scripts/core/game_state.gd")
const Tier = Game.CombatPrediction.Tier

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    var instance = await Exchange._campaign(tree)
    var game = instance.state
    var board = instance.board
    var panel = instance.attack_confirmation
    var me: int = game.player
    var rival: int = game.factions.keys().filter(func(id: int) -> bool: return id != me).front()
    var army: Dictionary = game.selected_army(me)
    var army_id: int = game._selected_armies[me]
    var foe: Dictionary = game.factions[rival].armies.values().front()
    var home: Vector2i = army.tile
    var side := Vector2i.RIGHT if home.x * 2 < game.map_size.x else Vector2i.LEFT
    var near := home + side * 2
    for step in range(1, 7):
        for row in range(-1, 2):
            var cell := home + side * step + Vector2i(0, row)
            if game.terrain.has(cell) and not game.footprint_cells.has(cell) and game.settlement_at(cell).is_empty():
                game.terrain[cell] = Game.Movement.Terrain.GRASSLAND
                game.locations.erase(cell)
    var far := home + side * 6
    Exchange._fill(army, {"spearmen": 30, "archers": 10})
    Exchange._fill(foe, {"spearmen": 7})
    foe.heroes[0].name = "Secretname"
    foe.tile = near
    var show := func(cell: Vector2i) -> void:
        game._update_scouting(me)
        game._visible[me][cell] = true
        game._explored[me][cell] = true
        instance._refresh()
        board.look_at_tile(cell)

    for mouse: bool in [false, true]:
        for selected: bool in [true, false]:
            for spent: bool in [false, true]:
                instance._clear_selection()
                if selected:
                    instance._focus_hero_from_carousel(army_id, army.heroes[0].id)
                army.movement_spent = Vector2i(1, 1) if spent else Vector2i(0, 1)
                show.call(near)
                var name := "%s, hero %s, movement %s" % ["mouse" if mouse else "finger", "selected" if selected else "not selected", "spent" if spent else "left"]
                var before: Dictionary = game.snapshot()
                _hold(board, near, mouse)
                check.call(panel.is_visible_in_tree() and not board._preview.visible and not instance.board_and_controls.visible,
                    "holding an enemy hero opens the estimate (%s)" % name)
                check.call(not panel.confirm_button.visible and panel.confirm_button.disabled and panel.cancel_button.text == "Close"
                    and panel.title_label.text.begins_with("Battle estimate"), "without an order to give (%s)" % name)
                check.call(panel.visible_text().contains("Your army") and panel.visible_text().contains(army.heroes[0].name)
                    and not panel.visible_text().contains("Secretname"), "it compares the own army and never names the enemy's hero (%s)" % name)
                panel.cancel_button.pressed.emit()
                check.call(instance.board_and_controls.visible and board.selected == selected and game.snapshot() == before
                    and game._selected_armies[me] == army_id, "Close leads back with nothing changed (%s)" % name)
    army.movement_spent = Vector2i(0, 1)
    instance._focus_hero_from_carousel(army_id, army.heroes[0].id)
    show.call(near)

    # A shown route stays.
    var goal := home + side
    instance._on_tile_pressed(goal)
    var route: Dictionary = board.preview.duplicate()
    _hold(board, near, false)
    panel.cancel_button.pressed.emit()
    check.call(not route.is_empty() and instance.preview_destination == goal and board.preview == route, "a shown route stays")

    # The forecast and the disclosure of a tap, at every tier; afterwards the attack window has its buttons back.
    for scouting: int in [2, 3, 4, 5]:
        army.heroes[0].scouting = scouting
        show.call(near)
        var tier: int = Game.CombatPrediction.tier_for(army.heroes)
        _hold(board, near, false)
        var estimate: Array = [panel.verdict_label.text, _words(panel.enemy_cards), _words(panel.army_cards)]
        panel.cancel_button.pressed.emit()
        check.call(estimate[1].contains("Scouting: %s" % panel.TIER_NAMES[tier]), "scouting %d gives the tier %s" % [scouting, panel.TIER_NAMES[tier]])
        check.call((tier == Tier.POOR) == estimate[1].contains("Unknown troops"), "a Poor estimate tells no kinds of troops")
        var category: String = game.battle_forecast(me, near).category
        check.call(estimate[0] == panel.BattleForecast.label(category), "the estimate is the forecast a tap gives (%s)" % category)
        instance.attack_tile = near
        instance.encounter_step = instance.TerrainBoard.NO_FOCUS
        instance._open_attack_confirmation()
        check.call(panel.confirm_button.visible and panel.cancel_button.text == "Cancel"
            and estimate == [panel.verdict_label.text, _words(panel.enemy_cards), _words(panel.army_cards)], "and the attack window says the same at scouting %d" % scouting)
        panel.cancel_button.pressed.emit()

    # Seen by somebody else beyond the army's own range: Poor.
    foe.tile = far
    army.heroes[0].scouting = 5
    show.call(far)
    _hold(board, far, false)
    check.call(panel.visible and _words(panel.enemy_cards).contains("Scouting: Poor") and not _words(panel.enemy_cards).contains("Spearmen"),
        "an enemy beyond the army's own range is only counted")
    panel.cancel_button.pressed.emit()

    # Out of sight, an empty square, or no army to compare with: the note.
    game._visible[me].erase(far)
    _hold(board, far, false, false)
    check.call(board._preview.visible and not panel.visible and not board._preview.text.contains("power"), "an enemy out of sight is not given away")
    Door._pointer(board, Door._at(board, far), false, false)
    foe.tile = near
    show.call(home + side)
    _hold(board, home + side, false, false)
    check.call(board._preview.visible and not panel.visible, "an empty square keeps its note")
    Door._pointer(board, Door._at(board, home + side), false, false)
    # A rival hero in the gate of the own city's rival: the city's defenses count, under the city's name.
    var gate: Vector2i = game.factions[rival].capital.tile
    foe.tile = gate
    show.call(gate)
    _hold(board, gate, false)
    check.call(panel.visible and panel.title_label.text.contains(game.settlement_name(game.settlement_at(gate)))
        and panel.verdict_label.text == panel.BattleForecast.label(game.battle_forecast(me, gate).category), "a hero in a city is estimated with the city")
    panel.cancel_button.pressed.emit()
    foe.tile = near
    show.call(near)
    instance.enemy_turn_running = true
    check.call(not instance._hold_square(near) and not panel.visible, "nothing opens in a rival's turn")
    instance.enemy_turn_running = false
    var armies: Dictionary = game.factions[me].armies.duplicate()
    game.factions[me].armies.clear()
    check.call(not instance._hold_square(near) and not panel.visible, "a player without an army gets the note")
    game.factions[me].armies.merge(armies)

    instance.queue_free()
    await tree.process_frame
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _hold(board: Control, tile: Vector2i, mouse: bool, lift := true) -> void:
    Door._pointer(board, Door._at(board, tile), true, mouse)
    board._hold.timeout.emit()
    if lift:
        Door._pointer(board, Door._at(board, tile), false, mouse)

static func _words(column: Control) -> String:
    return "\n".join(column.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
