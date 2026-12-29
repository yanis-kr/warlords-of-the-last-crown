class_name ExchangePanel
extends MarginContainer

## Two heroes and what they carry, one above the other (#660), or a hero and the garrison of a city (#661). Drag a picture to the other half, or tap it and then a
## green place. A drop takes effect at once. The engine gives every limit and reason; nothing is calculated here.
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const Half = preload("res://scripts/ui/exchange_half.gd")
const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const ItemDrag = preload("res://scripts/ui/item_drag.gd")
const RavenDialog = preload("res://scripts/ui/raven_dialog.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const CityUi = preload("res://scripts/ui/city_ui.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const UnitStats = preload("res://scripts/core/unit_stats.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")

## Width of the screen when the two armies stand side by side.
const WIDE := 1180.0

signal finished
signal presentation_changed

var state
var shell: ResponsiveShell
var halves: Array[Half] = []
var message: Label
var _column: VBoxContainer
var _sides: BoxContainer
var divide_button: Button
var regroup_button := Button.new()
var plan := preload("res://scripts/ui/regroup_dialog.gd").new()
var done_button: Button
var drag: ItemDrag
var chosen: Dictionary = {}
var division: ConfirmationDialog
var division_quantity: QuantityPicker
var division_text: Label
## Portraits of the armies that can take the second half, in the title row; hidden when there is only one.
var partners: ScrollContainer
var _partner_row: HBoxContainer
var _pending: Dictionary = {}

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    shell.heading.text = tr("Exchange")
    # A bar that comes and goes changes the width and with it the rows' height, without end (SlotRow).
    shell.content.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
    shell.use_mockup_header(finished.emit)
    shell.use_realm_style()
    partners = ScrollContainer.new()
    partners.name = "ExchangePartners"
    partners.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    partners.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    partners.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    shell.heading.add_sibling(partners)
    _partner_row = HBoxContainer.new()
    _partner_row.add_theme_constant_override("separation", 6)
    partners.add_child(_partner_row)
    var column := VBoxContainer.new()
    _column = column
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 8)
    shell.content.add_child(column)
    _sides = BoxContainer.new()
    _sides.add_theme_constant_override("separation", 8)
    column.add_child(_sides)
    for index in 2:
        var half := Half.new()
        half.name = "ExchangeHalf%d" % (index + 1)
        half.tapped.connect(_tapped.bind(index))
        half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _sides.add_child(half)
        halves.append(half)
    message = Label.new()
    message.name = "ExchangeMessage"
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    message.add_theme_font_size_override("font_size", 19)
    column.add_child(message)
    divide_button = Button.new()
    divide_button.name = "ExchangeDivide"
    divide_button.text = tr("Divide")
    divide_button.toggle_mode = true
    divide_button.toggled.connect(_divide_toggled)
    RealmUi.style_button(divide_button)
    shell.add_action(divide_button)
    regroup_button.text = tr("Regroup")
    RealmUi.style_button(regroup_button)
    shell.add_action(regroup_button)
    regroup_button.pressed.connect(func():
        _choose({})
        divide_button.button_pressed = false
        plan.begin(self))
    add_child(plan)
    add_child(plan.warning)
    for dialog: ConfirmationDialog in [plan, plan.warning]:
        dialog.visibility_changed.connect(presentation_changed.emit)
    done_button = Button.new()
    done_button.name = "ExchangeDone"
    done_button.text = tr("Done")
    RealmUi.style_button(done_button, true)
    done_button.pressed.connect(finished.emit)
    shell.add_action(done_button)
    drag = ItemDrag.new()
    drag.at_once = true  # the screen does not scroll, so a finger need not rest first
    drag.sources = func() -> Array: return halves[0].sources + halves[1].sources if is_visible_in_tree() and halves[0].visible else []
    drag.targets = func(item: Dictionary) -> Array: return _targets(item, true)
    drag.blocked = func() -> bool: return open_question() != null
    drag.picked_up.connect(_show_choice)  # only shown: a slow tap lifts the picture too and must still count as a tap
    drag.released.connect(func(item: Dictionary) -> void:
        _choose({})  # let go in the open, nothing stays chosen
        if item.kind == "artifact" and halves[1].is_garrison() and halves[1].get_global_rect().has_point(drag.at()):
            _refuse_artifact())
    drag.dropped.connect(_move)
    add_child(drag)
    _build_division()
    visibility_changed.connect(func() -> void:
        if not is_visible_in_tree():
            drag.cancel())
    get_window().size_changed.connect(func() -> void:
        if is_visible_in_tree():
            refresh.call_deferred())
    hide()

