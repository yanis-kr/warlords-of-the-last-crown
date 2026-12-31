extends RefCounted

## Recruit turns gray in all four places when troops wait and none of them fits (#936). It still opens the Recruit tab.
const Game = preload("res://scripts/core/game_state.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const SPEAR := {"spearmen": 1}

static func run(check: Callable, tree: SceneTree) -> void:
    _rule(check)
    await _screens(check, tree)

## The capital of kingdom 1 with these troops inside (36 places) and these waiting, and nobody of its armies in it.
static func _city(game: Game, garrison: Dictionary, waiting: Dictionary) -> Dictionary:
    var city: Dictionary = game.factions[1].capital
    city.garrison = garrison
    city.garrison_capacity = 36
    for troop: String in ["archers", "cavalry"]:
        if not city.production.has(troop):
            city.production[troop] = city.production.spearmen.duplicate()
    for troop: String in city.production:
        city.production[troop].reserve = waiting.get(troop, 0)
    for army: Dictionary in game.factions[1].armies.values():
        if army.tile == city.tile:
            army.tile = city.tile + Vector2i.RIGHT
    return city

static func _visitor(game: Game, tile: Vector2i, hero: String, room: int) -> Dictionary:
    var id := Exchange._army(game, "Ranger", hero, tile, {})
    var army: Dictionary = game.factions[1].armies[id]
    _leave_room(game, army, room)
    return army

static func _leave_room(game: Game, army: Dictionary, room: int) -> void:
    game._set_troops(army, {"spearmen": game.leadership(army) - room})

static func _rule(check: Callable) -> void:
    var game := Game.new(1, 7)
    var full := {"spearmen": 36}
    var city := _city(game, full, SPEAR)
    var asked := func() -> bool: return game.is_recruitment_full(1, city.tile)
    check.call(asked.call(), "full garrison: nobody fits without a hero")
    game.factions[1].gold = 0
    check.call(asked.call(), "full garrison: gold does not matter when there is no room")
    var first := _visitor(game, city.tile, "Rowan", 0)
    check.call(asked.call(), "full garrison: a full hero does not help")
    _leave_room(game, first, 1)
    check.call(not asked.call(), "full garrison: a hero with room does, since recruits join the hero first")
    _leave_room(game, first, 0)
    var second := _visitor(game, city.tile, "Mira", 3)
    check.call(not asked.call(), "full garrison: room in the second army counts too")
    second.tile = city.tile + Vector2i.RIGHT
    check.call(asked.call(), "full garrison: and is gone when that army leaves")
    first.tile = second.tile
    _city(game, {"spearmen": 35}, {"cavalry": 2})
    check.call(asked.call(), "full garrison: 35 of 36 is full for Cavalry")
    city.production.spearmen.reserve = 1
    check.call(not asked.call(), "full garrison: and is not for a Spearman")
    game.factions[1].gold = 0
    check.call(not asked.call(), "full garrison: without gold but with room it is not full")
    _city(game, full, {})
    check.call(not asked.call(), "full garrison: nothing waiting is not full")
    _city(game, full, SPEAR)
    city.garrison_capacity = 46
    check.call(not asked.call(), "full garrison: a new building with room ends it")
    city.garrison_capacity = 36
    check.call(asked.call() and not game.is_recruitment_full(2, city.tile) and not game.is_recruitment_full(1, city.tile + Vector2i.RIGHT),
        "full garrison: only for the owner, and only at a city")
    city.occupation_turns = 1
    check.call(Economy.is_occupied(city) and not asked.call(), "full garrison: an occupied city is not called full")

static func _gray(button: Control) -> bool:
    return button.get_theme_stylebox("normal").bg_color.is_equal_approx(RealmUi.SPENT)

static func _screens(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844)]:
        Exchange._size(tree, size)
        var instance = await Exchange._campaign(tree)
        var game: Game = instance.state
        var city := _city(game, {"spearmen": 36}, SPEAR)
        var hero := _visitor(game, city.tile, "Rowan", 0)
        var id: int = game.army_id_at(1, city.tile)
        for full: bool in [true, false]:
            _leave_room(game, hero, 0 if full else 5)
            var name := "%s, %s" % [size, "full" if full else "with room"]
            instance._focus_hero_from_carousel(id, hero.heroes[0].id)
            instance._refresh()
            await Exchange._settle(tree)
            var place: Button = instance.place_buttons.recruit_city
            check.call(place.is_visible_in_tree() and not place.disabled and place.text == ("Recruit · Full" if full else "Recruit") and _gray(place) == full
                and ("Garrison full" in place.accessibility_name) == full, "full garrison: the button at the dial, " + name)
            var words := place.get_theme_font("font").get_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, place.get_theme_font_size("font_size")).x
            check.call(words <= place.size.x - 8 and tree.root.get_visible_rect().encloses(place.get_global_rect()), "full garrison: its caption fits, " + name)
            var tile: Control = instance.city_items.find_child("CityTroops%d_%d" % [city.tile.x, city.tile.y], true, false)
            check.call(tile != null and (tile.get_theme_stylebox("panel").bg_color == RealmUi.SPENT) == full
                and ("Garrison full" in tile.accessibility_name) == full, "full garrison: the count on the Cities list, " + name)
            instance._open_kingdom()
            await Exchange._settle(tree)
            var card: Button = instance.kingdom_overview.cards.find_child("Recruit", true, false)
            check.call(card != null and card.text == ("Recruit · Full" if full else "Recruit") and _gray(card) == full and not card.disabled
                and ("Garrison full" in card.accessibility_name) == full, "full garrison: the kingdom's city card, " + name)
            words = card.get_theme_font("font").get_string_size(card.text, HORIZONTAL_ALIGNMENT_LEFT, -1, card.get_theme_font_size("font_size")).x
            check.call(words <= card.size.x - 8, "full garrison: the card's caption fits, " + name)
            instance.kingdom_overview.finished.emit()
            place.pressed.emit()
            await Exchange._settle(tree)
            var screen = instance.settlement_management
            check.call(screen.visible and screen.tabs.current_tab == screen.TAB_RECRUIT, "full garrison: Recruit still opens the Recruit tab, " + name)
            screen.tabs.current_tab = screen.TAB_CITY
            await Exchange._settle(tree)
            var tab: Button = screen.tab_strip.buttons[screen.TAB_RECRUIT]
            check.call(tab.text == "Recruit (1)" and _gray(tab) == full and ("Garrison full" in tab.accessibility_description) == full, "full garrison: the Recruit tab, " + name)
            if not full:  # five places left and gold for them: a real purchase fills the city, and the open screen says so at once
                city.production.spearmen.reserve = 6
                game.factions[1].gold = 1000
                screen.tabs.current_tab = screen.TAB_RECRUIT
                await Exchange._settle(tree)
                check.call(not game.is_recruitment_full(1, city.tile), "full garrison: there is room before the purchase, " + name)
                screen.recruit_tab.select_button.pressed.emit()
                screen.recruit_tab.recruit_button.pressed.emit()
                await Exchange._settle(tree)
                screen.tabs.current_tab = screen.TAB_CITY
                check.call(city.production.spearmen.reserve == 1 and _gray(tab) and tab.text == "Recruit (1)", "full garrison: buying the last places turns the tab gray, " + name)
            screen.back_button.pressed.emit()
        var off := Button.new()
        RealmUi.style_button(off)
        var faint: Color = off.get_theme_stylebox("disabled").bg_color
        off.free()
        check.call(RealmUi.SPENT.get_luminance() > faint.get_luminance() + 0.15 and RealmUi.SPENT.s < 0.2, "full garrison: the gray is not the look of a button that is off")
        instance.queue_free()
        await tree.process_frame
    tree.root.size = window
    tree.root.content_scale_size = canvas
