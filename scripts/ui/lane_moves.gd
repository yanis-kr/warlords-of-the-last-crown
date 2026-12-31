class_name LaneMoves
extends Node

## What fingers do on troop lanes, the same on every screen that has them (#888): tap troops, then a place in another
## lane; tap twice for details; hold to choose how many; or drag. The engine gives every limit and reason.
const TroopLane = preload("res://scripts/ui/troop_lane.gd")
const ItemDrag = preload("res://scripts/ui/item_drag.gd")
const RavenDialog = preload("res://scripts/ui/raven_dialog.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const Details = preload("res://scripts/ui/recruitment_details.gd")
const HeroLanes = preload("res://scripts/core/hero_lanes.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const Battle = preload("res://scripts/core/battle.gd")
const TWICE := 380  # ms between the taps of a double tap
const HOLD := 0.45
const HELD_FOR_SURE := 650  # ms by the clock

## Troops changed hands or left: the owner shows its lanes again.
signal changed
## The line under the lanes; `refused` when nothing happened.
signal said(text: String, refused: bool)
signal selected
## A figure was tapped twice.
signal manage(side: Variant)
signal question_changed

var state
var over: Control
var lanes: Array[TroopLane] = []
## {side, troop, divide} or {}. It stays while tabs change, so troops can go to a hero who is not on the screen yet.
var chosen: Dictionary = {}
var drag: ItemDrag
var question: ConfirmationDialog
var quantity: QuantityPicker
var words: Label
var details: AcceptDialog
var details_role: Label
var details_text: Label
var details_art: TextureRect
var dismiss_button: Button
var _yes := Callable()
var _no := Callable()
var _counting := Callable()
var _last := ""
var _last_at := 0
var _hold: Timer
var _holding: Array = []
var _held := false
var _held_from := 0
var _shown: Dictionary = {}

func setup(owner_screen: Control, shown_lanes: Array[TroopLane]) -> void:
    over = owner_screen
    lanes = shown_lanes
    for lane: TroopLane in lanes:
        lane.tapped.connect(func(key: String) -> void: _tapped(lane.side, key))
        lane.pressed_down.connect(func(key: String) -> void:
            _held = false
            _holding = [lane.side, key]
            _held_from = Time.get_ticks_msec()
            _hold.start(HOLD))
    _hold = Timer.new()
    _hold.one_shot = true
    _hold.timeout.connect(_hold_ended)
    add_child(_hold)
    drag = ItemDrag.new()
    drag.at_once = true  # lanes never scroll
    drag.sources = func() -> Array:
        var all := []
        for lane: TroopLane in lanes:
            if lane.is_visible_in_tree():
                all.append_array(lane.sources)
        return all
    drag.targets = func(item: Dictionary) -> Array:
        return lanes.filter(func(lane: TroopLane) -> bool:
            return lane.is_visible_in_tree() and not is_same(lane.side, item.side) and not is_same(lane.side, TroopLane.EVERYONE)) \
            .map(func(lane: TroopLane) -> Dictionary: return {"control": lane, "side": lane.side})
    drag.blocked = func() -> bool: return open_question() != null
    drag.picked_up.connect(func(item: Dictionary) -> void:
        if _rested():
            _divide_held()
        _mark(item))
    drag.released.connect(func(_item: Dictionary) -> void:
        _hold.stop()
        if chosen.is_empty() or not chosen.divide:
            clear())
    drag.dropped.connect(func(item: Dictionary, target: Dictionary) -> void:
        var divide: bool = chosen.get("divide", false)
        chosen = {"side": item.side, "troop": item.troop, "divide": divide}
        # On the picture of other troops they change places; anywhere else on the lane they join.
        _drop(target.side, _key_at(target.control, drag.at())))
    add_child(drag)
    _build_question()
    _build_details()

func _key_at(lane: TroopLane, at: Vector2) -> String:
    for place: TroopLane.Cell in lane.troops.get_children():
        if place.get_global_rect().has_point(at):
            return place.key
    return ""

func cancel() -> void:
    if drag != null:
        drag.cancel()
        _hold.stop()

func clear() -> void:
    chosen = {}
    _mark({})
    selected.emit()

func _mark(item: Dictionary) -> void:
    for lane: TroopLane in lanes:
        lane.mark(item)

## After the lanes were drawn again.
func marks() -> void:
    if not chosen.is_empty() and not state.lane(state.player, chosen.side).get("troops", {}).has(chosen.troop):
        chosen = {}
    _mark(chosen)

func say(text: String, refused := false) -> void:
    said.emit(text, refused)

func who(side: Variant) -> String:
    return tr("the garrison") if side is Vector2i else str(state.lane(state.player, side).get("hero", {}).get("name", ""))

func titled(side: Variant) -> String:
    return tr("The garrison") if side is Vector2i else who(side)

static func named(troop: String, count: int) -> String:
    return "%d %s" % [count, CityUi.counted(SettlementSummary.troop_name(troop, ""), count)]

func idle_text() -> String:
    return tr("Tap troops to move them. Double tap for details. Hold to divide.")

func _hold_ended() -> void:
    if not drag._moved:
        _divide_held()

# Timers run late while a slow device draws few frames; the clock does not.
func _rested() -> bool:
    return not _held and not _holding.is_empty() and Time.get_ticks_msec() - _held_from >= HELD_FOR_SURE

func _divide_held() -> void:
    if _holding.is_empty() or _holding[1] in ["", TroopLane.FIGURE] or is_same(_holding[0], TroopLane.EVERYONE):
        return
    _held = true
    pick(_holding[0], _holding[1], true)

func _tapped(side: Variant, key: String) -> void:
    _hold.stop()
    if _rested() and is_same(_holding[0], side) and _holding[1] == key:
        _divide_held()
    _holding = []
    if _held:
        _held = false
        return
    if open_question() != null:
        return
    var now := Time.get_ticks_msec()
    var id := "%s/%s" % [side, key]
    var twice := _last == id and now - _last_at < TWICE
    _last = "" if twice else id
    _last_at = now
    if twice and key == TroopLane.FIGURE:
        clear()
        manage.emit(side)
        return
    if twice and not key.is_empty():
        clear()
        show_details(side, key)
        return
    if is_same(side, TroopLane.EVERYONE):
        say(tr("Here you only look at all troops together. Choose a hero to move troops."))
        return
    if not chosen.is_empty() and not is_same(chosen.side, side):
        _last = ""  # the second tap of a move never opens details
        _drop(side, key)
        return
    if key == TroopLane.FIGURE:
        clear()
        say(tr("Double tap the castle to manage all armies here.") if side is Vector2i
            else tr("Double tap %s to manage all armies here.") % who(side))
        return
    if key.is_empty() or (chosen.get("troop", "") == key and is_same(chosen.get("side"), side)):
        clear()
        say("")
        return
    pick(side, key)

func pick(side: Variant, troop: String, divide := false) -> void:
    var lane: Dictionary = state.lane(state.player, side)
    if not lane.get("troops", {}).has(troop):
        return
    chosen = {"side": side, "troop": troop, "divide": divide}
    _mark(chosen)
    selected.emit()
    if lanes.filter(func(shown: TroopLane) -> bool: return shown.visible).size() < 2:
        say(tr("%s. No hero is here to take them.") % named(troop, lane.troops[troop]))
    elif divide:
        say(tr("Dividing %s. Tap a green place to choose how many go.") % SettlementSummary.troop_name(troop, ""))
    else:
        say(tr("%s, %s moves left. Tap a green place, or another tab first.") % [named(troop, lane.troops[troop]),
            MovementFormat.from_units(lane.movement[troop])])

## How many of the chosen troops the other side can take, with the reason when it is not all of them.
func most(from: Variant, to: Variant, troop: String) -> Dictionary:
    var held: int = state.lane(state.player, from).troops.get(troop, 0)
    var target: Dictionary = state.lane(state.player, to)
    @warning_ignore("integer_division")
    var fits := mini(held, maxi(0, target.capacity - target.used) / maxi(1, HeroLanes.weight(troop)))
    var leaving: int = state.can_leave(state.player, from, to, troop)
    var result := {"held": held, "leaving": leaving, "max": fits, "reason": "capacity" if fits < held else "", "short": 0}
    if held > 0 and leaving == 0:
        result.max = 0
        result.reason = "terrain"
        return result
    if fits < held:
        result.short = maxi(0, HeroLanes.weight(troop) - (target.capacity - target.used))
    for count: int in [fits, fits - 1]:
        if count <= 0:
            break
        var preview := _preview(from, to, _after(from, to, {troop: count}))
        if preview.available:
            result.max = count
            return result
        result.reason = preview.reason
    result.max = 0
    return result

# What both sides hold once `going` has left `from` and `coming` has left `to`.
func _after(from: Variant, to: Variant, going: Dictionary, coming := {}) -> Array:
    var after := [state.lane(state.player, from).troops, state.lane(state.player, to).troops]
    for change: Array in [[0, 1, going], [1, 0, coming]]:
        for troop: String in change[2]:
            after[change[0]][troop] -= change[2][troop]
            if after[change[0]][troop] == 0:
                after[change[0]].erase(troop)
            after[change[1]][troop] = after[change[1]].get(troop, 0) + change[2][troop]
    return after

func _preview(first: Variant, second: Variant, after: Array) -> Dictionary:
    return state.preview_lanes(state.player, first, second, after)

func _drop(to: Variant, key: String) -> void:
    var from: Variant = chosen.side
    var troop: String = chosen.troop
    var divide: bool = chosen.divide
    var held: int = state.lane(state.player, from).troops.get(troop, 0)
    if held == 0:
        clear()
        return
    if not divide and not key in ["", TroopLane.FIGURE, troop]:
        var back: int = state.lane(state.player, to).troops[key]
        apply(from, to, _after(from, to, {troop: held}, {key: back}),
            tr("%s and %s changed places.") % [named(troop, held), named(key, back)])
        return
    var limit := most(from, to, troop)
    if limit.max == 0:
        clear()
        say(_why({"reason": limit.reason, "side": to, "shortfall": limit.short}, _for_all(troop, limit)), true)
    elif (divide and held > 1) or limit.max < held:
        _ask_amount(from, to, troop, limit, maxi(1, mini(limit.max, held >> 1)) if divide else limit.max)
    else:
        _send(from, to, troop, held)

func _send(from: Variant, to: Variant, troop: String, count: int) -> void:
    apply(from, to, _after(from, to, {troop: count}), tr("%s went to %s.") % [named(troop, count), who(to)])

func _ask_amount(from: Variant, to: Variant, troop: String, limit: Dictionary, start: int) -> void:
    _counting = func(count: int) -> void:
        words.text = tr("Only %d of %d can go to %s.") % [limit.max, limit.held, who(to)] if limit.max < limit.held \
            else tr("From %s to %s.") % [who(from), who(to)]
        words.text += "\n" + tr("%d go, %d stay.") % [count, limit.held - count]
    ask(tr("How many %s?") % SettlementSummary.troop_name(troop, ""), "", tr("Move"),
        func() -> void: _send(from, to, troop, int(quantity.value)), limit.max, start)

## Carries out a change of two lanes. When tired troops cost others moves, the player is asked first.
func apply(first: Variant, second: Variant, after: Array, done: String) -> void:
    var preview := _preview(first, second, after)
    if not preview.available:
        clear()
        say(_why(preview), true)
        return
    if preview.tired.is_empty():
        _commit(preview, done)
        return
    var lines := PackedStringArray()
    for loss: Dictionary in preview.tired:
        var numbers := [MovementFormat.from_units(loss.before), MovementFormat.from_units(loss.after)]
        if loss.has("moving"):
            lines.append(tr("The %s you move go from %s to %s moves.") % ([SettlementSummary.troop_name(loss.troop, "")] + numbers))
        elif loss.has("army") and loss.has("troop"):
            lines.append(tr("The receiving army’s %s go from %s to %s moves.") % ([SettlementSummary.troop_name(loss.troop, "")] + numbers))
        elif loss.has("gate"):
            lines.append(tr("The garrison's %s go from %s to %s moves.") % ([SettlementSummary.troop_name(loss.troop, "")] + numbers))
        else:
            var names := PackedStringArray(state.factions[state.player].armies[loss.army].heroes.map(func(hero: Dictionary) -> String: return hero.name))
            lines.append(tr("%s can move %s now, and only %s after this.") % ([tr(" and ").join(names)] + numbers))
    lines.append(tr("This lasts until tomorrow, even if you move them back."))
    ask(tr("Tired troops"), "\n\n".join(lines), tr("Move them"), func() -> void: _commit(preview, done))

func _commit(preview: Dictionary, done: String) -> void:
    var result: Dictionary = state.change_lanes(state.player, preview)
    chosen = {}
    if result.get("success", false):
        changed.emit()
        say(done)
    else:
        changed.emit()
        say(_why(result), true)

# What the rest of a chosen stack would need, after the shortfall of one troop. A single troop needs no more words.
func _for_all(troop: String, limit: Dictionary) -> String:
    if limit.held < 2:
        return ""
    if limit.leaving < 2:
        return tr(" for one")
    var together: int = limit.short + (limit.leaving - 1) * HeroLanes.weight(troop)
    if limit.leaving < limit.held:
        return tr(" for one, %d for %d") % [together, limit.leaving]
    return tr(" for one, %d for both") % together if limit.held == 2 else tr(" for one, %d for all %d") % [together, limit.held]

func _why(refusal: Dictionary, detail := "") -> String:
    match refusal.get("reason", ""):
        "capacity": return tr("%s needs %d more leadership%s. Nothing moved.") % [titled(refusal.side), refusal.shortfall, detail]
        "terrain": return tr("Only flying troops can hold that square, so one must stay.")
        "not_adjacent", "not_local": return tr("The way between them is blocked. Nothing moved.")
        "mandatory_decision": return tr("Choose the waiting reward first.")
    return tr("They cannot go there now. Nothing moved.")

## Shows what a way of sharing out would give each side, and does it on a yes.
func propose(title: String, kind: String, first: Variant, second: Variant) -> void:
    clear()
    var now: Array = [state.lane(state.player, first), state.lane(state.player, second)]
    var after: Array = HeroLanes.plan(kind, now[0], now[1])
    if after[0] == now[0].troops and after[1] == now[1].troops:
        say(tr("Nothing would change."))
        return
    var preview := _preview(first, second, after)
    if not preview.available:
        say(_why(preview), true)
        return
    var lines := PackedStringArray()
    for index in 2:
        var held := PackedStringArray()
        for troop: String in TroopLane.ArtAssets.ranked(after[index].keys()):
            held.append(named(troop, after[index][troop]))
        lines.append(tr("%s will have %s.") % [titled([first, second][index]), ", ".join(held) if not held.is_empty() else tr("no troops")])
    ask(title, "\n\n".join(lines), tr("Do it"), func() -> void: apply(first, second, after, tr("Done.")))

func _build_question() -> void:
    question = ConfirmationDialog.new()
    question.exclusive = true
    question.transient = true
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 10)
    question.add_child(column)
    words = RealmUi.label("", 22)
    words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    words.custom_minimum_size.x = 440
    column.add_child(words)
    quantity = QuantityPicker.new()
    quantity.sentence = tr("%d of at most %d")
    quantity.minus.accessibility_name = tr("One fewer")
    quantity.plus.accessibility_name = tr("One more")
    quantity.preset_one.accessibility_name = tr("Only one")
    quantity.preset_half.accessibility_name = tr("Half")
    quantity.preset_all.accessibility_name = tr("As many as possible")
    quantity.heading.add_theme_font_size_override("font_size", 23)
    column.add_child(quantity)
    quantity.value_changed.connect(func(value: float) -> void:
        if _counting.is_valid():
            _counting.call(int(value))
            question_changed.emit())
    question.confirmed.connect(func() -> void: _answer(_yes))
    question.canceled.connect(func() -> void:
        clear()
        say(tr("Nothing moved."))
        _answer(_no))
    question.visibility_changed.connect(question_changed.emit)
    add_child(question)

func _answer(action: Callable) -> void:
    _yes = Callable()
    _no = Callable()
    question.hide()
    if action.is_valid():
        action.call()

## `count` over 0 asks for a number up to it.
func ask(title: String, text: String, answer: String, yes: Callable, count := 0, start := 1) -> void:
    _yes = yes
    question.title = title
    question.ok_button_text = answer
    quantity.visible = count > 0
    if count > 0:
        quantity.min_value = 1
        quantity.max_value = count
        quantity.value = start
        _counting.call(start)
        for button: Button in quantity.find_children("*", "Button", true, false):
            RealmUi.style_button(button, false, 23)
            button.custom_minimum_size = Vector2.ONE * CityUi.UiStyle.touch_px(over)
    else:
        _counting = Callable()
        words.text = text
    words.custom_minimum_size.x = minf(440.0, CityUi.UiStyle.room(over).x - 70.0)
    RavenDialog.ask(question, over, question.get_ok_button())
    _fit(question)

func _build_details() -> void:
    details = AcceptDialog.new()
    details.exclusive = true
    details.transient = true
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 10)
    details.add_child(column)
    details_role = RealmUi.label("", 21)
    details_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(details_role)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    column.add_child(row)
    details_art = TextureRect.new()
    details_art.custom_minimum_size = Vector2(110, 110)
    details_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    details_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    details_art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    row.add_child(details_art)
    details_text = RealmUi.label("", 21)
    row.add_child(details_text)
    dismiss_button = details.add_button(tr("Dismiss"), false, "dismiss")
    details.custom_action.connect(func(_action: StringName) -> void:
        details.hide()
        _ask_dismissal())
    details.visibility_changed.connect(question_changed.emit)
    add_child(details)

