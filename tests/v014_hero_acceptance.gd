extends RefCounted

## Hero screen: what it shows matches the rules, and looking at an item never moves it (#556).

const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _troop_order(check)
    _level_up_figures(check)
    await _items(check, tree)
    await _tapped_stack(check, tree)
    await _in_view(check, tree)

static func _troop_order(check: Callable) -> void:
    check.call(ArtAssets.ranked(["dragons", "archers", "wyverns", "spearmen", "heavy_shooters"])
        == ["spearmen", "archers", "heavy_shooters", "dragons", "wyverns"],
        "troops are listed from the lowest rank to the highest, unknown ones last")

static func _level_up_figures(check: Callable) -> void:
    # Every class at every level: what a choice promises is what the hero then has, class bonus and new rank included.
    var wrong: Array[String] = []
    for hero_class: String in Heroes.CLASSES:
        for level in range(1, Heroes.MAX_LEVEL):
            for attribute: String in Heroes.IMPROVEMENTS:
                var chosen: Dictionary = Heroes.create(7, hero_class, "Mira")
                chosen.level = level
                chosen.level_options = [attribute]
                var promised: Dictionary = HeroPresentation.improvement(chosen, attribute)
                if promised.before != _in_the_rules(chosen, attribute) or not Heroes.improve(chosen, attribute, 1) \
                        or promised.after != _in_the_rules(chosen, attribute):
                    wrong.append("%s %d %s" % [hero_class, level, attribute])
    check.call(wrong.is_empty(), "level-up choices promise what the rules give %s" % [wrong.slice(0, 5)])
    var captain: Dictionary = Heroes.create(7, "Warlord", "Mira")
    captain.level = 4
    check.call(HeroPresentation.next_rank(captain).title == "Captain" and HeroPresentation.improvement(captain, "leadership").after == "92",
        "a rank earned with the level is announced and counted")
    captain.level = 5
    check.call(HeroPresentation.class_and_rank(captain) == "Warlord · Captain" and HeroPresentation.next_rank(captain).is_empty(),
        "a hero with a rank still shows the class")
    var hero: Dictionary = Heroes.create(7, "Warlord", "Mira")
    var before: String = JSON.stringify(hero)
    var true_to_rules := true
    for attribute: String in Heroes.IMPROVEMENTS:
        var shown: Dictionary = HeroPresentation.improvement(hero, attribute)
        true_to_rules = true_to_rules and shown.before != shown.after and not str(shown.name).is_empty()
    check.call(true_to_rules and JSON.stringify(hero) == before,
        "every level-up choice shows a real change and changes nothing by being shown")
    # Of two heroes the better one counts, except for leadership: a choice without effect on the army says so.
    var stronger: Dictionary = Heroes.create(8, "Ranger", "Orla")
    stronger.attack_bonus = 0.5
    stronger.scouting = hero.scouting + 1
    stronger.leadership = 500
    var already := "No gain beside another hero"
    check.call(HeroPresentation.improvement_effect(hero, "attack_bonus", [hero, stronger]) == already
        and HeroPresentation.improvement_effect(hero, "scouting", [hero, stronger]) == already
        and HeroPresentation.improvement_effect(hero, "leadership", [hero, stronger]) == "Room for more troops"
        and HeroPresentation.improvement_effect(hero, "defense_bonus", [hero, stronger]) == "Your troops take less damage"
        and HeroPresentation.improvement_effect(hero, "attack_bonus", [hero]) == "Your troops deal more damage",
        "a level-up choice says what it does for this army")
    _no_gain_matches_the_rules(check)
    var leadership: Dictionary = HeroPresentation.improvement(hero, "leadership")
    hero.leadership += Heroes.IMPROVEMENTS.leadership.amount
    check.call(leadership.after == str(HeroPresentation.capacity(hero)), "the promised leadership is what the hero then has")

