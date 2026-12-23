extends RefCounted

## Army Power on screen (#651): every number is the engine's own, and an opponent's shows only what scouting discloses.
const Game = preload("res://scripts/core/game_state.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const CityUi = preload("res://scripts/ui/city_ui.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    check.call(ArmyPowerSheet.known_text({}) == "" and ArmyPowerSheet.known_text({"low": 5, "high": 5, "exact": true}) == "5"
        and ArmyPowerSheet.known_text({"low": 5, "high": 9, "exact": false}) == "5–9", "known power is a number, a range or nothing")
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    tree.root.size = Vector2i(390, 844)
    tree.root.content_scale_size = UiStyle.canvas_size(Vector2(390, 844))
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-power-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    await tree.process_frame
    if instance.start_menu.visible or instance.reward_panel.visible:
        instance._hide_start_menu()
        instance._close_reward()
    var game = instance.state
    var army: Dictionary = game.selected_army(game.player)
    var army_id: int = game._selected_armies[game.player]
    var alone: int = game.army_power(game.player, army_id).total
    army.heroes.append(Heroes.create(game._next_hero_id, "Warden", "Mira"))
    game._next_hero_id += 1
    army.combined_number = 1
    army.heroes[0].equipment = {"weapon": Artifacts.SWORD}
    await _hero_screen(check, tree, instance, game, army_id, alone)
    _ribbon(check, instance, game, army, army_id)
    await _opponents(check, tree, instance, game, army, army_id)
    instance.free()
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _hero_screen(check: Callable, tree: SceneTree, instance: Node, game, army_id: int, alone: int) -> void:
    instance._open_troops()
    for frame in 4:
        await tree.process_frame
    var panel = instance.troop_panel
    var power: Dictionary = game.army_power(game.player, army_id)
    var button: Button = panel.army_stacks.power_button
    check.call(power.total > alone and button.is_visible_in_tree() and button.text == "Power %d" % power.total,
        "the hero screen shows the engine's power of the whole merged army")
    check.call(button.size.y + 0.5 >= UiStyle.touch_px(button), "the number is a full touch target")
    var before: Dictionary = game.snapshot()
    button.pressed.emit()
    for frame in 3:
        await tree.process_frame
    var sheet: ArmyPowerSheet = panel.power_sheet
    var said := "\n".join(sheet.visible_text())
    # Each row on its own, so that swapped rows are found too.
    var rows: Array = sheet.visible_text()
    var missing: Array[String] = []
    for troop: String in power.by_troop:
        var part: Dictionary = power.by_troop[troop]
        var title_text := "%d %s" % [part.count, CityUi.counted(SettlementSummary.troop_name(troop, ""), part.count)]
        if not rows.has("%s · %d · %d" % [title_text, roundi(part.attack), roundi(part.durability)]):
            missing.append(title_text)
    for index in power.heroes.size():
        var part: Dictionary = power.heroes[index]
        var hero: Dictionary = game.selected_army(game.player).heroes.filter(func(h: Dictionary) -> bool: return h.id == part.hero_id).front()
        if not rows.has("%s · %d · %d" % [hero.name, roundi(part.attack), roundi(part.durability)]):
            missing.append(hero.name)
    check.call(sheet.visible and sheet.title == "Army Power %d" % power.total and missing.is_empty()
        and said.contains("Together · %d · %d" % [roundi(power.attack), roundi(power.durability)]),
        "the breakdown lists every troop and hero with the engine's values %s" % [missing])
    var lead: Dictionary = game.selected_army(game.player).heroes[0]
    var from_class := roundi(power.attack_detail.commander.class_bonus * 100.0)
    var from_items := roundi(power.attack_detail.commander.artifact_bonus * 100.0)
    check.call(from_items > 0 and rows.has("Troop attack +%d%%: %s, class +%d%%, artifacts +%d%%" % [
        roundi(power.attack_detail.troop_bonus * 100.0), lead.name, from_class, from_items]),
        "the breakdown names the hero, the ability and the artifacts behind a bonus")
    check.call(Rect2(Vector2.ZERO, tree.root.get_visible_rect().size).encloses(Rect2(sheet.position, sheet.size)),
        "the breakdown fits on the screen")
    check.call(panel.open_question() == sheet and panel.question_buttons() == [sheet.get_ok_button()]
        and "\n".join(panel.question_text()) == said, "assistive tools read the breakdown and reach only its Close button")
    check.call(game.snapshot() == before, "looking at the power changes nothing")
    sheet.hide()
    # The same words for the Disband question, with the number that is chosen now.
    var army: Dictionary = game.selected_army(game.player)
    var troop: String = army.troops.keys().front()
    army.troops[troop] = maxi(3, army.troops[troop])
    army.troop_origins = {}
    panel._refresh()
    panel.army_stacks._choose(troop)
    panel.disband_button.pressed.emit()
    panel.disband_quantity.value = 2
    check.call("\n".join(panel.question_text()).contains("Disband 2 of"), "assistive tools read the Disband question with its number")
    panel.confirmation.hide()
    instance._close_troops()

