extends RefCounted

## Captures and rewards say what was gained (#654), with values from the engine.
const Game = preload("res://scripts/core/game_state.gd")
const CaptureCard = preload("res://scripts/ui/capture_card.gd")
const Settlement = preload("res://scripts/core/settlement.gd")
const Notice = preload("res://scripts/ui/gain_notice.gd")

static func texts(root: Node) -> String:
    var found := PackedStringArray()
    for label: Label in root.find_children("*", "Label", true, false):
        found.append(label.text)
    return "\n".join(found)

static func gain(instance: Node) -> Node:
    return Notice.current(instance.map_shell)

static func press(instance: Node, text: String) -> bool:
    for button: Button in instance.reward_choices.find_children("*", "Button", true, false):
        if button.text == text:
            button.pressed.emit()
            return true
    return false

static func campaign(tree: SceneTree) -> Node:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://gains-test.save"
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    await tree.process_frame
    if instance.start_menu.visible:
        instance.start_menu.hide()
    if instance.reward_panel.visible:
        instance._close_reward()
    instance.board_and_controls.show()
    return instance

## Puts a site under the selected hero.
static func site(instance: Node, entry: Dictionary) -> void:
    var tile: Vector2i = instance.state.selected_army(instance.state.player).tile
    instance.state.locations[tile] = entry

## An undefended neutral town beside the hero, taken by the ordinary attack.
static func capture(instance: Node, buildings: Array = []) -> Dictionary:
    var state = instance.state
    var army: Dictionary = state.selected_army(state.player)
    var tile: Vector2i = army.tile + Vector2i.RIGHT
    state.locations.erase(army.tile)
    state.hamlets[tile] = Settlement.create(tile, "Human", 0, {})
    state.hamlets[tile].name = "Eastford"
    state.hamlets[tile].buildings.append_array(buildings)
    state._update_scouting(state.player)
    instance.board.selected = true
    instance.attacking_army_id = state.army_id_at(state.player, army.tile)
    instance._present_attack_result(state.attack_settlement(state.player, tile))
    return state.hamlets[tile]

