extends RefCounted

## Heroes who meet (#660, #888) on real input: drag by finger and mouse, tap and tap, hold, double tap, sharing out,
## tired troops, joining, refusals and arrival.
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
    for source: Dictionary in half.lane.sources + half.sources:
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
    other_id = game._owned_hero_location(game.player, instance.exchange_panel.halves[1].side).army_id
    other = game.factions[game.player].armies[other_id]
    other.tile = home + Vector2i.RIGHT
    instance.exchange_panel.refresh()
    await _artifacts(check, tree, instance, game, army, other)
    await _sizes(check, tree, instance, game, army, id, other_id)
    await _arrival(check, tree, instance, game, army, id, other_id)
    await _blocked_way(check, tree, instance, game, army, other, id, other_id)
    await _battles(check, tree, instance, game, army, other, id, home)
    instance.free()
    await _city(check, tree)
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
    check.call(panel.visible and not instance.board.is_visible_in_tree() and panel.halves[0].army_id == id
        and panel.halves[1].army_id == other_id and game.snapshot() == before, "Meet Hero opens both armies and spends nothing")
    check.call(panel.halves[0].tabs.row.get_child_count() == 3 and panel.halves[1].tabs.row.get_child_count() == 1,
        "above stand both heroes and All, below everybody else")
    check.call(panel.find_children("*", "OptionButton", true, false).is_empty() and panel.find_children("*", "SpinBox", true, false).is_empty(),
        "no list of heroes, squares or quantities")
    instance._sync_web_semantics()
    check.call("\n".join(panel.visible_text()).contains("Leadership %d / %d" % [Movement.leadership_used(game.factions[game.player].armies[id].troops),
        game.leadership(game.factions[game.player].armies[id])]), "the leadership shown is the engine's")

static func _answer(tree: SceneTree, panel, yes := true) -> void:
    var question = panel.moves.question
    (question.get_ok_button() if yes else question.get_cancel_button()).pressed.emit()
    await _settle(tree)

