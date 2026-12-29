extends RefCounted

## The exchange screen (#660) on real input: drag by finger and mouse, tap and tap, Divide, refusals and arrival.
const Game = preload("res://scripts/core/game_state.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Movement = preload("res://scripts/core/movement.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Items = preload("res://tests/hero_items_acceptance.gd")

static func _settle(tree: SceneTree, frames := 5) -> void:
    for frame in frames:
        await tree.process_frame

static func _army(game, class_title: String, hero_name: String, tile: Vector2i, troops: Dictionary) -> int:
    var army: Dictionary = game.selected_army(game.player).duplicate(true)
    army.heroes.assign([Heroes.create(game._next_hero_id, class_title, hero_name)])
    game._next_hero_id += 1
    army.tile = tile
    army.movement_spent = Vector2i(0, 1)
    _fill(army, troops)
    var id: int = game.factions[game.player].armies.keys().max() + 1
    game.factions[game.player].armies[id] = army
    return id

static func _fill(army: Dictionary, troops: Dictionary) -> void:
    army.troops = troops.duplicate()
    army.troop_origins = {}
    for troop: String in troops:
        army.troop_origins[troop] = {"Human": troops[troop]}

static func _source(half, key: String, value: Variant) -> Control:
    for source: Dictionary in half.sources:
        if source.item.get(key) == value:
            return source.control
    return null

static func _mouse(tree: SceneTree, from: Control, to: Control) -> void:
    var start: Vector2 = from.get_global_rect().get_center()
    var end: Vector2 = to.get_global_rect().get_center()
    var transform := tree.root.get_final_transform()
    for pressed: bool in [true, false]:
        var button := InputEventMouseButton.new()
        button.button_index = MOUSE_BUTTON_LEFT
        button.pressed = pressed
        button.position = transform * (start if pressed else end)
        Input.parse_input_event(button)
        Input.flush_buffered_events()
        if pressed:
            for step in 5:
                var motion := InputEventMouseMotion.new()
                motion.position = transform * start.lerp(end, (step + 1) / 5.0)
                motion.button_mask = MOUSE_BUTTON_MASK_LEFT
                Input.parse_input_event(motion)
                Input.flush_buffered_events()
                await tree.process_frame
    await _settle(tree)

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    _size(tree, Vector2i(390, 844))
    var instance = await _campaign(tree)
    var game = instance.state
    var army: Dictionary = game.selected_army(game.player)
    var home: Vector2i = game.factions[game.player].capital.tile + Vector2i(3, 0)
    for x in range(-1, 3):
        for y in range(-1, 2):
            game.terrain[home + Vector2i(x, y)] = Movement.Terrain.GRASSLAND
            game.locations.erase(home + Vector2i(x, y))
    army.tile = home
    army.movement_spent = Vector2i(0, 1)
    _fill(army, {"spearmen": 8, "archers": 4})
    army.heroes[0].equipment = {"boots": "marching_boots"}
    army.heroes[0].backpack.assign([Artifacts.IRON_HELM, "guard_shield"])
    var id: int = game.army_id_at(game.player, home)
    var other_id := _army(game, "Warden", "Mira", home + Vector2i.RIGHT, {"spearmen": 2})
    var other: Dictionary = game.factions[game.player].armies[other_id]
    other.heroes[0].equipment = {}
    other.heroes[0].backpack.clear()
    game._update_scouting(game.player)
    instance._clear_selection()
    instance.board.selected = true
    instance._refresh()
    await _settle(tree)
    await _open(check, tree, instance, game, id, other_id)
    await _drag(check, tree, instance, game, army, other)
    await _limits(check, tree, instance, game, army, other)
    await _artifacts(check, tree, instance, game, army, other)
    await _sizes(check, tree, instance, game, army, id, other_id)
    await _arrival(check, tree, instance, game, army, id, other_id)
    await _blocked_way(check, tree, instance, game, army, other, id, other_id)
    await _battles(check, tree, instance, game, army, other, id, home)
    instance.free()
    await _city(check, tree)
    await _regroup(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _size(tree: SceneTree, size: Vector2i) -> void:
    tree.root.size = size
    tree.root.content_scale_size = UiStyle.canvas_size(Vector2(size))

static func _open(check: Callable, tree: SceneTree, instance: Node, game, id: int, other_id: int) -> void:
    var before: Dictionary = game.snapshot()
    check.call(instance.meet_here_button.is_visible_in_tree() and not instance.merge_here_button.visible,
        "a hero on the next square can be met, but not merged with")
    await Items._tap(tree, instance.meet_here_button)
    var panel = instance.exchange_panel
    check.call(panel.visible and not instance.board.is_visible_in_tree() and panel.halves[0].side == id
        and panel.halves[1].side == other_id and game.snapshot() == before, "Meet Hero opens both armies and spends nothing")
    check.call(panel.shell.heading.visible and not panel.partners.visible, "two armies need no choice of a partner")
    check.call(panel.find_children("*", "OptionButton", true, false).is_empty() and panel.find_children("*", "SpinBox", true, false).is_empty(),
        "no list of heroes, squares or quantities")
    instance._sync_web_semantics()
    check.call("\n".join(panel.visible_text()).contains("Leadership %d / %d" % [Movement.leadership_used(game.factions[game.player].armies[id].troops),
        game.leadership(game.factions[game.player].armies[id])]), "the leadership shown is the engine's")

static func _drag(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary) -> void:
    var panel = instance.exchange_panel
    # hold 0: the finger moves at once.
    await Items._drag(tree, _source(panel.halves[0], "troop", "archers"), panel.halves[1].troops, 0.0)
    check.call(not army.troops.has("archers") and other.troops.get("archers") == 4 and panel.message.text == "4 Archers went to Mira.",
        "a finger drags a whole stack across without resting first: %s" % panel.message.text)
    await _mouse(tree, _source(panel.halves[1], "troop", "archers"), panel.halves[0].slots)
    check.call(army.troops.get("archers") == 4 and not other.troops.has("archers"), "a mouse drags it back, dropped anywhere on the other half")
    await Items._drag(tree, _source(panel.halves[0], "troop", "archers"), panel.done_button, 0.0)
    check.call(army.troops.get("archers") == 4 and panel.visible, "letting go outside both armies moves nothing and presses nothing")
    check.call(panel.chosen.is_empty() and not panel.halves[1].zones[["troops", null]].get_node("mark").visible, "and nothing stays chosen")
    await Items._tap(tree, _source(panel.halves[0], "troop", "archers"))
    check.call(army.troops.get("archers") == 4 and panel.halves[1].zones[["troops", null]].get_node("mark").visible
        and not panel.halves[0].zones[["troops", null]].get_node("mark").visible, "a tap only chooses, and marks the other army's places")
    await Items._tap(tree, panel.halves[1].troops.get_child(5))
    check.call(other.troops.get("archers") == 4, "a second tap on a marked place moves the stack")
    # Resting on a picture lifts it, but without a move it is still a tap; so is the second one on a picture in a marked place.
    await Items._tap(tree, _source(panel.halves[1], "troop", "archers"), 0.4)
    check.call(panel.chosen.get("troop") == "archers" and other.troops.get("archers") == 4, "a slow tap chooses")
    await Items._tap(tree, panel.halves[0].troops.get_child(0), 0.4)
    check.call(army.troops.get("archers") == 4 and not other.troops.has("archers"), "a slow tap on a stack in a marked place moves the chosen one")
    # Divide: once, and only the number chosen.
    await Items._tap(tree, panel.divide_button)
    await Items._drag(tree, _source(panel.halves[0], "troop", "spearmen"), panel.halves[1].troops, 0.0)
    check.call(panel.open_question() != null and panel.division_quantity.value == 4 and army.troops.spearmen == 8,
        "Divide asks how many first, starting at half")
    check.call(panel.question_buttons().all(func(button: Button) -> bool: return button.size.y + 0.5 >= UiStyle.touch_px(panel)),
        "every answer is a full touch target")
    panel.division_quantity.value = 3
    panel.division.get_ok_button().pressed.emit()
    panel.division.hide()
    await _settle(tree)
    check.call(army.troops.spearmen == 5 and other.troops.spearmen == 5 and not panel.divide_button.button_pressed, "exactly the chosen number moves, and Divide is used up")
    await Items._tap(tree, panel.divide_button)
    await Items._drag(tree, _source(panel.halves[0], "troop", "spearmen"), panel.halves[1].troops, 0.0)
    panel.division.get_cancel_button().pressed.emit()
    await _settle(tree)
    check.call(army.troops.spearmen == 5 and not panel.division.visible and not panel.divide_button.button_pressed, "Cancel moves nothing")
    await Items._tap(tree, panel.divide_button)
    await Items._drag(tree, _source(panel.halves[0], "troop", "spearmen"), panel.halves[1].troops, 0.0)
    panel.division.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    await _settle(tree)
    check.call(army.troops.spearmen == 5 and not panel.division.visible and not panel.divide_button.button_pressed and panel.chosen.is_empty(),
        "closing the question with its cross does the same")
    var origins: Dictionary = {"spearmen": {"Human": 2, "Neutral": 3}}
    army.troop_origins = origins.duplicate(true)
    army.troops = {"spearmen": 5}
    other.troops = {"archers": 1}
    other.troop_origins = {"archers": {"Human": 1}}
    panel.refresh()
    await _settle(tree)
    await Items._drag(tree, _source(panel.halves[0], "troop", "spearmen"), panel.halves[1].troops, 0.0)
    check.call(game.army_origins(other).get("spearmen") == origins.spearmen, "troops keep their origin")

static func _limits(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary) -> void:
    var panel = instance.exchange_panel
    _fill(other, {"spearmen": 1})
    var room: int = game.leadership(other) - Movement.leadership_used(other.troops)
    var each: int = Movement.leadership_used({"spearmen": 1})
    @warning_ignore("integer_division")
    var fits: int = room / each
    _fill(army, {"spearmen": fits + 3})
    panel.refresh()
    await _settle(tree)
    var limit: Dictionary = game.exchange_limit(game.player, panel.halves[0].side, panel.halves[1].side, "spearmen")
    await Items._drag(tree, _source(panel.halves[0], "troop", "spearmen"), panel.halves[1].troops, 0.0)
    check.call(limit.max == fits and other.troops.spearmen == fits + 1 and army.troops.spearmen == 3
        and panel.message.text.contains("3 stayed: Mira needs %d more leadership" % limit.short_all),
        "as many as fit move, and the line says why the rest stayed: %s" % panel.message.text)
    var before: Dictionary = game.snapshot()
    await Items._drag(tree, _source(panel.halves[0], "troop", "spearmen"), panel.halves[1].troops, 0.0)
    check.call(game.snapshot() == before and panel.message.text.contains("Spearmen stay"), "a full army takes none and says why: %s" % panel.message.text)
    # Tired troops lower the movement of the army that takes them; it shows while they are held.
    _fill(army, {"spearmen": 4})
    _fill(other, {"giant_eagles": 1})
    army.movement_spent = Vector2i(1, 2)
    panel.refresh()
    await _settle(tree)
    var quote: Dictionary = game.exchange_quote(game.player, panel.halves[0].side, panel.halves[1].side, "spearmen", 4)
    await Items._tap(tree, _source(panel.halves[0], "troop", "spearmen"))
    check.call(quote.movement_left < quote.movement_now and panel.halves[1].movement.text.contains("then"),
        "while troops are chosen, the receiving side shows the movement it would lose: %s" % panel.halves[1].movement.text)
    await Items._tap(tree, _source(panel.halves[0], "troop", "spearmen"))
    check.call(not panel.halves[1].movement.text.contains("then"), "letting go shows the present movement again")
    army.movement_spent = Vector2i(0, 1)

static func _artifacts(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary) -> void:
    var panel = instance.exchange_panel
    var aldric: Dictionary = army.heroes[0]
    var mira: Dictionary = other.heroes[0]
    _fill(army, {"spearmen": 4})
    _fill(other, {"spearmen": 2})
    mira.equipment = {"helmet": "iron_helm"}
    aldric.backpack.assign([Artifacts.HELM, "guard_shield"])
    panel.refresh()
    await _settle(tree)
    await Items._drag(tree, _source(panel.halves[0], "id", Artifacts.HELM), panel.halves[1].zones[["slot", "helmet"]], 0.0)
    check.call(mira.equipment.get("helmet") == Artifacts.HELM and mira.backpack == ["iron_helm"] and not aldric.backpack.has(Artifacts.HELM),
        "an artifact dropped on its slot is worn and the old one goes to that hero's backpack")
    await Items._drag(tree, _source(panel.halves[0], "id", "guard_shield"), panel.halves[1].zones[["slot", "weapon"]], 0.0)
    check.call(aldric.backpack == ["guard_shield"], "a slot of another kind takes nothing")
    await Items._drag(tree, _source(panel.halves[0], "id", "guard_shield"), panel.halves[1].backpack, 0.0)
    check.call(mira.backpack == ["iron_helm", "guard_shield"] and aldric.backpack.is_empty(), "on the backpack it is packed")
    await _mouse(tree, _source(panel.halves[1], "id", "guard_shield"), panel.halves[0].heroes_row.get_child(0))
    check.call(aldric.backpack == ["guard_shield"], "on a portrait it goes into that hero's backpack")
    await Items._tap(tree, _source(panel.halves[0], "id", "marching_boots"))
    check.call(panel.message.text.contains("Marching Boots") and panel.halves[1].zones[["slot", "boots"]].get_node("mark").visible
        and not panel.halves[1].zones[["slot", "weapon"]].get_node("mark").visible, "a chosen artifact names its effect and marks its places")
    await Items._tap(tree, panel.halves[1].zones[["slot", "boots"]])
    check.call(mira.equipment.get("boots") == "marching_boots" and not aldric.equipment.has("boots"), "tapping the marked slot moves it")
    # The Helm's leadership is needed by the troops: nothing may move.
    var spare: int = game.leadership(other) - Movement.leadership_used({})
    @warning_ignore("integer_division")
    _fill(other, {"spearmen": spare / Movement.leadership_used({"spearmen": 1})})
    panel.refresh()
    await _settle(tree)
    var before: Dictionary = game.snapshot()
    await Items._drag(tree, _source(panel.halves[1], "id", Artifacts.HELM), panel.halves[0].backpack, 0.0)
    check.call(game.snapshot() == before and panel.message.text.contains("must stay") and panel.message.text.contains("Free "),
        "a refused artifact stays and the line says what to do: %s" % panel.message.text)

static func _sizes(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, id: int, other_id: int) -> void:
    var panel = instance.exchange_panel
    var extra := _army(game, "Ranger", "Rowan", army.tile, {"archers": 2})
    for hero_name: String in ["Tamsin", "Corwin"]:
        army.heroes.append(Heroes.create(game._next_hero_id, "Ranger", hero_name))
        game._next_hero_id += 1
    army.combined_number = 1
    army.heroes[1].backpack.assign(["guard_shield", "steel_blade", "marching_boots", "guard_shield", "steel_blade", "marching_boots", "guard_shield", "steel_blade"])
    for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(844, 390)]:
        _size(tree, size)
        await _settle(tree)
        panel.finished.emit()
        instance._open_exchange(id, other_id)
        await _settle(tree, 8)
        var view: Rect2 = instance.get_viewport_rect()
        var bar: VScrollBar = panel.shell.content.get_v_scroll_bar()
        check.call(view.encloses(panel.done_button.get_global_rect()) and view.encloses(panel.message.get_global_rect()) and bar.max_value <= bar.page + 0.5, "everything fits without scrolling at %s" % size)
        var small := []
        for half: Control in panel.halves:
            for button: Button in half.find_children("*", "Button", true, false):
                if minf(button.size.x, button.size.y) + 0.5 < UiStyle.touch_px(panel):
                    small.append([button.accessibility_name, button.size])
        check.call(small.is_empty(), "every picture is at least 44 pt at %s: %s" % [size, small])
        var beside: bool = panel.halves[1].global_position.x > panel.halves[0].global_position.x
        check.call(beside == (size.x > size.y), "the halves stand side by side only on a wide screen (%s)" % size)
    _size(tree, Vector2i(390, 844))
    await _settle(tree)
    check.call(panel.partners.visible and not panel.shell.heading.visible and panel._partner_row.get_child_count() == 2,
        "a third army stands as a portrait in the title row")
    for portrait: Button in panel._partner_row.get_children():
        if portrait.accessibility_name == "Exchange with Rowan":
            await Items._tap(tree, portrait)
            break
    check.call(panel.halves[1].side == extra, "tapping its portrait brings it into the second half")
    await Items._tap(tree, panel.halves[0].heroes_row.get_child(1))
    var seen := {}
    for page in 2:
        for source: Dictionary in panel.halves[0].sources:
            if source.item.get("place") == "backpack":
                seen[source.item.id] = seen.get(source.item.id, 0) + 1
        await Items._tap(tree, panel.halves[0].backpack.get_child(panel.halves[0].backpack.get_child_count() - 1))
    check.call(panel.halves[0].heading.text == "Tamsin" and seen.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0) == 8,
        "a tapped portrait shows that hero, and the pages hold every artifact once: %s" % seen)
    game.factions[game.player].armies.erase(extra)
    army.heroes.resize(1)
    army.combined_number = 0
    instance.exchange_panel.finished.emit()

