extends RefCounted

## The map is centered on the hero who moves, at the zoom the player chose (#746). Every order here is a real double tap.

const Choices = preload("res://scripts/ui/campaign_choices.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Orders = preload("res://tests/targeted_attack_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    # A large campaign starts with the view on the hero's first square; that must not hold the map.
    for case: Array in [[2, "untouched"], [2, "dragged"], [0, "dragged"], [1, "zoomed"]]:
        await _walk(check, tree, case[0], case[1])
    for attack: bool in [true, false]:
        for city: bool in [true, false]:
            await _continued_order(check, tree, attack, city)

static func _walk(check: Callable, tree: SceneTree, map: int, view: String) -> void:
    var css := Vector2(390, 844)
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    var main = load("res://scenes/main.tscn").instantiate()
    main.css_window_override = css
    main.campaign_path = "user://hero-view-test.save"
    main.show_campaign_introduction = false
    tree.root.add_child(main)
    var choices := Choices.new()
    choices.map = map
    main._start_chosen_campaign(choices)
    await _frames(tree, 4)
    var board = main.board
    var name := "%s, map %s" % [Choices.MAPS[map], view]
    var middle: Vector2 = board.size / 2.0
    if view == "dragged":
        _touch(board, middle, middle + Vector2(40, 30))
    elif view == "zoomed":
        board._adjust_camera(middle, middle, 0.8)
    await _frames(tree, 2)
    var size_of_squares: float = board._cell_size()
    var walks := 0
    var tried := {}
    while walks < 2 and tried.size() < 8 and main.board_and_controls.visible and not main.reward_panel.visible:
        var from: Vector2i = main.state.selected_army(1).tile
        var goal := _goal(main, from, tried)
        if goal == board.NO_FOCUS:
            break
        tried[goal] = true
        var at: Vector2 = board.tile_screen_rect(goal).get_center() - board.get_global_rect().position
        _touch(board, at)
        await _frames(tree, 2)
        _touch(board, at)
        await _frames(tree, 3)
        var tile: Vector2i = main.state.selected_army(1).tile
        if tile == from:
            continue
        walks += 1
        var seen: Vector2 = (board.size / 2.0 - board._origin(board._cell_size())) / board._cell_size()
        var wanted: Vector2 = board._clamp_to_map(Vector2(tile) + Vector2(0.5, 0.5), board._cell_size())
        check.call(seen.distance_to(wanted) < 0.01, "%s: after the walk %s to %s the hero is in the middle (the view is at %s)" % [name, from, tile, seen])
        check.call(is_equal_approx(board._cell_size(), size_of_squares), "%s: the walk keeps the zoom" % name)
    check.call(walks > 0, "%s: a double tap moves the hero" % name)
    main.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await _frames(tree, 1)

## An order that was stopped by the end of the day goes on while another hero or a city is selected.
static func _continued_order(check: Callable, tree: SceneTree, attack: bool, city: bool) -> void:
    var name := "%s continued from %s" % ["attack" if attack else "approach", "a city" if city else "another hero"]
    var game := Orders._fixture()
    var army: Dictionary = game.selected_army(1)
    if not attack:
        game.selected_army(2).tile = Vector2i(19, 8)
        game.locations[Orders.Target] = {"name": "Travellers", "guarded": true,
            "neutral_encounter": true, "join_offer": "paid", "guardians": {"archers": 3}}
        game._update_scouting(1)
    army.heroes[0].scouting = 9
    var allowance := Orders.Game.Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    var stopped: Dictionary = game.commit_targeted_attack(1, Orders.Target, game.preview_targeted_attack(1, Orders.Target, 13)) if attack \
        else game.commit_neutral_approach(1, Orders.Target, game.inspect_neutral_offer(1, Orders.Target))
    check.call(stopped.status == "day_stop", "%s: the order waits for the next day" % name)
    var walker: int = game.army_id_at(1, army.tile)
    var home: Vector2i = game.factions[1].capital.tile
    var beside: Array = game.terrain.keys().filter(func(tile: Vector2i) -> bool:
        return game.add_scenario_army(1, Orders.Sites.create_warlord_army(9, tile, {"spearmen": 1})))  # a hero exists once
    check.call(beside.size() == 1, "%s: a second hero" % name)
    var other: int = game.army_id_at(1, beside.front())
    game.end_turn(1)
    game.end_turn(2)
    var main = load("res://scenes/main.tscn").instantiate()
    main.campaign_path = "user://hero-view-test.save"
    main.show_campaign_introduction = false
    tree.root.add_child(main)
    main._hide_start_menu()
    main.reward_panel.hide()
    main.state = game
    main.board.state = game
    main._refresh()
    if city:
        main._focus_settlement_from_carousel(home)
    else:
        main._focus_hero_from_carousel(other, 9)
    await _frames(tree, 2)
    var from: Vector2i = game.factions[1].armies[walker].tile
    if attack:
        main._continue_attack_order()
    else:
        main._continue_neutral_approach()
    main._refresh()
    var tile: Vector2i = game.factions[1].armies.get(walker, {"tile": from}).tile
    check.call(tile != from and main.board.focus_tile == tile and main.map_focus_tile == main.board.NO_FOCUS,
        "%s: the hero walks from %s to %s and the map looks at %s" % [name, from, tile, main.board.focus_tile])
    main.queue_free()
    await _frames(tree, 1)

## The farthest square that can be reached today, is wholly on the screen and was not tried yet.
static func _goal(main, from: Vector2i, tried: Dictionary) -> Vector2i:
    var best: Vector2i = main.board.NO_FOCUS
    for tile: Vector2i in main.state.reachable_tiles(1):
        var seen: Vector2 = main.board.tile_screen_rect(tile).size
        if tile == from or tried.has(tile) or main.state.locations.has(tile) or main.state.footprint_cells.has(tile) \
                or minf(seen.x, seen.y) < main.board._cell_size() - 1.0:
            continue
        if best == main.board.NO_FOCUS or tile.distance_squared_to(from) > best.distance_squared_to(from):
            best = tile
    return best

static func _touch(board, from: Vector2, to := Vector2.INF) -> void:
    var touch := InputEventScreenTouch.new()
    touch.pressed = true
    touch.position = from
    board._gui_input(touch)
    if to != Vector2.INF:
        var drag := InputEventScreenDrag.new()
        drag.position = to
        board._gui_input(drag)
    touch = InputEventScreenTouch.new()
    touch.position = from if to == Vector2.INF else to
    board._gui_input(touch)

static func _frames(tree: SceneTree, count: int) -> void:
    for frame in count:
        await tree.process_frame