## The army of the player and what it trades with: another army, or the gate of a city for its garrison. Without a
## visiting hero (0) the garrison can only be looked at.
func open(game_state, army_id: int, with: Variant) -> void:
    state = game_state
    chosen = {}
    divide_button.set_pressed_no_signal(false)
    show()
    _arrange()
    shell.heading.text = tr("Garrison") if with is Vector2i else tr("Exchange")
    halves[0].visible = army_id != 0
    divide_button.visible = army_id != 0
    regroup_button.visible = army_id != 0 and with is int
    halves[0].side = army_id
    if army_id != 0:
        halves[0].show_side(state, army_id)
    halves[1].show_side(state, with)
    _show_partners()
    _choose({})

func _arrange() -> void:
    var view := UiStyle.room(self)
    _sides.vertical = view.x <= view.y
    # Two lines, so that a longer answer does not move the pictures. On a phone held sideways it stands between the buttons.
    var short := view.y <= 600.0
    var place: Control = shell.actions if short else _column
    if message.get_parent() != place:
        message.reparent(place, false)
    if short:
        place.move_child(message, 1)
    message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    message.size_flags_stretch_ratio = 2.0 if short else 1.0
    message.custom_minimum_size.y = 0.0 if short else 54.0

func refresh() -> void:
    _arrange()
    if not halves.all(_is_still_here):
        finished.emit()
        return
    for half: Half in halves:
        if half.visible:
            half.show_side(state, half.side, half.hero.get("id", -1))
    _show_partners()  # troops that went may have opened or closed the way to another army
    _choose({})

func _is_still_here(half: Half) -> bool:
    if half.is_garrison():
        return state.settlement_at(half.side).get("owner", 0) == state.player
    return not half.visible or state.factions[state.player].armies.has(half.side)

## Own armies that can trade with this one in both directions.
static func partner_ids(game_state, army_id: int) -> Array[int]:
    var ids: Array[int] = []
    for id: int in game_state.factions[game_state.player].armies:
        if game_state.can_exchange(game_state.player, army_id, id):
            ids.append(id)
    return ids

func _show_partners() -> void:
    for child: Node in _partner_row.get_children():
        _partner_row.remove_child(child)
        child.queue_free()
    # In a city the portraits choose who visits the garrison; elsewhere whom the first hero meets.
    var place := halves[0] if halves[1].is_garrison() else halves[1]
    var ids: Array[int] = state.army_ids_at(state.player, halves[1].side) if halves[1].is_garrison() else partner_ids(state, halves[0].side)
    if place.visible and not ids.has(place.side):
        ids.push_front(place.side)
    partners.visible = ids.size() > 1
    shell.heading.visible = not partners.visible
    var side := UiStyle.touch_px(self)
    for id: int in ids:
        var hero: Dictionary = state.factions[state.player].armies[id].heroes.front()
        var button := Button.new()
        button.custom_minimum_size = Vector2(side, side)
        button.icon = HeroPresentation.portrait(hero, state.factions[state.player].civilization)
        button.expand_icon = true
        button.accessibility_name = tr("Exchange with %s") % hero.name
        button.set_meta("chosen", id == place.side)
        for look: String in ["normal", "hover", "pressed", "disabled", "focus"]:
            button.add_theme_stylebox_override(look, HeroSheet._tile_style(true, id == place.side))
        button.pressed.connect(func() -> void:
            place.show_side(state, id)
            _show_partners()
            _choose({}), CONNECT_DEFERRED)
        _partner_row.add_child(button)

func _index_of(side: Variant) -> int:
    return 0 if is_same(halves[0].side, side) else 1

func _owner(half: Half) -> String:
    if half.is_garrison():
        return tr("the garrison")
    return str(state.factions[state.player].armies[half.side].heroes.front().name)