static func _drag(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary) -> void:
    var panel = instance.exchange_panel
    var mine = panel.halves[0]
    var hers = panel.halves[1]
    # hold 0: the finger moves at once.
    await Items._drag(tree, _source(mine, "troop", "archers"), hers.lane.figure, 0.0)
    check.call(not army.troops.has("archers") and other.troops.get("archers") == 4 and panel.message.text == "4 Archers went to Mira.",
        "a finger drags a whole stack across without resting first: %s" % panel.message.text)
    await _mouse(tree, _source(hers, "troop", "archers"), mine.lane.figure)
    check.call(army.troops.get("archers") == 4 and not other.troops.has("archers"), "a mouse drags it back")
    await Items._drag(tree, _source(mine, "troop", "archers"), panel.done_button, 0.0)
    check.call(army.troops.get("archers") == 4 and panel.visible and panel.chosen.is_empty() and not hers.lane.figure.target,
        "letting go outside both lanes moves nothing, presses nothing and leaves nothing chosen")
    await Items._tap(tree, _source(mine, "troop", "archers"))
    check.call(army.troops.get("archers") == 4 and mine.lane.cell("archers").chosen and hers.lane.figure.target and not mine.lane.figure.target
        and panel.message.text.contains("8 moves left"), "a tap only chooses, and marks the other lane: %s" % panel.message.text)
    await Items._tap(tree, hers.lane.troops.get_child(5))
    check.call(other.troops.get("archers") == 4 and panel.chosen.is_empty(), "a second tap on a free place moves the stack")
    await Items._tap(tree, _source(hers, "troop", "archers"))
    await Items._tap(tree, mine.lane.figure)
    check.call(army.troops.get("archers") == 4 and not other.troops.has("archers"), "so does one on the hero")
    # The same kind joins, another kind changes places.
    await Items._tap(tree, _source(mine, "troop", "spearmen"))
    await Items._tap(tree, hers.lane.cell("spearmen"))
    check.call(other.troops == {"spearmen": 10} and army.troops == {"archers": 4}, "the same troops join")
    await Items._tap(tree, _source(mine, "troop", "archers"))
    await Items._tap(tree, hers.lane.cell("spearmen"))
    check.call(army.troops == {"spearmen": 10} and other.troops == {"archers": 4} and panel.message.text == "4 Archers and 10 Spearmen changed places.",
        "other troops change places: %s" % panel.message.text)
    # Two taps on the same troops open their details and move nothing.
    mine.lane.tapped.emit("spearmen")
    mine.lane.tapped.emit("spearmen")
    await _settle(tree)
    check.call(panel.moves.details.visible and panel.chosen.is_empty() and "\n".join(panel.question_text()).contains("Leadership 1 each, 10 together")
        and "\n".join(panel.question_text()).contains("8 moves left today"), "a double tap shows the details: %s" % [panel.question_text()])
    check.call(Rect2(Vector2.ZERO, instance.size).encloses(Rect2(panel.moves.details.position, panel.moves.details.size)), "which fit the screen")
    panel.moves.details.get_ok_button().pressed.emit()
    await _settle(tree)
    # A held picture divides; the finger may tap a place next, or drag at once.
    await Items._tap(tree, _source(mine, "troop", "spearmen"), 0.7)
    check.call(panel.chosen.get("divide") == true and panel.message.text.begins_with("Dividing Spearmen"), "a held picture is to be divided: %s" % panel.message.text)
    await Items._tap(tree, hers.lane.figure)
    check.call(panel.open_question() == panel.moves.question and panel.moves.quantity.value == 5 and army.troops.spearmen == 10,
        "then a place asks how many, starting at half")
    check.call(panel.question_buttons().all(func(button: Button) -> bool: return button.size.y + 0.5 >= UiStyle.touch_px(panel)),
        "every answer is a full touch target")
    panel.moves.quantity.value = 3
    await _answer(tree, panel)
    check.call(army.troops.spearmen == 7 and other.troops.get("spearmen") == 3, "exactly the chosen number moves")
    await Items._drag(tree, _source(mine, "troop", "spearmen"), hers.lane.figure, 0.7)
    check.call(panel.open_question() != null, "a drag after the hold asks as well")
    await _answer(tree, panel, false)
    check.call(army.troops.spearmen == 7 and panel.chosen.is_empty() and panel.message.text == "Nothing moved.", "Cancel moves nothing")
    # Sharing out shows the result first.
    await Items._tap(tree, panel._plans.even)
    check.call(panel.open_question() != null and panel.moves.words.text.contains("5 Spearmen, 2 Archers") and army.troops == {"spearmen": 7},
        "a way to share out shows the result first: %s" % panel.moves.words.text)
    await _answer(tree, panel)
    check.call(army.troops == {"spearmen": 5, "archers": 2} and other.troops == {"spearmen": 5, "archers": 2}, "and does it on a yes")
    var origins: Dictionary = {"spearmen": {"Human": 2, "Neutral": 3}}
    army.troop_origins = origins.duplicate(true)
    army.troops = {"spearmen": 5}
    _fill(other, {"archers": 1})
    panel.refresh()
    await _settle(tree)
    await Items._drag(tree, _source(mine, "troop", "spearmen"), hers.lane.figure, 0.0)
    check.call(game.army_origins(other).get("spearmen") == origins.spearmen, "troops keep their origin")
    # Dismissing asks twice: how many, and it says that they are gone for good.
    panel.moves.show_details(hers.side, "spearmen")
    panel.moves.details.custom_action.emit("dismiss")
    await _settle(tree)
    check.call(panel.open_question() == panel.moves.question and panel.moves.words.text.contains("for good") and other.troops.spearmen == 5, "Dismiss asks how many")
    await _answer(tree, panel)
    check.call(other.troops.spearmen == 4 and army.troops.is_empty(), "and lets that many of this hero go")