static func _arrival(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, id: int, other_id: int) -> void:
    var panel = instance.exchange_panel
    var target: Vector2i = game.factions[game.player].armies[other_id].tile
    _fill(army, {"spearmen": 4})
    army.movement_spent = Vector2i(0, 1)
    game.select_army(game.player, id)
    instance._clear_selection()
    instance.board.selected = true
    instance._refresh()
    # A question that is open on arrival is answered first.
    var question := ConfirmationDialog.new()
    instance.add_child(question)
    question.popup_centered()
    instance._on_tile_pressed(target)
    check.call(not panel.visible and army.tile != target, "the first tap shows the way")
    instance._on_tile_pressed(target)
    await _settle(tree)
    check.call(army.tile == target and not panel.visible, "an open question comes before the exchange")
    question.hide()
    question.queue_free()
    await _settle(tree)
    check.call(panel.visible and panel.halves[1].side == other_id, "then the exchange opens")
    panel.done_button.pressed.emit()
    await _settle(tree)
    check.call(not panel.visible and instance.board_and_controls.visible, "and does not open again after Done")
    # Stopping on the way opens nothing.
    army.tile = target + Vector2i(-2, 0)
    army.movement_spent = Vector2i(Movement.army_allowance(army) - 4, Movement.army_allowance(army))
    instance._refresh()
    instance._on_tile_pressed(target)
    instance._on_tile_pressed(target)
    await _settle(tree)
    check.call(army.tile != target and not panel.visible, "a hero who stops on the way opens nothing")