## "No gain" stands exactly where the engine's own figures for the army stay the same, in the field and at a settlement.
static func _no_gain_matches_the_rules(check: Callable) -> void:
    var wrong: Array[String] = []
    var seen := {true: 0, false: 0}
    for own_class: String in Heroes.CLASSES:
        for other_class: String in Heroes.CLASSES:
            for level: int in [1, 4, 9, 14, 15, 19]:
                for other_level: int in [1, 5, 10, 15, 20]:
                    for extra: int in [0, 1, 5]:
                        for attribute: String in ["attack_bonus", "defense_bonus", "movement_bonus", "scouting"]:
                            var hero: Dictionary = Heroes.create(7, own_class, "Mira")
                            var other: Dictionary = Heroes.create(8, other_class, "Orla")
                            hero.level = level
                            other.level = other_level
                            other[attribute] = other.get(attribute, 0) + extra * Heroes.IMPROVEMENTS[attribute].amount
                            var line: String = HeroPresentation.improvement_effect(hero, attribute, [hero, other])
                            var after: Dictionary = hero.duplicate(true)
                            after.level += 1
                            after[attribute] = after.get(attribute, 0) + Heroes.IMPROVEMENTS[attribute].amount
                            # Without this hero the army has the other one's figures; the choice counts if it leads them.
                            var gains := _army_figures([after, other], attribute) != _army_figures([other], attribute)
                            seen[gains] += 1
                            if gains == (line == "No gain beside another hero"):
                                wrong.append("%s %d with %s %d +%d %s" % [own_class, level, other_class, other_level, extra, attribute])
    check.call(wrong.is_empty() and seen[true] > 0 and seen[false] > 0,
        "a choice says No gain exactly when the army's figures stay the other hero's %s" % [wrong.slice(0, 5)])

static func _army_figures(heroes: Array, attribute: String) -> Array:
    if attribute in ["attack_bonus", "defense_bonus"]:
        var units: Array[Dictionary] = []
        for hero: Dictionary in heroes:
            units.append({"hero": hero})
        var siege := "siege_attack" if attribute == "attack_bonus" else "siege_defense"
        return [roundi(Battle._bonus(units, attribute) * 1000.0), roundi(Battle._bonus(units, attribute, siege) * 1000.0)]
    return [Heroes.highest(heroes, attribute)]

## The value battles and movement use, read from the engine itself.
static func _in_the_rules(hero: Dictionary, attribute: String) -> String:
    if attribute in ["attack_bonus", "defense_bonus"]:
        var units: Array[Dictionary] = [{"hero": hero}]
        return "+%d%%" % roundi(Battle._bonus(units, attribute) * 100.0)
    if attribute == "leadership":
        return str(GameState.new().leadership({"heroes": [hero]}))
    return ("+%d" if attribute == "movement_bonus" else "%d") % Heroes.highest([hero], attribute)

