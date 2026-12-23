extends RefCounted

## Hero screen: what it shows matches the rules, and looking at an item never moves it (#556).

const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _troop_order(check)
    _level_up_figures(check)
    await _items(check, tree)
    await _tapped_stack(check, tree)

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
    var leadership: Dictionary = HeroPresentation.improvement(hero, "leadership")
    hero.leadership += Heroes.IMPROVEMENTS.leadership.amount
    check.call(leadership.after == str(HeroPresentation.capacity(hero)), "the promised leadership is what the hero then has")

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
    check.call(orders.is_empty() and sheet.item_name.text == sword.name and sheet.item_effect.text.contains(sword.description)
        and sheet.item_action.visible, "tapping a backpack item explains it and moves nothing")
    sheet.item_action.pressed.emit()
    hero.backpack = []
    hero.equipment = {sword.slot: Artifacts.SWORD}
    sheet.show_hero(hero, 20)
    sheet.item_action.pressed.emit()
    check.call(orders == ["wear " + Artifacts.SWORD, "take off " + str(sword.slot)],
        "Wear and Take Off act on the item being read, which stays chosen after it is worn")
    sheet.show_hero(hero, 54, 130)
    check.call(own_limit == "20 / %d" % HeroPresentation.capacity(hero) and sheet.tiles.leadership.value.text == "54 / 130",
        "leadership counts against the hero's limit alone, or the whole army's when heroes share it")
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
    instance.troop_button.pressed.emit()
    await tree.process_frame
    var panel = instance.troop_panel
    panel.settlement_slots.select_stack("spearmen", true)
    await tree.process_frame
    panel.disband_button.pressed.emit()
    check.call(panel.settlement_slots.visible and panel.pending_disband.get("troop", "") == "spearmen"
        and panel.unit_card.visible and panel.unit_card_text.text.contains(" MP"),
        "Disband in a city means the tapped stack, whose card gives its pace")
    panel.confirmation.hide()
    panel.pending_disband.clear()
    var game = instance.state
    var army: Dictionary = game.selected_army(game.player)
    game.managed_settlement(game.player).garrison = {"spearmen": 10}
    panel._refresh()
    panel.settlement_slots.select_stack("spearmen", false)
    await tree.process_frame
    check.call(panel.disband_button.disabled and panel.to_ally.disabled and army.troops.spearmen == 8,
        "a tapped garrison stack never offers to disband or send the army's troops")
    var slots = panel.settlement_slots
    check.call(not panel.to_army.disabled and panel.to_garrison.disabled and slots.garrison_destination.text == "Garrison"
        and slots.army_destination.text == "Move to the army", "a garrison stack can only go to the army")
    panel.settlement_slots.select_stack("spearmen", true)
    check.call(not panel.disband_button.disabled, "the army's own stack can be disbanded")
    check.call(panel.to_army.disabled and not panel.to_garrison.disabled and slots.army_destination.text == "Visiting army"
        and slots.garrison_destination.text == "Move to the garrison", "an army stack can only go to the garrison")
    # The longest names keep every word: each line fits its tile.
    game.managed_settlement(game.player).garrison = {"spearmen": 1, "archers": 1, "giant_eagles": 1, "heavy_shooters": 1}
    game.managed_settlement(game.player).garrison_origins = {"spearmen": {"Human": 1}, "archers": {"Orc": 1}, "giant_eagles": {"Human": 1}, "heavy_shooters": {"Human": 1}}
    var window: Vector2i = tree.root.size
    tree.root.size = Vector2i(375, 667)
    panel._refresh()
    for frame in 5:
        await tree.process_frame
    var cut: Array[String] = []
    for tile in slots.garrison_slots.get_children():
        var lines: int = tile.caption_lines
        for word: String in tile.caption.split(" ", false):
            if tile.get_theme_default_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, tile.caption_size).x > tile.size.x:
                cut.append(word)
        if tile.caption.split(" ", false).size() > lines or tile.size.y - tile.size.x < lines * tile.get_theme_default_font().get_height(tile.caption_size) - 2.0:
            cut.append("%s: %s" % [tile.caption, tile.size])
    check.call(cut.is_empty(), "long troop names are shown whole %s" % [cut])
    tree.root.size = window
    panel.settlement_slots.clear_selection()
    check.call(panel.disband_button.disabled, "nothing tapped, nothing to disband")
    instance.free()
    await tree.process_frame