## Where this thing can go: [{control, half, key}]. A stack may be let go anywhere over the other half.
func _targets(item: Dictionary, dragging := false) -> Array:
    var result := []
    if item.is_empty() or not halves[0].visible:
        return result
    if item.kind == "troop":
        var other := 1 - _index_of(item.side)
        result.append({"control": halves[other] if dragging else halves[other].zones[["troops", null]],
            "half": other, "key": ["troops", null]})
        return result
    for index in 2:
        if halves[index].is_garrison():
            continue  # a garrison carries nothing
        for key: Array in halves[index].zones:
            var here: int = key[1] if key[0] == "hero" else halves[index].hero.id
            var fits: bool = key[0] == "hero" and here != item.hero \
                or key[0] == "backpack" and not (here == item.hero and item.place == "backpack") \
                or key[0] == "slot" and key[1] == Artifacts.ITEMS[item.id].slot and not (here == item.hero and item.place == key[1])
            if fits:
                result.append({"control": halves[index].zones[key], "half": index, "key": key})
    return result

func _tapped(kind: String, key: Variant, item: Dictionary, index: int) -> void:
    if kind == "page":
        var kept := chosen
        halves[index].show_side(state, halves[index].side, halves[index].hero.id)
        _choose(kept)
        return
    if not chosen.is_empty() and item != chosen:
        for target: Dictionary in _targets(chosen):
            if target.half == index and target.key == [kind, key]:
                _move(chosen, target)
                return
    if halves[index].is_garrison() and item.is_empty() and chosen.get("kind", "") == "artifact":
        _choose({})
        _refuse_artifact()
        return
    if kind == "hero":
        halves[index].show_side(state, halves[index].side, key)
        _choose({})
        return
    _choose({} if item == chosen else item)

## The stack the player tapped on the screen before is chosen already.
func choose_troop(side: Variant, troop: String) -> void:
    for source: Dictionary in halves[_index_of(side)].sources:
        if source.item.get("troop", "") == troop:
            _choose(source.item)

func _choose(item: Dictionary) -> void:
    chosen = item
    _show_choice(item)

## Marks the chosen or carried picture and its places; {} shows none. The pictures stay as they are, so a drag keeps its source.
func _show_choice(item: Dictionary) -> void:
    var targets := _targets(item)
    for index in 2:
        halves[index].mark(item, targets.filter(func(target: Dictionary) -> bool: return target.half == index)
            .map(func(target: Dictionary) -> Array: return target.key))
        halves[index].show_movement_left(-1)
    if not halves[0].visible:
        message.text = tr("No hero is in the city, so these troops stay where they are.")
    elif item.is_empty():
        message.text = tr("Drag troops to the other side, or tap them and then the green row.") if halves[1].is_garrison() \
            else tr("Drag troops and artifacts to the other hero, or tap one and then a green place.")
    elif item.kind == "troop":
        _describe_troop(item)
    else:
        var artifact: Dictionary = Artifacts.ITEMS[item.id]
        message.text = "%s · %s" % [tr(artifact.name), tr(artifact.description)]
        if artifact.ultimate:
            message.text = tr("%s · Crown relic · %s") % [tr(artifact.name), tr(artifact.description)]
    presentation_changed.emit()

func _limit(item: Dictionary) -> Dictionary:
    return state.exchange_limit(state.player, item.side, halves[1 - _index_of(item.side)].side, item.troop)

func _describe_troop(item: Dictionary) -> void:
    var limit := _limit(item)
    var name_and_count := "%d %s" % [limit.held, CityUi.counted(SettlementSummary.troop_name(item.troop, ""), limit.held)]
    var facts: Dictionary = UnitStats.describe({"troops": {item.troop: limit.held}, "heroes": [], "movement_spent": Vector2i(0, 1)}, item.troop)
    var strength := tr("Attack %d · Defense %d · Health %d") % [facts.attack, facts.defense, facts.hp]
    # The line has room for two rows: what each troop takes, or why some must stay.
    if limit.max == limit.held:
        var each := tr("each takes %d room") if halves[1 - _index_of(item.side)].is_garrison() else tr("each takes %d leadership")
        message.text = "%s · %s · %s" % [name_and_count, each % Movement.TROOPS[item.troop].leadership, strength]
    elif limit.max == 0:
        message.text = "%s · %s. %s" % [name_and_count, strength, _why_stay(limit, item)]
    else:
        message.text = tr("%s · %s. %d can go. %s") % [name_and_count, strength, limit.max, _why_stay(limit, item)]
    _show_movement_after(item, limit.max)

