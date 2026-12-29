class_name ExchangePanel
extends MarginContainer

## All armies at one place (#888, before that #660 and #661): two lanes of troops, each with tabs for every hero in reach
## and the garrison, ways to share out, joining and parting, and the artifacts of the heroes shown. The city opens it with
## Manage, the map when heroes meet. The engine gives every limit and reason; nothing is calculated here.
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const Half = preload("res://scripts/ui/exchange_half.gd")
const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const ItemDrag = preload("res://scripts/ui/item_drag.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const TroopLane = preload("res://scripts/ui/troop_lane.gd")
const LaneMoves = preload("res://scripts/ui/lane_moves.gd")

## Width of the screen when the two lanes stand side by side.
const WIDE := 1180.0

signal finished
signal presentation_changed

var state
var shell: ResponsiveShell
var halves: Array[Half] = []
var moves: LaneMoves
var message: Label
var commands: GridContainer
var join_button: Button
var done_button: Button
var drag: ItemDrag  # artifacts; `moves` has its own for troops
var _artifact: Dictionary = {}
## What is chosen: troops {side, troop} or an artifact {kind, hero, place, id}.
var chosen: Dictionary:
    get: return moves.chosen if not moves.chosen.is_empty() else _artifact
var _anchor := 0  # the hero whose reach decides who is here
var _gate: Variant = null
var _sides: BoxContainer
var _packs: BoxContainer
var _plans := {}

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    shell.heading.text = tr("Armies here")
    # A bar that comes and goes changes the width and with it the rows' height, without end (SlotRow).
    shell.content.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
    shell.use_mockup_header(finished.emit)
    shell.use_realm_style()
    _sides = BoxContainer.new()
    _packs = BoxContainer.new()
    shell.add_header(_sides)
    message = Label.new()
    message.name = "ExchangeMessage"
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    shell.add_header(message)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation", 10)
    shell.content.add_child(column)
    commands = GridContainer.new()
    commands.name = "ShareOut"
    column.add_child(commands)
    column.add_child(_packs)
    for index in 2:
        var half := Half.new()
        half.name = "ExchangeHalf%d" % (index + 1)
        half.tapped.connect(_tapped.bind(index))
        half.tabs.chosen.connect(_show_tab.bind(index))
        half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _sides.add_child(half)
        _packs.add_child(half.pack)
        halves.append(half)
    for kind: String in ["even", "leadership", "first", "second", "fast", "swap"]:
        var button := _command("Plan_" + kind)
        button.pressed.connect(func() -> void: moves.propose(button.text, kind, halves[0].side, halves[1].side))
        _plans[kind] = button
    join_button = _command("JoinOrPart")
    join_button.pressed.connect(_join_or_part)
    done_button = Button.new()
    done_button.name = "ExchangeDone"
    done_button.text = tr("Done")
    RealmUi.style_button(done_button, true)
    done_button.pressed.connect(finished.emit)
    shell.add_action(done_button)
    moves = LaneMoves.new()
    add_child(moves)
    moves.setup(self, [halves[0].lane, halves[1].lane] as Array[TroopLane])
    moves.changed.connect(refresh)
    moves.said.connect(_say)
    moves.selected.connect(func() -> void:
        if not moves.chosen.is_empty():
            _choose({}))
    moves.manage.connect(func(_side: Variant) -> void: _say(""))
    moves.question_changed.connect(presentation_changed.emit)
    drag = ItemDrag.new()
    drag.scroll = shell.content
    drag.sources = func() -> Array: return halves[0].sources + halves[1].sources if is_visible_in_tree() else []
    drag.targets = _targets
    drag.blocked = func() -> bool: return open_question() != null
    drag.picked_up.connect(func(item: Dictionary) -> void:
        moves.clear()
        _mark(item))
    drag.released.connect(func(_item: Dictionary) -> void: _choose({}))
    drag.dropped.connect(_move_artifact)
    add_child(drag)
    visibility_changed.connect(func() -> void:
        if not is_visible_in_tree():
            drag.cancel()
            moves.cancel())
    get_window().size_changed.connect(func() -> void:
        if is_visible_in_tree():
            refresh.call_deferred())
    hide()

func _command(node_name: String) -> Button:
    var button := Button.new()
    button.name = node_name
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    commands.add_child(button)
    return button

## An army of the player and what stands beside it: another army, or the gate of a city for its garrison. Without a hero
## (0) the garrison can only be looked at. `hero_id` is the one shown first.
func open(game_state, army_id: int, with: Variant, hero_id := 0) -> void:
    state = game_state
    moves.state = state
    moves.chosen = {}
    _artifact = {}
    _anchor = 0
    _gate = null
    var armies: Dictionary = state.factions[state.player].armies
    halves[0].side = 0
    if army_id != 0:
        var heroes: Array = armies[army_id].heroes
        halves[0].side = heroes.front().id
        for hero: Dictionary in heroes:
            if hero.id == hero_id:
                halves[0].side = hero_id
        _anchor = halves[0].side
        if state.settlement_at(armies[army_id].tile).get("owner", 0) == state.player:
            _gate = armies[army_id].tile
    if with is Vector2i:
        _gate = with
    halves[1].side = with if with is Vector2i else armies[with].heroes.front().id
    show()
    refresh()
    shell.content.scroll_vertical = 0
    _say("")

func _army_of(hero_id: int) -> int:
    return state.lane(state.player, hero_id).get("army", 0)

## Every hero who can trade here: those in the city, or the army that came, and the armies in reach of it.
func _people() -> Array:
    var ids: Array = []
    var armies: Array = []
    if _gate != null:
        armies.append_array(state.army_ids_at(state.player, _gate))
        armies.sort()
    var own := _army_of(_anchor)
    if own != 0:
        if not armies.has(own):
            armies.push_front(own)
        for id: int in partner_ids(state, own):
            if not armies.has(id):
                armies.append(id)
        # Whoever is shown stays, even when an army that gave its flyers away cannot step there any more.
        var all: Dictionary = state.factions[state.player].armies
        for half: Half in halves:
            var shown := _army_of(half.side) if half.side is int else 0
            if shown != 0 and not armies.has(shown):
                var gap: Vector2i = (all[shown].tile - all[own].tile).abs()
                if maxi(gap.x, gap.y) <= 1:
                    armies.append(shown)
    for id: int in armies:
        for hero: Dictionary in state.factions[state.player].armies[id].heroes:
            ids.append(hero.id)
    return ids

func refresh() -> void:
    if state == null:
        return
    if _gate != null and state.settlement_at(_gate).get("owner", 0) != state.player:
        finished.emit()
        return
    var people := _people()
    if people.is_empty() and _gate == null or halves[0].side is int and halves[0].side != 0 and people.is_empty():
        finished.emit()
        return
    if not people.is_empty() and not people.has(_anchor):
        _anchor = people.front()
    var everyone := people + ([_gate] if _gate != null else [])
    var above := people + ([TroopLane.EVERYONE] if not people.is_empty() else [])
    halves[0].visible = not people.is_empty()
    if halves[0].visible and not above.has(halves[0].side):
        halves[0].side = people.front()
    var below := everyone.filter(func(side: Variant) -> bool: return not is_same(side, halves[0].side))
    if below.is_empty():  # everybody else has gone
        finished.emit()
        return
    if not below.any(func(side: Variant) -> bool: return is_same(side, halves[1].side)):
        halves[1].side = below.front()
    _arrange()
    if halves[0].visible:
        halves[0].show_side(state, halves[0].side, above, everyone)
    else:
        halves[0].side = 0
        halves[0].sources.clear()
        halves[0].lane.sources.clear()
        halves[0].lane.hide()
        halves[0].pack.hide()
    halves[1].show_side(state, halves[1].side, below)
    _show_commands()
    moves.marks()
    _mark(_artifact)
    presentation_changed.emit()

func _arrange() -> void:
    var view := UiStyle.room(self)
    var points := CityUi.unit(self)
    for pair: BoxContainer in [_sides, _packs]:
        pair.vertical = view.x <= view.y
        pair.add_theme_constant_override("separation", int(6 * points))
    # On a phone held sideways the line stands beside Done.
    var place: Control = shell.actions if CityUi.shallow(self) else shell.column
    if message.get_parent() != place:
        message.reparent(place, false)
        place.move_child(message, 0 if place == shell.actions else shell.content.get_index())
    message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    message.size_flags_stretch_ratio = 3.0
    message.add_theme_font_size_override("font_size", int(14 * points))
    message.custom_minimum_size.y = (20.0 if CityUi.shallow(self) else 38.0) * points  # so that a longer answer does not move the pictures

func _show_commands() -> void:
    var points := CityUi.unit(self)
    var movable: bool = halves[0].visible and halves[0].side is int
    commands.visible = movable
    if not movable:
        return
    commands.columns = 3 if commands.get_viewport_rect().size.x <= commands.get_viewport_rect().size.y else 4
    for gap: String in ["h_separation", "v_separation"]:
        commands.add_theme_constant_override(gap, int(5 * points))
    var names := [moves.who(halves[0].side), moves.who(halves[1].side)]
    _plans.even.text = tr("Split evenly")
    _plans.leadership.text = tr("Split by leadership")
    _plans.first.text = tr("All to %s") % names[0]
    _plans.second.text = tr("All to %s") % names[1]
    _plans.fast.text = tr("Fast troops to %s") % names[0]
    _plans.swap.text = tr("Swap everything")
    join_button.visible = halves[1].side is int
    join_button.text = tr("Part from %s") % names[1] if halves[0].army_id == halves[1].army_id else tr("Join with %s") % names[1]
    for button: Button in commands.get_children():
        RealmUi.style_button(button, false, int(14 * points))
        for look: String in ["normal", "hover", "pressed", "disabled", "focus"]:
            button.get_theme_stylebox(look).set_content_margin_all(3 * points)
        button.custom_minimum_size = Vector2(0, 46 * points)

func _show_tab(side: Variant, index: int) -> void:
    var before: Variant = halves[0].side
    halves[index].side = side
    if index == 0 and is_same(side, halves[1].side):
        halves[1].side = before  # the two change places
    if is_same(side, TroopLane.EVERYONE):
        moves.chosen = {}
    refresh()
    if chosen.is_empty():
        _say("")

## Own armies that can trade with this one in both directions.
static func partner_ids(game_state, army_id: int) -> Array[int]:
    var ids: Array[int] = []
    for id: int in game_state.factions[game_state.player].armies:
        if game_state.can_exchange(game_state.player, army_id, id):
            ids.append(id)
    return ids

## Where this artifact can go: [{control, half, key}].
func _targets(item: Dictionary) -> Array:
    var result := []
    if item.is_empty():
        return result
    for index in 2:
        if halves[index].hero.is_empty():
            continue  # a garrison carries nothing
        for key: Array in halves[index].zones:
            var home: bool = halves[index].hero.id == item.hero
            if key[0] == "backpack" and not (home and item.place == "backpack") \
                    or key[0] == "slot" and key[1] == Artifacts.ITEMS[item.id].slot and not (home and item.place == key[1]):
                result.append({"control": halves[index].zones[key], "half": index, "key": key})
    return result

func _tapped(kind: String, key: Variant, item: Dictionary, index: int) -> void:
    if kind == "page":
        refresh()
        return
    moves.clear()
    if not _artifact.is_empty() and item != _artifact:
        for target: Dictionary in _targets(_artifact):
            if target.half == index and target.key == [kind, key]:
                _move_artifact(_artifact, target)
                return
    _choose({} if item == _artifact else item)
    if _artifact.is_empty():
        _say("")
        return
    # The place that takes it on the other hero comes into view, so the second tap needs no scrolling.
    for target: Dictionary in _targets(item):
        if target.half != index and target.key[0] == "slot":
            shell.content.ensure_control_visible.call_deferred(target.control)
    var artifact: Dictionary = Artifacts.ITEMS[item.id]
    _say((tr("%s · Crown relic · %s") if artifact.ultimate else "%s · %s") % [tr(artifact.name), tr(artifact.description)])

func _choose(item: Dictionary) -> void:
    _artifact = item
    _mark(item)

func _mark(item: Dictionary) -> void:
    var targets := _targets(item)
    for index in 2:
        halves[index].mark(item, targets.filter(func(target: Dictionary) -> bool: return target.half == index)
            .map(func(target: Dictionary) -> Array: return target.key))

func choose_troop(side: Variant, troop: String) -> void:
    moves.pick(side, troop)

func _move_artifact(item: Dictionary, target: Dictionary) -> void:
    var receiver: Dictionary = halves[target.half].hero
    var to_place: String = target.key[1] if target.key[0] == "slot" else "backpack"
    var preview: Dictionary = state.preview_artifact(state.player, item.hero, item.place, receiver.id, to_place, item.id)
    var result: Dictionary = state.change_artifact(state.player, item.hero, item.place, receiver.id, to_place, item.id, preview)
    _choose({})
    if not result.get("success", false):
        match result.get("reason", ""):
            "capacity": _say(tr("%s must stay: the troops need its leadership. Free %d first.") % [
                tr(Artifacts.ITEMS[preview.artifact].name), preview.shortfall], true)
            "not_adjacent": _say(tr("The way between the two heroes is blocked."), true)
            "mandatory_decision": _say(tr("Choose the waiting reward first."), true)
            _: _say(tr("That change is not allowed here."), true)
        return
    refresh()
    _say((tr("%s now wears %s.") % [receiver.name, tr(Artifacts.ITEMS[item.id].name)]) if to_place != "backpack"
        else tr("%s is now in %s's backpack.") % [tr(Artifacts.ITEMS[item.id].name), receiver.name])

## Two armies become one, or the hero below leaves with their own troops. Nobody's troops change hands.
func _join_or_part() -> void:
    moves.clear()
    var ids := [halves[0].army_id, halves[1].army_id]
    var other: Dictionary = halves[1].hero
    var armies: Dictionary = state.factions[state.player].armies
    if ids[0] == ids[1]:
        var army: Dictionary = armies[ids[0]]
        var part: Dictionary = state.own_split(state.player, ids[0], [other.id], army.tile)
        var result: Dictionary = part
        if part.available:
            var batches: Dictionary = part.departing_origins
            result = state.split(state.player, ids[0], [other.id], batches, army.tile,
                state.preview_split(state.player, ids[0], [other.id], batches, army.tile))
        refresh()
        _say(tr("%s now travels alone.") % other.name if result.get("success", false) else tr("They cannot part here."), not result.get("success", false))
        return
    var preview: Dictionary = state.preview_merge(state.player, ids[1], ids[0])
    if not preview.available:
        _say(tr("At most three heroes can travel together.") if preview.reason == "hero_limit" else tr("They cannot join here."), true)
        return
    var join := func() -> void:
        var result: Dictionary = state.merge(state.player, ids[1], ids[0], preview)
        refresh()
        _say(tr("They now travel as one army.") if result.get("success", false) else tr("They cannot join here."), not result.get("success", false))
    var both := [armies[ids[0]], armies[ids[1]]]
    var spent := Movement.greater_spent(both[0].movement_spent, both[1].movement_spent)
    for army: Dictionary in both:
        if Movement.greater_spent(army.movement_spent, spent) != army.movement_spent:
            moves.ask(tr("Join armies"), tr("%s has more moves left. Together they are as tired as the other army until tomorrow, even if they part again.") %
                tr(" and ").join(PackedStringArray(army.heroes.map(func(hero: Dictionary) -> String: return hero.name))), tr("Join"), join)
            return
    join.call()

func _say(text: String, refused := false) -> void:
    if text.is_empty():
        text = tr("No hero is in the city, so these troops stay where they are.") if not halves[0].visible \
            else tr("All troops here together, only to look at. Choose a hero to move troops.") if is_same(halves[0].side, TroopLane.EVERYONE) \
            else moves.idle_text()
    message.text = text
    message.add_theme_color_override("font_color", RealmUi.BAD if refused else RealmUi.TEXT)
    presentation_changed.emit()

## The dialog that covers the screen, for the browser's list of controls.
func open_question() -> AcceptDialog:
    return moves.open_question()

func question_buttons() -> Array[Button]:
    return moves.question_buttons()

func question_text() -> PackedStringArray:
    return moves.question_text()

func visible_text() -> PackedStringArray:
    var lines := PackedStringArray()
    for half: Half in halves:
        for label: Label in [half.lane.heading, half.lane.leadership, half.lane.power, half.facts]:
            if label.is_visible_in_tree():
                lines.append(label.text)
    lines.append(message.text)
    return lines