## All flyers gave themselves to the hero over the water: the emptied army cannot step there any more, and the screen stays.
static func _blocked_way(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary, id: int, other_id: int) -> void:
    var panel = instance.exchange_panel
    army.tile = other.tile + Vector2i.LEFT
    game.terrain[other.tile] = Movement.Terrain.WATER
    army.heroes[0].backpack.assign(["guard_shield"])
    _fill(army, {"giant_eagles": 1})
    _fill(other, {"giant_eagles": 1})
    instance._open_exchange(id, other_id)
    await _settle(tree)
    await Items._drag(tree, _source(panel.halves[0], "troop", "giant_eagles"), panel.halves[1].troops, 0.0)
    check.call(other.troops.get("giant_eagles") == 2 and panel.visible, "the exchange stays open when the last flyer has left")
    await Items._drag(tree, _source(panel.halves[0], "id", "guard_shield"), panel.halves[1].backpack, 0.0)
    check.call(army.heroes[0].backpack == ["guard_shield"] and panel.message.text == "The way between the two heroes is blocked.",
        "a refused artifact names the blocked way: %s" % panel.message.text)
    panel.done_button.pressed.emit()
    game.terrain[other.tile] = Movement.Terrain.GRASSLAND

static func _ready_hero(instance: Node, game, army: Dictionary, id: int, tile: Vector2i) -> void:
    army.tile = tile
    army.movement_spent = Vector2i(0, 1)
    _fill(army, {"spearmen": 30})
    game._update_scouting(game.player)
    game.select_army(game.player, id)
    instance.preview_destination = Vector2i(-1, -1)
    instance._clear_selection()
    instance.board.selected = true
    instance._refresh()