func show_details(side: Variant, troop: String) -> void:
    var everyone := is_same(side, TroopLane.EVERYONE)
    var place: TroopLane = lanes.filter(func(lane: TroopLane) -> bool: return is_same(lane.side, side)).front()
    var lane: Dictionary = place.lane
    var count: int = lane.troops[troop]
    var stats: Dictionary = Battle.TROOPS[troop]
    var pace: Dictionary = Movement.TROOPS[troop]
    _shown = {"side": side, "troop": troop, "count": count}
    details.title = named(troop, count)
    details_art.texture = place.cell(troop).art
    var lines := PackedStringArray([tr("Attack %d · Defense %d · Health %d") % [stats.attack, stats.defense, stats.hp],
        (tr("Flies, %d moves a day") if pace.get("flies", false) else tr("Walks, %d moves a day")) % pace.points])
    if not everyone:
        lines.append(tr("%s moves left today") % MovementFormat.from_units(lane.movement[troop]))
    lines.append(tr("Leadership %d each, %d together") % [HeroLanes.weight(troop), HeroLanes.weight(troop) * count])
    lines.append(tr("Power %d together") % Battle.army_power({"troops": {troop: count}, "heroes": []}).total)
    details_text.text = "\n".join(lines)
    details_role.text = Details.new().role(troop)
    details_role.visible = not details_role.text.is_empty()
    details_role.custom_minimum_size.x = minf(440.0, CityUi.UiStyle.room(over).x - 70.0)
    dismiss_button.visible = side is int
    RavenDialog.ask(details, over)
    RealmUi.style_button(dismiss_button, false, 23)
    _fit(details)

