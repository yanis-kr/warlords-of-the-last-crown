extends RefCounted

## A double tap on an own city sends the selected hero there or, with nobody to send, opens it; holding it always opens it
## (TAD 31.3, #685, changed by #932). On every map size and with real pointer input.
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    for map in Choices.MAPS.size():
        await _map(check, tree, map)
    await _routes(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas

## Where a square is on the board now.
static func _at(board: Control, tile: Vector2i) -> Vector2:
    var cell: float = board._cell_size()
    return board._origin(cell) + (Vector2(tile) + Vector2(0.5, 0.5)) * cell

static func _press(board: Control, at: Vector2) -> void:
    for down: bool in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        event.position = at
        board._gui_input(event)

static func _pointer(board: Control, at: Vector2, down: bool, mouse: bool) -> void:
    var event: InputEvent = InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
    if mouse:
        event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = down
    event.position = at
    board._gui_input(event)

static func _drag(board: Control, from: Vector2, by: Vector2, mouse: bool) -> void:
    var event: InputEvent = InputEventMouseMotion.new() if mouse else InputEventScreenDrag.new()
    if mouse:
        event.button_mask = MOUSE_BUTTON_MASK_LEFT
    event.position = from + by
    event.relative = by
    board._gui_input(event)

static func _tap(board: Control, tile: Vector2i) -> void:
    _press(board, _at(board, tile))

## Lets the time for a double tap pass.
static func _wait(instance: Node) -> void:
    instance._last_tap_msec = -100000
    instance._last_tap_frame = -100000
    instance.board._tapped_msec = -100000
    instance.board._tapped_frame = -100000

static func _back(instance: Node) -> void:
    if instance.settlement_management.visible:
        instance.settlement_management.back_button.pressed.emit()
    if instance.exchange_panel.visible:
        instance.exchange_panel.done_button.pressed.emit()
    _wait(instance)

## Everything an order or a purchase would change; opening a city only marks its news as seen.
static func _spent(game) -> Array:
    var own: Dictionary = game.factions[game.player]
    return [own.gold, own.armies.duplicate(true), own.capital.garrison.duplicate(), own.capital.production.duplicate(true), game.day]

static func _map(check: Callable, tree: SceneTree, map: int) -> void:
    var instance = await Exchange._campaign(tree)
    var choices := Choices.new()
    choices.map = map
    instance._start_chosen_campaign(choices)
    await Exchange._settle(tree)
    if instance.reward_panel.visible:
        instance._close_reward()
    var size: String = Choices.MAPS[map]
    var game = instance.state
    var board = instance.board
    var city = instance.settlement_management
    var home: Vector2i = game.factions[game.player].capital.tile
    var walls: Array = game.footprint_cells.keys().filter(func(cell: Vector2i) -> bool: return cell != home and game.footprint_cells[cell] == home)
    var wall: Vector2i = walls[0]
    var resident: Dictionary = game.selected_army(game.player)
    resident.tile = home
    var resident_id: int = game.army_id_at(game.player, home)
    var opened := func() -> bool:
        return city.visible and city.gate == home and city.tabs.current_tab == city.TAB_CITY and not instance.troop_panel.visible \
            and board.preview.is_empty() and instance.preview_destination == Vector2i(-1, -1)
    # A hero in the gate, or an empty gate; nobody selected, or that hero.
    var second := Vector2i(-1, -1)
    for step: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
        if second == Vector2i(-1, -1) and not game.preview_route(game.player, home + step).is_empty():
            second = home + step
    for in_gate: bool in [true, false]:
        resident.tile = home if in_gate else second
        for square: Vector2i in [home, wall]:
            for chosen: bool in ([false, true] if in_gate else [false]):
                instance._clear_selection()
                if chosen:
                    instance._focus_hero_from_carousel(resident_id, resident.heroes[0].id)
                _wait(instance)
                var before := _spent(game)
                _tap(board, square)
                var early: bool = city.visible
                var focus: Variant = game.actions.focus
                _tap(board, square)
                check.call(is_same(game.actions.focus, focus), "%s: the next action stays with the selection" % size)
                check.call(not early and opened.call() and _spent(game) == before, "%s: a double tap on the %s opens the city, hero %s, %s" % [
                    size, "gate" if square == home else "wall", "in the gate" if in_gate else "away", "selected" if chosen else "not selected"])
                _back(instance)
                check.call(instance.board_and_controls.visible and not city.visible, "%s: Back leads to the map" % size)
    # The first tap moves the view; the finger stays, or goes to another square of the city, as the player still sees it.
    resident.tile = home
    var inward := Vector2(-60 if home.x * 2 < game.map_size.x else 60, -90 if home.y * 2 < game.map_size.y else 90)  # the view stops at the map's edge
    for squares: Array in [[wall, wall], [wall, home], [home, wall]]:
        instance._clear_selection()
        board.focus_region(home, true)
        board._adjust_camera(board.size / 2.0, board.size / 2.0 + inward)
        _wait(instance)
        var first := _at(board, squares[0])
        var then := _at(board, squares[1])
        _press(board, first)
        var moved: bool = not _at(board, squares[0]).is_equal_approx(first)
        _press(board, then)
        check.call(moved, "%s: the first tap moved the view" % size)
        check.call(opened.call(), "%s: two quick taps on the city count although the first moved the view" % size)
        _back(instance)
    # A frame longer than the time for a double tap, with the second tap waiting for it; and a real pause of several frames.
    for frames: int in [1, 5]:
        instance._clear_selection()
        board.focus_region(home, true)
        board._adjust_camera(board.size / 2.0, board.size / 2.0 + inward)
        _wait(instance)
        var place := _at(board, wall)
        _press(board, place)
        OS.delay_msec(TerrainBoard.DOUBLE_TAP_MSEC + 50)
        for frame in frames:
            await tree.process_frame
        _press(board, place)
        check.call(opened.call() == (frames == 1), "%s: a second tap %d frames later %s the city" % [size, frames, "opens" if frames == 1 else "does not open"])
        _back(instance)
    # Another hero, selected, who can walk there.
    resident.tile = home
    var walker: int = Exchange._army(game, "Ranger", "Rowan", second, {"archers": 1})
    var ranger: Dictionary = game.factions[game.player].armies[walker]
    for in_gate: bool in [true, false]:
        resident.tile = home if in_gate else Vector2i(second.x, second.y)
        for squares: Array in [[home, home], [wall, home], [wall, wall], [home, wall]]:
            ranger.tile = second
            ranger.movement_spent = Vector2i(0, 1)
            instance._clear_selection()
            if not in_gate:
                game.factions[game.player].armies.erase(resident_id)
            instance._focus_hero_from_carousel(walker, ranger.heroes[0].id)
            _wait(instance)
            _tap(board, squares[0])
            check.call(ranger.tile == second and instance.preview_destination == home and not city.visible, "%s: one tap on the city shows the way" % size)
            _tap(board, squares[1])
            var name := "%s: gate %s, taps on %s" % [size, "taken" if in_gate else "empty", squares.map(func(cell): return "gate" if cell == home else "wall")]
            check.call(ranger.tile == home and not city.visible and instance.exchange_panel.visible == in_gate, name + " send the hero")
            _back(instance)
            if not in_gate:
                game.factions[game.player].armies[resident_id] = resident
    # With the way already shown the first of two quick taps sends the hero; the second must not open the city as well.
    for square: Vector2i in [home, wall]:
        ranger.tile = second
        ranger.movement_spent = Vector2i(0, 1)
        game.factions[game.player].armies.erase(resident_id)
        instance._clear_selection()
        instance._focus_hero_from_carousel(walker, ranger.heroes[0].id)
        _wait(instance)
        _tap(board, square)
        _wait(instance)
        _tap(board, square)
        _tap(board, square)
        check.call(ranger.tile == home and not city.visible, "%s: a double tap with the way shown only sends the hero" % size)
        _back(instance)
        game.factions[game.player].armies[resident_id] = resident
    # The hero has a way but no movement left today: nobody can be sent, so the city opens.
    resident.tile = home
    ranger.tile = second
    ranger.movement_spent = Vector2i(1, 1)
    instance._focus_hero_from_carousel(walker, ranger.heroes[0].id)
    _wait(instance)
    check.call(not game.preview_route(game.player, home).is_empty(), "%s: a tired hero still has a way" % size)
    for square: Vector2i in [home, wall]:
        _tap(board, square)
        _tap(board, square)
        check.call(ranger.tile == second and opened.call(), "%s: with a tired hero selected a double tap opens the city" % size)
        _back(instance)
        instance._focus_hero_from_carousel(walker, ranger.heroes[0].id)
        _wait(instance)
        _tap(board, square)
        _wait(instance)
        _tap(board, square)
        _tap(board, square)
        check.call(ranger.tile == second and opened.call(), "%s: also with the way already shown" % size)
        _back(instance)
    # Holding opens the city, also with a hero selected who could walk there, and lifting the finger does nothing more.
    for mouse: bool in [false, true]:
        for square: Vector2i in [home, wall]:
            ranger.movement_spent = Vector2i(0, 1)
            instance._focus_hero_from_carousel(walker, ranger.heroes[0].id)
            _wait(instance)
            var before := _spent(game)
            var chosen: int = game._selected_armies[game.player]
            _pointer(board, _at(board, square), true, mouse)
            check.call(not board._hold.is_stopped(), "%s: a press starts the hold" % size)
            board._hold.timeout.emit()
            var shown: bool = opened.call()
            _pointer(board, _at(board, square), false, mouse)
            check.call(shown and opened.call() and not board._preview.visible and _spent(game) == before and game._selected_armies[game.player] == chosen
                and ranger.tile == second, "%s: holding the %s %s opens the city and gives no order" % [size, "gate" if square == home else "wall", "with the mouse" if mouse else "with a finger"])
            _back(instance)
        # Every other square keeps its note; a rival city too.
        var rival: Vector2i = game.factions[2].capital.tile
        game._explored[game.player][rival] = true
        for square: Vector2i in [second, rival]:
            board.look_at_tile(square)
            _pointer(board, _at(board, square), true, mouse)
            board._hold.timeout.emit()
            check.call(board._preview.visible and not city.visible, "%s: holding another square, or a rival city, shows its note" % size)
            _pointer(board, _at(board, square), false, mouse)
            check.call(not board._preview.visible and not city.visible and ranger.tile == second, "%s: and lifting closes it" % size)
        # A moved pointer is a drag, not a hold.
        board.look_at_tile(home)
        _pointer(board, _at(board, home), true, mouse)
        _drag(board, _at(board, home), Vector2(0, 60), mouse)
        check.call(board._hold.is_stopped(), "%s: moving cancels the hold" % size)
        board._inspect_square()
        check.call(not city.visible and not board._preview.visible, "%s: and nothing opens" % size)
        _pointer(board, _at(board, home), false, mouse)
    _pointer(board, _at(board, home), true, false)
    var other := InputEventScreenTouch.new()
    other.index = 1
    other.pressed = true
    other.position = _at(board, second)
    board._gui_input(other)
    check.call(board._hold.is_stopped() and not city.visible, "%s: a second finger cancels the hold" % size)
    board._cancel_pointers()
    # Two slower taps go there from any square of the city.
    resident.tile = home
    for square: Vector2i in [home, wall]:
        ranger.tile = second
        ranger.movement_spent = Vector2i(0, 1)
        instance._focus_hero_from_carousel(walker, ranger.heroes[0].id)
        _wait(instance)
        _tap(board, square)
        _wait(instance)
        _tap(board, square)
        check.call(ranger.tile == home and instance.exchange_panel.visible and not city.visible, "%s: two slower taps send the hero, who meets the other" % size)
        _back(instance)
    # Outside a city a double tap still opens the hero.
    ranger.tile = second
    instance._clear_selection()
    _wait(instance)
    _tap(board, second)
    _tap(board, second)
    check.call(instance.troop_panel.visible and not city.visible, "%s: a double tap on a hero outside a city opens the hero" % size)
    instance.troop_panel.finished.emit()
    instance.queue_free()
    await tree.process_frame

## The menu, the portrait and the Kingdom Report.
static func _routes(check: Callable, tree: SceneTree) -> void:
    var instance = await Exchange._campaign(tree)
    var game = instance.state
    var city = instance.settlement_management
    var army: Dictionary = game.selected_army(game.player)
    var home: Vector2i = game.factions[game.player].capital.tile
    army.tile = home
    var id: int = game.army_id_at(game.player, home)
    instance._focus_hero_from_carousel(id, army.heroes[0].id)
    instance.place_buttons.enter.pressed.emit()
    check.call(city.visible and city.tabs.current_tab == city.TAB_CITY and not instance.troop_panel.visible, "Enter City opens the city")
    _back(instance)
    _tap(instance.board, home)
    instance._show_settlement_management(home, false)
    city.back_button.pressed.emit()
    _tap(instance.board, home)
    check.call(not city.visible, "a tap before a visit to the city and one after it are no double tap")
    _wait(instance)
    instance.troop_strip_items.find_child("SelectedHeroFigure", true, false).pressed.emit()
    check.call(instance.troop_panel.visible and not city.visible, "the portrait opens the hero, also in a city")
    instance.troop_panel.finished.emit()
    for tap in 2:
        instance._ribbon_hero_tapped(id)
    check.call(instance.troop_panel.visible and not city.visible, "a double tap in the Heroes carousel opens the hero, also in a city")
    instance.troop_panel.finished.emit()
    # A selected hero with no way to the city.
    var far := home + Vector2i(0, 4)
    var walker: int = Exchange._army(game, "Ranger", "Rowan", far, {"archers": 1})
    for x in range(-1, 2):
        for y in range(-1, 2):
            if Vector2i(x, y) != Vector2i.ZERO:
                game.terrain[far + Vector2i(x, y)] = Movement.Terrain.WATER
    instance._focus_hero_from_carousel(walker, game.factions[game.player].armies[walker].heroes[0].id)
    check.call(game.preview_route(game.player, home).is_empty(), "the fixture's hero cannot walk to the city")
    await Exchange._settle(tree)
    _wait(instance)
    for tap in 2:
        _tap(instance.board, home)
    check.call(city.visible and city.gate == home, "a double tap on the gate opens the city when the selected hero cannot walk there")
    _back(instance)
    instance._open_kingdom()
    instance.kingdom_overview.tabs.current_tab = 1
    instance.kingdom_overview.tavern.pressed.emit()
    check.call(city.visible and city.tabs.current_tab == city.TAB_TAVERN and not instance.kingdom_overview.visible, "the Kingdom Report's Tavern is the city's Tavern page")
    _back(instance)
    check.call(instance.kingdom_overview.visible, "and Back returns to the Kingdom Report")
    instance.queue_free()
    await tree.process_frame