static func _guard(game, tile: Vector2i, troops: Dictionary) -> void:
    game.locations[tile] = {"name": "Guard", "guarded": true, "guardians": troops, "neutral_encounter": true}

static func _battles(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary, id: int, home: Vector2i) -> void:
    var panel = instance.exchange_panel
    var question = instance.attack_confirmation
    # Walking into a defeat stops one square short: on an own hero's square the battle question still comes, not the exchange.
    var zone := home + Vector2i.RIGHT
    _fill(other, {"spearmen": 1})
    other.tile = home + Vector2i(-1, 1)
    _guard(game, home + Vector2i(2, 0), {"dragons": 60})
    _ready_hero(instance, game, army, id, home + Vector2i.LEFT)
    instance._on_tile_pressed(zone)
    var path: Array = instance.board.preview.get("path", [])
    check.call(path.size() == 2, "the way into the zone has a square before it")
    other.tile = path[0]
    instance._on_tile_pressed(zone)
    await _settle(tree)
    check.call(army.tile == other.tile and question.visible and not panel.visible, "a stop before a battle asks about the battle and opens no exchange")
    question.cancel_button.pressed.emit()
    await _settle(tree)
    check.call(not panel.visible, "declining the battle opens nothing either")
    # A confirmed battle on the way to a hero: the exchange follows the reports.
    game.locations.erase(home + Vector2i(2, 0))
    _guard(game, home + Vector2i(2, -1), {"spearmen": 1})
    _guard(game, home + Vector2i(2, 1), {"spearmen": 1})
    other.tile = zone
    _ready_hero(instance, game, army, id, home)
    var battles: int = game.battle_count
    instance._step_direction(Vector2i.RIGHT)
    check.call(question.visible, "two guards ask first")
    question.confirm_button.pressed.emit()
    question.confirm_button.pressed.emit()
    await _settle(tree)
    check.call(game.battle_count == battles + 2 and army.tile == zone and not panel.visible, "the battle report comes before the exchange")
    for report in 4:
        if instance.battle_report.visible:
            instance.battle_report.done.pressed.emit()
        if instance.reward_panel.visible:
            instance._close_reward()
        await _settle(tree)
    check.call(panel.visible, "after the battles the exchange opens")
    panel.done_button.pressed.emit()
    # The same battles on the way to somewhere else, such as a city's gate.
    _guard(game, home + Vector2i(2, -1), {"spearmen": 1})
    _guard(game, home + Vector2i(2, 1), {"spearmen": 1})
    _ready_hero(instance, game, army, id, home)
    instance.preview_destination = zone
    instance._refresh()
    instance._follow_preview(true)
    question.confirm_button.pressed.emit()
    question.confirm_button.pressed.emit()
    for report in 5:
        await _settle(tree)
        if instance.battle_report.visible:
            instance.battle_report.done.pressed.emit()
        if instance.reward_panel.visible:
            instance._close_reward()
    await _settle(tree)
    check.call(game.battle_count == battles + 4 and army.tile == zone and instance.board_and_controls.visible and not panel.visible,
        "battles on the way to another target open no exchange")

