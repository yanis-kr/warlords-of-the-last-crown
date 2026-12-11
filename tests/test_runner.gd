extends SceneTree

const GameState = preload("res://scripts/core/game_state.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Terrain = Movement.Terrain
const TileAccess = Movement.TileAccess
const Visibility = GameState.Visibility
var failures := 0

func check(condition: bool, message: String) -> void:
    if condition:
        print("PASS: ", message)
    else:
        failures += 1
        printerr("FAIL: ", message)

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    _test_turn_order(1)
    _test_turn_order(2)
    _test_ground_routing()
    _test_movement_turns(1)
    _test_movement_turns(2)
    _test_visibility_and_routes()
    _test_flying()
    _test_interactive_stops()
    _test_capital_transfers()
    _test_disbanding()
    await _test_main_scene()
    quit(1 if failures else 0)

func _check_opening(game) -> void:
    check(game.map_size == Vector2i(24, 24), "Extra Small is 24 × 24")
    check(game.terrain.size() == 24 * 24, "terrain covers the Extra Small board")
    check(game.factions.size() == 2 and game.factions.has(1) and game.factions.has(2),
        "scenario starts with exactly two player factions")
    var human: Dictionary = game.factions[1]
    var orc: Dictionary = game.factions[2]
    check(human.civilization == "Human" and orc.civilization == "Orc",
        "scenario has Human and Orc capitals")
    check(human.capital.tile != orc.capital.tile, "capital positions are distinct")
    for faction: Dictionary in [human, orc]:
        var capital: Dictionary = faction.capital
        var hero: Dictionary = faction.hero
        var bounds := Rect2i(Vector2i.ZERO, game.map_size)
        check(bounds.has_point(capital.tile) and hero.tile == capital.tile,
            "%s hero starts at its capital on the map" % faction.civilization)
        check(hero.class == "Warlord" and hero.level == 1,
            "%s starts with a level-1 Warlord" % faction.civilization)
        check(hero.army == {"spearmen": 8, "archers": 8} and faction.gold == 400,
            "%s opening army and gold" % faction.civilization)
        check(capital.buildings == ["Tavern", "Barracks"] and capital.garrison == {"spearmen": 10},
            "%s opening capital and garrison" % faction.civilization)
        check(capital.barracks == {"spearmen_reserve": 12, "days_remaining": 5},
            "%s opening Barracks reserve and countdown" % faction.civilization)

func _test_turn_order(first: int) -> void:
    var game = GameState.new(first)
    var other := 3 - first
    check(game.player == first and game.day == 1, "starts on Day 1 with Player %d" % first)
    _check_opening(game)
    var opening: Dictionary = game.factions.duplicate(true)
    check(not game.end_turn(other), "inactive player cannot end the first turn")
    check(game.player == first and game.day == 1, "rejected command leaves turn intact")
    check(game.end_turn(first), "starting player can end the turn")
    check(game.player == other and game.day == 1, "other player takes a turn on Day 1")
    check(game.factions == opening, "Day 1 handoff grants no additional income or production")
    check(not game.end_turn(first), "previous player cannot end the next turn")
    check(game.end_turn(other), "other player can end the turn")
    check(game.player == first and game.day == 2, "Day 2 starts after both players act")
    for i in range(6):
        game.end_turn(game.player)
    check(game.player == first and game.day == 5, "turn order repeats over multiple days")
    game.factions[first].capital.barracks.spearmen_reserve = 0
    check(game.factions[other].capital.barracks.spearmen_reserve == 12,
        "players do not share mutable reserve data")
    game.reset(first)
    check(game.player == first and game.day == 1 and game.factions == opening,
        "reset recreates the opening state and chosen starter")

func _test_ground_routing() -> void:
    var start := Vector2i.ZERO
    var east := Vector2i(1, 0)
    var south := Vector2i(0, 1)
    var diagonal := Vector2i.ONE
    var goal := Vector2i(2, 0)
    var terrain := {
        start: Terrain.GRASSLAND, east: Terrain.FOREST, goal: Terrain.ROAD,
        south: Terrain.GRASSLAND, diagonal: Terrain.ROAD,
    }
    var cases := {
        Terrain.GRASSLAND: [4, 6], Terrain.ROAD: [2, 3],
        Terrain.FOREST: [8, 12], Terrain.HILLS: [8, 12],
        Terrain.SWAMP: [12, 18], Terrain.SNOW: [8, 12],
        Terrain.MOUNTAINS: [0, 0], Terrain.WATER: [0, 0],
    }
    for kind: int in cases:
        terrain[east] = kind
        terrain[diagonal] = kind
        check([Movement.step_cost(terrain, start, east), Movement.step_cost(terrain, start, diagonal)]
            == cases[kind], "cardinal and diagonal costs match TAD for %s" % Terrain.keys()[kind])
    terrain[east] = Terrain.MOUNTAINS
    terrain[south] = Terrain.WATER
    terrain[diagonal] = Terrain.ROAD
    check(Movement.step_cost(terrain, start, diagonal) == 0,
        "cannot cross a diagonal corner between two impassable tiles")
    terrain[south] = Terrain.GRASSLAND
    check(Movement.step_cost(terrain, start, diagonal) == 3,
        "diagonal corner with one passable neighbor is legal")
    terrain[east] = Terrain.FOREST
    check(Movement.reachable(terrain, start, 10, {}).get(goal) == 6,
        "cheapest route goes around a forest using two diagonal road steps")
    check(not Movement.reachable(terrain, start, 5, {}).has(goal), "route must fit the remaining budget")
    check(Movement.reachable(terrain, start, 10, {diagonal: TileAccess.BLOCKED}).get(goal) == 10,
        "route cannot pass through the blocked road tile")
    check(not Movement.reachable(terrain, start, 10, {goal: TileAccess.BLOCKED}).has(goal),
        "blocked tile cannot be entered")

func _test_movement_turns(first: int) -> void:
    var game = GameState.new(first)
    var hero: Dictionary = game.factions[first].hero
    var enemy: Dictionary = game.factions[3 - first]
    var original_tile: Vector2i = hero.tile
    var road := original_tile + Vector2i(1 if first == 1 else -1, 0)
    check(game.movement_left(first) == 32, "starting army has 8 MP")
    check(not game.move_hero(3 - first, road) and not game.move_hero(first, Vector2i(-1, 0))
        and hero.tile == original_tile and game.movement_left(first) == 32,
        "inactive and off-map moves leave position and movement intact")
    enemy.hero.tile = road
    var next_road := road + (road - original_tile)
    enemy.capital.tile = next_road
    check(not game.move_hero(first, road) and not game.move_hero(first, next_road),
        "enemy hero and capital block movement")
    enemy.hero.tile = Vector2i(10, 10)
    check(game.move_hero(first, road) and hero.tile == road and game.movement_left(first) == 30,
        "road travel moves the hero and spends half a movement point")
    game.end_turn(first)
    check(game.movement_left(first) == 30, "ending the turn preserves spent movement until the next turn")
    game.end_turn(3 - first)
    check(hero.tile == road and game.movement_left(first) == 32, "next turn restores movement at the new tile")
    game.reset(first)
    check(game.factions[first].hero.tile == original_tile and game.movement_left(first) == 32,
        "game reset restores the opening hero position and movement")

func _test_visibility_and_routes() -> void:
    var game = GameState.new()
    var hero: Dictionary = game.factions[1].hero
    var road := Vector2i.RIGHT
    check(game.tile_visibility(1, Vector2i(1, 1)) == Visibility.VISIBLE
        and game.tile_visibility(2, Vector2i(1, 1)) == Visibility.UNEXPLORED,
        "scouting radius includes diagonal tiles and knowledge is faction-specific")
    check(not game.move_direction(2, road) and not game.move_direction(1, road * 2),
        "direction movement rejects inactive players and non-adjacent offsets")
    check(game.preview_route(1, Vector2i(10, 4)).is_empty(), "unexplored routes are hidden")
    for i in range(7):
        game.move_direction(1, road)
    check(hero.tile == Vector2i(11, 4) and game.movement_left(1) == 18,
        "direction travel follows one road tile and charges its cost per command")
    check(game.tile_visibility(1, Vector2i(1, 1)) == Visibility.EXPLORED
        and game.tile_visibility(1, Vector2i(14, 4)) == Visibility.VISIBLE
        and game.tile_visibility(2, Vector2i(14, 4)) == Visibility.UNEXPLORED,
        "moving updates current visibility and retains the departing faction's exploration")
    hero.movement_spent = Vector2i(7, 8)
    var goal := Vector2i(14, 4)
    var planned := game.preview_route(1, goal)
    check(planned.get("stops") == [{"tile": Vector2i(13, 4), "day": 1}, {"tile": goal, "day": 2}],
        "route previews stop at the last affordable step and resume the next day")
    check(hero.tile == Vector2i(11, 4) and game.movement_left(1) == 4,
        "preview leaves position and allowance intact")
    check(game.follow_route(1, goal) == Vector2i(13, 4) and game.movement_left(1) == 0,
        "following a multi-day route moves only through the current-day stop")
    check(game.preview_route(1, goal).stops.front() == {"tile": Vector2i(13, 4), "day": 1},
        "an exhausted army previews waiting on its current tile")
    game.end_turn(1)
    check(game.preview_route(1, goal).is_empty(), "inactive player cannot inspect routes")
    game.end_turn(2)
    check(game.follow_route(1, goal) == goal and game.movement_left(1) == 30,
        "replotting on the next day resumes travel with the renewed allowance")
    for i in range(10):
        game.move_direction(1, -road)
    game.end_turn(1)
    game.end_turn(2)
    game.factions[2].hero.tile = Vector2i(9, 4)
    check(game.tile_visibility(1, Vector2i(9, 4)) == Visibility.EXPLORED
        and game.preview_route(1, Vector2i(10, 4)).path.has(Vector2i(9, 4)),
        "preview does not expose an unseen enemy on explored terrain")
    check(game.follow_route(1, Vector2i(10, 4)) == Vector2i(8, 4) and game.movement_left(1) == 24,
        "travel stops before the unseen enemy and spends movement on completed steps only")
    check(game.tile_visibility(1, Vector2i(9, 4)) == Visibility.VISIBLE,
        "the enemy enters scouting range during travel")
    game.reset(2)
    check(game.tile_visibility(1, goal) == Visibility.UNEXPLORED,
        "reset discards exploration from the prior game")

func _test_flying() -> void:
    var game = GameState.new()
    var hero: Dictionary = game.factions[1].hero
    var start: Vector2i = hero.tile
    var water := start + Vector2i.RIGHT
    var mountain := start + Vector2i.ONE
    game.terrain[water] = Terrain.WATER
    game.terrain[start + Vector2i.DOWN] = Terrain.WATER
    game.terrain[mountain] = Terrain.MOUNTAINS
    for terrain: int in Terrain.values():
        game.terrain[water] = terrain
        check(Movement.step_cost(game.terrain, start, water, true) == 4
            and Movement.step_cost(game.terrain, start, mountain, true) == 6,
            "flying costs ignore %s terrain and ground corner restrictions" % Terrain.keys()[terrain])
    game.terrain[water] = Terrain.WATER
    hero.army = {"giant_eagles": 1, "archers": 1}
    check(not Movement.can_fly(hero.army) and not game.move_direction(1, Vector2i.RIGHT)
        and Movement.allowance(hero.army) == 32,
        "mixed army uses the slowest troop and cannot fly")
    check(not Movement.can_fly({}) and Movement.allowance({}) == 48,
        "independent hero travels on the ground at 12 MP")
    hero.army = {"giant_eagles": 1, "dragons": 1, "archers": 0}
    game.end_turn(1)
    game.end_turn(2)
    check(game.movement_left(1) == 80 and game.reachable_tiles(1).get(mountain) == 6,
        "all-flying army receives 20 MP and can reach mountains")
    check(game.preview_route(1, mountain).path == [mountain] and game.move_hero(1, mountain)
        and game.movement_left(1) == 74, "flying preview and destination commands agree")
    game.end_turn(1)
    game.end_turn(2)
    check(hero.tile == mountain and game.movement_left(1) == 80, "flyers can end a turn over mountains")
    check(game.move_direction(1, Vector2i.UP) and hero.tile == water and game.movement_left(1) == 76,
        "direction dial can fly from a mountain onto water")
    game.end_turn(1)
    game.end_turn(2)
    check(hero.tile == water and game.movement_left(1) == 80, "flyers can end a turn over water")
    game.locations[mountain] = {"name": "Eagle Nest", "guarded": true}
    check(not game.move_direction(1, Vector2i.DOWN) and game.preview_route(1, mountain).is_empty()
        and not game.reachable_tiles(1).has(mountain), "guarded sites block flyers in all movement controls")

func _test_interactive_stops() -> void:
    var start := Vector2i.ZERO
    var site := Vector2i.RIGHT
    var beyond := 2 * Vector2i.RIGHT
    var corridor := {start: Terrain.ROAD, site: Terrain.ROAD, beyond: Terrain.ROAD}
    var access := {site: TileAccess.STOP}
    check(Movement.route(corridor, start, beyond, access).is_empty()
        and Movement.reachable(corridor, start, 32, access) == {site: 2},
        "pathfinding permits ending on a site and refuses to route through it")
    check(Movement.route(corridor, site, beyond, access, true) == [beyond],
        "a fresh movement command can leave a site after stopping")
    var game = GameState.new()
    var chest := Vector2i(8, 7)
    game.move_direction(1, Vector2i.RIGHT)
    check(game.preview_route(1, chest).get("path", []).back() == chest
        and game.follow_route(1, chest) == chest, "an explored chest is a legal route endpoint")

func _test_capital_transfers() -> void:
    var game = GameState.new()
    var faction: Dictionary = game.factions[1]
    var hero: Dictionary = faction.hero
    var capital: Dictionary = faction.capital
    check(Movement.leadership_used(hero.army) == 24 and Movement.leadership_used(capital.garrison) == 10,
        "opening containers use 24 and 10 leadership")
    var opening := faction.duplicate(true)
    check(not game.transfer_at_capital(2, "spearmen", 1, true)
        and not game.transfer_at_capital(1, "spearmen", 0, true)
        and not game.transfer_at_capital(1, "spearmen", 11, true)
        and not game.transfer_at_capital(1, "unknown", 1, true)
        and faction == opening, "invalid and inactive transfers are atomic")
    check(game.transfer_at_capital(1, "spearmen", 10, true) and capital.garrison.is_empty()
        and Movement.leadership_used(hero.army) == 34, "withdrawing the entire garrison is legal")
    check(faction.gold == opening.gold and capital.barracks == opening.capital.barracks,
        "transfers leave gold and recruitment reserves untouched")
    check(game.transfer_at_capital(1, "archers", 8, false)
        and not game.transfer_at_capital(1, "spearmen", 18, false)
        and hero.army.spearmen == 18 and capital.garrison == {"archers": 8},
        "a garrison capacity failure leaves the requested troops in the army")
    var calibrated := {"spearmen": 30, "archers": 8}
    check(Movement.leadership_used(calibrated) == 46, "maximum opening army uses 46 leadership")
    hero.army = {"spearmen": 59}
    check(not game.transfer_at_capital(1, "archers", 1, true) and hero.army.spearmen == 59
        and capital.garrison.archers == 8, "army refuses transfers above its leadership limit")
    hero.army = {"spearmen": 8}
    capital.garrison = {}
    game.move_direction(1, Vector2i.RIGHT)
    check(not game.transfer_at_capital(1, "spearmen", 8, false) and capital.garrison.is_empty(),
        "troops cannot be sent to the garrison remotely")
    game.move_direction(1, Vector2i.LEFT)
    check(game.movement_left(1) == 28, "moving out and back consumes 1 MP")
    check(game.transfer_at_capital(1, "spearmen", 8, false) and hero.army.is_empty()
        and game.movement_left(1) == 42, "lone Warlord retains the spent fraction with its 12 MP allowance")
    check(game.transfer_at_capital(1, "spearmen", 8, true) and capital.garrison.is_empty()
        and game.movement_left(1) == 28, "reattaching troops restores zero movement")
    game.move_direction(1, Vector2i.UP)
    game.move_direction(1, Vector2i.DOWN)
    check(game.movement_left(1) == 22 and game.transfer_at_capital(1, "spearmen", 8, false)
        and game.movement_left(1) == 33, "spent fraction is preserved after further ground travel")
    check(game.move_direction(1, Vector2i.RIGHT) and game.movement_left(1) == 31,
        "hero can travel without ordinary troops")
    game.end_turn(1)
    game.end_turn(2)
    check(game.movement_left(1) == 48, "independent hero receives a fresh allowance only on its new turn")
    game.reset(1)
    game.factions[1].hero.army = {"spearmen": 8}
    game.factions[1].capital.garrison = {}
    game.move_direction(1, Vector2i.ONE)
    game.move_direction(1, -Vector2i.ONE)
    check(game.movement_left(1) == 23 and game.transfer_at_capital(1, "spearmen", 8, false)
        and game.movement_left(1) == 34 and game.transfer_at_capital(1, "spearmen", 8, true)
        and game.movement_left(1) == 23, "rounded display does not change exact movement carryover")

func _test_main_scene() -> void:
    var scene = load("res://scenes/main.tscn")
    check(scene is PackedScene, "main scene loads")
    if not scene is PackedScene:
        return
    var instance = scene.instantiate()
    root.add_child(instance)
    await process_frame
    var end_button: Button = instance.find_child("EndTurn", true, false)
    var reset_button: Button = instance.find_child("ResetGame", true, false)
    check(instance.player_label.text == "Player 1 · Human" and instance.day_label.text == "Day 1",
        "UI starts with the Human faction on Day 1")
    instance.troop_button.pressed.emit()
    check(instance.troop_panel.visible and not instance.board.is_visible_in_tree(),
        "capital controls open in place of the map")
    instance.troop_panel.troop_option.select(1)
    instance.troop_panel.quantity.value = 10
    instance.troop_panel.find_child("ToArmy", true, false).pressed.emit()
    check(instance.troop_panel.summary.text.contains("Garrison 0 / 30")
        and instance.state.factions[1].hero.army.spearmen == 18,
        "capital controls can empty the garrison and display the updated leadership")
    instance.troop_panel.quantity.value = 1
    instance.troop_panel.disband_button.pressed.emit()
    var dialog: ConfirmationDialog = instance.troop_panel.confirmation
    check(dialog.visible and instance.state.factions[1].hero.army.spearmen == 18,
        "requesting a disband opens confirmation without removing troops")
    dialog.canceled.emit()
    dialog.hide()
    check(instance.troop_panel.pending_disband.is_empty()
        and instance.state.factions[1].hero.army.spearmen == 18, "cancel preserves the army")
    instance.troop_panel.disband_button.pressed.emit()
    instance.troop_panel.quantity.value = 2
    dialog.confirmed.emit()
    dialog.hide()
    check(instance.state.factions[1].hero.army.spearmen == 17,
        "confirming disbands the quantity quoted in the dialog")
    instance.troop_panel.find_child("TroopDone", true, false).pressed.emit()
    check(instance.board.is_visible_in_tree() and not instance.troop_panel.visible,
        "Done returns to the board")
    var board = instance.board
    _click_tile(board, Vector2i(4, 4))
    check(board.selected and board.reachable.has(Vector2i(5, 4)),
        "tapping the Human marker selects it and highlights destinations")
    _click_tile(board, Vector2i(5, 4))
    check(instance.state.factions[1].hero.tile == Vector2i(5, 4) and instance.movement_label.text == "7.5 / 8 MP",
        "tapping a reachable tile moves the marker and updates the displayed allowance")
    _click_tile(board, Vector2i(5, 4))
    check(instance.troop_button.text == "Manage Army", "traveling army can open troop management")
    instance.troop_button.pressed.emit()
    check(not instance.troop_panel.to_army.visible and not instance.troop_panel.to_garrison.visible,
        "traveling army has no remote garrison transfers")
    instance.troop_panel.find_child("TroopDone", true, false).pressed.emit()
    instance.first_player_option.select(1)
    reset_button.pressed.emit()
    check(instance.player_label.text == "Player 2 · Orc" and instance.day_label.text == "Day 1",
        "UI can start the Orc faction first on reset")
    check(not board.selected and board.reachable.is_empty(), "reset clears selection and destinations")
    _click_tile(board, Vector2i(19, 19))
    instance.direction_buttons[Vector2i.LEFT].pressed.emit()
    check(instance.state.factions[2].hero.tile == Vector2i(18, 19),
        "the selected Warlord moves one step using the direction dial")
    instance.state.factions[2].hero.movement_spent = Vector2i(15, 16)
    instance._refresh()
    _click_tile(board, Vector2i(16, 19))
    check(instance.follow_button.visible and board.preview.get("stops", []).size() == 2,
        "tapping a known tile beyond this turn displays a multi-day preview")
    end_button.pressed.emit()
    check(instance.handoff.visible and not board.is_visible_in_tree()
        and not instance.first_player_option.is_visible_in_tree(),
        "handoff hides the board and faction controls before Ready")
    _click_tile(board, Vector2i(4, 4))
    check(not board.selected and board.reachable.is_empty() and board.preview.is_empty(),
        "handoff clears selection and routes and blocks map input")
    instance.ready_button.pressed.emit()
    check(instance.player_label.text == "Player 1 · Human" and instance.day_label.text == "Day 1",
        "Ready hands off to the Human faction")
    end_button.pressed.emit()
    instance.ready_button.pressed.emit()
    check(instance.player_label.text == "Player 2 · Orc" and instance.day_label.text == "Day 2",
        "UI shows the next day with the Orc faction first")
    instance.free()

func _test_disbanding() -> void:
    var game = GameState.new()
    var faction: Dictionary = game.factions[1]
    var army: Dictionary = faction.hero.army
    check(not game.disband_troops(2, "spearmen", 1) and not game.disband_troops(1, "spearmen", 0)
        and not game.disband_troops(1, "spearmen", 9) and army == {"spearmen": 8, "archers": 8},
        "invalid disband commands leave both armies intact")
    game.move_direction(1, Vector2i.RIGHT)
    game.move_direction(1, Vector2i.LEFT)
    check(game.transfer_at_capital(1, "archers", 8, false)
        and game.transfer_at_capital(1, "spearmen", 4, false)
        and not game.transfer_at_capital(1, "spearmen", 4, false),
        "opening troops fill garrison with four spearmen remaining")
    check(game.disband_troops(1, "spearmen", 4) and army.is_empty()
        and faction.hero.level == 1 and faction.gold == 400
        and faction.capital.barracks.spearmen_reserve == 12
        and faction.capital.garrison == {"spearmen": 14, "archers": 8},
        "disbanding removes only the selected army troops and grants no rewards")
    check(game.movement_left(1) == 42 and game.move_direction(1, Vector2i.RIGHT),
        "disbanding preserves the movement fraction and the lone hero can travel")
    var hero: Dictionary = faction.hero
    hero.army = {"giant_eagles": 2}
    for terrain: int in [Terrain.WATER, Terrain.MOUNTAINS]:
        game.terrain[hero.tile] = terrain
        hero.army.giant_eagles = 2
        check(game.disband_troops(1, "giant_eagles", 1)
            and not game.disband_troops(1, "giant_eagles", 1) and hero.army.giant_eagles == 1,
            "last flyer cannot be disbanded above %s" % Terrain.keys()[terrain])
    game.terrain[hero.tile] = Terrain.GRASSLAND
    check(game.disband_troops(1, "giant_eagles", 1) and hero.army.is_empty(),
        "the last flyer can be disbanded on passable terrain away from the capital")

func _click_tile(board: Control, tile: Vector2i) -> void:
    var cell_size: float = board._cell_size()
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = true
    event.position = board._origin(cell_size) + (Vector2(tile) + Vector2(0.5, 0.5)) * cell_size
    board._gui_input(event)
