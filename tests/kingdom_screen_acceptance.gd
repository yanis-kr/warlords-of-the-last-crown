extends RefCounted

## The Kingdom screen's cards (#728), the level-up question that opens by itself (#726) and the Tavern's sign (#727).
const Game = preload("res://scripts/core/game_state.gd")
const Gains = preload("res://tests/gains_acceptance.gd")

static func _frames(tree: SceneTree, count := 4) -> void:
    for frame in count:
        await tree.process_frame

static func run(check: Callable, tree: SceneTree) -> void:
    var before := tree.root.size
    await _shortcuts(check, tree)
    var armory = preload("res://scripts/ui/world_armory.gd")
    check.call(armory.count({}, "cities") == "?" and armory.count({"cities": null}, "cities") == "?"
        and armory.count({"cities": 0}, "cities") == "0", "unknown World values differ from zero")
    var marks := []
    for color: String in armory.Palette.COLORS:
        var shield = armory.Shield.new(color, 1.0)
        check.call(shield.mark not in marks, color + " has a distinct shield")
        marks.append(shield.mark)
        shield.free()
    await _level_up(check, tree)
    await _level_up_waits(check, tree)
    await _whole_screen(check, tree)
    await _tavern(check, tree)
    for window: Vector2i in [Vector2i(390, 844), Vector2i(320, 568), Vector2i(844, 390)]:
        await _cards(check, tree, window)
        await _world(check, tree, window)
    tree.root.size = before
    await tree.process_frame

## World: every kingdom with the engine's counts, reached from the menu and leading back to the map (#801).
static func _world(check: Callable, tree: SceneTree, window: Vector2i) -> void:
    tree.root.size = window
    var instance = await Gains.campaign(tree)
    var game = Game.new(1, 42, Game.STANDARD)
    instance.state = game
    instance.board.state = game
    var relic: String = game._scenario_relics[0]
    game.selected_army(2).heroes[0].backpack = [relic, "iron_helm"]
    game.factions[2].fragments = {Vector2i(1, 1): true, Vector2i(2, 2): true}
    game.factions[3].armies.clear()
    for city: Dictionary in game.settlements():
        if city.owner == 3:
            city.owner = 1
    game._falls[3] = {"day": 9, "victor": 1, "seen": []}
    var before: Dictionary = game.snapshot()
    var status: Dictionary = game.kingdom_status(1, false)[1]
    check.call(status.artifacts == game.selected_army(2).heroes[0].equipment.values().filter(func(item: String) -> bool: return item != "").size() + 2
        and status.crown_relics == 1 and status.obelisks == 2, "%s: the engine counts artifacts, Crown Relics and obelisks %s" % [window, status])
    instance._refresh()
    instance.actions_button.pressed.emit()
    await _frames(tree)
    var row: Array = instance.places_row.get_children()
    check.call(row == [instance.kingdom_button, instance.world_button] and absf(row[0].size.x - row[1].size.x) < 1.5,
        "%s: My Kingdom and World share the first row" % window)
    check.call(not instance.command_box.find_children("*", "Button", true, false).any(func(button: Button) -> bool:
        return button.is_visible_in_tree() and button.text.begins_with("Manage")), "%s: no button for a single city" % window)
    instance.world_button.pressed.emit()
    await _frames(tree, 6)
    check.call(not instance.command_frame.visible and instance.reward_panel.visible, "%s: World opens in place of the menu" % window)
    var words: String = instance._public_news_text()
    var second := words.find("Orange Kingdom")
    check.call(words.contains("Blue Kingdom (you)") and words.find("Blue Kingdom (you)") < second and second > 0
        and words.contains("Crown Relics 1/%d · Obelisks 2/%d" % [game._scenario_relics.size(), game.fragment_total()]), "%s: World names each kingdom's progress: %s" % [window, words])
    check.call(words.ends_with("Fallen on Day 9"), "%s: a fallen kingdom comes last" % window)
    var screen: Rect2 = instance.get_viewport_rect().grow(0.5)
    var list: ScrollContainer = instance.reward_choices.get_node("PublicNews")
    var back: Button = instance.reward_choices.get_node("BackToMap")
    check.call(screen.encloses(instance.reward_frame.get_global_rect()) and screen.encloses(back.get_global_rect())
        and list.get_child(0).size.x <= list.size.x + 0.5, "%s: World fits the screen" % window)
    if window == Vector2i(390, 844):
        tree.root.size = Vector2i(844, 390)
        await _frames(tree, 8)
        var rotated := instance.reward_choices.find_child("BackToMap", true, false) as Button
        check.call(instance.get_viewport_rect().grow(0.5).encloses(rotated.get_global_rect()), "Back remains visible after rotation")
        tree.root.size = window
        await _frames(tree, 8)
    instance.reward_choices.get_node("BackToMap").pressed.emit()
    check.call(instance.board_and_controls.visible and not instance.reward_panel.visible and game.snapshot() == before, "%s: Back leads to the map and changes nothing" % window)
    instance._open_kingdoms()
    await _frames(tree)
    game.player = 2
    game.selected_army(2).heroes[0].backpack = []
    instance._show_handoff()
    check.call(instance._public_news_text().is_empty() and not instance.reward_panel.visible, "handoff clears World")
    instance._open_kingdoms()
    check.call(not instance.reward_panel.visible, "no World during handoff")
    instance.handoff.hide()
    instance._open_kingdoms()
    await _frames(tree)
    words = instance._public_news_text()
    check.call(words.contains("Orange Kingdom (you)") and not words.contains("Blue Kingdom (you)") and not words.contains("Crown Relics 1/"),
        "World refreshes the viewer and relics")
    instance._close_reward()
    instance._open_campaign_menu()
    await _frames(tree)
    for key in ["BackToMap", "SaveCampaign", "NewCampaign", "MainMenu"]:
        var action := instance.reward_choices.find_child(key, true, false) as Button
        check.call(action != null and action.is_visible_in_tree() and screen.encloses(action.get_global_rect()), "%s: %s fits" % [window, key])
    if window == Vector2i(390, 844):
        tree.root.size = Vector2i(844, 390)
        await _frames(tree, 8)
        var rotated := instance.reward_choices.find_child("BackToMap", true, false) as Button
        check.call(instance.get_viewport_rect().grow(0.5).encloses(rotated.get_global_rect()), "Back remains visible after rotation")
        tree.root.size = window
        await _frames(tree, 8)
    instance.reward_choices.find_child("BackToMap", true, false).pressed.emit()
    check.call(instance.board_and_controls.visible, "Campaign returns to map")
    instance.queue_free()
    await _frames(tree)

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

