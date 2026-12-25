extends RefCounted

## #722: the iOS app sizes things in Apple's points and keeps clear of the Dynamic Island and the home indicator.

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")

## Device: [pixels, pixels per point, safe area in pixels].
const DEVICES := {
    "iPhone 17 Pro": [Vector2(1206, 2622), 3.0, Rect2(0, 186, 1206, 2334)],
    "iPhone SE": [Vector2(750, 1334), 2.0, Rect2(0, 40, 750, 1294)],
    "iPad Pro 13": [Vector2(2064, 2752), 2.0, Rect2(0, 64, 2064, 2648)],
    "iPad Pro 13 on its side": [Vector2(2752, 2064), 2.0, Rect2(0, 64, 2752, 1960)],
}

static func run(check: Callable, tree: SceneTree) -> void:
    check.call(UiStyle.to_points(Vector2(1206, 2622), 3.0) == Vector2(402, 874), "three device pixels are one point")
    check.call(UiStyle.to_points(Vector2(800, 600), 0.0) == Vector2(800, 600), "an unknown density changes nothing")
    check.call(UiStyle.insets_of(Vector2(1206, 2622), Rect2(), 1.0) == Vector4.ZERO, "an unknown safe area changes nothing")
    check.call(UiStyle.insets_of(Vector2(1200, 2600), Rect2(0, 180, 1200, 2320), 0.5) == Vector4(0, 90, 0, 50), "the safe area in logical px")
    for device: String in DEVICES:
        await _device(check, tree, device, DEVICES[device][0], DEVICES[device][1], DEVICES[device][2])
    UiStyle.safe_insets = Vector4.ZERO

static func _device(check: Callable, tree: SceneTree, name: String, pixels: Vector2, density: float, safe: Rect2) -> void:
    var points := UiStyle.to_points(pixels, density)
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    tree.root.size = Vector2i(points)
    tree.root.content_scale_size = UiStyle.canvas_size(points)
    var frame := SubViewport.new()
    var base := Vector2(UiStyle.canvas_size(points))
    var zoom := minf(points.x / base.x, points.y / base.y)
    frame.size = Vector2i((points / zoom).round())
    tree.root.add_child(frame)
    var game = load("res://scenes/main.tscn").instantiate()
    game.css_window_override = points
    game.safe_insets_override = UiStyle.insets_of(pixels, safe, frame.size.x / pixels.x)
    game.campaign_path = "user://ios-points-test.save"
    game.show_campaign_introduction = false
    frame.add_child(game)
    game._open_main_menu()
    await _settle(tree)
    var whole := Rect2(Vector2.ZERO, frame.size)
    var inset: Vector4 = game.safe_insets_override
    var free := Rect2(inset.x, inset.y, whole.size.x - inset.x - inset.z, whole.size.y - inset.y - inset.w)
    check.call(inset.y > 0.0 and game.get_global_rect().is_equal_approx(free), "%s: the game fills the safe area %s" % [name, game.get_global_rect()])
    check.call(game.background.get_global_rect().is_equal_approx(whole) and game.menu_backdrop.get_global_rect().is_equal_approx(whole)
        and game.guided_coach.get_global_rect().is_equal_approx(whole), "%s: the backgrounds reach the edges" % name)
    _buttons(check, game.start_menu, free, game.ui_unit, name + " start screen")
    game._start_chosen_campaign(Choices.new())
    await _settle(tree)
    _buttons(check, game.top_bar, free, game.ui_unit, name + " map")
    check.call(free.grow(1.0).encloses(game.control_cluster.get_global_rect()), "%s: the lists are inside the safe area" % name)
    game._toggle_command_drawer()
    await _settle(tree)
    check.call(free.encloses(game.command_frame.frame.get_global_rect()), "%s: the menu is inside the safe area" % name)
    check.call(game.command_frame.get_node("Shade").get_global_rect().is_equal_approx(whole), "%s: its shade reaches the edges" % name)
    game._toggle_command_drawer()
    game._show_settlement_management(game.state.factions[1].capital.tile, false)
    await _settle(tree)
    check.call(free.grow(1.0).encloses(game.settlement_management.get_global_rect()), "%s: the city is inside the safe area" % name)
    # Turned or resized: the edges change while the game runs.
    game.safe_insets_override = Vector4.ZERO
    game._resize_board()
    await _settle(tree)
    check.call(game.get_global_rect().is_equal_approx(whole) and UiStyle.room(game) == whole.size, "%s: the whole window without a safe area" % name)
    frame.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _settle(tree: SceneTree) -> void:
    for step in 4:
        await tree.process_frame

static func _buttons(check: Callable, root: Control, free: Rect2, unit: float, name: String) -> void:
    var wrong: Array[String] = []
    var seen := 0
    for button: Button in root.find_children("*", "Button", true, false):
        if not button.is_visible_in_tree():
            continue
        seen += 1
        var box := button.get_global_rect()
        if minf(box.size.x, box.size.y) / unit < 43.9 or not free.grow(1.0).encloses(box):
            wrong.append("%s %s" % [button.name, box])
    check.call(seen > 0 and wrong.is_empty(), "%s: %d buttons of at least 44 points inside the safe area %s" % [name, seen, wrong])
