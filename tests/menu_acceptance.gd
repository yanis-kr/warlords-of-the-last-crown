extends RefCounted

## The menu blocks the game behind it and fits the screen (#688, TAD v0.15 sections 9.4 and 9.5). Real touches, clicks
## and keys are sent to the window; none may change the campaign, the camera, the selection or the route.

const GameState = preload("res://scripts/core/game_state.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const BlockingWindow = preload("res://scripts/ui/blocking_window.gd")

## The visible heights that Safari leaves are among them.
const SCREENS := [Vector2(375, 667), Vector2(390, 844), Vector2(430, 932), Vector2(390, 664), Vector2(390, 553),
    Vector2(820, 1180), Vector2(1180, 820), Vector2(1280, 720)]

static func run(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    for css: Vector2 in SCREENS:
        var main = await _game(tree, css, GameState.EXTRA_SMALL)
        await _fits(main, check, tree, css)
        main.free()
    for size: String in [GameState.EXTRA_SMALL, GameState.SEEDED_SMALL, GameState.STANDARD, GameState.LARGE]:
        var main = await _game(tree, Vector2(390, 664), size)
        await _blocks(main, check, tree, size)
        main.free()
    var main = await _game(tree, Vector2(390, 553), GameState.EXTRA_SMALL)
    await _scrolls(main, check, tree)
    await _keyboard(main, check, tree)
    await _held_touch(main, check, tree)
    await _two_windows(main, check, tree)
    main.free()
    main = await _game(tree, Vector2(390, 664), GameState.EXTRA_SMALL)
    await _lesson(main, check, tree)
    main.free()
    main = await _game(tree, Vector2(390, 664), GameState.EXTRA_SMALL)
    await _campaign_commands(main, check, tree)
    main.free()
    await _main_menu(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas

## The main menu on small phones and in short windows, with a save and each message it can show (#776).
static func _main_menu(check: Callable, tree: SceneTree) -> void:
    for css: Vector2 in [Vector2(320, 568), Vector2(320, 454), Vector2(390, 553), Vector2(390, 664), Vector2(390, 844), Vector2(667, 331),
            Vector2(667, 287), Vector2(844, 340), Vector2(568, 320)]:
        var main = await _game(tree, css, GameState.EXTRA_SMALL)
        var menu = main.start_menu
        var pixels := UiStyle.canvas_scale(menu)
        var short: bool = css.y < (330.0 if css.x > 560.0 else 600.0)  # four buttons; the Hall of Fame is in Settings
        for message: String in ["", "This save uses an unsupported version.", "The saved campaign cannot be read by this version."]:
            menu.open_main("Day 188 · Normal · Orange Kingdom", message)
            await _frames(tree)
            var screen: Rect2 = menu.get_viewport_rect().grow(0.5)
            var others: Array[String] = ["OpenNewGame", "OpenHowToPlay", "OpenSettings"]
            check.call((menu.find_child("OpenHallOfFame", true, false) == null) == short, "Hall of Fame is on the main menu where it has room at %s" % css)
            if not short:
                others.append("OpenHallOfFame")
            for id: String in ["ResumeCampaign"] + others:
                var area: Rect2 = menu.find_child(id, true, false).get_global_rect()
                check.call(screen.encloses(area) and area.size.y * pixels >= 43.9,
                    "%s is on screen and can be touched at %s, message '%s' (got %s in %s)" % [id, css, message, area, screen])
            var resume: Button = menu.find_child("ResumeCampaign", true, false)
            for id: String in others:
                var other: Button = menu.find_child(id, true, false)
                var plate: StyleBox = other.get_theme_stylebox("normal")
                var middle := (plate.content_margin_left + other.size.x - plate.content_margin_right) * 0.5
                var words_at: Rect2 = resume.find_children("*", "Label", true, false)[0].get_global_rect()
                check.call(is_equal_approx(other.size.x, resume.size.x) and absf(other.global_position.x - resume.global_position.x) < 0.5
                    and absf(words_at.get_center().x - resume.global_position.x - middle) < 1.0,
                    "%s is as wide as Continue and its words are in line at %s (#782)" % [id, css])
                check.call(other.size.y <= resume.size.y, "%s stays secondary to Continue at %s" % [id, css])
            var lines: Array = resume.find_children("*", "Label", true, false)
            var held := func(label: Label) -> bool:
                return label.get_line_count() == 1 and resume.get_global_rect().encloses(label.get_global_rect())
            check.call(lines.size() == 2 and lines.all(held), "Continue holds its two lines at %s" % css)
            var words: Label = lines[0]
            var wide := words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
                words.get_theme_font_size("font_size")).x
            var start := (words.get_global_rect().get_center().x - wide * 0.5 - resume.global_position.x) * pixels
            check.call(start >= 0, "Continue fits its centered row at %s" % css)
            var sword := resume.find_child("Sword", true, false) as TextureRect
            check.call(sword != null and resume.get_global_rect().grow(1).encloses(sword.get_global_rect())
                and sword.global_position.y >= lines[1].get_global_rect().end.y - 0.5, "Sword fits below save details at %s" % css)
        if short:
            menu.find_child("OpenSettings", true, false).pressed.emit()
            await _frames(tree)
            var list: Button = menu.find_child("OpenHallOfFame", true, false)
            check.call(list != null and list.size.y * pixels >= 43.9, "Settings opens the Hall of Fame at %s" % css)
            list.pressed.emit()
            await _frames(tree)
            check.call(menu.page == "hall", "the Hall of Fame opens from Settings at %s" % css)
        main.free()

static func _game(tree: SceneTree, css: Vector2, size: String) -> Node:
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    var main = load("res://scenes/main.tscn").instantiate()
    main.css_window_override = css
    main.campaign_path = "user://menu-test.save"
    main.show_campaign_introduction = false
    tree.root.add_child(main)
    await tree.process_frame
    main.start_menu.hide()
    main.board_and_controls.show()
    main.state = GameState.new(1, 42, size)
    main.board.state = main.state
    main.board.focus_region(main.state.factions[1].capital.tile, true)
    main._focus_hero_from_carousel(1, main.state.selected_army(1).heroes.front().id)
    await _frames(tree)
    return main

static func _frames(tree: SceneTree, count := 5) -> void:
    for frame in count:
        await tree.process_frame

static func _open(main, tree: SceneTree) -> void:
    if not main.command_frame.visible:
        main.actions_button.pressed.emit()
    await _frames(tree)

static func _touch(tree: SceneTree, at: Vector2, down: bool, finger := 0) -> void:
    var event := InputEventScreenTouch.new()
    event.index = finger
    event.position = tree.root.get_final_transform() * at
    event.pressed = down
    Input.parse_input_event(event)
    await _frames(tree, 2)

static func _drag(tree: SceneTree, from: Vector2, to: Vector2, finger := 0) -> void:
    var event := InputEventScreenDrag.new()
    event.index = finger
    event.position = tree.root.get_final_transform() * to
    event.relative = tree.root.get_final_transform().basis_xform(to - from)
    event.screen_relative = event.relative
    Input.parse_input_event(event)
    await _frames(tree, 2)

static func _tap(tree: SceneTree, at: Vector2) -> void:
    await _touch(tree, at, true)
    await _touch(tree, at, false)

static func _swipe(tree: SceneTree, from: Vector2, to: Vector2) -> void:
    await _touch(tree, from, true)
    for step in 6:
        await _drag(tree, from.lerp(to, step / 6.0), from.lerp(to, (step + 1) / 6.0))
    await _touch(tree, to, false)

static func _mouse(tree: SceneTree, at: Vector2, button: MouseButton, down: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = button
    event.position = tree.root.get_final_transform() * at
    event.global_position = event.position
    event.pressed = down
    Input.parse_input_event(event)
    await _frames(tree, 2)

static func _key(tree: SceneTree, code: Key) -> void:
    for down: bool in [true, false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.physical_keycode = code
        event.pressed = down
        Input.parse_input_event(event)
        await _frames(tree, 2)

## Everything the menu has to leave alone.
static func _game_now(main) -> Array:
    return [main.state.snapshot().hash(), main.board._view_center, main.board._cell_size(), main.board.selected,
        main.state.selected_army(1).tile, main.preview_destination, main.hero_scroll.scroll_vertical,
        main.city_scroll.scroll_vertical, main.dial.visible, main.carousel_selected_hero_id]

static func _fits(main, check: Callable, tree: SceneTree, css: Vector2) -> void:
    await _open(main, tree)
    var panel: Control = main.command_frame.frame
    var screen := Rect2(Vector2.ZERO, main.size)
    var close: Button = main.command_frame.first_focus
    check.call(screen.encloses(panel.get_global_rect()), "%s: the menu is on the screen %s" % [css, panel.get_global_rect()])
    check.call(panel.get_global_rect().position.x < 20.0 and panel.get_global_rect().position.y < main.actions_button.get_global_rect().end.y + 20.0,
        "%s: it opens at the upper left" % css)
    check.call(main.command_box.size.x <= main.command_scroll.size.x + 1.0, "%s: nothing scrolls sideways" % css)
    if css.x < 600.0:
        check.call(panel.size.x >= main.size.x * 0.9, "%s: it uses the width of a phone" % css)
    var place := close.get_global_rect()
    check.call(close.text == "Resume" and close.is_visible_in_tree(), "%s: Resume is there at once" % css)
    for id: String in ["SaveCampaign", "LoadCampaign", "Settings", "GameGuide"]:
        check.call(panel.get_global_rect().encloses(_command(main, id).get_global_rect()), "%s: %s needs no scrolling" % [css, id])
    main.command_scroll.scroll_vertical = 100000
    await _frames(tree)
    var last: Button = null
    for button: Button in main.command_frame.find_children("*", "Button", true, false):
        if button.is_visible_in_tree():
            last = button
            var points: Vector2 = button.size / main.ui_unit
            check.call(points.x >= 43.5 and points.y >= 43.5, "%s: %s is large enough %s" % [css, button.text, points])
    check.call(close.get_global_rect() == place and panel.get_global_rect().encloses(place), "%s: Resume stays in place" % css)
    check.call(panel.get_global_rect().encloses(last.get_global_rect()), "%s: the last command is reached" % css)
    # The browser shows its controls while the menu is open.
    tree.root.size = Vector2i(css - Vector2(0, 90))
    tree.root.content_scale_size = UiStyle.canvas_size(css - Vector2(0, 90))
    main.css_window_override = css - Vector2(0, 90)
    await _frames(tree)
    check.call(Rect2(Vector2.ZERO, main.size).encloses(panel.get_global_rect()), "%s: it still fits when the screen gets lower" % css)

static func _blocks(main, check: Callable, tree: SceneTree, size: String) -> void:
    var below: Vector2 = main.size - Vector2(40, 30)
    await _open(main, tree)
    # On a phone the menu may leave little room; what matters is outside it, so it is made small here.
    main.command_box.minimum_size_changed.disconnect(main._fit_menu)
    main.command_frame.frame.size = Vector2(main.command_frame.frame.size.x, 200)
    var before := _game_now(main)
    var spots := {"the map": main.board.get_global_rect().get_center(), "End Turn": main.end_turn_button.get_global_rect().get_center(),
        "the dial button": main.dial_toggle.get_global_rect().get_center(), "the heroes": main.hero_scroll.get_global_rect().get_center(),
        "a place button": main.site_action.get_global_rect().get_center()}
    for spot: String in spots:
        if main.command_frame.frame.get_global_rect().has_point(spots[spot]):
            continue
        for gesture: String in ["tap", "double tap", "drag", "click"]:
            await _open(main, tree)
            main.command_frame.frame.size.y = 200
            match gesture:
                "tap": await _tap(tree, spots[spot])
                "double tap":
                    await _touch(tree, spots[spot], true)
                    check.call(main.command_frame.visible, "%s: the menu waits for the finger to leave" % size)
                    await _touch(tree, spots[spot], false)
                "drag": await _swipe(tree, spots[spot], spots[spot] - Vector2(60, 80))
                "click":
                    await _mouse(tree, spots[spot], MOUSE_BUTTON_LEFT, true)
                    await _mouse(tree, spots[spot], MOUSE_BUTTON_LEFT, false)
            check.call(not main.command_frame.visible, "%s: a %s on %s closes the menu" % [size, gesture, spot])
            check.call(_game_now(main) == before, "%s: and does nothing else" % size)
    await _open(main, tree)
    main.command_frame.frame.size.y = 200
    var middle: Vector2 = main.board.get_global_rect().get_center()
    for wheel: MouseButton in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
        for turn in 3:
            await _mouse(tree, middle, wheel, true)
            await _mouse(tree, middle, wheel, false)
    for code: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB]:
        await _key(tree, code)
    check.call(main.command_frame.visible and _game_now(main) == before, "%s: wheel and keys do not reach the map" % size)
    main.command_frame.first_focus.grab_focus()
    await _key(tree, KEY_ENTER)
    check.call(not main.command_frame.visible and _game_now(main) == before, "%s: Enter on Resume only closes the menu" % size)
    await _open(main, tree)
    main.command_frame.frame.size.y = 200
    # A pinch beside the menu: it closes only when both fingers are up.
    await _touch(tree, middle, true, 0)
    await _touch(tree, below, true, 1)
    await _drag(tree, middle, middle - Vector2(0, 60), 0)
    await _drag(tree, below, below + Vector2(0, 20), 1)
    await _touch(tree, middle, false, 0)
    check.call(main.command_frame.visible, "%s: one finger up, one still down" % size)
    await _drag(tree, below, middle, 1)
    await _touch(tree, middle, false, 1)
    check.call(not main.command_frame.visible and _game_now(main) == before, "%s: a pinch leaves the map alone" % size)
    # And afterwards the map works again.
    await _swipe(tree, middle, middle - Vector2(70, 90))
    check.call(main.board._view_center != before[1], "%s: the map moves again afterwards" % size)

static func _scrolls(main, check: Callable, tree: SceneTree) -> void:
    await _open(main, tree)
    # The whole menu fits today. A lower frame makes it scroll, as a longer menu or a lower screen would.
    main.command_box.minimum_size_changed.disconnect(main._fit_menu)
    main.command_frame.frame.size.y = 260.0 * main.ui_unit
    await _frames(tree)
    var list: ScrollContainer = main.command_scroll
    var before := _game_now(main)
    var pressed: Array[String] = []
    for button: Button in main.command_box.find_children("*", "Button", true, false):
        button.pressed.connect(func() -> void: pressed.append(button.text))
        if not button.is_visible_in_tree():
            continue
        list.ensure_control_visible(button)
        await _frames(tree)
        var from := button.get_global_rect().get_center()
        var up: float = -120.0 if list.scroll_vertical < 60 else 120.0
        var was := list.scroll_vertical
        await _swipe(tree, from, from + Vector2(0, up))
        check.call(pressed.is_empty() and main.command_frame.visible and not button.disabled,
            "a drag that begins on %s presses nothing %s" % [button.text, pressed])
        check.call(list.scroll_vertical != was, "and scrolls the menu (from %d)" % was)
        list.ensure_control_visible(button)
        await _frames(tree)
        from = button.get_global_rect().get_center()
        for slant: Vector2 in [Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0.3, 0.2)]:
            await _swipe(tree, from, from + button.size * slant)
            check.call(pressed.is_empty() and main.command_frame.visible and not button.disabled,
                "a sideways drag on %s presses nothing %s" % [button.text, pressed])
    check.call(_game_now(main) == before, "scrolling the menu leaves the game alone")
    list.scroll_vertical = 0
    await _frames(tree)
    for turn in 40:
        await _mouse(tree, list.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN, true)
        await _mouse(tree, list.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN, false)
    var journal: Button = main.report_history_button
    check.call(list.scroll_vertical > 0 and list.get_global_rect().has_point(journal.get_global_rect().get_center()), "the wheel reaches the end")
    await _tap(tree, journal.get_global_rect().get_center())
    check.call(main.report_history.visible and not main.command_frame.visible, "the last commands work, and the menu is closed then")
    main._close_report_history()
    await _frames(tree)
    check.call(main.board_and_controls.visible and not main.command_frame.visible, "back on the map without the menu")
    await _open(main, tree)
    list.ensure_control_visible(main.next_hero_button)
    await _frames(tree)
    await _tap(tree, main.next_hero_button.get_global_rect().get_center())
    check.call(main.board_and_controls.visible and not main.command_frame.visible, "a command that stays on the map closes the menu too")

static func _keyboard(main, check: Callable, tree: SceneTree) -> void:
    main.actions_button.grab_focus()
    await _open(main, tree)
    var focus := func() -> Control: return tree.root.gui_get_focus_owner()
    check.call(focus.call() == main.command_frame.first_focus, "Resume has the focus")
    var inside := true
    var seen := {}
    for step in 30:
        await _key(tree, KEY_TAB)
        inside = inside and focus.call() != null and main.command_frame.is_ancestor_of(focus.call())
        seen[focus.call()] = true
    check.call(inside and seen.size() > 2, "Tab stays inside the menu (%d controls)" % seen.size())
    await _key(tree, KEY_ESCAPE)
    check.call(not main.command_frame.visible and focus.call() == main.actions_button, "Escape closes it and the menu button has the focus again")
    check.call(main.screen_margin.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "the game can have the focus again")

## A question opened from the menu: the menu goes, the question stays, and afterwards the game can have the focus again.
static func _two_windows(main, check: Callable, tree: SceneTree) -> void:
    main.actions_button.grab_focus()
    await _open(main, tree)
    var question := BlockingWindow.new()
    var answer := Button.new()
    question.frame = answer
    question.first_focus = answer
    question.add_child(answer)
    main.add_child(question)
    question.show()
    main.command_frame.hide()
    await _frames(tree)
    main.actions_button.grab_focus()
    check.call(tree.root.gui_get_focus_owner() == answer, "only the question can have the focus")
    question.hide()
    await _frames(tree)
    check.call(tree.root.gui_get_focus_owner() == main.actions_button, "then the menu button has it again")
    question.show()
    question.free()
    check.call(main.screen_margin.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "a window that is removed while open blocks nothing")

## A finger that is on the map when the menu opens.
static func _held_touch(main, check: Callable, tree: SceneTree) -> void:
    var middle: Vector2 = main.board.get_global_rect().get_center()
    await _touch(tree, middle, true)
    var before := _game_now(main)
    await _open(main, tree)
    await _drag(tree, middle, middle - Vector2(60, 60))
    main.command_frame.hide()
    await _drag(tree, middle - Vector2(60, 60), middle - Vector2(90, 90))
    await _touch(tree, middle - Vector2(90, 90), false)
    check.call(_game_now(main) == before, "a held finger does not go on moving the map")

static func _command(main, id: String) -> Button:
    return main.command_frame.find_child(id, true, false)

static func _back(main, tree: SceneTree) -> void:
    main.start_menu.find_child("Back", true, false).pressed.emit()
    await _frames(tree)

## Saving, loading, Settings, the guide and the way out, each one tap away, and back on the map afterwards.
static func _campaign_commands(main, check: Callable, tree: SceneTree) -> void:
    var path: String = main.campaign_path
    for slot in [path, main.CampaignSlots.auto_path(path)]:
        DirAccess.remove_absolute(slot)
        DirAccess.remove_absolute(slot + main.CampaignSlots.BACKUP)
    main._mark_progress()
    var before := _game_now(main)
    var menu = main.start_menu
    menu.preference_path = "user://menu-test.cfg"
    for entry: Array in [["Settings", "settings"], ["GameGuide", "guide"], ["LoadCampaign", "slots"]]:
        await _open(main, tree)
        await _tap(tree, _command(main, entry[0]).get_global_rect().get_center())
        await _frames(tree)
        check.call(menu.visible and menu.page == entry[1] and not main.command_frame.visible, "%s opens from the menu" % entry[0])
        if entry[1] == "guide":
            menu.find_child("Topic0", true, false).pressed.emit()
            await _back(main, tree)
            check.call(menu.page == "guide", "a topic leads back to the guide")
        await _back(main, tree)
        check.call(not menu.visible and main.board.is_visible_in_tree() and _game_now(main) == before,
            "Back from %s leads to the same map" % entry[0])
    # On the lowest screens Settings also lists the Hall of Fame, whose Back leads to the main menu: not from a campaign.
    main._open_settings()
    check.call(menu.find_child("OpenHallOfFame", true, false) == null, "Settings holds no way out of a running campaign")
    await _back(main, tree)

    # A question that is turned down leaves the player on the map.
    var dialog = main.confirm_dialog
    await _open(main, tree)
    _command(main, "SaveCampaign").pressed.emit()
    check.call(dialog.visible and dialog.cancel_button.has_focus() and not main.command_frame.visible, "Save asks for the slot, and the question has the focus")
    dialog.cancel_button.pressed.emit()
    check.call(main.board.is_visible_in_tree() and not FileAccess.file_exists(path), "Back saves nothing")

    # Nothing to lose, nothing asked.
    await _open(main, tree)
    _command(main, "MainMenu").pressed.emit()
    check.call(menu.visible and menu.page == "main" and not dialog.visible, "a saved campaign is left without a question")
    main._return_from_setup()

    main.state.factions[1].gold += 1
    await _open(main, tree)
    _command(main, "MainMenu").pressed.emit()
    check.call(dialog.visible and dialog.choices.get_node("SaveAndLeave").has_focus() and not menu.visible, "unsaved progress: saving first is the default")
    dialog.cancel_button.pressed.emit()
    check.call(main.board.is_visible_in_tree() and not menu.visible, "Cancel stays in the campaign")

    # A save that does not work is told and never leads out of the campaign, also when nothing was unsaved: an autosave
    # can be confirmed while the slot question is open.
    main._mark_progress()
    main.campaign_path = "user://no-such-folder/campaign.save"
    for then: Callable in [Callable(), main._open_main_menu]:
        main._save_campaign(false, func(message: String) -> void: main._show_save_result(message, then))
        dialog.choices.get_node("SaveSlot1").pressed.emit()
        check.call(dialog.visible and dialog.confirm_button.text == "Try Again" and not menu.visible, "a failed save is told and does not leave")
        dialog.cancel_button.pressed.emit()
    main.campaign_path = path
    # The browser takes a moment to store a save.
    main.saving_campaign = true
    main._show_save_result("Saving campaign…")
    check.call(dialog.visible and dialog.buttons().is_empty(), "the game waits while the browser stores a save")
    main.saving_campaign = false
    main._note_saved(main._progress_mark())
    main._show_save_result("Campaign saved on this device.")
    check.call(not dialog.visible and main.move_hint.text == "Campaign saved on this device.", "and says on the map when it is done")

    main.state.factions[1].gold += 1
    main._leave_for_main_menu()
    dialog.choices.get_node("SaveAndLeave").pressed.emit()
    dialog.choices.get_node("SaveSlot1").pressed.emit()
    check.call(menu.visible and menu.page == "main" and main.CampaignSave.read(path).state.snapshot() == main.state.snapshot(),
        "Save and Leave saves, then opens the main menu")
    main._return_from_setup()
    main.state.factions[1].gold += 1
    main._leave_for_main_menu()
    dialog.choices.get_node("LeaveWithoutSaving").pressed.emit()
    check.call(menu.visible and menu.page == "main", "the campaign can be left without saving")

    main._return_from_setup()
    main.autosave_warning = "Autosave failed. Please save manually."
    await _open(main, tree)
    check.call(main.save_warning.is_visible_in_tree() and main.save_warning.text == main.autosave_warning, "a failed autosave is told beside Save")
    # A route on the map has a hint of its own, which must not hide that the save worked.
    var army: Dictionary = main.state.selected_army(main.state.player)
    for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
        main._on_tile_pressed(army.tile + step * 2)
        if main.follow_button.visible:
            break
    check.call(main.follow_button.visible and main.move_hint.text != main.SAVED_MESSAGE, "a route is shown")
    await _open(main, tree)
    _command(main, "SaveCampaign").pressed.emit()
    dialog.choices.get_node("SaveSlot1").pressed.emit()
    if dialog.visible:
        dialog.confirm_button.pressed.emit()  # the slot is in use
    check.call(FileAccess.file_exists(path) and main.move_hint.text == main.SAVED_MESSAGE, "a save is confirmed over a route")
    await _open(main, tree)
    check.call(not main.save_warning.visible, "a good save answers the autosave warning")
    main.command_frame.hide()
    for slot in [path, main.CampaignSlots.auto_path(path)]:
        DirAccess.remove_absolute(slot)
        DirAccess.remove_absolute(slot + main.CampaignSlots.BACKUP)

static func _lesson(main, check: Callable, tree: SceneTree) -> void:
    main._start_guided_tutorial()
    main._restart_guided_tutorial()
    main.guided_coach.tap_seconds = 0.0
    await _frames(tree, 10)
    await _open(main, tree)
    await _frames(tree, 20)
    check.call(not main.command_frame.frame.get_global_rect().intersects(main.guided_bar.get_global_rect()), "the card of the lesson stays free")
    check.call(main.guided_next.get("control") == main.command_frame.first_focus, "the lesson points at Resume")
    await _tap(tree, main.guided_bar.continue_button.get_global_rect().get_center())
    await _frames(tree)
    check.call(main.guided != null and not main.command_frame.visible, "Next closes the menu")
    await _open(main, tree)
    check.call(not main.save_row.visible and not main.main_menu_button.visible and _command(main, "Settings").is_visible_in_tree(),
        "a lesson has Settings, but nothing to save")
    _command(main, "Settings").pressed.emit()
    await _frames(tree, 20)
    check.call(main.start_menu.page == "settings" and not main._guided_target_rect().has_area(), "the lesson points at nothing on Settings")
    await _back(main, tree)
    check.call(main.guided != null and main.board.is_visible_in_tree() and not main.start_menu.visible, "and Back leads to the lesson")
    # The last step ends the campaign of the lesson, but its card still waits for Finish.
    var outcome: int = main.state.campaign_outcome
    main.state.campaign_outcome = GameState.CampaignOutcome.STEEL
    for id: String in ["Settings", "GameGuide"]:
        await _open(main, tree)
        _command(main, id).pressed.emit()
        await _back(main, tree)
        check.call(main.board.is_visible_in_tree() and not main.start_menu.visible and not main.reward_panel.visible,
            "Back from %s leads to a finished lesson" % id)
    main.state.campaign_outcome = outcome
    await _open(main, tree)
    await _tap(tree, main.guided_bar.exit_button.get_global_rect().get_center())
    await _frames(tree)
    check.call(main.guided == null and not main.command_frame.visible, "Exit works while the menu is open")