static func _limits(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary) -> void:
    var panel = instance.exchange_panel
    var mine = panel.halves[0]
    var hers = panel.halves[1]
    _fill(other, {"spearmen": 1})
    var fits: int = game.leadership(other) - 1
    _fill(army, {"spearmen": fits + 3})
    panel.refresh()
    await _settle(tree)
    await Items._drag(tree, _source(mine, "troop", "spearmen"), hers.lane.figure, 0.0)
    check.call(panel.open_question() != null and int(panel.moves.quantity.value) == fits and panel.moves.words.text.contains("Only %d of %d can go to Mira." % [fits, fits + 3]),
        "when not all fit, the question opens at the most that do: %s" % panel.moves.words.text)
    await _answer(tree, panel)
    check.call(other.troops.spearmen == fits + 1 and army.troops.spearmen == 3, "and as many go")
    var before: Dictionary = game.snapshot()
    await Items._drag(tree, _source(mine, "troop", "spearmen"), hers.lane.figure, 0.0)
    check.call(game.snapshot() == before and panel.open_question() == null and panel.message.text == "Mira needs 1 more leadership for one, 3 for all 3. Nothing moved.",
        "a full hero takes none and the line says why: %s" % panel.message.text)
    for some: Array in [[2, "Mira needs 1 more leadership for one, 2 for both. Nothing moved."], [1, "Mira needs 1 more leadership. Nothing moved."]]:
        _fill(army, {"spearmen": some[0]})
        panel.refresh()
        await _settle(tree)
        await Items._drag(tree, _source(mine, "troop", "spearmen"), hers.lane.figure, 0.0)
        check.call(army.troops.spearmen == some[0] and panel.message.text == some[1], "%d left behind: %s" % [some[0], panel.message.text])
    # Over water the last flyer stays, so no leadership is asked for on its account.
    var ground: int = game.terrain[army.tile]
    game.terrain[army.tile] = game.Movement.Terrain.WATER
    var each: int = game.Movement.TROOPS.giant_eagles.leadership
    @warning_ignore("integer_division")
    var full: int = game.leadership(other) / each
    var short: int = each - game.leadership(other) % each
    for some: Array in [[3, "Mira needs %d more leadership for one, %d for 2. Nothing moved." % [short, short + each]],
            [2, "Mira needs %d more leadership for one. Nothing moved." % short],
            [1, "Only flying troops can hold that square, so one must stay."]]:
        _fill(army, {"giant_eagles": some[0]})
        _fill(other, {"giant_eagles": full})
        panel.refresh()
        await _settle(tree)
        await Items._drag(tree, _source(mine, "troop", "giant_eagles"), hers.lane.figure, 0.0)
        check.call(army.troops.giant_eagles == some[0] and panel.message.text == some[1], "%d flyers over water: %s" % [some[0], panel.message.text])
    game.terrain[army.tile] = ground
    # Tired troops cost matching troops moves: the player is asked first.
    _fill(army, {"spearmen": 4})
    _fill(other, {"spearmen": 1})
    army.movement_spent = Vector2i(1, 2)
    panel.refresh()
    await _settle(tree)
    await Items._drag(tree, _source(mine, "troop", "spearmen"), hers.lane.figure, 0.0)
    check.call(panel.moves.question.title == "Tired troops" and panel.moves.words.text.contains("The receiving army’s Spearmen go from 8 to 4 moves.") and army.troops.spearmen == 4,
        "tired troops are announced: %s" % panel.moves.words.text)
    await _answer(tree, panel, false)
    check.call(army.troops.spearmen == 4 and other.movement_spent.x == 0, "Cancel keeps the moves")
    # Slower but rested troops need no question.
    _fill(other, {"giant_eagles": 1})
    army.movement_spent = Vector2i(0, 1)
    panel.refresh()
    await _settle(tree)
    await Items._drag(tree, _source(mine, "troop", "spearmen"), hers.lane.figure, 0.0)
    check.call(panel.open_question() == null and other.troops.get("spearmen") == 4, "rested troops never ask, slower or not")
    # The two travel together, each with their own troops, and part again.
    _fill(army, {"cavalry": 2})
    _fill(other, {"spearmen": 4})
    other.tile = army.tile
    panel.refresh()
    await _settle(tree)
    var id: int = mine.army_id
    var one: int = mine.side
    var two: int = hers.side
    panel.join_button.pressed.emit()
    await _settle(tree)
    check.call(game.factions[game.player].armies[id].heroes.size() == 2 and mine.lane.lane.troops == {"cavalry": 2} and hers.lane.lane.troops == {"spearmen": 4}
        and mine.facts.text.contains("Travels with Mira") and mine.facts.text.contains("held back by Spearmen"), "joined heroes keep their own troops: %s" % mine.facts.text)
    panel.join_button.pressed.emit()
    await _settle(tree)
    check.call(mine.army_id != hers.army_id and mine.side == one and hers.side == two and hers.lane.lane.troops == {"spearmen": 4}, "and leave with them")

