extends RefCounted

## The Menu on the map and the screens around a campaign wear the look of the management screens (#837): no wood,
## parchment or brass plate is left on them, and nothing leaves the screen. `shot` can save a picture of every page.
const Gains = preload("res://tests/gains_acceptance.gd")
const HallOfFame = preload("res://scripts/core/hall_of_fame.gd")
const Flow = preload("res://tests/realm_flow_acceptance.gd")
const PAGES: Array[String] = ["setup", "slots", "settings", "hall", "how_to", "guide", "topic", "legend"]
const HALL := "user://menu-look-hall.json"
const VICTORY := {"scenario_id": "seeded_small", "tracked": true, "color": "Orange", "player": "WWWWWWWWWWWWWWWW", "difficulty": 2,
    "day": 188, "outcome": 1, "finished_at": 1766900000}

static func run(check: Callable, tree: SceneTree, shot := Callable()) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    var hall := FileAccess.open(HALL, FileAccess.WRITE)
    hall.store_string(JSON.stringify({"player": "Player", "entries": [VICTORY]}))
    hall.close()
    _crowns(check)
    for window: Vector2i in Flow.SIZES:
        tree.root.size = window
        tree.root.content_scale_size = UiStyle.canvas_size(Vector2(window))
        await _walk(check, tree, window, shot)
    DirAccess.remove_absolute(HALL)
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

## One crown everywhere: plain gold, as on the app icon, without red, blue or green gems (#872).
static func _crowns(check: Callable) -> void:
    var small: Image = preload("res://assets/ui/hud-crown.png").get_image()
    var large := Image.load_from_file(ProjectSettings.globalize_path("res://platform/ios/app-icon.png"))
    check.call(small.get_width() >= 192 and small.has_mipmaps(), "the small crown is large enough to be sharp on a phone")
    check.call(large.get_size() == Vector2i(1024, 1024) and not large.detect_alpha(), "the app icon is an opaque 1024 square")
    for entry: Array in [["small crown", small], ["app icon", large]]:
        var gems := 0
        for y in range(0, entry[1].get_height(), 2):
            for x in range(0, entry[1].get_width(), 2):
                var color: Color = entry[1].get_pixel(x, y)
                var red := color.r > 0.45 and color.g < color.r * 0.3
                var blue := color.b > 0.45 and color.b > color.r * 1.3
                var green := color.g > 0.35 and color.g > color.r * 1.2
                gems += int(color.a > 0.5 and (red or blue or green))
        check.call(gems == 0, "the %s has no gems: %d colored spots" % [entry[0], gems])
    # tools/build-crown-icon.py cuts this square out of the icon and makes it a quarter brighter.
    var cut := large.get_region(Rect2i(55, 91, 906, 906))
    cut.resize(small.get_width(), small.get_height(), Image.INTERPOLATE_LANCZOS)
    var difference := 0.0
    var compared := 0
    for y in small.get_height():
        for x in small.get_width():
            var color := small.get_pixel(x, y)
            if color.a > 0.95:
                var other := cut.get_pixel(x, y)
                difference += absf(color.r - minf(1.0, other.r * 1.25)) + absf(color.g - minf(1.0, other.g * 1.25))
                compared += 1
    check.call(compared > 4000 and difference / maxi(1, compared) < 0.08,
        "the small crown is the crown of the app icon: %d points, difference %.3f" % [compared, difference / maxi(1, compared)])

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
        if page == "hall":
            check.call(menu.find_child("HallEntry1", true, false) != null, "the Hall of Fame shows a victory at %s" % window)
    menu.open_setup("")
    menu.choices.map = 4
    menu.choices.share(3)
    menu._build()
    await _see(check, tree, instance, menu, "setup-hot-seat", window, shot)
    menu.find_child("PreviewMap", true, false).pressed.emit()
    await _see(check, tree, instance, menu._preview, "setup-preview", window, shot)
    check.call(instance.get_viewport_rect().grow(0.5).encloses(menu._preview.find_child("Window", true, false).get_global_rect()),
        "the whole map preview fits %s" % window)
    menu._preview.dismiss()
    menu.find_child("ExplainAi", true, false).pressed.emit()
    await _see(check, tree, instance, menu._ai_help, "setup-ai-levels", window, shot)
    check.call(instance.get_viewport_rect().grow(0.5).encloses(menu._ai_help.find_child("Window", true, false).get_global_rect()),
        "the whole window about the AI levels fits %s" % window)
    menu._ai_help.dismiss()
    instance.free()

static func _see(check: Callable, tree: SceneTree, instance: Control, screen: Control, name: String, window: Vector2i, shot: Callable) -> void:
    for frame in 6:
        await tree.process_frame
    if shot.is_valid():
        await shot.call("%s-%dx%d" % [name, window.x, window.y])
    var old := []
    var outside := []
    var small := []
    var cut := []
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
            var focus := part.get_theme_stylebox("focus") as StyleBoxFlat
            var list := _list_around(part)
            if focus != null and list != null:
                var frame := area.grow_individual(focus.expand_margin_left, focus.expand_margin_top, focus.expand_margin_right, focus.expand_margin_bottom)
                if not list.get_child(0).get_global_rect().grow(0.5).encloses(frame):
                    cut.append([part.name, frame])
        for style_name: String in ["panel", "normal", "pressed", "hover_pressed", "disabled", "hover", "focus"]:
            if part.has_theme_stylebox(style_name):
                var style := part.get_theme_stylebox(style_name)
                if style is StyleBoxTexture and style != RealmUi.page_style():
                    old.append([part.name, style_name])
    check.call(old.is_empty(), "%s has no wood, parchment or brass at %s: %s" % [name, window, old.slice(0, 4)])
    check.call(outside.is_empty(), "%s stays inside the screen at %s: %s" % [name, window, outside.slice(0, 4)])
    check.call(cut.is_empty(), "the focus frame of %s is whole in its list at %s: %s" % [name, window, cut.slice(0, 4)])
    check.call(small.is_empty(), "every button of %s can be touched at %s: %s" % [name, window, small.slice(0, 4)])

static func _list_around(part: Node) -> ScrollContainer:
    while part != null and not part is ScrollContainer:
        part = part.get_parent()
    return part