## The receiving army's movement, when these troops would lower it.
func _show_movement_after(item: Dictionary, quantity: int) -> void:
    var half := halves[1 - _index_of(item.side)]
    var quote: Dictionary = state.exchange_quote(state.player, item.side, half.side, item.troop, quantity)
    half.show_movement_left(quote.movement_left if quote.available and quote.movement_left < quote.movement_now else -1)

func _why_stay(limit: Dictionary, item: Dictionary) -> String:
    match limit.reason:
        "capacity":
            if halves[1 - _index_of(item.side)].is_garrison():
                return tr("The garrison needs %d more room for all of them.") % limit.short_all
            return tr("%s needs %d more leadership for all of them.") % [_owner(halves[1 - _index_of(item.side)]), limit.short_all]
        "terrain": return tr("Only flying troops can hold that square, so one must stay.")
        "not_adjacent": return tr("The way between the two heroes is blocked for them.")
        "mandatory_decision": return tr("Choose the waiting reward first.")
    return tr("They cannot go there now.")

func _move(item: Dictionary, target: Dictionary) -> void:
    if item.kind == "artifact":
        _move_artifact(item, target)
        return
    var limit := _limit(item)
    if limit.max > 1 and divide_button.button_pressed:
        _ask_how_many(item, limit)
        return
    divide_button.button_pressed = false
    _move_troops(item, limit.max, limit)

func _move_troops(item: Dictionary, quantity: int, limit: Dictionary) -> void:
    var to := halves[1 - _index_of(item.side)]
    var name_of := func(count: int) -> String: return CityUi.counted(SettlementSummary.troop_name(item.troop, ""), count)
    if quantity <= 0:
        _choose({})
        _say(tr("%s stay. %s") % [name_of.call(2), _why_stay(limit, item)])
        return
    var quote: Dictionary = state.exchange_quote(state.player, item.side, to.side, item.troop, quantity)
    var result: Dictionary
    if halves[1].is_garrison():
        var army_id: int = halves[0].side
        result = state.transfer_garrison(state.player, army_id, halves[1].side, not to.is_garrison(), quote.batches,
            state.preview_garrison_transfer(state.player, army_id, halves[1].side, not to.is_garrison(), quote.batches))
    else:
        result = state.transfer_troops(state.player, item.side, to.side, quote.batches,
            state.preview_troops(state.player, item.side, to.side, quote.batches))
    if not result.get("success", false):
        _choose({})
        _say(_why_stay({"reason": result.get("reason", ""), "short_all": 0}, item))
        return
    refresh()
    var answer := tr("%d %s went to %s.") % [quantity, name_of.call(quantity), _owner(to)]
    if quantity == limit.max and limit.max < limit.held:
        answer += " " + tr("%d stayed: %s") % [limit.held - limit.max, _why_stay(limit, item)]
    _say(answer)

func _move_artifact(item: Dictionary, target: Dictionary) -> void:
    var half := halves[target.half]
    var to_hero: int = target.key[1] if target.key[0] == "hero" else half.hero.id
    var to_place: String = target.key[1] if target.key[0] == "slot" else "backpack"
    var preview: Dictionary = state.preview_artifact(state.player, item.hero, item.place, to_hero, to_place, item.id)
    var result: Dictionary = state.change_artifact(state.player, item.hero, item.place, to_hero, to_place, item.id, preview)
    if not result.get("success", false):
        _choose({})
        match result.get("reason", ""):
            "capacity": _say(tr("%s must stay: the troops need its leadership. Free %d first.") % [
                tr(Artifacts.ITEMS[preview.artifact].name), preview.shortfall])
            "not_adjacent": _say(tr("The way between the two heroes is blocked."))
            "mandatory_decision": _say(tr("Choose the waiting reward first."))
            _: _say(tr("That change is not allowed here."))
        return
    var receiver := ""
    for member: Dictionary in state.factions[state.player].armies[half.side].heroes:
        if member.id == to_hero:
            receiver = member.name
    refresh()
    _say((tr("%s now wears %s.") % [receiver, tr(Artifacts.ITEMS[item.id].name)]) if to_place != "backpack"
        else tr("%s is now in %s's backpack.") % [tr(Artifacts.ITEMS[item.id].name), receiver])

