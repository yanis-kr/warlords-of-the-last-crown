extends RefCounted

## The small windows over the map and the hero screen wear the look of the management screens (#850): no wood, parchment
## or brass plate, everything on the screen and large enough to touch, and text that can be read on its plate.
## `shot` can save a picture of every window.
const StackTile = preload("res://scripts/ui/stack_tile.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Gains = preload("res://tests/gains_acceptance.gd")
const Flow = preload("res://tests/realm_flow_acceptance.gd")
const ParchmentPage = preload("res://scripts/ui/parchment_page.gd")

static func run(check: Callable, tree: SceneTree, shot := Callable(), sizes := Flow.SIZES) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    for window: Vector2i in sizes:
        tree.root.size = window
        tree.root.content_scale_size = UiStyle.canvas_size(Vector2(window))
        await _walk(check, tree, window, shot)
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _walk(check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    var main = await Gains.campaign(tree)
    var game: GameState = main.state
    var army: Dictionary = game.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    army.troops = {"cavalry": 6, "archers": 14}
    var see := func(name: String, part: Node) -> void: await _see(check, tree, main, name, part, window, shot)

    main.confirm_dialog.ask("Start a New Campaign?", "Your progress since the last save on Day 188 will be lost.", "Start New Campaign", "Keep Playing", Callable())
    await see.call("confirm", main.confirm_dialog)
    main.confirm_dialog.cancel()
    var slots: Array[Dictionary] = []
    for number in 3:
        slots.append({"name": "Slot%d" % number, "text": "Slot %d · Day 188 · Normal · Orange Kingdom" % number, "action": Callable()})
    main.confirm_dialog.choose("Save Campaign", "Choose a slot.", slots, "Cancel")
    await see.call("choose", main.confirm_dialog)
    main.confirm_dialog.cancel()

    main._show_gain(main.CHEST_ART, "+300 XP for %s" % hero.name, ["%s can level up" % hero.name])
    await see.call("gain", Gains.gain(main))
    main._forget_gains()
    main.board.selected = true
    main._refresh()
    main._troop_slot_tapped("archers")
    await see.call("unit", main.unit_popup)
    main._close_unit_popup()

    main._show_crown_progress()
    await _dialog(see, main, "crown")
    main._show_crown_progress(true)
    await _dialog(see, main, "crown-together")
    for fragment: Vector2i in game._scenario.FRAGMENT_SITES:
        game.factions[1].fragments[fragment] = true
    var home: Vector2i = army.tile
    army.tile = game.burial_tile
    army.movement_spent = Vector2i(1, 1)
    main._offer_dig_stop(game.burial_tile)
    check.call(main._open_dialog() != null and main._open_dialog().get_ok_button().has_focus(), "Stop Here is ready in the dig question at %s" % window)
    await _dialog(see, main, "dig")
    army.movement_spent = Vector2i(0, 1)
    main._open_excavation()
    check.call(main.excavation_panel.visible, "the dig itself opens at %s" % window)
    await see.call("dig-start", main.excavation_panel)
    var turned := Vector2i(window.y, window.x)
    for next: Vector2i in [turned, window]:  # the phone is turned with the question open, and back
        tree.root.size = next
        tree.root.content_scale_size = UiStyle.canvas_size(Vector2(next))
        await _see(check, tree, main, "dig-turned", main.excavation_panel, next, Callable())
    main._close_excavation()
    army.tile = home
    main._show_enemy_banner("Orange Kingdom is moving")
    await see.call("rival", main.enemy_overlay)
    var banner: Rect2 = main.enemy_overlay.frame.get_global_rect()
    check.call(absf(banner.get_center().x - main.size.x * 0.5) < 2.0, "the rival banner is centered at %s: %s" % [window, banner])
    main._hide_enemy_banner()

    hero.level = 4
    hero.level_options = ["leadership", "movement_bonus", "scouting"]
    main._open_level_up(hero.id)
    await see.call("level-up", main.reward_frame)
    hero.level_options = []
    var army_id: int = game.army_id_at(1, army.tile)
    main._show_end_turn_warning({"entries": [army_id], "blocking": [army_id], "reasons": {army_id: ["Can still move", "Can level up"]}})
    await see.call("end-turn", main.reward_frame)
    var city: Dictionary = game.factions[1].capital
    main.pending_capture = {"tile": city.tile, "result": {"capture_experience": 120}}
    main._show_capture()
    await see.call("capture", main.reward_frame)
    main._show_reward("Choose an action on this tile")
    main._picture_reward(main.CHEST_ART)
    main._add_reward_choice("Take 500 gold", Callable(main, "_close_reward"))
    main._add_reward_choice("Later", Callable(main, "_close_reward"))
    await see.call("reward", main.reward_frame)
    main._show_reward("Fallen kingdoms")
    var notice := CityUi.label("Day 9 · The Orange Kingdom has fallen.", main._font(17))
    notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    main._news_list().add_child(notice)
    main._add_reward_choice("Continue", Callable(main, "_close_reward"))
    await see.call("fallen-kingdoms", main.reward_frame)
    main._show_all_fallen()
    await see.call("fallen", main.reward_frame)
    main._close_reward()

    hero.level = 10
    main._open_hero()
    var panel = main.troop_panel
    panel._open_power()
    await see.call("power", panel.power_sheet)
    panel.power_sheet.hide()
    panel.rank_button.pressed.emit()
    await see.call("ranks", panel.rank_sheet)
    panel.rank_sheet.hide()
    panel.army_stacks.selected_troop = "archers"
    panel._request_disband()
    await see.call("disband", panel.confirmation)
    panel.confirmation.hide()
    panel._ask(panel.forge_confirmation)
    await see.call("forge", panel.forge_confirmation)
    panel.forge_confirmation.hide()
    panel.hide()

    main.board_and_controls.hide()
    main.handoff_label.text = "Pass the device to the Orange Kingdom"
    main.handoff_save.text = "Save Campaign"
    main.handoff.show()
    await see.call("handoff", main.handoff)
    check.call(main.background.color == RealmUi.PAGE, "the page behind the hand-over is night blue at %s" % window)
    main.handoff.hide()
    game.campaign_outcome = GameState.CampaignOutcome.STEEL
    game.winner = 1
    main.hall_path = "user://small-windows-hall.json"
    main._show_finished_campaign()
    await see.call("ending", main.reward_frame)
    DirAccess.remove_absolute(main.hall_path)
    main.free()

static func _dialog(see: Callable, main, name: String) -> void:
    var dialog: AcceptDialog = main._open_dialog()
    await see.call(name, dialog)
    if dialog != null:
        dialog.hide()

static func _see(check: Callable, tree: SceneTree, main: Control, name: String, screen: Node, window: Vector2i, shot: Callable) -> void:
    check.call(screen != null, "%s opens at %s" % [name, window])
    if screen == null:
        return
    for frame in 6:
        await tree.process_frame
    if shot.is_valid():
        await shot.call("%s-%dx%d" % [name, window.x, window.y])
    check.call(screen.visible, "%s is shown at %s" % [name, window])
    var room: Rect2 = main.get_viewport_rect().grow(0.5)
    var touch := UiStyle.touch_px(main) - 1.0
    var origin := Vector2.ZERO  # a dialog counts from its own corner
    var old := []
    if screen is Window:
        origin = Vector2(screen.position)
        for style_name: String in ["panel", "embedded_border", "embedded_unfocused_border"]:
            var side := screen.get_theme_stylebox(style_name) as StyleBoxFlat
            if side == null or not side.bg_color in [RealmUi.PAGE_TOP, RealmUi.PAGE.lightened(0.03)]:
                old.append([screen.name, style_name])
        check.call(room.encloses(Rect2(origin - Vector2(0, screen.get_theme_constant("title_height")), Vector2(screen.size) + Vector2(0, screen.get_theme_constant("title_height")))),
            "%s and its title stay on the screen at %s: %s %s" % [name, window, origin, screen.size])
    var outside := []
    var small := []
    var weak := []
    var golden := 0
    var parts: Array[Node] = screen.find_children("*", "Control", true, false)
    if screen is Window:
        parts.append_array(screen.get_children(true).filter(func(child: Node) -> bool: return child is Control and not child in parts))
        parts.append_array([screen.get_label(), screen.get_ok_button()])
        if screen is ConfirmationDialog:
            parts.append(screen.get_cancel_button())
    else:
        parts.append(screen)
    var seen := {}
    for part: Control in parts:
        if seen.has(part) or not part.is_visible_in_tree() or part is ScrollBar:
            continue
        seen[part] = true
        var area := part.get_global_rect()
        area.position += origin
        if part.scale != Vector2.ONE:
            pass  # a heading that is still settling is larger for a moment
        elif area.position.x < room.position.x or area.end.x > room.end.x or part is Button and not room.encloses(area) and not _scrolls(part):
            outside.append([part.name, area])
        if part is Button and part.mouse_filter == Control.MOUSE_FILTER_IGNORE:
            # A picture with words, not something to press. A troop tile draws its own words.
            if not part is StackTile and not part.text.is_empty() and _contrast(part.get_theme_color("font_color"), _ground(part)) < 4.5:
                weak.append([part.name, part.text])
        elif part is Button:
            # Seven places in a row are narrower than 44 points on the smallest phone, but always that tall (SlotRow).
            # So are the six troops of the strip above the map (TroopSlots). The name there (RibbonDetails) repeats the portrait's action.
            var in_row := part.get_parent() is SlotRow or part.get_parent().name == "TroopSlots"
            if part.name != "RibbonDetails" and (area.size.y < touch or area.size.x < touch * (0.88 if in_row and window.x <= 320 else 1.0)):
                small.append([part.name, area.size])
            var usual := part.get_theme_stylebox("normal") as StyleBoxFlat
            golden += int(usual != null and usual.bg_color == RealmUi.GOLD_FILL)
            for state: Array in [["normal", "font_color"], ["hover", "font_hover_color"], ["pressed", "font_pressed_color"], ["disabled", "font_disabled_color"]]:
                var plate := part.get_theme_stylebox(state[0]) as StyleBoxFlat
                if plate == null or part.text.is_empty():
                    continue
                if _contrast(part.get_theme_color(state[1]), RealmUi.PAGE.blend(plate.bg_color)) < 4.5:
                    weak.append([part.name, part.text, state[0]])
        elif part is Label and not part.text.strip_edges().is_empty() and part.name != "CityVisitorCount":  # stands on its own light shield
            if _contrast(part.get_theme_color("font_color"), _ground(part)) < 4.5:
                weak.append([part.name, part.text, part.get_theme_color("font_color")])
        for style_name: String in ["panel", "normal", "pressed", "hover_pressed", "disabled", "hover", "focus"]:
            if part.has_theme_stylebox(style_name) and not part is LineEdit:
                var style := part.get_theme_stylebox(style_name)
                if style is ParchmentPage or style is StyleBoxTexture and style != RealmUi.page_style():
                    old.append([part.name, style_name])
    check.call(old.is_empty(), "%s has no wood, parchment or brass at %s: %s" % [name, window, old.slice(0, 4)])
    check.call(outside.is_empty(), "%s stays on the screen at %s: %s" % [name, window, outside.slice(0, 4)])
    check.call(small.is_empty(), "every button of %s can be touched at %s: %s" % [name, window, small.slice(0, 4)])
    check.call(weak.is_empty(), "every text of %s can be read at %s: %s" % [name, window, weak.slice(0, 4)])
    check.call(golden <= 1, "%s has at most one gold answer at %s: %d" % [name, window, golden])

## What a text stands on: the plate around it, such as a verdict's colored ribbon, or else the lightest, a button's blue.
static func _ground(part: Control) -> Color:
    var around: Node = part
    while around is Control:
        var plate := around.get_theme_stylebox("normal" if around is Label else "panel") as StyleBoxFlat
        if around is Label or around is PanelContainer:
            if plate != null and plate.bg_color.a == 1.0:
                return plate.bg_color if plate.bg_color.get_luminance() > RealmUi.PLATE.get_luminance() else RealmUi.PLATE
        around = around.get_parent()
    return RealmUi.PLATE

static func _scrolls(part: Node) -> bool:
    while part != null:
        if part is ScrollContainer:
            return true
        part = part.get_parent()
    return false

static func _contrast(first: Color, second: Color) -> float:
    var light := maxf(first.srgb_to_linear().get_luminance(), second.srgb_to_linear().get_luminance())
    var dark := minf(first.srgb_to_linear().get_luminance(), second.srgb_to_linear().get_luminance())
    return (light + 0.05) / (dark + 0.05)
