extends RefCounted

## The Kingdom screen's cards (#728), the level-up question that opens by itself (#726) and the Tavern's sign (#727).
const Game = preload("res://scripts/core/game_state.gd")
const Gains = preload("res://tests/gains_acceptance.gd")

static func _frames(tree: SceneTree, count := 4) -> void:
    for frame in count:
        await tree.process_frame

static func run(check: Callable, tree: SceneTree) -> void:
    var before := tree.root.size
    await _level_up(check, tree)
    await _tavern(check, tree)
    for window: Vector2i in [Vector2i(390, 844), Vector2i(320, 568), Vector2i(844, 390)]:
        await _cards(check, tree, window)
    tree.root.size = before
    await tree.process_frame

static func _level_up(check: Callable, tree: SceneTree) -> void:
    tree.root.size = Vector2i(390, 844)
    var instance = await Gains.campaign(tree)
    var game = instance.state
    var hero: Dictionary = game.selected_army(1).heroes[0]
    instance._refresh()
    await _frames(tree)
    check.call(not instance.reward_panel.visible, "no question without a level to choose")
    # While something covers the map the question waits.
    instance._open_kingdom()
    Game.Heroes.add_experience(hero, 100, game.match_seed)
    instance._refresh()
    await _frames(tree)
    check.call(not instance.reward_panel.visible and instance.kingdom_overview.visible, "an open screen is never covered by the question")
    instance._close_kingdom()
    await _frames(tree)
    check.call(instance.reward_panel.visible and Gains.texts(instance.reward_choices).contains("reaches Level 2"), "the level-up question opens as soon as the map is free")
    check.call(Gains.press(instance, "Decide Later"), "it can be put off")
    instance._refresh()
    await _frames(tree)
    check.call(not instance.reward_panel.visible and instance.board_and_controls.visible and not instance.troop_panel.visible,
        "Decide Later leads back to the map and does not ask again")
    instance._open_hero()
    instance.troop_panel.level_up_button.pressed.emit()
    check.call(instance.reward_panel.visible, "Level Up on the hero screen still asks")
    instance.reward_choices.find_child("LevelOption0", true, false).pressed.emit()
    check.call(hero.level == 2 and instance.troop_panel.visible, "and returns to the hero screen")
    instance._close_troops()
    Game.Heroes.add_experience(hero, 1000, game.match_seed)
    instance._refresh()
    await _frames(tree)
    check.call(instance.reward_panel.visible and Gains.texts(instance.reward_choices).contains("reaches Level 3"), "the next level is asked about again")
    while instance.reward_panel.visible:
        instance.reward_choices.find_child("LevelOption0", true, false).pressed.emit()
    check.call(hero.level > 3 and hero.level_options.is_empty() and instance.board_and_controls.visible, "several levels follow one another, then the map is back")
    instance.queue_free()
    await _frames(tree)

static func _tavern(check: Callable, tree: SceneTree) -> void:
    var instance = await Gains.campaign(tree)
    var game = instance.state
    var home: Dictionary = game.factions[1].capital
    if not home.buildings.has("Tavern"):
        home.buildings.append("Tavern")
    var price: int = game.tavern_status(1, home.tile).price
    for gold: int in [price - 1, price]:
        game.factions[1].gold = gold
        instance._open_city_from_map(home.tile, 0)
        await _frames(tree)
        var plot = instance.settlement_management.scene.plots["Tavern"]
        var hire: Button = instance.settlement_management.hire_offer
        var brass: bool = hire.get_theme_stylebox("normal") == RavenTheme.button_style("brass", "normal")
        check.call((plot.note.visible and plot.note.text == "Hire a hero" and plot.badge.visible) == (gold == price) and brass == (gold == price),
            "the Tavern calls for a hero exactly when one can be hired (%d of %d gold)" % [gold, price])
        instance._close_settlement_management()
    instance.queue_free()
    await _frames(tree)

static func _cards(check: Callable, tree: SceneTree, window: Vector2i) -> void:
    tree.root.size = window
    var instance = await Gains.campaign(tree)
    var game = instance.state
    var overview = instance.kingdom_overview
    game.factions[1].capital.garrison = {"spearmen": 5, "archers": 5}
    var place: Vector2i = game.selected_army(1).tile
    game.fallen_heroes[99] = {"hero": Game.Heroes.create(99, "Warden", "Fallen Warden"), "tile": place, "faction": 1}
    instance._open_kingdom()
    for tab in 3:
        overview.tabs.current_tab = tab
        await _frames(tree)
        var view: Rect2 = overview.get_viewport_rect()
        var scale := float(window.x) / view.size.x
        var fits := true
        for card: Control in overview.cards.get_children():
            fits = fits and card.get_global_rect().position.x >= 0.0 and card.get_global_rect().end.x <= view.size.x + 0.5
            for button: Button in card.find_children("*", "Button", true, false):
                fits = fits and button.size.x * scale >= 43.5 and button.size.y * scale >= 43.5
            for label: Label in card.find_children("*", "Label", true, false):
                fits = fits and card.get_global_rect().grow(0.5).encloses(label.get_global_rect())
        check.call(fits and overview.cards.get_child_count() > 0, "tab %d: cards, their words and touch targets fit at %s" % [tab, window])
        check.call(not overview.targets.is_visible_in_tree() and not overview.details.is_visible_in_tree(), "tab %d has no dropdown and no wall of text" % tab)
    check.call(Gains.texts(overview.cards).contains("Fallen Warden") and Gains.texts(overview.cards).contains("Resurrection"), "a fallen hero has a card with the price")
    # Every card leads where the old buttons did.
    overview.cards.get_child(0).get_node("Open").pressed.emit()
    check.call(instance.troop_panel.visible, "a hero's card opens the hero")
    instance._close_troops()
    overview.tabs.current_tab = 1
    overview.cards.get_child(0).get_node("Open").pressed.emit()
    check.call(instance.settlement_management.visible, "a city's card opens the city")
    instance._close_settlement_management()
    check.call(overview.visible and overview.tabs.current_tab == 1, "and the city leads back to the Kingdom")
    overview.cards.get_child(0).find_child("Place", true, false).pressed.emit()
    check.call(not overview.visible and instance.board_and_controls.visible, "Map on a card shows the place")
    instance.queue_free()
    await _frames(tree)