static func _campaign(tree: SceneTree) -> Node:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-exchange-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    await tree.process_frame
    if instance.start_menu.visible or instance.reward_panel.visible:
        instance._hide_start_menu()
        instance._close_reward()
    return instance

## The walk to an opponent's city ends beside its gate; an own hero standing there must not hide the attack question.
static func _city(check: Callable, tree: SceneTree) -> void:
    var instance = await _campaign(tree)
    var game = instance.state
    var home: Vector2i = game.selected_army(game.player).tile
    var id: int = game.army_id_at(game.player, home)
    var gate := home + Vector2i(4, 0)
    var data: Dictionary = game.snapshot()
    for dx in range(1, 9):
        for dy in range(-2, 3):
            data.terrain[home + Vector2i(dx, dy)] = Movement.Terrain.GRASSLAND
            data.locations.erase(home + Vector2i(dx, dy))
    data.hamlets[gate] = load("res://scripts/core/settlement.gd").create(gate, "Human", 2, {"dragons": 60})
    check.call(game.restore_snapshot(data), "a rival hamlet stands near the hero")
    for tile: Vector2i in game.footprint_cells:
        if game.footprint_cells[tile] == gate:
            game._explored[game.player][tile] = true
            game._visible[game.player][tile] = true
    instance._clear_selection()
    instance.board.selected = true
    instance._refresh()
    var road: Dictionary = game.preview_combat_route(game.player, gate)
    check.call(road.get("siege", false) and road.path.size() > 2, "its city is attacked from beside the gate")
    var beside: Vector2i = road.path[-2]
    check.call(game.add_scenario_army(game.player, Game.Scenario.create_warlord_army(90, beside, {"spearmen": 1})), "an own hero stands there already")
    game.select_army(game.player, id)
    instance._on_tile_pressed(gate)
    instance._on_tile_pressed(gate)
    await _settle(tree)
    check.call(game.selected_army(game.player).tile == beside and game.army_ids_at(game.player, beside).size() == 2
        and instance.attack_confirmation.visible and not instance.exchange_panel.visible, "the attack question comes, not the exchange")
    instance.free()
