extends RefCounted

## The Hero screen of #839: where the movement comes from, which troops hold the army back, and everything in view.
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Gains = preload("res://tests/gains_acceptance.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _milestone(check)
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    _window(tree, Vector2i(375, 667))
    await _movement(check, tree)
    await _hand_over(check, tree)
    await _full(check, tree)
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _window(tree: SceneTree, size: Vector2i) -> void:
    tree.root.size = size
    tree.root.content_scale_size = UiStyle.canvas_size(Vector2(size))

static func _settle(tree: SceneTree) -> void:
    for frame in 6:
        await tree.process_frame

static func _milestone(check: Callable) -> void:
    var hero := Heroes.create(1, "Warlord", "Aldric")
    hero.level = 4
    hero.experience = 560
    check.call(HeroPresentation.next_milestone(hero) == "140 XP to Captain · +15% leadership and +10% troop attack", "the next rank says what is missing")
    hero.experience = 700
    check.call(HeroPresentation.next_milestone(hero) == "Captain at level 5 · +15% leadership and +10% troop attack", "with the experience there, only the level is missing")
    hero.level = 20
    check.call(HeroPresentation.next_milestone(hero) == "", "after the last rank there is none")

## {troop: marked as slowest}, as drawn.
static func _marks(panel) -> Dictionary:
    var marks := {}
    for tile: StackTile in panel.army_stacks.tiles.get_children():
        if tile.pace_limit != tile.pace_label.begins_with("Slowest") or (tile.empty_slot and not tile.pace_label.is_empty()):
            marks.wrong = true
        if not tile.empty_slot:
            marks[tile.get_meta("troop")] = tile.pace_limit and tile.accessibility_description == tile.pace_label and tile.accessibility_name.ends_with(")")
    return marks

static func _army(game, troops: Dictionary) -> Dictionary:
    var army: Dictionary = game.selected_army(1)
    army.troops = troops
    army.troop_origins = GameState.TroopRoster.from_counts(troops, "Human")
    return army

static func _movement(check: Callable, tree: SceneTree) -> void:
    var instance = await Gains.campaign(tree)
    var game = instance.state
    var army := _army(game, {"cavalry": 6, "archers": 4, "spearmen": 6})
    army.tile += Vector2i(0, 3)
    var hero: Dictionary = army.heroes[0]
    hero.equipment = {}
    hero.backpack = []
    hero.movement_bonus = 1
    army.movement_spent = Vector2i(1, 3)
    instance._open_hero()
    await _settle(tree)
    var panel = instance.troop_panel
    check.call(panel.pace_solo.value.text == "12 + 1 = 13" and panel.pace_army.value.text == "8 + 1 = 9" and panel.pace_left.value.text == "6 / 9"
        and panel.pace_slowest.value.text == "Spearmen & Archers · 8" and _marks(panel) == {"spearmen": true, "archers": true, "cavalry": false},
        "a mixed army: solo 13, army 9, 6 left, and both slowest troops are marked %s" % _marks(panel))
    check.call(panel.card_health_value.text == "%d / %d HP" % [hero.hp, hero.max_hp] and panel.next_rank.is_visible_in_tree(), "health and the next rank are shown")
    panel.army_stacks._choose("archers")
    check.call(_marks(panel).archers and _marks(panel).spearmen and panel.unit_card_text.text.ends_with("Walks 8 MP · holds the army back"), "choosing a stack keeps the marks")
    panel.army_stacks._choose("cavalry")
    check.call(panel.unit_card_text.text.ends_with("Walks 16 MP · waits for slower troops"), "a faster stack says so: %s" % panel.unit_card_text.text)
    # Troops leave one kind at a time, with the screen open.
    for entry: Array in [["archers", 4, "Spearmen · 8", "8 + 1 = 9"], ["spearmen", 6, "Cavalry · 16", "16 + 1 = 17"]]:
        panel.army_stacks._choose(entry[0])
        panel._request_disband()
        panel.disband_quantity.value = entry[1]
        panel._confirm_disband()
        check.call(panel.pace_slowest.value.text == entry[2] and panel.pace_army.value.text == entry[3] and not _marks(panel).has(entry[0])
            and panel.pace_slowest.title.text == "Slowest troop", "without the %s: %s, %s" % [entry[0], panel.pace_slowest.value.text, panel.pace_army.value.text])
    check.call(_marks(panel) == {"cavalry": true}, "cavalry alone sets its own pace")
    # Boots change it at once.
    hero.backpack = [Artifacts.BOOTS]
    panel._refresh()
    panel._backpack_pressed(Artifacts.BOOTS)
    var best := Heroes.highest([hero], "movement_bonus")
    check.call(best > 1 and panel.pace_army.value.text == "16 + %d = %d" % [best, 16 + best] and panel.pace_solo.value.text == "12 + %d = %d" % [best, 12 + best],
        "worn boots count at once: %s" % panel.pace_army.value.text)
    panel._slot_pressed("boots")
    check.call(panel.pace_army.value.text == "16 + 1 = 17", "and no more when they are taken off")
    panel.army_stacks._choose("cavalry")
    panel._request_disband()
    panel.disband_quantity.value = 6
    panel._confirm_disband()
    check.call(_marks(panel).is_empty() and not panel.pace_slowest.visible and not panel.pace_army.visible and panel.pace_left.value.text.ends_with("/ 13"),
        "without troops no mark stays and the hero's own pace counts: %s" % panel.pace_left.value.text)
    # A companion.
    var lysa := Heroes.create(90, "Warden", "Lysa")
    lysa.movement_bonus = 3
    army.heroes.append(lysa)
    _army(game, {"spearmen": 5})
    panel._refresh()
    check.call(panel.pace_army.title.text == "Army, +3 from Lysa" and panel.pace_army.value.text == "8 + 3 = 11" and panel.pace_solo.value.text == "12 + 1 = 13",
        "the stronger companion is named, the shown hero keeps the own pace")
    lysa.movement_bonus = 1
    panel._refresh()
    check.call(panel.pace_army.title.text == "Army, +1 from Aldric & Lysa, counted once" and panel.pace_army.value.text == "8 + 1 = 9", "equal bonuses count once")
    check.call(not panel.pace_solo.is_visible_in_tree(), "on a short screen with two heroes the solo pace waits behind the portrait")
    panel.portrait_button.pressed.emit()
    check.call(panel.pace_solo.is_visible_in_tree() and panel.next_rank.is_visible_in_tree(), "and one tap shows it")
    check.call(panel.portrait_button.focus_mode == Control.FOCUS_ALL and Array(panel.visible_text()).has("12 + 1 = 13")
        and Array(panel.visible_text()).has("8 + 1 = 9"), "the keyboard reaches the portrait, and the shown numbers are spoken")
    army.heroes.erase(lysa)
    panel._refresh()
    check.call(panel.pace_solo.get_parent() == panel.pace_box and panel.pace_solo.get_index() == 1 and panel.next_rank.get_index() == 1, "alone again, it is back in its place")
    instance.free()

## Troops that go to the garrison and come back, and boots given to the companion, count at once.
static func _hand_over(check: Callable, tree: SceneTree) -> void:
    var instance = await Gains.campaign(tree)
    var game = instance.state
    var army := _army(game, {"cavalry": 2, "spearmen": 2})
    var id: int = game._selected_armies.get(1, 0)
    var hero: Dictionary = army.heroes[0]
    hero.equipment = {}
    hero.backpack = []
    hero.movement_bonus = 0
    instance._open_hero()
    await _settle(tree)
    var panel = instance.troop_panel
    for step: Array in [[id, army.tile, "Cavalry · 16", {"cavalry": true}], [army.tile, id, "Spearmen · 8", {"spearmen": true, "cavalry": false}]]:
        var quote: Dictionary = game.exchange_quote(1, step[0], step[1], "spearmen", 2)
        var to_army: bool = step[1] is int
        var offer: Dictionary = game.preview_garrison_transfer(1, id, army.tile, to_army, quote.batches)
        var result: Dictionary = game.transfer_garrison(1, id, army.tile, to_army, quote.batches, offer)
        panel.open(game)
        check.call(result.success and panel.pace_slowest.value.text == step[2] and _marks(panel) == step[3],
            "spearmen %s the garrison: %s %s" % ["from" if to_army else "to", panel.pace_slowest.value.text, _marks(panel)])
    var lysa := Heroes.create(90, "Warden", "Lysa")
    lysa.movement_bonus = 0
    army.heroes.append(lysa)
    hero.backpack = [Artifacts.BOOTS]
    panel._refresh()
    panel._backpack_pressed(Artifacts.BOOTS)
    var worn: String = panel.pace_army.title.text
    panel._give_artifact(Artifacts.BOOTS, "boots", 90)
    var given: String = panel.pace_army.value.text
    panel._select_hero(90)
    panel._backpack_pressed(Artifacts.BOOTS)
    check.call(worn.ends_with("from Aldric") or worn.ends_with("from %s" % hero.name), "worn boots name their hero: %s" % worn)
    check.call(given == "8 + 0 = 8" and panel.pace_army.title.text.ends_with("from Lysa") and not panel.pace_army.value.text.begins_with("8 + 0"),
        "given away they count for nobody until the companion wears them: %s, then %s %s" % [given, panel.pace_army.title.text, panel.pace_army.value.text])
    instance.free()

## Six kinds of troops, two heroes, every slot worn, a backpack with more than one page and a waiting level-up.
static func _full(check: Callable, tree: SceneTree) -> void:
    var instance = await Gains.campaign(tree)
    var army := _army(instance.state, {"spearmen": 32, "archers": 16, "cavalry": 4, "giant_eagles": 2, "heavy_shooters": 1, "dragons": 1})
    army.heroes.append(Heroes.create(90, "Ranger", "Lysa"))
    var hero: Dictionary = army.heroes[0]
    hero.equipment = {}
    hero.backpack = []
    for id: String in Artifacts.ITEMS:
        if not hero.equipment.has(Artifacts.ITEMS[id].slot):
            hero.equipment[Artifacts.ITEMS[id].slot] = id
        else:
            hero.backpack.append(id)
    hero.backpack.append_array([hero.equipment.helmet, hero.equipment.boots])  # more than one page
    hero.level_options = ["movement_bonus", "leadership", "scouting"]
    for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844), Vector2i(1024, 768)]:
        _window(tree, size)
        instance._open_hero()
        await _settle(tree)
        var panel = instance.troop_panel
        var sheet = panel.hero_sheet
        var view: Rect2 = panel.shell.content.get_global_rect()
        var outside := []
        for part: Control in [panel.level_up_button, panel.pace_army, panel.pace_left, panel.army_stacks, sheet._slots, sheet.backpack_row]:
            if not part.is_visible_in_tree() or not view.encloses(part.get_global_rect()):
                outside.append("%s %s" % [part.name, part.get_global_rect()])
        check.call(outside.is_empty() and sheet.backpack_more != null and _marks(panel).size() == 6 and _marks(panel).heavy_shooters,
            "a full army with full equipment is in view at %s: %s in %s" % [size, outside, view])
        check.call(panel.hero_xp_label.get_line_count() == 1, "the waiting level is said in one line at %s" % size)
        panel.army_stacks._choose("spearmen")
        await _settle(tree)
        check.call(view.encloses(panel.unit_card.get_global_rect()) and view.encloses(panel.disband_button.get_global_rect()),
            "the chosen stack's values and Disband come into view at %s: %s" % [size, panel.unit_card.get_global_rect()])
        var cut := []
        for rank: String in ["Field Marshal", "Trailblazer", "Pathfinder"]:
            panel.card_class.text = rank
            panel._fit_rank()
            var points: int = panel.card_class.get_theme_font_size("font_size")
            if panel.card_class.get_theme_font("font").get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > panel.card_class.size.x:
                cut.append([rank, points, panel.card_class.size.x])
        check.call(cut.is_empty(), "no rank is cut beside Level Up at %s: %s" % [size, cut])
    instance.free()
