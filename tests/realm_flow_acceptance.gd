extends RefCounted

## The way through the management screens of #837 as one player walks it, at phone, tablet and desktop size:
## Kingdom, City, Recruit, Kingdom, Hero, City, Hero, Kingdom, map. `shot` can save a picture of every screen.
const Gains = preload("res://tests/gains_acceptance.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const SIZES: Array[Vector2i] = [Vector2i(320, 568), Vector2i(375, 667), Vector2i(390, 844), Vector2i(844, 390), Vector2i(768, 1024), Vector2i(1280, 800)]

static func run(check: Callable, tree: SceneTree, shot := Callable()) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    for window: Vector2i in SIZES:
        tree.root.size = window
        tree.root.content_scale_size = UiStyle.canvas_size(Vector2(window))
        await _walk(check, tree, window, shot)
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _see(check: Callable, tree: SceneTree, instance, screen: Control, name: String, window: Vector2i, shot: Callable) -> void:
    for frame in 8:
        await tree.process_frame
    var open := []
    for other: Control in [instance.kingdom_overview, instance.settlement_management, instance.troop_panel, instance.board_and_controls]:
        if other.is_visible_in_tree():
            open.append(other)
    var room: Rect2 = instance.get_viewport_rect()
    var shell = screen.get("shell")
    var wide: bool = shell == null or (shell.content.get_child(0).get_global_rect().end.x <= room.end.x + 1.0 and shell.content.get_global_rect().position.x >= -1.0)
    check.call(open == [screen] and wide, "%s stands alone and fits the width at %s" % [name, window])
    if shot.is_valid():
        await shot.call("%s-%dx%d" % [name, window.x, window.y])

static func _walk(check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    var instance = await Gains.campaign(tree)
    var game = instance.state
    var city: Dictionary = game.factions[1].capital
    city.garrison = {}
    game.factions[1].gold = 5000
    city.production = {"spearmen": {"reserve": 5, "days_remaining": 3}}
    var army: Dictionary = game.selected_army(1)
    army.troops = {"cavalry": 2}
    army.troop_origins = GameState.TroopRoster.from_counts(army.troops, "Human")
    var id: int = game.army_id_at(1, army.tile)
    instance._open_kingdom()
    await _see(check, tree, instance, instance.kingdom_overview, "kingdom", window, shot)
    instance._recruit_from_kingdom(city.tile)
    var management = instance.settlement_management
    await _see(check, tree, instance, management, "recruit", window, shot)
    var tab = management.recruit_tab
    tab.rows.spearmen.plus.pressed.emit()
    tab.recruit_button.pressed.emit()
    await tree.process_frame
    check.call(army.troops.get("spearmen", 0) == 1, "one Spearman joins the hero at %s: %s" % [window, army.troops])
    management.tabs.current_tab = management.TAB_CITY
    await _see(check, tree, instance, management, "city", window, shot)
    management.finished.emit()
    await _see(check, tree, instance, instance.kingdom_overview, "kingdom-after", window, shot)
    instance._manage_from_kingdom(id)
    var hero = instance.troop_panel
    await _see(check, tree, instance, hero, "hero", window, shot)
    check.call(hero.pace_slowest.value.text == "Spearmen · 8" and hero.army_stacks.heading.text.contains("3"), "the hero screen counts the recruit and names the new slowest troop at %s: %s" % [window, hero.pace_slowest.value.text])
    # Merge, Split army, Open City and Done together are the most the bottom row ever holds.
    for full: bool in [false, true]:
        hero.merge_button.visible = full
        hero.split_button.visible = full
        await tree.process_frame
        await tree.process_frame
        var narrow := []
        for button: Button in hero.shell.actions.get_children():
            if button.visible and (not hero.get_viewport_rect().encloses(button.get_global_rect()) or button.size.y < UiStyle.touch_px(hero) - 1.0
                    or button.size.x < button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x):
                narrow.append([button.name, button.get_global_rect()])
        check.call(hero.city_button.is_visible_in_tree() and hero.city_button.get_parent() == hero.shell.actions and narrow.is_empty() and hero.shell.content.scroll_vertical == 0,
            "Open City is in view without scrolling at %s: %s" % [window, narrow])
    if shot.is_valid():
        await shot.call("hero-actions-%dx%d" % [window.x, window.y])
    hero.city_button.pressed.emit()
    await _see(check, tree, instance, management, "city-from-hero", window, shot)
    management.finished.emit()
    await _see(check, tree, instance, hero, "hero-again", window, shot)
    hero.finished.emit()
    await _see(check, tree, instance, instance.kingdom_overview, "kingdom-end", window, shot)
    instance.kingdom_overview.finished.emit()
    await _see(check, tree, instance, instance.board_and_controls, "map", window, shot)
    instance.free()