## The question waits for the Crown question and the right player, follows a loaded campaign, and never enters a lesson.
static func _level_up_waits(check: Callable, tree: SceneTree) -> void:
    var instance = await Gains.campaign(tree)
    var game = instance.state
    instance.crown_question_waiting = true
    Game.Heroes.add_experience(game.selected_army(1).heroes[0], 100, game.match_seed)
    instance._refresh()
    await _frames(tree)
    check.call(not instance.reward_panel.visible and instance.level_waiting, "the Crown question goes first")
    var other := Game.new(1, 5, Game.SMALL)
    instance.state = other
    instance._refresh()
    instance.crown_question_waiting = false
    await _frames(tree)
    check.call(not instance.reward_panel.visible and not instance.level_waiting, "a campaign loaded meanwhile is not asked about the old hero")
    # Two people at one device.
    other.ai_difficulties.clear()
    Game.Heroes.add_experience(other.selected_army(2).heroes[0], 100, other.match_seed)
    instance._refresh()
    await _frames(tree)
    check.call(not instance.reward_panel.visible, "another player's hero is not asked about")
    other.end_turn(1)
    instance._show_handoff()
    instance._refresh()
    await _frames(tree)
    check.call(instance.handoff.visible and not instance.reward_panel.visible, "nor before the device was handed over")
    instance.handoff.hide()
    instance.board_and_controls.show()
    await _frames(tree)
    check.call(instance.reward_panel.visible and other.player == 2, "but on that player's own map")
    instance._close_level_up()
    # A gain of someone else is not repeated in the question.
    other.selected_army(2).heroes[0].level_options.clear()
    Game.Heroes.add_experience(other.selected_army(2).heroes[0], 1000, other.match_seed)
    instance.level_asked.clear()
    instance._show_gain(null, "+250 gold", ["Treasury 650"])
    instance._refresh()
    await _frames(tree)
    check.call(instance.reward_panel.visible and not Gains.texts(instance.reward_choices).contains("+250 gold"), "gold found by another army is not part of the question")
    instance.queue_free()
    await _frames(tree)