static func _ribbon(check: Callable, instance: Node, game, army: Dictionary, army_id: int) -> void:
    instance.board.selected = true
    instance._refresh()
    var label: Node = instance.troop_strip_items.find_child("SelectedArmyPower", true, false)
    check.call(label != null and label.text == "Power %d" % game.army_power(game.player, army_id).total,
        "the ribbon shows the same power")
    var own_name: String = army.heroes[0].name
    army.heroes[0].name = "Bartholomew the Unyielding of Ravenhold"
    instance._refresh()
    check.call(instance.troop_strip_items.find_child("SelectedArmyPower", true, false) == null,
        "a long name keeps its room and the ribbon leaves the power out")
    army.heroes[0].name = own_name

static func _opponents(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, army_id: int) -> void:
    var home: Vector2i = army.tile
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            var cell := home + Vector2i(dx, dy)
            if game.terrain.has(cell):
                game.terrain[cell] = Game.Movement.Terrain.GRASSLAND
                game.locations.erase(cell)
    var guard := home + Vector2i(2, 0)
    game.locations[guard] = {"name": "East Guard", "guarded": true, "guardians": {"dragons": 40}, "neutral_encounter": true}
    game._update_scouting(game.player)
    instance.board.selected = true
    instance._refresh()
    var known: Dictionary = game.known_army_power(game.player, guard)
    var text := ArmyPowerSheet.known_text(known)
    instance._on_tile_pressed(guard)
    check.call(not known.is_empty() and instance.move_hint.text.contains("(Power %s)" % text), "the first tap names the known power of the guards")
    instance._on_tile_pressed(guard)
    await tree.process_frame
    var question = instance.attack_confirmation
    var own: int = game.army_power(game.player, army_id).total
    check.call(question.visible and question.visible_text().contains("Power %s" % text)
        and question.visible_text().contains("Power %d" % own), "the attack question shows both powers")
    question.cancel_button.pressed.emit()
    # The same guards under a hero: scouting never reveals its equipment, so the number goes, also from the open screens.
    instance._clear_selection()
    instance.board.selected = true
    var rival: int = game.factions.keys().filter(func(id: int) -> bool: return id != game.player).front()
    var led: Dictionary = game.factions[rival].armies.values().front()
    var beside := home + Vector2i(0, 2)
    led.tile = beside
    led.troops = {"dragons": 40}
    led.troop_origins = {"dragons": {"Human": 40}}
    game._update_scouting(game.player)
    instance._refresh()
    check.call(not led.heroes.is_empty() and game.known_army_power(game.player, beside).is_empty()
        and game.tile_visibility(game.player, beside) == Game.Visibility.VISIBLE, "a visible army with a hero has no known power")
    instance._on_tile_pressed(beside)
    check.call(instance.combat_preview_tile == beside and not instance.move_hint.text.contains("Power"),
        "the first tap leaves an unknown power out: %s" % instance.move_hint.text)
    instance._on_tile_pressed(beside)
    await tree.process_frame
    check.call(question.visible and question.visible_text().count("Power ") == 1 and question.visible_text().contains("Power %d" % own),
        "after a known opponent, an unknown one shows only the player's own power")
    question.cancel_button.pressed.emit()
    # Beside the opponent's city, through the map's own question.
    led.tile = home + Vector2i(0, 3)
    var gate: Vector2i = game.factions[rival].capital.tile
    game.factions[rival].capital.garrison = {"dragons": 30}
    game.factions[rival].capital.garrison_origins = {"dragons": {"Human": 30}}
    army.tile = gate + Vector2i(0, 1)
    game.terrain[army.tile] = Game.Movement.Terrain.GRASSLAND
    game._update_scouting(game.player)
    instance._clear_selection()
    instance.board.selected = true
    instance.encounter_step = instance.TerrainBoard.NO_FOCUS
    instance.attack_tile = gate
    instance._open_attack_confirmation()
    check.call(question.visible and not game.known_army_power(game.player, gate).is_empty()
        and question.visible_text().contains("does not include any walls"), "a city's power names the walls it leaves out")
    question.cancel_button.pressed.emit()
    army.tile = home
    game._update_scouting(game.player)
    # A neutral offer: the number while approaching, none beside the exact troops of the quote.
    var offer = instance.neutral_confirmation
    game.locations[guard].join_offer = "paid"
    game.locations[guard].guardians = {"spearmen": 6}
    game._update_scouting(game.player)
    instance._refresh()
    instance._open_neutral_preview(game.inspect_neutral_offer(game.player, guard))
    check.call(offer.visible and offer.details.text.contains("Army Power %s" % ArmyPowerSheet.known_text(game.known_army_power(game.player, guard))),
        "a neutral offer names the known power")
    offer.open_quote({"joining": {"spearmen": 7}, "price": 50, "restriction": ""}, false)
    check.call(offer.visible and not offer.details.text.contains("Power"), "the exact quote needs no estimate")
    offer.hide()