## Wrapped text knows its height only once it has a width, one frame after it is shown for the first time.
func _fit(dialog: AcceptDialog) -> void:
    await get_tree().process_frame
    if is_instance_valid(dialog) and dialog.visible:
        dialog.reset_size()
        dialog.move_to_center()

func _ask_dismissal() -> void:
    var shown := _shown
    var troop_name := SettlementSummary.troop_name(shown.troop, "")
    _counting = func(count: int) -> void:
        words.text = tr("%s leave for good and cannot be called back.") % named(shown.troop, count)
    ask(tr("Dismiss %s?") % troop_name, "", tr("Dismiss"), func() -> void:
        var count := int(quantity.value)
        var gone: bool = state.disband_troops(state.player, shown.troop, count, shown.side)
        changed.emit()
        say(tr("%s left.") % named(shown.troop, count) if gone else tr("They cannot leave now."), not gone), shown.count, 1)

func open_question() -> AcceptDialog:
    return question if question != null and question.visible else details if details != null and details.visible else null

func question_buttons() -> Array[Button]:
    if question.visible:
        var buttons: Array[Button] = [question.get_ok_button(), question.get_cancel_button()]
        if quantity.visible:
            buttons.append_array([quantity.minus, quantity.plus, quantity.preset_one, quantity.preset_half, quantity.preset_all])
        return buttons
    var shown: Array[Button] = [details.get_ok_button()]
    if dismiss_button.visible:
        shown.append(dismiss_button)
    return shown

func question_text() -> PackedStringArray:
    return PackedStringArray([question.title, words.text]) if question.visible else PackedStringArray([details.title, details_role.text, details_text.text])