## The artifacts are below the ways to share out.
static func _to_artifacts(tree: SceneTree, panel) -> void:
    await _settle(tree)
    panel.shell.content.scroll_vertical = 9999
    await _settle(tree)

static func _artifacts(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, other: Dictionary) -> void:
    var panel = instance.exchange_panel
    army = game.factions[game.player].armies[panel.halves[0].army_id]
    other = game.factions[game.player].armies[panel.halves[1].army_id]
    var aldric: Dictionary = army.heroes[0]
    var mira: Dictionary = other.heroes[0]
    _fill(army, {"spearmen": 4})
    _fill(other, {"spearmen": 2})
    mira.equipment = {"helmet": "iron_helm"}
    aldric.backpack.assign([Artifacts.HELM, "guard_shield"])
    panel.refresh()
    await _to_artifacts(tree, panel)
    await _settle(tree)
    await Items._drag(tree, _source(panel.halves[0], "id", Artifacts.HELM), panel.halves[1].zones[["slot", "helmet"]])
    check.call(mira.equipment.get("helmet") == Artifacts.HELM and mira.backpack == ["iron_helm"] and not aldric.backpack.has(Artifacts.HELM),
        "an artifact dropped on its slot is worn and the old one goes to that hero's backpack")
    await Items._drag(tree, _source(panel.halves[0], "id", "guard_shield"), panel.halves[1].zones[["slot", "weapon"]])
    check.call(aldric.backpack == ["guard_shield"], "a slot of another kind takes nothing")
    await Items._drag(tree, _source(panel.halves[0], "id", "guard_shield"), panel.halves[1].backpack)
    check.call(mira.backpack == ["iron_helm", "guard_shield"] and aldric.backpack.is_empty(), "on the backpack it is packed")
    await _mouse(tree, _source(panel.halves[1], "id", "guard_shield"), panel.halves[0].backpack)
    check.call(aldric.backpack == ["guard_shield"], "a mouse takes it back")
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
    await Items._drag(tree, _source(panel.halves[1], "id", Artifacts.HELM), panel.halves[0].backpack)
    check.call(game.snapshot() == before and panel.message.text.contains("must stay") and panel.message.text.contains("Free "),
        "a refused artifact stays and the line says what to do: %s" % panel.message.text)