static func _items(check: Callable, tree: SceneTree) -> void:
    var sheet := HeroSheet.new()
    tree.root.add_child(sheet)
    await tree.process_frame
    var hero: Dictionary = Heroes.create(7, "Warlord", "Mira")
    var sword: Dictionary = Artifacts.ITEMS[Artifacts.SWORD]
    hero.backpack = [Artifacts.SWORD]
    var orders: Array[String] = []
    sheet.backpack_pressed.connect(func(id: String) -> void: orders.append("wear " + id))
    sheet.slot_pressed.connect(func(slot: String) -> void: orders.append("take off " + slot))
    sheet.show_hero(hero, 20)
    var own_limit: String = sheet.tiles.leadership.value.text
    sheet._select_backpack(Artifacts.SWORD)
    check.call(orders.is_empty() and sheet.item_name.text == sword.name and sheet.item_effect.text.contains(sword.description),
        "tapping a backpack item explains it and moves nothing")
    sheet.slot_tiles[sword.slot].panel.pressed.emit()
    hero.backpack = []
    hero.equipment = {sword.slot: Artifacts.SWORD}
    sheet.show_hero(hero, 20)
    check.call(sheet.chosen().is_empty(), "an item just put on is let go")
    sheet.slot_tiles[sword.slot].panel.pressed.emit()
    sheet._place_tapped()
    check.call(orders == ["wear " + Artifacts.SWORD, "take off " + str(sword.slot)],
        "the marked places act on the item being read")
    sheet.show_hero(hero, 54, 130)
    check.call(own_limit == "20 / %d" % HeroPresentation.capacity(hero) and sheet.tiles.leadership.value.text == "54 / 130",
        "leadership counts against the hero's limit alone, or the whole army's when heroes share it")
    # The movement bonus is a value of its own (#813): class, choices and worn artifacts together.
    var plain: String = sheet.tiles.movement.value.text
    hero.equipment = {"boots": "marching_boots"}
    sheet.show_hero(hero, 20)
    var booted: String = sheet.tiles.movement.value.text
    var gain := int(Artifacts.ITEMS.marching_boots.bonuses.movement_bonus)
    sheet.show_hero(Heroes.create(8, "Ranger", "Orla"), 20)
    check.call(plain == "+0" and booted == "+%d" % gain and sheet.tiles.movement.value.text == "+1",
        "the movement bonus is shown, also when there is none, and follows the boots (%s, %s)" % [plain, booted])
    sheet.show_hero(hero, 20)
    # Twenty artifacts still take one row; the arrow leads through all of them and back.
    hero.equipment = {}
    hero.backpack = []
    for i in 20:
        hero.backpack.append("iron_helm" if i % 2 == 0 else "marching_boots")
    sheet.select_artifact("")
    sheet.show_hero(hero, 20)
    var seen := 0
    var pages := 0
    var first_page: String = ""
    while pages < 10:
        var name_now: String = sheet.backpack_more.accessibility_name
        if name_now == first_page:
            break
        if pages == 0:
            first_page = name_now
        pages += 1
        check.call(sheet.backpack_row.get_child_count() == HeroSheet.PLACES and sheet.backpack_place != null,
            "every backpack page is one row with a free place")
        seen += sheet.backpack_row.get_children().filter(func(tile: Node) -> bool: return tile.has_meta("artifact")).size()
        sheet.backpack_more.pressed.emit()
        await tree.process_frame
    sheet._select_backpack("iron_helm")
    sheet.backpack_more.pressed.emit()
    await tree.process_frame
    orders.clear()
    sheet.slot_tiles.helmet.panel.pressed.emit()
    check.call(orders == ["wear iron_helm"], "an item stays chosen while the pages turn")
    sheet.select_artifact("")
    check.call(pages == 4 and seen == 20, "the arrow shows every artifact once and starts again (%d pages, %d items)" % [pages, seen])
    hero.backpack = hero.backpack.slice(0, HeroSheet.PLACES - 1)
    sheet.show_hero(hero, 20)
    check.call(sheet.backpack_more == null and sheet.backpack_row.get_child_count() == HeroSheet.PLACES, "what fits in one row needs no arrow")
    sheet.queue_free()
    await tree.process_frame