static func _regroup(check: Callable, tree: SceneTree) -> void:
    _size(tree, Vector2i(390, 844))
    var main = await _campaign(tree)
    var game = main.state
    var pair: Dictionary = game.selected_army(game.player)
    var a: int = game.army_id_at(game.player, pair.tile)
    var tile: Vector2i = pair.tile + Vector2i.RIGHT
    game.terrain[tile] = Movement.Terrain.GRASSLAND
    var b := _army(game, "Warlord", "Aldric", tile, {"archers": 19, "giant_eagles": 6})
    var solo: Dictionary = game.factions[game.player].armies[b]
    pair.heroes.append(Heroes.create(game._next_hero_id, "Ranger", "Cerys"))
    pair.heroes[0].leadership = 94
    pair.heroes[1].leadership = 94
    solo.heroes[0].leadership = 120
    solo.movement_spent = Vector2i(1, 2)
    _fill(pair, {"archers": 59, "dragons": 1})
    var panel = main.exchange_panel
    main._open_exchange(a, b)
    await _settle(tree)
    var plan = panel.plan
    var original := [pair, solo].duplicate(true)
    var final := [{"archers": 78, "giant_eagles": 6}, {"dragons": 1}]
    check.call(game.regroup(game.player, a, b, original, final, {"dragons": 1}) == "invalid_quantity"
        and [pair, solo] == original, "A plan cannot also disband a transferred dragon")
    check.call(game.regroup(game.player, a, b, original, [{"archers": 78}, {"dragons": 1}], {}) == "invalid_quantity"
        and [pair, solo] == original, "No troops can be left unassigned")
    var stale := original.duplicate(true)
    stale[1].movement_spent = Vector2i(0, 1)
    check.call(game.regroup(game.player, a, b, stale, final, {}) == "state_changed"
        and [pair, solo] == original, "An old plan cannot replace newer orders")
    check.call(game.regroup(game.player, a, b, original, [{"archers": 78, "dragons": 1}, {"giant_eagles": 6}], {}) == "capacity"
        and [pair, solo] == original, "An overloaded destination rejects the whole plan")
    panel.regroup_button.pressed.emit()
    await _settle(tree)
    check.call(plan.visible and plan.size.x <= tree.root.content_scale_size.x and plan.size.y + 48 <= tree.root.content_scale_size.y,
        "Regroup fits the phone: %s on %s" % [plan.size, tree.root.content_scale_size])
    plan.select_type(plan.types.find("archers"))
    plan.select_type(plan.types.find("giant_eagles"))
    check.call(plan.after == [pair.troops, solo.troops], "Browsing smaller stacks does not transfer troops")
    plan.select_type(plan.types.find("archers"))
    plan.dismiss.value = 3
    plan.select_type(plan.types.find("dragons"))
    check.call(plan.removed == {"archers": 3} and plan.after[0].get("dragons") == 1,
        "Browsing leaves the dragon untouched after staging a larger disband")
    plan.select_type(plan.types.find("archers"))
    plan.dismiss.value = 0
    plan.split.value = 78
    check.call(plan.get_ok_button().disabled, "Over capacity is allowed only while planning")
    plan.get_cancel_button().pressed.emit()
    check.call(original == [pair, solo], "Cancelling leaves both armies intact")
    await _settle(tree)
    panel.regroup_button.pressed.emit()
    plan.select_type(plan.types.find("archers"))
    plan.split.value = 78
    plan.select_type(plan.types.find("giant_eagles"))
    plan.split.value = 6
    plan.select_type(plan.types.find("dragons"))
    plan.split.value = 0
    check.call(not plan.get_ok_button().disabled and plan.removed.is_empty(), "The final distribution fits without losses")
    plan.get_ok_button().pressed.emit()
    await _settle(tree)
    check.call(pair.troops == {"archers": 78, "giant_eagles": 6} and solo.troops == {"dragons": 1}
        and pair.troop_origins.archers.Human == 78 and pair.movement_spent == Vector2i(1, 2),
        "One dragon travels with Aldric and the other two heroes keep every other troop")
    panel.regroup_button.pressed.emit()
    plan.select_type(plan.types.find("archers"))
    plan.dismiss.value = 3
    plan.get_ok_button().pressed.emit()
    await _settle(tree)
    check.call(plan.warning.visible and pair.troops.archers == 78, "Disband requires a separate confirmation")
    plan.warning.get_cancel_button().pressed.emit()
    await _settle(tree)
    check.call(pair.troops.archers == 78, "Cancelling the warning retains all troops")
    panel.regroup_button.pressed.emit()
    plan.select_type(plan.types.find("archers"))
    plan.dismiss.value = 3
    plan.get_ok_button().pressed.emit()
    await _settle(tree)
    plan.warning.get_ok_button().pressed.emit()
    check.call(pair.troops.archers == 75 and pair.troop_origins.archers.Human == 75, "Disband only the confirmed quantity")
    pair.heroes[0].leadership = 20
    check.call(game.regroup(game.player, a, b, [pair, solo].duplicate(true),
        [{"archers": 74, "giant_eagles": 6}, {"dragons": 1, "archers": 1}], {}) == "",
        "A transfer can reduce existing overflow without forcing a disband")
    main.free()
