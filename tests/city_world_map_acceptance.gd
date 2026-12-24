extends RefCounted

## The world map in City Management (TAD v0.15 9.3, #687).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const Game = preload("res://scripts/core/game_state.gd")
const WorldMap = preload("res://scripts/ui/city_world_map.gd")
const BlockingWindow = preload("res://scripts/ui/blocking_window.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    for map in Choices.MAPS.size():
        await _land(check, tree, map)
    var instance = await Exchange._campaign(tree)
    await _choosing(check, tree, instance)
    await _places(check, tree, instance)
    instance.queue_free()
    await _lesson(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

## Every square of the picture against what the player knows, on each map size.
static func _land(check: Callable, tree: SceneTree, map: int) -> void:
    var instance = await Exchange._campaign(tree)
    var choices := Choices.new()
    choices.map = map
    instance._start_chosen_campaign(choices)
    await Exchange._settle(tree)
    if instance.reward_panel.visible:
        instance._close_reward()
    var name: String = Choices.MAPS[map]
    var game = instance.state
    var home: Vector2i = game.factions[1].capital.tile
    # Some land the player has seen but does not see now.
    var remembered := Vector2i(-1, -1)
    for tile: Vector2i in game.terrain:
        if remembered.x < 0 and game.tile_visibility(1, tile) == Game.Visibility.UNEXPLORED:
            remembered = tile
            game._explored[1][tile] = true
    var world: WorldMap = instance.settlement_management.world
    var began := Time.get_ticks_usec()
    instance._open_city_from_map(home)
    var opening := (Time.get_ticks_usec() - began) / 1000.0
    began = Time.get_ticks_usec()
    world._draw_land()
    print("%s: %s squares, the city opens in %.1f ms, the land takes %.1f ms" % [name, game.map_size, opening, (Time.get_ticks_usec() - began) / 1000.0])
    await Exchange._settle(tree)
    check.call(world.picture.get_size() == game.map_size, "%s: one pixel for each square" % name)
    var wrong := 0
    for y in game.map_size.y:
        for x in game.map_size.x:
            var tile := Vector2i(x, y)
            var hidden: bool = game.tile_visibility(1, tile) == Game.Visibility.UNEXPLORED
            if hidden != world.picture.get_pixelv(tile).is_equal_approx(WorldMap.MIST):
                wrong += 1
    check.call(wrong == 0, "%s: exactly the unexplored land is hidden (%d squares wrong)" % [name, wrong])
    var bright: Color = WorldMap.LAND[game.terrain[remembered]]
    check.call(world.picture.get_pixelv(remembered).get_luminance() < bright.get_luminance() - 0.02, "%s: remembered land is darker" % name)
    check.call(world.cities == game.settlement_roster(1, 1), "%s: only the player's own cities are marked" % name)
    var land := world.land_rect()
    check.call(is_equal_approx(land.size.x / land.size.y, float(game.map_size.x) / game.map_size.y), "%s: true proportions" % name)
    # What the player does not know changes nothing in the picture.
    var before := world.picture.get_data()
    for tile: Vector2i in game.terrain:
        if game.tile_visibility(1, tile) == Game.Visibility.UNEXPLORED:
            game.terrain[tile] = Game.Movement.Terrain.SNOW
    world.show_world(game, home)
    check.call(world.picture.get_data() == before, "%s: nothing unknown can be read from it" % name)
    var drawn := world.drawings
    for again in 3:
        instance.settlement_management._refresh()
        await tree.process_frame
    check.call(world.drawings == drawn, "%s: the land is not drawn again while nothing changes" % name)
    game._explored[1][home + Vector2i(0, 1)] = true
    var unknown: Array = game.terrain.keys().filter(func(tile: Vector2i) -> bool: return game.tile_visibility(1, tile) == Game.Visibility.UNEXPLORED)
    if not unknown.is_empty():
        game._explored[1][unknown[0]] = true
        world.show_world(game, home)
        check.call(world.drawings == drawn + 1 and not world.picture.get_pixelv(unknown[0]).is_equal_approx(WorldMap.MIST), "%s: newly explored land appears" % name)
    instance.queue_free()
    await tree.process_frame

static func _tap(map: WorldMap, at: Vector2, from := Vector2.INF) -> void:
    for down: bool in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        event.position = map.get_global_transform_with_canvas() * (from if down and from.is_finite() else at)
        event.global_position = event.position
        map.get_viewport().push_input(event, true)

static func _choosing(check: Callable, tree: SceneTree, instance) -> void:
    var game = instance.state
    var city = instance.settlement_management
    var home: Dictionary = game.factions[1].capital
    var annex: Dictionary = game.factions[2].capital
    instance._open_city_from_map(home.tile, city.TAB_BUILD)
    check.call(not city.world.visible or city.world.get_parent() != city.scene or not city.world.is_visible_in_tree(), "on a phone the small map is in the city's picture only")
    annex.owner = 1
    city._refresh()
    check.call(city.world.cities.has(annex.tile), "a city just taken is marked at once")
    await Exchange._settle(tree)
    city.place_button.pressed.emit()
    await Exchange._settle(tree)
    var large: WorldMap = instance.world_map
    check.call(instance.world_window.visible and BlockingWindow.front() == instance.world_window, "a tap on the name opens the large map as a blocking window")
    check.call(get_names(large) == [game.settlement_name(home) + ", shown", game.settlement_name(annex)] or get_names(large) == [game.settlement_name(annex), game.settlement_name(home) + ", shown"], "each city can be chosen by name: %s" % [get_names(large)])
    _tap(large, large.land_rect().position + large.land_rect().size * 0.5)
    await Exchange._settle(tree)
    check.call(instance.world_window.visible and city.gate == home.tile, "a tap far from every city does nothing")
    var points: float = instance.ui_unit
    var inward: Vector2 = (large.land_rect().get_center() - large.spot(annex.tile)).sign()
    _tap(large, large.spot(annex.tile) + inward * 20.0 * points)
    await Exchange._settle(tree)
    check.call(not instance.world_window.visible and city.gate == annex.tile and city.tabs.current_tab == city.TAB_BUILD, "a tap within 22 points of a city shows it and keeps the tab")
    check.call(city.world.gate == annex.tile, "the marker follows at once")
    city.place_button.pressed.emit()
    await Exchange._settle(tree)
    _tap(large, large.spot(home.tile), large.land_rect().get_center())
    check.call(instance.world_window.visible and city.gate == annex.tile, "a finger that slides to a city does not choose it")
    instance.world_window.hide()
    # Two cities side by side: the one nearer to the finger is meant.
    var twin := WorldMap.new()
    twin.large = true
    instance.add_child(twin)
    twin.hide()  # the second city is made up, so it has no name to draw
    twin.size = Vector2.ONE * 340 * points
    twin.show_world(game, home.tile)
    var near := home.tile as Vector2i
    twin.cities = [near, near + Vector2i(2, 0)]
    var middle := (twin.spot(near) + twin.spot(near + Vector2i(2, 0))) * 0.5
    check.call(twin.city_near(middle + Vector2(-2, 0)) == near and twin.city_near(middle + Vector2(2, 0)) == near + Vector2i(2, 0), "of two close cities the nearer one is taken")
    twin.queue_free()
    city.place_button.pressed.emit()
    var escape := InputEventAction.new()
    escape.action = "ui_cancel"
    escape.pressed = true
    instance.world_window._unhandled_key_input(escape)
    check.call(not instance.world_window.visible and city.visible and city.gate == annex.tile, "Escape closes the large map only")
    city.place_button.pressed.emit()
    var button: Button = large.find_children("WorldCity*", "Button", false, false).filter(func(found: Button) -> bool: return found.get_meta("city") == home.tile)[0]
    button.pressed.emit()
    check.call(city.gate == home.tile and not instance.world_window.visible, "the keyboard and the screen reader choose a city by its button")
    annex.owner = 2
    city._refresh()
    check.call(not city.world.cities.has(annex.tile), "a lost city goes from the map at once")
    annex.owner = 1
    city.back_button.pressed.emit()

static func get_names(map: WorldMap) -> Array:
    return map.find_children("WorldCity*", "Button", false, false).map(func(button: Button) -> String: return button.accessibility_name)

static func _places(check: Callable, tree: SceneTree, instance) -> void:
    var game = instance.state
    var city = instance.settlement_management
    var home: Dictionary = game.factions[1].capital
    for hire: bool in [false, true]:
        home.buildings = ["Barracks", "Tavern"] if hire else ["Barracks"]
        for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844), Vector2i(390, 664), Vector2i(390, 553), Vector2i(430, 932), Vector2i(820, 1180), Vector2i(1180, 820), Vector2i(1280, 720)]:
            Exchange._size(tree, size)
            await Exchange._settle(tree)
            instance._open_city_from_map(home.tile)
            await Exchange._settle(tree, 8)
            var points: float = instance.ui_unit
            var beside := size.x > 480
            var at: Rect2 = city.world.get_global_rect()
            print("%s, hire offer %s: map %s, %.0f points" % [size, hire, "beside the tabs" if beside else "in the picture" if city.world.visible else "none", at.size.y / points if city.world.visible else 0.0])
            if beside:
                check.call(city.world.is_visible_in_tree() and at.size.y >= 109.0 * points and not at.intersects(city.tab_strip.get_global_rect()) and not at.intersects(city.banner.get_global_rect()), "%s: the map stands beside status and tabs" % size)
                city.tabs.current_tab = city.TAB_RECRUIT
                check.call(city.world.is_visible_in_tree(), "%s: on every tab" % size)
            else:
                check.call(city.world.visible, "%s: the picture has room for the map" % size)
                check.call(minf(at.size.x, at.size.y) >= 43.5 * points and city.scene.get_global_rect().encloses(at), "%s: large enough and inside the picture" % size)
                for plot: Button in city.scene.plots.values():
                    for part: Control in [plot.badge, plot.note, plot.tag]:
                        check.call(not part.visible or not part.get_global_rect().intersects(at), "%s: the map covers no sign of a building" % size)
            check.call(minf(city.place_button.size.x, city.place_button.size.y) >= 43.5 * points, "%s: the name can be tapped %s" % [size, city.place_button.size / points])
            city.place_button.pressed.emit()
            await Exchange._settle(tree)
            check.call(instance.get_viewport_rect().encloses(instance.world_window.frame.get_global_rect()), "%s: the large map is on the screen" % size)
            instance.world_window.hide()
            city.back_button.pressed.emit()