static func run(check: Callable, tree: SceneTree) -> void:
    var previous_size := tree.root.size
    tree.root.size = Vector2i(390, 844)
    var instance = await campaign(tree)
    var state = instance.state
    var hero: Dictionary = state.selected_army(state.player).heroes[0]
    site(instance, {"name": "Old Chest", "chest": {"gold": 250, "experience": 150}, "hostile": false})
    var offered: Dictionary = state.chest_rewards(state.player)
    var before: int = state.factions[state.player].gold
    instance._open_chest()
    instance._claim_chest(Game.ChestReward.GOLD)
    check.call(gain(instance) != null and texts(gain(instance)).contains("+%d gold" % offered.gold)
        and texts(gain(instance)).contains("Treasury %d" % (before + offered.gold)), "gains: a chest says how much gold and the new treasury")
    site(instance, {"name": "Old Chest", "chest": {"gold": 250, "experience": 150}, "hostile": false})
    instance._open_chest()
    instance._claim_chest(Game.ChestReward.EXPERIENCE, hero.id)
    check.call(texts(gain(instance)).contains("+%d XP for %s" % [offered.experience, hero.name]), "gains: a chest names the hero who learned")
    for frame in 4:
        await tree.process_frame
    # Enough for a level: the question takes the card's place at once and repeats what was gained (#726).
    check.call(gain(instance) == null and instance.reward_panel.visible and texts(instance.reward_choices).contains("reaches Level 2")
        and texts(instance.reward_choices).contains("+%d XP for %s" % [offered.experience, hero.name]), "gains: the level-up question opens at once and says what was gained")
    check.call(press(instance, "Decide Later") and instance.board_and_controls.visible, "gains: Decide Later leads back to the map")
    instance._show_gain(null, "+250 gold", ["Treasury 650"])
    instance._show_gain(null, "+%d XP for %s" % [offered.experience, hero.name], ["%s can level up" % hero.name])
    await tree.process_frame
    await tree.process_frame
    var shell: Rect2 = instance.map_shell.get_global_rect()
    check.call(absf(gain(instance).get_global_rect().get_center().x - shell.get_center().x) < 2.0 and shell.encloses(gain(instance).get_global_rect()),
        "gains: every card stands in the middle of the map")
    var cards := 0
    for child: Node in instance.map_shell.get_children():
        cards += int(child.has_meta("gain_notice"))
    check.call(cards == 1 and gain(instance).mouse_filter == Control.MOUSE_FILTER_IGNORE
        and gain(instance).find_children("*", "Control", true, false).all(func(part: Control) -> bool: return part.mouse_filter == Control.MOUSE_FILTER_IGNORE),
        "gains: a new card replaces the old one and never takes a tap")
    check.call(Notice.holder_line([{"name": "Aldric", "equipment": {"helm": "iron_helm"}}], "iron_helm") == "Worn by Aldric"
        and Notice.holder_line([{"name": "Aldric", "backpack": ["iron_helm"]}], "iron_helm") == "In Aldric's backpack"
        and Notice.holder_line([{"name": "Aldric"}], "iron_helm") == "", "gains: an artifact card says who wears or carries it")

    var city := capture(instance)
    check.call(city.owner == state.player and instance.reward_panel.visible, "gains: a captured city opens its card")
    var card := texts(instance.reward_choices)
    var Economy = CaptureCard.Economy
    check.call(card.contains("is yours") and card.contains("+%d gold a day from Day %d" % [Economy.normal_income(city), Economy.resume_day(city, state.day)])
        and card.contains("uildings") and card.contains("No garrison"), "gains: the card tells income, its first day, buildings and the empty garrison")
    var view: Rect2 = instance.get_viewport_rect()
    check.call(instance.reward_choices.find_children("*", "Button", true, false).all(func(button: Button) -> bool:
        return view.encloses(button.get_global_rect())), "gains: the capture card fits the screen")
    check.call(press(instance, "Continue") and not instance.reward_panel.visible and instance.board_and_controls.visible
        and instance.pending_capture.is_empty(), "gains: Continue returns to the map")
    instance.pending_capture = {"tile": city.tile, "result": {}}
    instance._show_capture()
    check.call(press(instance, "Enter City") and instance.settlement_management.visible, "gains: Enter City opens the new city")
    instance._close_settlement_management() if instance.has_method("_close_settlement_management") else instance.settlement_management.hide()
    # An ambush at the gate was already fought: another army is selected, or none is left.
    var ambush: Dictionary = preload("res://tests/battle_round_acceptance.gd").example().duplicate(true)
    ambush.merge({"neutral_name": "Bandits", "trigger_tile": city.tile})
    var taken := {"captured": true, "capture_target": "Eastford", "outcome": 0, "rounds": [], "interceptions": [ambush]}
    var armies: Dictionary = state.factions[state.player].armies
    var captors: Dictionary = armies.duplicate()
    armies.clear()
    instance._present_attack_result(taken)
    check.call(instance.battle_report.visible and not instance.pending_capture.is_empty(), "gains: the ambush at the gate is shown before the city")
    instance.battle_report._skip()
    instance.battle_report.done.pressed.emit()
    check.call(instance.reward_panel.visible and texts(instance.reward_choices).contains("Eastford is yours")
        and not texts(instance.reward_choices).contains("can level up"), "gains: a fallen captor's city is announced without its hero's level-up")
    instance._leave_capture()
    taken.interceptions = []
    instance._present_attack_result(taken)
    check.call(not instance.reward_panel.visible and instance.pending_capture.is_empty(), "gains: a lost army never breaks the battle flow")
    armies.merge(captors)
    instance.reward_panel.hide()
    instance.board_and_controls.show()
    instance._show_gain(null, "+250 gold", ["Treasury 650"])
    var shown := gain(instance) != null
    instance._forget_gains()
    check.call(shown and gain(instance) == null and instance.pending_capture.is_empty(), "gains: a hand-over takes the last player's card away")
    instance.pending_capture = {"tile": city.tile, "result": {}}
    city.owner = 2
    check.call(not instance._show_capture(), "gains: a city that is not the player's is never celebrated")
    instance.queue_free()
    await tree.process_frame
    tree.root.size = previous_size
