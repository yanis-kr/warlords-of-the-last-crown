extends RefCounted

## The garrison on the exchange screen (#661), from the city and from the hero screen, on real input.
const Movement = preload("res://scripts/core/movement.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Items = preload("res://tests/hero_items_acceptance.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")

static func _garrison(city: Dictionary, troops: Dictionary, origins := {}) -> void:
    city.garrison = troops.duplicate()
    city.garrison_origins = origins.duplicate(true)
    city.garrison_fatigue = {}
    for troop: String in troops:
        if not origins.has(troop):
            city.garrison_origins[troop] = {"Human": troops[troop]}

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    var instance = await Exchange._campaign(tree)
    var game = instance.state
    var city: Dictionary = game.factions[game.player].capital
    var gate: Vector2i = city.tile
    var army: Dictionary = game.selected_army(game.player)
    army.tile = gate
    army.movement_spent = Vector2i(0, 1)
    Exchange._fill(army, {"cavalry": 2})
    army.heroes[0].backpack.assign(["guard_shield"])
    city.garrison_capacity = 30
    _garrison(city, {"spearmen": 10})
    var id: int = game.army_id_at(game.player, gate)
    var panel = instance.exchange_panel
    var management = instance.settlement_management
    instance._show_settlement_management(gate, false)
    await Exchange._settle(tree)
    # The garrison and the visitor stand at the bottom of the city; troops change hands right there.
    var lanes = management.lanes
    var before: Dictionary = game.snapshot()
    check.call(lanes.garrison_lane.troops.get_child_count() == 7 and lanes.hero_lane.troops.get_child_count() == 7
        and lanes.garrison_lane.leadership.text == "Leadership 10 / 30" and lanes.hero_lane.leadership.text == "Leadership 6 / %d" % game.leadership(army),
        "both lanes have seven places and name the leadership the same way")
    check.call(is_equal_approx(lanes.hero_lane.cell("cavalry").ring.mp, 16.0) and is_equal_approx(lanes.hero_lane.figure.ring.mp, 12.0)
        and is_equal_approx(lanes.garrison_lane.cell("spearmen").ring.mp, 8.0) and lanes.garrison_lane.figure.ring.is_empty()
        and lanes.garrison_lane.cell("spearmen").moves == "8 MP" and lanes.hero_lane.cell("cavalry").moves == "16 MP",
        "every picture wears the frame of its own moves")
    await Items._tap(tree, lanes.garrison_lane.cell("spearmen"))
    check.call(management.visible and lanes.garrison_lane.cell("spearmen").chosen and lanes.hero_lane.figure.target and game.snapshot() == before
        and lanes.hint.text.contains("10 Spearmen, 8 moves left"), "a tap chooses troops and spends nothing: %s" % lanes.hint.text)
    await Items._tap(tree, lanes.hero_lane.figure)
    check.call(army.troops == {"cavalry": 2, "spearmen": 10} and city.garrison.is_empty() and lanes.hint.text.contains("went to"),
        "a second tap on the hero gives him the whole stack")
    army.troop_origins.spearmen = {"Human": 4, "Neutral": 6}
    management._refresh()
    await Exchange._settle(tree)
    await Items._drag(tree, lanes.hero_lane.cell("spearmen"), lanes.garrison_lane.figure, 0.0)
    check.call(city.garrison == {"spearmen": 10} and game.garrison_origins(city).spearmen == {"Human": 4, "Neutral": 6}
        and lanes.hint.text == "10 Spearmen went to the garrison.", "dragged back, the troops keep their origin: %s" % lanes.hint.text)
    # Tired troops who join fresh ones: asked first, and then all are tired.
    Exchange._fill(army, {"spearmen": 5})
    army.movement_spent = Vector2i(1, 2)
    management._refresh()
    await Exchange._settle(tree)
    await Items._drag(tree, lanes.hero_lane.cell("spearmen"), lanes.garrison_lane.cell("spearmen"), 0.0)
    var asked = management.open_question()
    check.call(asked != null and asked.title == "Tired troops" and lanes.moves.words.text.contains("The garrison's Spearmen go from 8 to 4 moves.")
        and city.garrison.spearmen == 10, "tired troops ask before they join the garrison: %s" % lanes.moves.words.text)
    asked.get_ok_button().pressed.emit()
    await Exchange._settle(tree)
    check.call(city.garrison.spearmen == 15 and is_equal_approx(lanes.garrison_lane.cell("spearmen").ring.mp, 4.0), "then the whole stack is as tired")
    army.movement_spent = Vector2i(0, 1)
    # Two taps on the hero, or Manage, open the screen for all armies.
    lanes.hero_lane.tapped.emit("@")
    lanes.hero_lane.tapped.emit("@")
    await Exchange._settle(tree)
    check.call(panel.visible and not management.visible and panel.halves[0].army_id == id and panel.halves[1].is_garrison()
        and panel.shell.heading.text == "Armies here", "two taps on the hero open the management screen")
    panel.finished.emit()
    await Exchange._settle(tree)
    await Items._tap(tree, lanes.manage_button)
    check.call(panel.visible and panel.halves[0].army_id == id and panel.halves[1].is_garrison(), "so does Manage")
    var other = panel.halves[1]
    check.call(not other.pack.visible and other.facts.text.begins_with("Garrison troops stay"), "a garrison has no artifacts")
    _garrison(city, {"spearmen": 25})
    Exchange._fill(army, {"spearmen": 30})
    panel.refresh()
    await Exchange._settle(tree)
    await Items._drag(tree, Exchange._source(panel.halves[0], "troop", "spearmen"), other.lane.figure, 0.0)
    check.call(panel.moves.words.text.contains("Only 5 of 30 can go to the garrison."), "a filling garrison says how many can go: %s" % panel.moves.words.text)
    panel.moves.quantity.value = 3
    panel.moves.question.get_ok_button().pressed.emit()
    await Exchange._settle(tree)
    check.call(city.garrison.spearmen == 28 and army.troops.spearmen == 27, "and takes the chosen number")
    await Items._tap(tree, panel._plans.second)
    panel.moves.question.get_ok_button().pressed.emit()
    await Exchange._settle(tree)
    check.call(city.garrison.spearmen == 30 and army.troops.spearmen == 25, "All to the garrison sends what fits")
    # The engine refuses an offer that has gone stale.
    var offer: Dictionary = game.preview_lanes(game.player, gate, army.heroes[0].id, [{"spearmen": 29}, {"spearmen": 26}])
    city.garrison.spearmen -= 1
    city.garrison_origins.spearmen.Human -= 1
    before = game.snapshot()
    check.call(offer.available and game.change_lanes(game.player, offer).get("reason") == "state_changed" and game.snapshot() == before,
        "a garrison that changed since the preview refuses the transfer")
    await _sizes(check, tree, instance, game, army, gate)
    await _visitors(check, tree, instance, game, army, id, gate)
    # From the hero screen, and back to it.
    panel.finished.emit()
    instance._close_settlement_management()
    game.select_army(game.player, id)
    instance._refresh()
    instance._open_hero()
    await Exchange._settle(tree)
    var hero_screen = instance.troop_panel
    var ways: Array = hero_screen.shell.actions.get_children().filter(func(way: Control) -> bool: return way.is_visible_in_tree() and way.name != "TroopDone")
    check.call(ways == [hero_screen.city_button] and hero_screen.city_button.text == "Open City", "the hero screen in a city has one way into it: %s" % [ways])
    hero_screen.city_button.pressed.emit()
    check.call(management.visible and not hero_screen.visible and management.gate == gate
        and management.back_button.accessibility_name == "Back to hero", "it opens that city, whose header names the way back")
    management.lanes.manage_button.pressed.emit()
    check.call(panel.visible and not management.visible and panel.halves[1].is_garrison(), "the garrison is one tap further")
    panel.done_button.pressed.emit()
    check.call(management.visible and not hero_screen.visible and management.back_button.accessibility_name == "Back to hero", "Done leads back to the city")
    management.back_button.pressed.emit()
    check.call(hero_screen.visible and not management.visible and not instance.board_and_controls.visible, "and the city back to the hero")
    # Opened from the Kingdom Report, the hero's Done still leads there after a look at the city.
    hero_screen.finished.emit()
    instance._open_kingdom()
    instance._manage_from_kingdom(id)
    hero_screen.city_button.pressed.emit()
    management.back_button.pressed.emit()
    check.call(hero_screen.visible and not instance.kingdom_overview.visible, "back to the hero, not past the hero screen")
    hero_screen.finished.emit()
    check.call(instance.kingdom_overview.visible and not hero_screen.visible, "the hero's Done leads on to the Kingdom Report")
    instance._close_kingdom()
    # A city opened from the map still leads back to the map.
    instance._open_settlement_from_carousel(gate)
    check.call(management.visible and management.back_button.accessibility_name == "Back to map", "from the map the header says so")
    management.back_button.pressed.emit()
    check.call(instance.board_and_controls.visible and not hero_screen.visible, "and leads there")
    instance._close_troops()
    # From the Kingdom Report the way back leads to the report.
    instance._show_settlement_management(gate, true)
    instance._open_garrison(gate)
    panel.done_button.pressed.emit()
    check.call(management.visible, "Done leads to the city opened from the report")
    management.finished.emit()
    check.call(instance.kingdom_overview.visible and not instance.board_and_controls.visible, "and the city back to the report")
    instance._close_kingdom()
    # Nobody there: to look at only.
    army.tile = gate + Vector2i(0, 3)
    _garrison(city, {"archers": 3})
    instance._show_settlement_management(gate, false)
    await Exchange._settle(tree)
    before = game.snapshot()
    check.call(not lanes.hero_lane.visible and not lanes.tabs.visible and lanes.hint.text.begins_with("No hero is in the city"), "without a visitor the garrison lane says so")
    await Items._tap(tree, lanes.garrison_lane.cell("archers"))
    check.call(game.snapshot() == before and lanes.hint.text.contains("No hero is here to take them"), "and nothing can take its troops: %s" % lanes.hint.text)
    instance._open_garrison(gate)
    await Exchange._settle(tree)
    check.call(panel.visible and not panel.halves[0].visible and not panel.commands.visible and panel.message.text.begins_with("No hero is in the city"),
        "the garrison can be looked at from afar")
    # The city falls while it is shown.
    city.owner = 2
    panel.refresh()
    check.call(not panel.visible, "a lost city closes the screen")
    instance.free()
    await _tutorial(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _sizes(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, gate: Vector2i) -> void:
    var panel = instance.exchange_panel
    var troops := {"spearmen": 1, "archers": 1, "cavalry": 1, "giant_eagles": 1, "heavy_shooters": 1, "dragons": 1}
    Exchange._fill(army, troops)
    _garrison(game.settlement_at(gate), troops)
    for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(844, 390)]:
        Exchange._size(tree, size)
        await Exchange._settle(tree)
        panel.finished.emit()
        instance._open_garrison(gate)
        await Exchange._settle(tree, 8)
        Exchange._fixed(check, instance, panel, size)
    Exchange._size(tree, Vector2i(390, 844))
    await Exchange._settle(tree)

## Several armies in the city: a tab for each hero, and one for all of them with the garrison.
static func _visitors(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, id: int, gate: Vector2i) -> void:
    var panel = instance.exchange_panel
    var management = instance.settlement_management
    var city: Dictionary = game.settlement_at(gate)
    Exchange._fill(army, {"spearmen": 2})
    _garrison(city, {"archers": 3})
    var extra: int = Exchange._army(game, "Ranger", "Rowan", gate, {"cavalry": 1})
    var rowan: Dictionary = game.factions[game.player].armies[extra]
    var hero: int = rowan.heroes[0].id
    game.select_army(game.player, id)
    panel.finished.emit()
    check.call(management.visible and not instance.board_and_controls.visible, "Done leads back to the city")
    await Exchange._settle(tree)
    var lanes = management.lanes
    lanes.choose("all")
    check.call(lanes.hero_lane.leadership.text == "Leadership 11" and lanes.hero_lane.troops.get_children().filter(func(place: Button) -> bool: return place.count > 0).size() == 3,
        "All sums both heroes and the garrison: %s" % lanes.hero_lane.leadership.text)
    lanes.choose(army.heroes[0].id)
    await Exchange._settle(tree)
    # Chosen troops wait while another hero's tab is opened: hero to garrison to hero, or straight across.
    await Items._tap(tree, lanes.hero_lane.cell("spearmen"))
    await Items._tap(tree, lanes.tabs.button_for(hero))
    await Items._tap(tree, lanes.hero_lane.figure)
    check.call(rowan.troops == {"cavalry": 1, "spearmen": 2} and army.troops.is_empty() and rowan.movement_spent.x == 0, "troops go straight from one hero to another")
    await Items._tap(tree, lanes.garrison_lane.cell("archers"))
    await Items._tap(tree, lanes.hero_lane.cell("cavalry"))
    check.call(rowan.troops == {"spearmen": 2, "archers": 3} and city.garrison == {"cavalry": 1}, "different troops change places")
    lanes.manage_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(panel.halves[0].side == hero and panel.halves[1].is_garrison() and panel.halves[1].tabs.row.get_child_count() == 2, "Manage opens with the hero shown in the city")
    panel._show_tab(army.heroes[0].id, 1)
    check.call(panel.halves[1].army_id == id and panel.join_button.visible, "below stands the other hero, who can be joined")
    panel.done_button.pressed.emit()
    await Exchange._settle(tree)
    game.factions[game.player].armies.erase(extra)
    management._refresh()

## The tutorial's step for the two dragons, by its own words: Open City, the Dragons, the green row, and back.
static func _tutorial(check: Callable, tree: SceneTree) -> void:
    var instance = await Exchange._campaign(tree)
    instance._start_tutorial()
    await Exchange._settle(tree)
    var game = instance.state
    var map = load("res://scripts/ui/tutorial.gd").Map
    game.locations.erase(map.MONSTERS)
    game.locations.erase(map.RIDERS)
    game.locations.erase(map.INFANTRY)
    game.hamlets[map.HAMLET].owner = 1
    await _ranger_hire(check, tree, instance, game, map)
    var ranger: int = Exchange._army(game, "Ranger", "Rowan", map.CAPITAL, {"archers": 1})
    game.factions[1].armies[ranger].heroes[0].leadership = 160
    for other: int in game.factions[1].armies:
        if other != ranger and game.factions[1].armies[other].tile == map.CAPITAL:
            game.factions[1].armies[other].tile = map.CAPITAL + Vector2i(3, 0)
    game.select_army(1, ranger)
    instance._open_hero()
    instance._refresh()
    await Exchange._settle(tree)
    var city = instance.settlement_management
    check.call(instance.tutorial_hint.text.begins_with("Press Open City"), "the tutorial says how to take the dragons: %s" % instance.tutorial_hint.text)
    instance.troop_panel.city_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(city.visible and instance.tutorial_hint.text == "Tap the Dragons in the garrison.", "in the city it says what to tap: %s" % instance.tutorial_hint.text)
    await Items._tap(tree, city.lanes.garrison_lane.cell("dragons"))
    check.call(city.lanes.moves.chosen.get("troop") == "dragons" and instance.tutorial_hint.text.contains("green place"),
        "then where they go: %s" % instance.tutorial_hint.text)
    await Items._tap(tree, city.lanes.hero_lane.figure)
    check.call(game.factions[1].armies[ranger].troops.get("dragons") == 2, "one more tap brings both dragons: %s" % city.lanes.hint.text)
    city.back_button.pressed.emit()
    instance.troop_panel.finished.emit()
    check.call(instance.board_and_controls.visible and not instance.tutorial_hint.text.contains("Dragons"), "the way back leads on: %s" % instance.tutorial_hint.text)
    # Leaving the tutorial from a city opened by the hero leaves no city behind.
    instance._open_hero()
    instance.troop_panel.city_button.pressed.emit()
    check.call(city.visible, "a city is open when the tutorial ends")
    instance._leave_tutorial()
    await Exchange._settle(tree)
    check.call(not city.visible and not instance.troop_panel.visible and not instance.city_from_hero and instance.tutorial == null,
        "leaving the tutorial closes the city and the hero screen")
    instance.free()

## The step that hires the Ranger names the Tavern only in the capital: Roadwatch, where the Warlord stands, has none.
static func _ranger_hire(check: Callable, tree: SceneTree, instance: Node, game, map) -> void:
    var city = instance.settlement_management
    var hint: Label = instance.tutorial_hint
    var warlord: Dictionary = game.selected_army(1)
    var start: Vector2i = warlord.tile
    game.factions[1].gold = 5000
    warlord.tile = map.HAMLET
    instance._open_hero()
    await Exchange._settle(tree)
    check.call(instance.troop_panel.visible and hint.text.begins_with("Open My Kingdom"), "in Roadwatch the hero screen sends the player home: %s" % hint.text)
    instance.troop_panel.city_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(city.visible and city.gate == map.HAMLET and hint.text.begins_with("Open My Kingdom"), "and so does the city of Roadwatch: %s" % hint.text)
    city.back_button.pressed.emit()
    instance.troop_panel.finished.emit()
    warlord.tile = map.CAPITAL
    instance._open_hero()
    await Exchange._settle(tree)
    check.call(hint.text.begins_with("Press Open City"), "in the capital the hero screen names the way: %s" % hint.text)
    instance.troop_panel.city_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(hint.text == "Tap the Tavern to hire a Ranger.", "the capital says what to tap: %s" % hint.text)
    city.back_button.pressed.emit()
    instance.troop_panel.finished.emit()
    # With the Warlord away the Ranger forms an army of its own, as the tutorial wants.
    warlord.tile = map.HAMLET
    instance._show_settlement_management(map.CAPITAL, false)
    city.tabs.current_tab = city.TAB_TAVERN
    check.call(hint.text.begins_with("Choose the Ranger"), "the Tavern's page says what to choose: %s" % hint.text)
    var option = city.tavern_view.option
    for index: int in option.item_count:
        if option.get_item_metadata(index) == "Ranger":
            option.select(index)
    city.tavern_view.recruit_button.pressed.emit()
    var hired: int = game.visiting_army_id(map.CAPITAL)
    check.call(hired != 0 and game.factions[1].armies[hired].heroes[0].class == "Ranger" and hint.text.begins_with("Open the City tab"),
        "after the hire the hint moves on in the same city: %s" % hint.text)
    city.tabs.current_tab = city.TAB_CITY
    check.call(hint.text == "Tap the Dragons in the garrison.", "and follows to the City tab: %s" % hint.text)
    city.back_button.pressed.emit()
    game.factions[1].armies.erase(hired)
    warlord.tile = start