## In a city the first troop by name used to be disbanded, whichever stack was tapped.
static func _tapped_stack(check: Callable, tree: SceneTree) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-stack-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    if instance.start_menu.visible or instance.reward_panel.visible:
        instance._hide_start_menu()
        instance._close_reward()
    instance._open_hero()
    await tree.process_frame
    var panel = instance.troop_panel
    panel.army_stacks._choose("spearmen")
    await tree.process_frame
    panel.disband_button.pressed.emit()
    check.call(panel.city_button.visible and panel.pending_disband.get("troop", "") == "spearmen"
        and panel.unit_card.visible and panel.unit_card_text.text.contains(" MP"),
        "Disband in a city means the tapped stack, whose card gives its pace")
    panel.pending_disband.clear()
    panel.confirmation.hide()
    check.call(not panel.hero_sheet.detail.visible and panel.disband_button.is_visible_in_tree(),
        "its values stand in the place of the item's, with Disband")
    panel.disband_button.pressed.emit()
    var held: int = instance.state.selected_army(1).troops.spearmen
    panel.disband_quantity.value = 3
    check.call(panel.confirmation.visible and panel.pending_disband.quantity == 3 and panel.disband_text.text.contains("3 of %d" % held)
        and instance.state.selected_army(1).troops.spearmen == held, "the question asks how many with one slider and removes nobody yet")
    var before_answer: int = panel.question_buttons().size()
    panel.disband_quantity.value = 1
    check.call(before_answer == 4 and panel.open_question() == panel.confirmation, "assistive tools get the question's own buttons")
    await tree.process_frame
    await tree.process_frame
    var touch: float = UiStyle.touch_px(panel) - 0.5
    var small: Array[String] = []
    for control: Control in [panel.confirmation.get_ok_button(), panel.confirmation.get_cancel_button(), panel.disband_quantity.minus, panel.disband_quantity.plus]:
        if minf(control.size.x, control.size.y) < touch:
            small.append("%s %s" % [control.name, control.size])
    check.call(small.is_empty(), "every answer in the Disband question is at least 44 pt %s" % [small])
    panel.confirmation.hide()
    panel.pending_disband.clear()
    panel._clear_stack()
    check.call(not panel.disband_button.is_visible_in_tree(), "nothing tapped, nothing to disband")
    instance.free()
    await tree.process_frame

