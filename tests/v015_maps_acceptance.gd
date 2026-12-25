extends RefCounted

## TAD v0.15 §3: every map size can be chosen, is easy to find the way on and is drawn at a cost that does not grow with the map.

const GameState = preload("res://scripts/core/game_state.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Ground = preload("res://scripts/ui/terrain_ground.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _choices(check)
    var untouched = load("res://scripts/ui/terrain_board.gd").new()
    check.call(untouched.ground.get_parent() == untouched, "a board that was never shown still owns, and frees, its ground")
    untouched.free()
    for css: Vector2 in [Vector2(390, 844), Vector2(1280, 720)]:
        for map in Choices.MAPS.size():
            await _view(check, tree, css, map)
    for css: Vector2 in [Vector2(568, 320), Vector2(844, 390)]:
        await _view(check, tree, css, 3)
    for css: Vector2 in [Vector2(820, 1180), Vector2(1920, 1080)]:  # all of Small fits here at a size that is almost playable
        await _view(check, tree, css, 1)
    for css: Vector2 in [Vector2(390, 844), Vector2(320, 568), Vector2(568, 320)]:
        for map in Choices.MAPS.size():
            await _campaign_heading(check, tree, css, map)

## The Campaign menu names the map seed; the widest one a campaign can have must fit like any other (#771).
static func _campaign_heading(check: Callable, tree: SceneTree, css: Vector2, map: int) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    var base := Vector2(UiStyle.canvas_size(css))
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = Vector2i(base)
    var frame := SubViewport.new()
    frame.size = Vector2i((css / minf(css.x / base.x, css.y / base.y)).round())
    tree.root.add_child(frame)
    var game = load("res://scenes/main.tscn").instantiate()
    game.css_window_override = css
    game.campaign_path = "user://heading-test-%d.save" % Time.get_ticks_usec()
    game.show_campaign_introduction = false
    frame.add_child(game)
    var choices := Choices.new()
    choices.map = map
    game._start_chosen_campaign(choices)
    for step in 4:
        await tree.process_frame
    game.state.match_seed = _widest_seed()
    game._open_campaign_menu(false, "Campaign saved on this device.")
    for step in 2:
        await tree.process_frame
    var title: Label = game.reward_choices.get_child(0)
    var name := "%s at %dx%d with seed %d" % [Choices.MAPS[map], css.x, css.y, game.state.match_seed]
    var bounds: Rect2 = game.get_viewport_rect()
    check.call(bounds.encloses(game.reward_choices.get_global_rect()) and bounds.encloses(title.get_global_rect()),
        "%s: the Campaign menu fits, menu %s in %s" % [name, game.reward_choices.get_global_rect(), bounds])
    check.call(title.get_line_count() == title.get_visible_line_count() and title.get_line_count() <= 2
        and (map == 0 or title.text.contains(str(game.state.match_seed))),
        "%s: the whole heading is shown, in %d lines" % [name, title.get_line_count()])
    game.queue_free()
    frame.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

## The seed from 1 to 2,147,483,647 that is drawn widest in the heading's font.
static func _widest_seed() -> int:
    var font: Font = RavenTheme.display_font()
    var widest := 2147483647
    for first in ["1", "2"]:
        for digit in 10:
            var seed := int(first + str(digit).repeat(9))
            if seed <= 2147483647 and font.get_string_size(str(seed), HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x \
                    > font.get_string_size(str(widest), HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x:
                widest = seed
    return widest

static func _choices(check: Callable) -> void:
    var path := "user://test-maps-%d.cfg" % Time.get_ticks_usec()
    for map in Choices.MAPS.size():
        for kingdom: int in [1, 2]:
            var choices := Choices.new()
            choices.map = map
            choices.kingdom = kingdom
            choices.first_turn = Choices.COMPUTER_FIRST
            choices.save(path)
            check.call(Choices.load_saved(path).map == map, "the map size is remembered")
            var game: GameState = choices.create()
            var name := "%s, kingdom %d" % [Choices.MAPS[map], kingdom]
            check.call(game != null and game.map_size.x == [24, 40, 64, 96][map] and game.factions.size() == [2, 2, 4, 6][map],
                "%s: the campaign has the chosen size and number of kingdoms" % name)
            check.call(Choices.local_seat(game) == kingdom and game.ai_difficulties.size() == game.factions.size() - 1
                and game.is_computer_turn(), "%s: one player, every other kingdom is a rival, a rival starts" % name)
            var names := {}
            for faction: Dictionary in game.factions.values():
                names[faction.armies.values()[0].heroes[0].name] = true
            check.call(names.size() == game.factions.size() and not names.keys().any(func(hero: String) -> bool: return hero.begins_with("Warlord")),
                "%s: every kingdom starts with a named hero" % name)
    DirAccess.remove_absolute(path)
    var small := Choices.new()
    small.map = 1
    check.call(small.create().terrain != small.create().terrain, "a generated map is new every time")

static func _view(check: Callable, tree: SceneTree, css: Vector2, map: int) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    var base := Vector2(UiStyle.canvas_size(css))
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = Vector2i(base)
    var frame := SubViewport.new()
    frame.size = Vector2i((css / minf(css.x / base.x, css.y / base.y)).round())
    tree.root.add_child(frame)
    var game = load("res://scenes/main.tscn").instantiate()
    game.css_window_override = css
    game.campaign_path = "user://maps-test.save"
    game.show_campaign_introduction = false
    frame.add_child(game)
    var choices := Choices.new()
    choices.map = map
    game._start_chosen_campaign(choices)
    for step in 4:
        await tree.process_frame
    var name := "%s at %dx%d" % [Choices.MAPS[map], css.x, css.y]
    var board = game.board
    var button: Button = game.whole_map_button
    var army: Dictionary = game.state.selected_army(1)
    game._focus_hero_from_carousel(1, army.heroes.front().id)
    for step in 2:
        await tree.process_frame
    var normal: float = board._cell_size()
    check.call(not game.player_label.visible, "%s: a lone player is not told whose turn it is" % name)
    var on_screen := func(tile: Vector2i) -> bool:
        return absf(board.tile_screen_rect(tile).get_area() / pow(board._cell_size(), 2.0) - 1.0) < 0.02
    check.call(normal / game.ui_unit >= 44.0 and on_screen.call(army.tile), "%s: choosing the hero shows it at a size that can be played" % name)
    check.call(button.is_visible_in_tree() == (map > 0), "%s: only a map larger than Extra Small has the map button" % name)
    if map == 0:
        _drawing(check, board, name)
    else:
        button.pressed.emit()
        await tree.process_frame
        check.call(board.is_far() and on_screen.call(Vector2i.ZERO) and on_screen.call(game.state.map_size - Vector2i.ONE)
            and board.selected, "%s: the button shows the whole map and keeps the hero selected" % name)
        var before: Dictionary = game.state.snapshot()
        var corner: Vector2i = game.state.map_size - Vector2i(6, 6)
        board.ground.show_view(board._origin(board._cell_size()), board._cell_size())
        var tiny: bool = board._cell_size() < Ground.OVERVIEW_CELL
        check.call(board.ground.overview.visible == tiny and board.ground.lands.visible != tiny, "%s: which is one picture where the squares are tiny" % name)
        game._sync_whole_map_button()
        check.call(button.text == "Back", "%s: the button now leads back" % name)
        var across: Vector2 = board.size
        board.size = Vector2(across.y, across.x)
        check.call(board.is_far() and on_screen.call(Vector2i.ZERO) and on_screen.call(game.state.map_size - Vector2i.ONE),
            "%s: the whole map still fits after the screen turned" % name)
        board.size = across
        _click(board, corner)
        await tree.process_frame
        check.call(is_equal_approx(board._cell_size(), normal) and on_screen.call(corner) and game.state.snapshot() == before,
            "%s: a tap on the whole map goes there and gives no order" % name)
        board.ground.show_view(board._origin(normal), normal)
        var drawn: int = board.ground.blocks.values().filter(func(pair: Array) -> bool: return pair[0].visible).size()
        var most := (ceili(board.size.x / (normal * Ground.BLOCK)) + 1) * (ceili(board.size.y / (normal * Ground.BLOCK)) + 1)
        check.call(drawn > 0 and drawn <= most, "%s: only what is on the screen is drawn (%d blocks)" % [name, drawn])
        button.pressed.emit()
        button.pressed.emit()
        await tree.process_frame
        check.call(on_screen.call(army.tile) and board.selected and not board.is_far(), "%s: the button leads back to the hero" % name)
        board.focus_region(Vector2i(-1, -1), true)
        board.look_at_tile(corner)
        board.follow_region(corner)
        check.call(is_equal_approx(board._cell_size(), normal), "%s: following a rival keeps the size of the squares" % name)
        var home: Vector2i = game.state.factions[1].capital.tile
        game._focus_settlement_from_carousel(home)
        await tree.process_frame
        check.call(on_screen.call(home) and not board.is_far(), "%s: choosing a city shows it" % name)
    if map == 3:
        await _kingdoms(check, tree, game, name)
    frame.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

## Moving the map reuses what is drawn, and what is hidden never changes the drawing.
static func _drawing(check: Callable, board, name: String) -> void:
    var ground = board.ground
    var cell: float = board._cell_size()
    ground.show_view(board._origin(cell), cell)
    var known := {}
    for at: Vector2i in ground.blocks:
        known[at] = ground.blocks[at][0].known
    var hidden: Array = board.state.terrain.keys().filter(func(tile: Vector2i) -> bool:
        return board.state.tile_visibility(1, tile) == GameState.Visibility.UNEXPLORED)
    var truth: Dictionary = board.state.terrain
    board.state.terrain = truth.duplicate()
    for tile: Vector2i in hidden:
        board.state.terrain[tile] = ground.Terrain.SNOW
    ground.show_view(board._origin(cell) - Vector2(30, 10), cell)
    var same := true
    for at: Vector2i in known:
        same = same and ground.blocks[at][0].known == known[at]
    check.call(same and not hidden.is_empty(), "%s: moving the map, or a change out of sight, draws nothing again" % name)
    board.state.terrain = truth
    var shown: Vector2i = hidden.filter(func(tile: Vector2i) -> bool: return known.has(tile / Ground.BLOCK)).front()
    board.state._explored[1][shown] = true
    ground.show_view(board._origin(cell), cell)
    check.call(ground.blocks[shown / Ground.BLOCK][0].known != known[shown / Ground.BLOCK], "%s: a newly explored square is drawn" % name)

static func _click(board, tile: Vector2i) -> void:
    var cell: float = board._cell_size()
    for pressed: bool in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = pressed
        event.position = board._origin(cell) + (Vector2(tile) + Vector2(0.5, 0.5)) * cell
        board._gui_input(event)


static func _kingdoms(check: Callable, tree: SceneTree, game, name: String) -> void:
    game.state.match_seed = _widest_seed()
    var snapshot: Dictionary = game.state.snapshot()
    const Save = preload("res://scripts/core/campaign_save.gd")
    game.campaign_path = "user://test-kingdoms-%d.save" % Time.get_ticks_usec()
    check.call(Save.write(game.state, false, game.campaign_path) == OK, "create a resume entry")
    game._open_campaign_menu(false, "Campaign saved on this device.")
    await tree.process_frame
    await tree.process_frame
    check.call(game.get_viewport_rect().encloses(game.reward_choices.get_global_rect()), "%s: Campaign fits" % name)
    check.call(game.reward_choices.find_child("Kingdoms", true, false) == null, "%s: the kingdoms are under World, not Campaign (#801)" % name)
    game._close_reward()
    game.world_button.pressed.emit()
    for tick in 5:
        await tree.process_frame
    var list: ScrollContainer = game.reward_choices.get_node("PublicNews")
    var back: Button = game.reward_choices.get_child(-1)
    var bounds: Rect2 = game.get_viewport_rect()
    check.call(list.get_child(0).get_child_count() == 7 and back.accessibility_description.contains("(you)")
        and game._public_news_text().split("\n").size() == 19
        and bounds.encloses(back.get_global_rect()) and bounds.encloses(list.get_global_rect()),
        "%s: six public kingdoms fit with Back outside the list" % name)
    back.pressed.emit()
    check.call(game.board_and_controls.visible and not game.reward_panel.visible and game.state.snapshot() == snapshot,
        "%s: World returns to the map without changing play" % name)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(game.campaign_path))
    game._close_reward()
    game.handoff.show()
    game._open_kingdoms()
    check.call(not game.reward_panel.visible and game._public_news_text().is_empty(), "%s: handoff hides public status" % name)
    game.handoff.hide()
    for seat in range(2, 7):
        game.state._falls[seat] = {"day": 1, "victor": 1 if seat == 2 else 0, "seen": []}
    game._open_report_history()
    check.call(game.report_history.visible_text().count("has fallen") == 5
        and game.state.eliminations(1, false, true).size() == 5, "%s: Journal reads all falls without delivery" % name)
    game._close_report_history()
    game.state.winner = 1
    game.state.campaign_outcome = GameState.CampaignOutcome.STEEL
    game._show_finished_campaign()
    for tick in 4:
        await tree.process_frame
    var summary: ScrollContainer = game.reward_choices.get_node("CampaignSummaryScroll")
    var notices := 0
    for item: Label in summary.find_children("*", "Label", true, false):
        if item.text.contains("has fallen"):
            notices += 1
    check.call(notices == 5 and game._public_news_text().count("has fallen") == 5 and bounds.encloses(game.reward_choices.get_child(-1).get_global_rect()),
        "%s: five final proclamations scroll above reachable ending actions" % name)
