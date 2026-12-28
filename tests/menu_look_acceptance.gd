extends RefCounted

## The Menu on the map and the screens around a campaign wear the look of the management screens (#837): no wood,
## parchment or brass plate is left on them, and nothing leaves the screen. `shot` can save a picture of every page.
const Gains = preload("res://tests/gains_acceptance.gd")
const HallOfFame = preload("res://scripts/core/hall_of_fame.gd")
const Flow = preload("res://tests/realm_flow_acceptance.gd")
const ParchmentPage = preload("res://scripts/ui/parchment_page.gd")
const PAGES: Array[String] = ["setup", "slots", "settings", "hall", "how_to", "guide", "topic", "legend"]
const HALL := "user://menu-look-hall.json"

static func run(check: Callable, tree: SceneTree, shot := Callable()) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    for window: Vector2i in Flow.SIZES:
        tree.root.size = window
        tree.root.content_scale_size = UiStyle.canvas_size(Vector2(window))
        await _walk(check, tree, window, shot)
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _walk(check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    var instance = await Gains.campaign(tree)
    for frame in 4:
        await tree.process_frame
    instance.actions_button.pressed.emit()
    await _see(check, tree, instance, instance.command_frame.frame, "menu", window, shot)
    instance.actions_button.pressed.emit()
    var menu = instance.start_menu
    menu.preference_path = "user://menu-look-test.cfg"
    menu.hall_path = HALL
    menu.version_text = "Version 0.0.0"
    var entries: Array[Dictionary] = [
        {"automatic": true, "slot": 0, "status": "saved", "id": 4821, "map": "seeded_small", "stamp": 1766900000000000, "recovered": true, "day": 23, "kingdom": "Orange Kingdom", "path": ""},
        {"automatic": false, "slot": 1, "status": "saved", "id": 0, "map": "extra_small", "stamp": 1766900000000000, "recovered": false, "day": 8, "kingdom": "Blue Kingdom", "path": ""},
        {"automatic": false, "slot": 2, "status": "empty"},
        {"automatic": false, "slot": 3, "status": "unreadable"},
    ]
    instance._hide_for_start_menu()
    for page: String in PAGES:
        if page == "slots":
            menu.open_slots(entries, false)
        elif page == "setup":
            menu.open_setup("Day 188 · Normal · Orange Kingdom")
        else:
            menu._show(page)
        await _see(check, tree, instance, menu, page, window, shot)
    menu.open_setup("")
    menu.choices.players = 2
    menu._build()
    await _see(check, tree, instance, menu, "setup-hot-seat", window, shot)
    menu.choices.players = 1
    instance.free()

static func _see(check: Callable, tree: SceneTree, instance: Control, screen: Control, name: String, window: Vector2i, shot: Callable) -> void:
    for frame in 6:
        await tree.process_frame
    if shot.is_valid():
        await shot.call("%s-%dx%d" % [name, window.x, window.y])
    var old := []
    var outside := []
    var small := []
    var room: Rect2 = instance.get_viewport_rect().grow(0.5)
    var touch := UiStyle.touch_px(screen) - 1.0
    var parts: Array[Node] = screen.find_children("*", "Control", true, false)
    parts.append(screen)
    for part: Control in parts:
        if not part.is_visible_in_tree() or part is ScrollBar:
            continue
        var area := part.get_global_rect()
        if area.position.x < room.position.x or area.end.x > room.end.x:
            outside.append([part.name, area])
        if part is Button and (area.size.x < touch or area.size.y < touch):
            small.append([part.name, area.size])
        if part is Button:
            for words: Control in part.find_children("*", "Label", true, false):
                if not area.grow(1.0).encloses(words.get_global_rect()):
                    outside.append([part.name, words.text])
        for style_name: String in ["panel", "normal", "pressed", "disabled", "hover"]:
            if part.has_theme_stylebox(style_name):
                var style := part.get_theme_stylebox(style_name)
                if style is ParchmentPage or style is StyleBoxTexture and style != RealmUi.page_style():
                    old.append([part.name, style_name])
    check.call(old.is_empty(), "%s has no wood, parchment or brass at %s: %s" % [name, window, old.slice(0, 4)])
    check.call(outside.is_empty(), "%s stays inside the screen at %s: %s" % [name, window, outside.slice(0, 4)])
    check.call(small.is_empty(), "every button of %s can be touched at %s: %s" % [name, window, small.slice(0, 4)])