func _refuse_artifact() -> void:
    _say(tr("Only a hero can carry artifacts."))

func _say(text: String) -> void:
    message.text = text
    presentation_changed.emit()

func _divide_toggled(on: bool) -> void:
    _say(tr("The next troops you move ask how many.") if on else tr("Troops move together again."))

func _build_division() -> void:
    division = ConfirmationDialog.new()
    division.title = tr("Divide")
    division.ok_button_text = tr("Move")
    division.transient = true
    division.exclusive = true
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    division.add_child(column)
    division_text = RealmUi.label("", 23)
    division_text.custom_minimum_size = Vector2(440, 64)
    division_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(division_text)
    division_quantity = QuantityPicker.new()
    division_quantity.compact = true
    division_quantity.slider.accessibility_name = tr("How many to move")
    division_quantity.minus.accessibility_name = tr("One fewer")
    division_quantity.plus.accessibility_name = tr("One more")
    division_quantity.value_label.add_theme_font_size_override("font_size", 25)
    division_quantity.value_label.add_theme_color_override("font_color", RealmUi.GOLD)
    for step: Button in [division_quantity.minus, division_quantity.plus]:
        RealmUi.style_button(step, false, 25)
    column.add_child(division_quantity)
    division_quantity.value_changed.connect(_division_changed)
    division.confirmed.connect(func() -> void:
        var pending := _pending
        _pending = {}
        divide_button.set_pressed_no_signal(false)
        if not pending.is_empty():
            _move_troops(pending.item, int(division_quantity.value), pending.limit))
    division.canceled.connect(func() -> void:
        _pending = {}
        divide_button.set_pressed_no_signal(false)
        _choose({}))
    division.visibility_changed.connect(presentation_changed.emit)
    add_child(division)

func _ask_how_many(item: Dictionary, limit: Dictionary) -> void:
    _pending = {"item": item, "limit": limit}
    division_quantity.min_value = 1
    division_quantity.max_value = limit.max
    @warning_ignore("integer_division")
    division_quantity.value = clampi(int(limit.held) / 2, 1, limit.max)
    _division_changed(division_quantity.value)
    RavenDialog.ask(division, self, division.get_ok_button())

func _division_changed(count: float) -> void:
    if _pending.is_empty():
        return
    var item: Dictionary = _pending.item
    var to := halves[1 - _index_of(item.side)]
    division_text.text = tr("%d of %d %s go to %s.") % [int(count), _pending.limit.held, SettlementSummary.troop_name(item.troop, ""), _owner(to)]
    var quote: Dictionary = state.exchange_quote(state.player, item.side, to.side, item.troop, int(count))
    if quote.available and quote.movement_left < quote.movement_now:
        division_text.text += " " + tr("%s movement left.") % MovementFormat.from_units(quote.movement_left)
    _show_movement_after(item, int(count))
    presentation_changed.emit()

## The dialog that covers the screen, for the browser's list of controls.
func open_question() -> AcceptDialog:
    if plan.warning.visible:
        return plan.warning
    if plan.visible:
        return plan
    return division if division != null and division.visible else null

func question_buttons() -> Array[Button]:
    if plan.warning.visible:
        return [plan.warning.get_ok_button(), plan.warning.get_cancel_button()]
    if plan.visible:
        return [plan.get_ok_button(), plan.get_cancel_button(), plan.previous, plan.next,
            plan.split.minus, plan.split.plus, plan.dismiss.minus, plan.dismiss.plus]
    return [division.get_ok_button(), division.get_cancel_button(), division_quantity.minus, division_quantity.plus]

func question_text() -> PackedStringArray:
    if plan.warning.visible:
        return PackedStringArray([plan.warning.title, plan.warning.dialog_text])
    if plan.visible:
        return PackedStringArray([plan.title, plan.heading.text, plan.status.text])
    return PackedStringArray([division.title, division_text.text])

func visible_text() -> PackedStringArray:
    var lines := PackedStringArray()
    for half: Half in halves:
        for label: Label in [half.heading, half.leadership, half.movement]:
            if label.is_visible_in_tree():
                lines.append(label.text)
    lines.append(message.text)
    return lines
