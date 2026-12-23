extends RefCounted

## Hero screen: what it shows matches the rules, and looking at an item never moves it (#556).

const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _troop_order(check)
    _level_up_figures(check)
    await _items(check, tree)

static func _troop_order(check: Callable) -> void:
    check.call(ArtAssets.ranked(["dragons", "archers", "wyverns", "spearmen", "heavy_shooters"])
        == ["spearmen", "archers", "heavy_shooters", "dragons", "wyverns"],
        "troops are listed from the lowest rank to the highest, unknown ones last")

static func _level_up_figures(check: Callable) -> void:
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