## The card of the lesson stays free and works below the large map.
static func _lesson(check: Callable, tree: SceneTree) -> void:
    for size: Vector2i in [Vector2i(390, 844), Vector2i(390, 553), Vector2i(1280, 720)]:
        Exchange._size(tree, size)
        var instance = await Exchange._campaign(tree)
        instance._start_guided_tutorial()
        instance._restart_guided_tutorial()
        instance.guided_coach.tap_seconds = 0.0
        await Exchange._settle(tree)
        instance._open_city_from_map(instance.state.factions[1].capital.tile)
        await Exchange._settle(tree)
        for answer: String in ["continue_button", "exit_button"]:
            instance.settlement_management.place_button.pressed.emit()
            await Exchange._settle(tree)
            var card: Rect2 = instance.guided_bar.get_global_rect()
            check.call(instance.world_window.visible and not instance.world_window.get_global_rect().intersects(card)
                and instance.get_viewport_rect().encloses(instance.world_window.frame.get_global_rect()) and not instance.world_window.frame.get_global_rect().intersects(card), "%s: the lesson's card stays free of the large map" % size)
            var button: Button = instance.guided_bar.get(answer)
            var heard := [false]
            button.pressed.connect(func() -> void: heard[0] = true)
            for down: bool in [true, false]:
                var event := InputEventMouseButton.new()
                event.button_index = MOUSE_BUTTON_LEFT
                event.pressed = down
                event.position = button.get_global_rect().get_center()
                event.global_position = event.position
                instance.get_viewport().push_input(event, true)
            await Exchange._settle(tree)
            check.call(heard[0], "%s: %s of the lesson works with the large map open" % [size, answer])
            check.call(not instance.world_window.visible, "%s: %s closes the large map" % [size, answer])
            if instance.guided != null and not instance.settlement_management.visible:
                instance._open_city_from_map(instance.state.factions[1].capital.tile)
                await Exchange._settle(tree)
        instance.queue_free()
        await tree.process_frame