## The parts around the cards: histories, filters, the burial site, resizing and the victor's page.
static func _whole_screen(check: Callable, tree: SceneTree) -> void:
    tree.root.size = Vector2i(390, 844)
    var instance = await Gains.campaign(tree)
    var game = instance.state
    var overview = instance.kingdom_overview
    var hero: Dictionary = game.selected_army(1).heroes[0]
    hero.history = [{"event": "Recruited"}, {"event": "First deed", "day": 2}, {"event": "Second deed", "day": 3}, {"event": "Third deed", "day": 4}]
    instance._open_kingdom()
    overview.tabs.current_tab = overview.Tab.HEROES
    await _frames(tree)
    var few := Gains.texts(overview.cards)
    overview.cards.find_child("History%d" % hero.id, true, false).pressed.emit()
    await _frames(tree)
    var all := Gains.texts(overview.cards)
    check.call(not few.contains("First deed") and few.contains("Third deed") and all.contains("Recruited") and all.contains("First deed"),
        "a hero's whole history opens on the card")
    overview.tabs.current_tab = overview.Tab.RECRUITMENT
    overview.recruitment_filter.select(overview.Filter.RESTOCKED)
    overview.recruitment_filter.item_selected.emit(overview.Filter.RESTOCKED)
    await _frames(tree)
    check.call(overview.recruitment_filter.is_visible_in_tree() and overview.summary_strip.is_visible_in_tree()
        and overview.summary_strip.text == "No settlements match this filter" and overview.cards.get_child_count() == 0,
        "an empty filter explains the result above the cleared grid")
    overview.recruitment_filter.select(overview.Filter.ALL)
    for window: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(320, 568), Vector2i(390, 844)]:
        tree.root.size = window
        await _frames(tree, 8)
        var view: Rect2 = overview.get_viewport_rect()
        var fits := true
        for part: Control in [overview.done, overview.title, overview.facts, overview.tabs, overview.cards]:
            var box := part.get_global_rect()
            fits = fits and part.is_visible_in_tree() and box.position.x >= 0.0 and box.end.x <= view.size.x + 0.5
        check.call(fits and overview.done.size.y + 0.5 >= UiStyle.touch_px(overview), "the open screen follows a new window size: %s" % window)
    check.call(not overview.burial_button.visible, "no burial site before the map is known")
    overview.open(game, 1)
    await _frames(tree)
    check.call(overview.details.is_visible_in_tree() and overview.details.text.contains("First deed") and not overview.cards.is_visible_in_tree()
        and not overview.tabs.is_visible_in_tree(), "the victor's histories are a page of text")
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
        var skin := hire.get_theme_stylebox("normal") as StyleBoxFlat
        check.call((plot.note.visible and plot.note.text == "Hire a hero" and plot.badge.visible) == (gold == price) \
            and skin != null and skin.bg_color == (RealmUi.GOLD_FILL if gold == price else RealmUi.PLATE),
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

static func _shortcuts(check: Callable, tree: SceneTree) -> void:
    tree.root.size = Vector2i(375, 667)
    var instance = await Gains.campaign(tree)
    var game = Game.new(1, 42, Game.SMALL)
    instance.state = game
    instance.board.state = game
    for city: Dictionary in game.settlements():
        city.owner = 1
    var home: Dictionary = game.factions[1].capital
    var away: Dictionary = game.factions[2].capital
    away.garrison.clear()
    var guest := Game.Scenario.create_warlord_army(700, home.tile, {"spearmen": 1})
    guest.heroes[0].name = "Alexandria of the Northern Marches"
    game.factions[1].armies[700] = guest
    var overview = instance.kingdom_overview
    instance._open_kingdom()
    tree.root.size = Vector2i(1280, 800)
    await _frames(tree)
    check.call(overview.summary_strip.visible and overview.summary_strip.size.x >= overview.cards.size.x
        and overview.summary_strip.get_global_rect().end.y <= overview.cards.global_position.y,
        "wide recruitment totals span the list above the city cards")
    tree.root.size = Vector2i(375, 667)
    overview.tabs.current_tab = overview.Tab.SETTLEMENTS
    await _frames(tree)
    check.call(not overview.summary_strip.visible, "recruitment totals stay on the recruitment tab")
    check.call(overview.attention.visible, "settlement alerts appear")
    var names := Gains.texts(overview.cards)
    check.call(names.contains(guest.heroes[0].name) and names.contains(game.selected_army(1).heroes[0].name)
        and overview.cards.size.x <= instance.get_viewport_rect().size.x, "multiple visiting heroes wrap inside a narrow list")
    for key: String in ["Build", "Recruit", "Garrison"]:
        var index := -1
        for i in overview.targets.item_count:
            if overview.targets.get_item_metadata(i).tile == away.tile:
                index = i
        var card = overview.cards.get_node("KingdomCard%d" % index)
        var button = card.find_child(key, true, false)
        overview.shell.content.ensure_control_visible(button)
        await _frames(tree)
        var offset: int = overview.shell.content.scroll_vertical
        button.pressed.emit()
        await _frames(tree)
        var panel = instance.settlement_management
        check.call(panel.gate == away.tile, key + " targets the remote city")
        if key == "Garrison":
            check.call(instance.exchange_panel.visible, "remote garrison opens without a visitor")
            instance._close_exchange()
        else:
            check.call(panel.visible and panel.tabs.current_tab == (panel.TAB_BUILD if key == "Build" else panel.TAB_RECRUIT),
                key + " opens directly")
        instance._close_settlement_management()
        await _frames(tree, 6)
        var focus = tree.root.gui_get_focus_owner()
        check.call(overview.visible and focus != null and focus.name == key and overview.shell.content.scroll_vertical == offset,
            key + " restores focus and list position")
    overview.tabs.current_tab = overview.Tab.RECRUITMENT
    overview.recruitment_filter.select(overview.Filter.STOCK)
    overview._refresh()
    overview.cards.find_child("Recruit", true, false).pressed.emit()
    for city: Dictionary in game.owned_settlements(1):
        for stock: Dictionary in city.production.values():
            stock.reserve = 0
    instance._close_settlement_management()
    await _frames(tree)
    check.call(overview.recruitment_filter.has_focus(), "an empty stock filter receives focus after the last purchase")
    home.production.spearmen.reserve = 5
    game.factions[1].gold = 0
    overview.open_settlement(game, home.tile)
    await _frames(tree)
    check.call(Gains.texts(overview.cards).contains("short of gold"), "stock survives a treasury change without promising unaffordable troops")
    game.factions[1].gold = 30
    if not home.buildings.has("Archery Range"):
        home.buildings.append("Archery Range")
    home.production.archers = {"reserve": 2, "days_remaining": 1}
    overview._filter_cities(1)
    await _frames(tree)
    var quote: Dictionary = game.kingdom_recruit_quote(1, home.tile)
    check.call(quote.total_cost == 30 and quote.quantities.spearmen == 3 and quote.quantities.archers == 0,
        "quick recruitment prioritizes cheaper troops under a tight budget")
    var buy = overview.cards.find_child("RecruitAll", true, false)
    check.call(buy != null and overview.targets.item_count == 1, "quick filter includes only affordable troops")
    if buy != null:
        buy.pressed.emit()
        await _frames(tree, 6)
        check.call(overview.visible and overview.pinned == home.tile and overview.targets.item_count == 1
            and game.factions[1].gold == 0 and home.production.spearmen.reserve == 2
            and overview.quick_filters.get_child(1).text == "Recruit 0", "quick purchase stays on city and refreshes counts")
        check.call(not game.recruit_split(1, home.tile, quote.army_id, quote).success, "quick purchase cannot replay an old price")
    overview.hide()
    var first: int = game.selected_army(1).heroes.front().id
    instance.troop_panel.selected_hero_id = first
    instance._open_hero()
    await _frames(tree)
    var panel = instance.troop_panel
    panel.hero_arrows[1].pressed.emit()
    await _frames(tree)
    check.call(panel.selected_hero_id == 700 and game.selected_army(1) == guest and game.actions.status(game, 1).focus == 700, "seniority arrow crosses armies")
    var touch := InputEventScreenTouch.new()
    touch.position = panel.hero_card.get_global_rect().get_center()
    touch.pressed = true
    panel._input(touch)
    touch.position.x += panel.size.x * 0.4
    touch.pressed = false
    panel._input(touch)
    check.call(panel.selected_hero_id == first, "seniority swipe returns to the founding hero")
    instance.queue_free()
    await _frames(tree)
