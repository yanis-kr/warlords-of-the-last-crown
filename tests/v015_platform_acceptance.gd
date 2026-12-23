extends RefCounted

## TAD v0.15 §2: one interface for every screen. A larger screen shows more of the game, at the size it has on a phone.

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")

const PHONES: Array[Vector2] = [Vector2(320, 568), Vector2(375, 667), Vector2(390, 664), Vector2(390, 844), Vector2(430, 932)]
const LARGE: Array[Vector2] = [Vector2(744, 1133), Vector2(820, 1180), Vector2(1180, 820), Vector2(1366, 1024), Vector2(1280, 720), Vector2(1920, 1080)]

static func run(check: Callable, tree: SceneTree) -> void:
    for phone in PHONES:
        check.call(UiStyle.canvas_size(phone) == Vector2i(640, 480), "a %s phone keeps the canvas it had" % phone)
    for screen in LARGE:
        var canvas := Vector2(UiStyle.canvas_size(screen))
        check.call(absf(canvas.x / screen.x - 4.0 / 3.0) < 0.01 and absf(canvas.y / screen.y - 4.0 / 3.0) < 0.01,
            "%s shows more instead of larger" % screen)
    check.call(UiStyle.panel_margin(Vector2(640, 1934), 8.0) == Vector2(8, 8), "a narrow split view is used from top to bottom")
    for screen in LARGE:
        await _screens(check, tree, screen)
    await _screens(check, tree, Vector2(390, 844))

static func _screens(check: Callable, tree: SceneTree, css: Vector2) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    tree.root.size = Vector2i(css)  # the panels measure the window they are in
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    var frame := SubViewport.new()
    var base := Vector2(UiStyle.canvas_size(css))
    var zoom := minf(css.x / base.x, css.y / base.y)
    frame.size = Vector2i((css / zoom).round())
    tree.root.add_child(frame)
    var game = load("res://scenes/main.tscn").instantiate()
    game.css_window_override = css
    game.campaign_path = "user://platform-test.save"
    game.show_campaign_introduction = false
    frame.add_child(game)
    game._start_chosen_campaign(Choices.new())
    for step in 4:
        await tree.process_frame
    var screen := Rect2(Vector2.ZERO, game.size)
    var name := "%dx%d" % [css.x, css.y]
    var gate: Vector2i = game.state.factions[1].capital.tile
    game._focus_hero_from_carousel(1, game.state.selected_army(1).heroes.front().id)
    for step in 2:
        await tree.process_frame
    var outside: Array[String] = []
    for control: Control in [game.end_turn_button, game.actions_button, game.troop_strip_scroll, game.control_cluster, game.dial_toggle]:
        if control.is_visible_in_tree() and not screen.grow(1.0).encloses(control.get_global_rect()):
            outside.append(control.name)
    check.call(outside.is_empty(), "%s: the map controls are on screen %s" % [name, outside])
    var square: float = game.board._cell_size() / game.ui_unit
    check.call(square >= 44.0 and square <= 125.0, "%s: a map square is easy to touch (%.0f points)" % [name, square])
    check.call(game.board._cell_size() * game.state.map_size.x >= game.board.size.x - 1.0, "%s: the map fills the width" % name)
    game._toggle_command_drawer()
    for step in 2:
        await tree.process_frame
    check.call(screen.encloses(game.command_frame.frame.get_global_rect()), "%s: the menu stays on screen %s" % [name, game.command_frame.frame.get_global_rect()])
    game._toggle_command_drawer()
    game._open_troops()
    for step in 4:
        await tree.process_frame
    _column(check, game, game.troop_panel, name + " hero")
    if game.size.x > UiStyle.PANEL_SIZE.x + 16.0:
        check.call(game.menu_backdrop.visible, "%s: the landscape is behind the hero screen" % name)
        game.troop_panel.hide()
        game._close_level_up()
        check.call(game.menu_backdrop.visible, "%s: and still there after choosing a level-up" % name)
    game._close_troops()
    for step in 2:
        await tree.process_frame
    check.call(game.board.size.x > game.size.x - 40.0, "%s: the map has the whole width again" % name)
    game._show_settlement_management(gate, false)
    for step in 3:
        await tree.process_frame
    _column(check, game, game.settlement_management, name + " city")
    var scene: Control = game.settlement_management.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node.get_script() == preload("res://scripts/ui/city_scene.gd"))[0]
    var overlapping: Array[String] = []
    var small: Array[String] = []
    var plots: Array = scene.plots.values()
    for index in plots.size():
        var picture: float = minf(plots[index].size.x, plots[index].size.y) / game.ui_unit
        if picture < 44.0:
            small.append("%s %.0f" % [plots[index].name, picture])
        for other in range(index + 1, plots.size()):
            var shared: Rect2 = plots[index].get_rect().intersection(plots[other].get_rect())
            if shared.size.x > 8.0 * game.ui_unit and shared.size.y > 14.0 * game.ui_unit:
                overlapping.append("%s/%s" % [plots[index].name, plots[other].name])
    check.call(small.is_empty() and overlapping.is_empty(), "%s: every building can be touched on its own %s %s" % [name, small, overlapping])
    frame.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _column(check: Callable, game, panel: Control, name: String) -> void:
    var area := panel.get_global_rect()
    check.call(area.size.x <= UiStyle.PANEL_SIZE.x + 1.0 and area.size.y <= UiStyle.PANEL_SIZE.y + 1.0
        and absf(area.get_center().x - game.size.x * 0.5) < 2.0 and Rect2(Vector2.ZERO, game.size).encloses(area),
        "%s: a centered panel of sensible width %s in %s" % [name, area, game.size])