## Every place of both lanes, the tabs, the line and Done are on the screen at once; only what is below them scrolls.
static func _fixed(check: Callable, instance: Node, panel, size: Vector2i) -> void:
    var view: Rect2 = instance.get_viewport_rect().grow(0.5)
    var touch: float = UiStyle.touch_px(panel)
    var wrong := []
    for control: Control in [panel.done_button, panel.message]:
        if not view.encloses(control.get_global_rect()):
            wrong.append(control.name)
    for half: Control in panel.halves:
        if not half.visible:
            continue
        for button: Button in half.lane.troops.get_children():
            if not view.encloses(button.get_global_rect()) or minf(button.size.x, button.size.y) + 0.5 < touch:
                wrong.append([button.accessibility_name, button.get_global_rect()])
        for button: Button in half.tabs.row.get_children() + half.slots.get_children() + half.backpack.get_children():
            if button.is_visible_in_tree() and minf(button.size.x, button.size.y) + 0.5 < touch:
                wrong.append([button.accessibility_name, button.size])
    check.call(wrong.is_empty(), "both lanes are whole and touch sized at %s: %s" % [size, wrong])
    check.call(panel.shell.content.size.y >= touch and panel.shell.content.get_h_scroll_bar().max_value <= panel.shell.content.size.x + 0.5,
        "what is below them can be scrolled to, and only down, at %s" % size)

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
        _fixed(check, instance, panel, size)
        var beside: bool = panel.halves[1].global_position.x > panel.halves[0].global_position.x
        check.call(beside == (size.x > size.y), "the lanes stand side by side only on a wide screen (%s)" % size)
    _size(tree, Vector2i(390, 844))
    await _settle(tree)
    var rowan: int = game.factions[game.player].armies[extra].heroes[0].id
    panel.halves[1].tabs.button_for(rowan).pressed.emit()
    await _settle(tree)
    check.call(panel.halves[1].side == rowan and panel.halves[1].army_id == extra, "a tab brings a third army's hero into the second lane")
    panel.halves[0].tabs.button_for(army.heroes[1].id).pressed.emit()
    await _settle(tree)
    var seen := {}
    for page in 2:
        for source: Dictionary in panel.halves[0].sources:
            if source.item.get("place") == "backpack":
                seen[source.item.id] = seen.get(source.item.id, 0) + 1
        panel.halves[0].backpack.get_child(panel.halves[0].backpack.get_child_count() - 1).pressed.emit()
        await _settle(tree)
    check.call(panel.halves[0].lane.heading.text == "Tamsin" and seen.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0) == 8,
        "a tab shows that hero, and the pages hold every artifact once: %s" % seen)
    # Chosen troops stay chosen on another tab, so they can go to a hero who was not on the screen.
    _fill(army, {"spearmen": 4})
    army.hero_troops = {army.heroes[0].id: {"spearmen": 4}}
    panel.halves[0].side = army.heroes[0].id
    panel.refresh()
    panel.moves.pick(army.heroes[0].id, "spearmen")
    panel._show_tab(army.heroes[2].id, 1)
    panel.moves._drop(army.heroes[2].id, "")
    check.call(game.lane(game.player, army.heroes[2].id).troops == {"spearmen": 4}, "chosen troops wait for the tab of the hero who gets them")
    panel._show_tab("all", 0)
    check.call(panel.halves[0].lane.sources.is_empty() and not panel.commands.visible, "All is only to look at")
    game.factions[game.player].armies.erase(extra)
    army.heroes.resize(1)
    army.erase("hero_troops")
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
    check.call(panel.visible and panel.halves[1].army_id == other_id, "then the exchange opens")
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
    army.movement_spent = Vector2i(0, 1)
    other.movement_spent = Vector2i(0, 1)
    instance._open_exchange(id, other_id)
    await _settle(tree)
    await Items._drag(tree, _source(panel.halves[0], "troop", "giant_eagles"), panel.halves[1].lane.figure, 0.0)
    check.call(other.troops.get("giant_eagles") == 2 and panel.visible, "the exchange stays open when the last flyer has left")
    await _to_artifacts(tree, panel)
    await Items._drag(tree, _source(panel.halves[0], "id", "guard_shield"), panel.halves[1].backpack)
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