## The army, the equipment and the backpack are on the screen as soon as it opens (#659), for two heroes, in a city and
## in the field, on every supported screen; and one thing is chosen at a time.
static func _in_view(check: Callable, tree: SceneTree) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-view-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    if instance.start_menu.visible or instance.reward_panel.visible:
        instance._hide_start_menu()
        instance._close_reward()
    var game = instance.state
    var army: Dictionary = game.selected_army(game.player)
    army.heroes.append(Heroes.create(game._next_hero_id, "Warden", "Mira"))
    game._next_hero_id += 1
    army.combined_number = 1
    army.heroes[0].backpack.assign(["iron_helm", "marching_boots"])
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    var home: Vector2i = army.tile
    var panel = instance.troop_panel
    for in_city: bool in [true, false]:
        army.tile = home if in_city else home + Vector2i(3, 0)
        for screen: Vector2i in [Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932), Vector2i(768, 1024), Vector2i(1024, 768), Vector2i(1280, 720)]:
            tree.root.size = screen
            tree.root.content_scale_size = UiStyle.canvas_size(Vector2(screen))
            instance._open_hero()
            for frame in 6:
                await tree.process_frame
            var shown: Rect2 = panel.shell.content.get_global_rect()
            var hidden: Array[String] = []
            for part: Control in [panel.hero_card_frame, panel.hero_tabs, panel.army_stacks, panel.hero_sheet._slots, panel.hero_sheet.backpack_row]:
                if not part.is_visible_in_tree() or not shown.encloses(part.get_global_rect()):
                    hidden.append("%s %s" % [part.name, part.get_global_rect()])
            check.call(hidden.is_empty() and panel.city_button.visible == in_city and panel.shell.content.scroll_vertical == 0,
                "heroes, army, equipment and backpack are in view at once at %s, %s %s" % [screen, "city" if in_city else "field", hidden])
    # The five values (#813). Card and scroll area grow with a row that is too wide, so the window is the measure.
    var leadership: Label = panel.hero_sheet.tiles.leadership.value
    for screen: Vector2i in [Vector2i(320, 568), Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932), Vector2i(844, 390), Vector2i(667, 375), Vector2i(768, 1024), Vector2i(1280, 720)]:
        tree.root.size = screen
        tree.root.content_scale_size = UiStyle.canvas_size(Vector2(screen))
        instance._open_hero()
        leadership.text = "188 / 1300"  # as long as it gets
        for frame in 6:
            await tree.process_frame
        var card: Rect2 = panel.hero_card_frame.get_global_rect()
        check.call(tree.root.get_visible_rect().encloses(card) and card.encloses(panel.hero_sheet.stats_row.get_global_rect()),
            "all five values fit the window at %s, card %s" % [screen, card])
        if screen.x == 375:
            leadership.text = "188 / 1300".repeat(5)
            for frame in 6:
                await tree.process_frame
            check.call(not tree.root.get_visible_rect().encloses(panel.hero_card_frame.get_global_rect()), "a row that is too wide is noticed")
    # The best movement bonus in the army counts, whoever is shown.
    var worn: Dictionary = army.heroes[1].equipment
    var own: int = army.heroes[0].get("movement_bonus", 0)
    var without: int = GameState.Movement.army_allowance(army)
    army.heroes[0].movement_bonus = 1  # both have one: the best counts, not the sum
    army.heroes[1].equipment = {"boots": "boots_of_the_windwalker"}
    instance._open_hero()
    var added: int = (GameState.Movement.army_allowance(army) - without) / GameState.Movement.UNITS_PER_POINT
    check.call(panel.card_stats.text.contains("Hero leadership %d" % HeroPresentation.capacity(army.heroes[0])),
        "hero leadership is shown alongside the army limit")
    check.call(panel.card_stats.is_visible_in_tree() and added == 2 and panel.card_stats.text.ends_with("movement +%d" % added) and panel.hero_sheet.tiles.movement.value.text == "+1",
        "the whole-army line names the bonus the army marches with: %s" % panel.card_stats.text)
    army.heroes[0].movement_bonus = own
    army.heroes[1].equipment = worn
    instance._open_hero()
    panel.hero_sheet._select_backpack("iron_helm")
    panel.army_stacks._choose("spearmen")
    check.call(panel.hero_sheet.chosen().is_empty() and panel.unit_card.visible, "choosing a stack lets go of the item")
    panel.hero_sheet._select_backpack("iron_helm")
    check.call(panel.army_stacks.selected_troop.is_empty() and not panel.unit_card.visible and panel.hero_sheet.detail.visible,
        "choosing an item lets go of the stack")
    # A longer visit: the line about a stack, the waiting level-up and a turned tablet, with the screen open.
    tree.root.size = Vector2i(375, 667)
    tree.root.content_scale_size = UiStyle.canvas_size(Vector2(375, 667))
    army.heroes[0].level_options = ["movement_bonus"]
    panel._refresh()
    panel.army_stacks._choose("spearmen")
    for frame in 6:
        await tree.process_frame
    var view: Rect2 = panel.shell.content.get_global_rect()
    check.call(view.encloses(panel.unit_card.get_global_rect()) and view.encloses(panel.level_up_button.get_global_rect()),
        "a stack's values and Level Up are in view on the smallest phone")
    for turned: Array in [[Vector2i(1024, 768), true], [Vector2i(390, 844), false], [Vector2i(768, 1024), true]]:
        tree.root.size = turned[0]
        tree.root.content_scale_size = UiStyle.canvas_size(Vector2(turned[0]))
        for frame in 6:
            await tree.process_frame
        check.call((panel.hero_tabs.get_parent() == panel.hero_card) == turned[1] and panel.hero_tabs.get_child_count() == 2,
            "the heroes move with the screen while it is open: %s" % turned[0])
    # Only flyers can hold a square over water, and the reason stands where the player is looking.
    var sea := army.tile as Vector2i
    game.terrain[sea] = GameState.Movement.Terrain.WATER
    army.troops = {"giant_eagles": 1}
    army.troop_origins = {"giant_eagles": {"Human": 1}}
    panel._refresh()
    panel.army_stacks._choose("giant_eagles")
    panel.disband_button.pressed.emit()
    panel.confirmation.hide()
    panel._confirm_disband()
    check.call(army.troops == {"giant_eagles": 1} and panel.unit_card.is_visible_in_tree() and panel.unit_card_text.text.contains("At least one must stay: only flying troops"),
        "a refused Disband says why in the stack's own card")
    instance.free()
    tree.root.content_scale_size = canvas
    tree.root.size = window
    await tree.process_frame
