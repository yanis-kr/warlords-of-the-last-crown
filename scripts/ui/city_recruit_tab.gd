extends VBoxContainer

## Recruit tab (TAD v0.13 7.1, v0.15 9.9): one row per troop type and a fixed purchase summary (`footer`, placed under
## the scroll area by the city screen). The hero in the city takes the troops first, the garrison the rest. Every number,
## limit, split and purchase comes from preview_recruit_split / recruit_split.
signal purchased(message: String)
signal building_requested(building: String)
signal changed

var _details_text := preload("res://scripts/ui/recruitment_details.gd").new()
const Production = preload("res://scripts/core/production.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Movement = preload("res://scripts/core/movement.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const HOLD_SECONDS := 0.4
const REPEAT_SECONDS := 0.09

class Row extends PanelContainer:
    var info: Button
    var details: Label
    var portrait: TextureRect
    var title: Label
    var supply: Label
    var size_icon: HeroIcon
    var size_label: Label
    var cost: HBoxContainer
    var controls: HBoxContainer
    var minus: Button
    var plus: Button
    var most: Button
    var count: Label
    var visit: Button

## What the hero, or the garrison, gets out of this order.
class ArmyBox extends Button:
    var title: Label
    var place: Label  # "+1 1/2": the rest of a merged army and the position; a long name never cuts it
    var crown: HeroIcon
    var room: Label
    var troops: HFlowContainer

    func _init() -> void:
        size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var margin := MarginContainer.new()
        margin.name = "Margin"
        margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
        margin.set_anchors_preset(Control.PRESET_FULL_RECT)
        add_child(margin)
        var column := VBoxContainer.new()
        column.name = "Column"
        column.mouse_filter = Control.MOUSE_FILTER_IGNORE
        margin.add_child(column)
        title = CityUi.label("", 14, RealmUi.TEXT, true)
        title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        place = CityUi.label("", 14, RealmUi.TEXT, true)
        var head := HBoxContainer.new()
        head.mouse_filter = Control.MOUSE_FILTER_IGNORE
        column.add_child(head)
        head.add_child(title)
        head.add_child(place)
        room = CityUi.label("", 13)
        room.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var line := HBoxContainer.new()
        line.mouse_filter = Control.MOUSE_FILTER_IGNORE
        column.add_child(line)
        crown = HeroIcon.make("leadership", 13)
        line.add_child(crown)
        line.add_child(room)
        troops = HFlowContainer.new()
        troops.mouse_filter = Control.MOUSE_FILTER_IGNORE
        column.add_child(troops)
        # A button does not grow with what it holds.
        margin.minimum_size_changed.connect(func() -> void: custom_minimum_size = margin.get_combined_minimum_size())

var state
var gate := Vector2i.ZERO
var army_id := 0  # the army served first; 0 when no hero is here
var quantities: Dictionary = {}
var preview: Dictionary = {}
var rows: Dictionary = {}
var footer: PanelContainer
var hero_side: ArmyBox
var garrison_side: ArmyBox
var sides: HBoxContainer
var footer_box: BoxContainer
var note: Label
var totals: Label
var remaining: Label
var recruit_button: Button
var select_button: Button
var focus_troop := ""
var _message := ""  # what the last purchase or refusal said; the next change of the order replaces it
var _repeat: Timer
var _step := Callable()
var _repeated := false

func _init() -> void:
    name = "RecruitList"
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    footer = PanelContainer.new()
    footer.name = "RecruitSummary"

func _ready() -> void:
    _repeat = Timer.new()
    _repeat.timeout.connect(func() -> void:
        _repeated = true
        _repeat.wait_time = REPEAT_SECONDS
        _step.call())
    add_child(_repeat)
    for troop: String in Production.LINES:
        rows[troop] = _build_row(troop)
    footer_box = BoxContainer.new()
    footer_box.vertical = true
    footer.add_child(footer_box)
    sides = HBoxContainer.new()
    sides.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer_box.add_child(sides)
    hero_side = ArmyBox.new()
    hero_side.name = "RecruitHero"
    hero_side.pressed.connect(_next_army)
    garrison_side = ArmyBox.new()
    garrison_side.name = "RecruitGarrison"
    for side: ArmyBox in [hero_side, garrison_side]:
        sides.add_child(side)
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.alignment = BoxContainer.ALIGNMENT_CENTER
    footer_box.add_child(box)
    note = CityUi.label("", 13, RealmUi.GOLD)
    note.name = "RecruitNote"
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(note)
    var sums := HBoxContainer.new()
    box.add_child(sums)
    totals = CityUi.label("", 16, RealmUi.TEXT, true)
    totals.name = "RecruitTotals"
    totals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sums.add_child(totals)
    remaining = CityUi.label("", 14)
    remaining.name = "RecruitRemaining"
    sums.add_child(remaining)
    var buttons := HBoxContainer.new()
    buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer_box.add_child(buttons)
    select_button = Button.new()
    select_button.name = "RecruitSelectAll"
    select_button.pressed.connect(_select_everything)
    recruit_button = Button.new()
    recruit_button.name = "RecruitOrder"
    recruit_button.pressed.connect(_commit)
    for button: Button in [select_button, recruit_button]:
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        buttons.add_child(button)
    recruit_button.size_flags_stretch_ratio = 2.0

func _build_row(troop: String) -> Row:
    var row := Row.new()
    row.name = "Recruit_" + troop
    row.mouse_filter = Control.MOUSE_FILTER_PASS
    row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_child(row)
    var line := BoxContainer.new()
    line.mouse_filter = Control.MOUSE_FILTER_PASS
    row.add_child(line)
    var head := HBoxContainer.new()
    head.mouse_filter = Control.MOUSE_FILTER_PASS
    head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.add_child(head)
    row.portrait = CityUi.picture(null, 0, 0)
    row.portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    row.portrait.clip_contents = true
    head.add_child(row.portrait)
    row.info = Button.new()
    row.info.toggle_mode = true
    row.info.flat = true
    row.info.mouse_filter = Control.MOUSE_FILTER_PASS
    row.info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    row.portrait.add_child(row.info)
    var badge := CityUi.label(tr("Info"), 12, RealmUi.GOLD, true)
    badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.add_theme_stylebox_override("normal", CityUi.box(RealmUi.PAGE, RealmUi.GOLD, 1, 3, 1))
    row.info.add_child(badge)
    badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
    row.details = CityUi.label("", 14, RealmUi.TEXT)
    row.details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    row.details.add_theme_stylebox_override("normal", CityUi.box(RealmUi.PAGE, RealmUi.EDGE, 1, 6, 6))
    row.details.hide()
    add_child(row.details)
    row.info.toggled.connect(func(expanded: bool) -> void:
        row.details.visible = expanded
        badge.text = tr("Hide") if expanded else tr("Info"))
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_PASS
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 1)
    head.add_child(column)
    row.title = CityUi.label("", 15, RealmUi.TEXT, true)
    row.title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # a long name never widens the page
    column.add_child(row.title)
    row.cost = HBoxContainer.new()
    row.cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(row.cost)
    # What one troop takes of a hero's leadership, and the same of a garrison's room; then the next supply.
    var last := HBoxContainer.new()
    last.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(last)
    row.size_icon = HeroIcon.make("leadership", 12)
    last.add_child(row.size_icon)
    row.size_label = CityUi.label(str(Movement.TROOPS[troop].leadership), 12, RealmUi.TEXT, true)
    row.size_label.name = "Size_" + troop
    row.size_label.accessibility_name = size_words(troop)
    last.add_child(row.size_label)
    row.supply = CityUi.label("", 12, RealmUi.QUIET)
    last.add_child(row.supply)
    row.controls = HBoxContainer.new()
    row.controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    line.add_child(row.controls)
    row.minus = _control(row.controls, "−", "Less" + troop, func() -> void: _tapped(troop, -1))
    row.count = CityUi.label("0", 18, RealmUi.TEXT, true)
    row.count.name = "Count_" + troop
    row.count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    row.controls.add_child(row.count)
    row.plus = _control(row.controls, "+", "More" + troop, func() -> void: _tapped(troop, 1))
    row.most = _control(row.controls, tr("Max"), "Max" + troop, func() -> void: _maximum(troop))
    for button: Button in [row.minus, row.plus]:
        button.button_down.connect(func() -> void:
            _repeated = false
            _step = _add.bind(troop, 1 if button == row.plus else -1)
            _repeat.start(HOLD_SECONDS))
        button.button_up.connect(func() -> void:
            _repeat.stop()
            set_deferred("_repeated", false))  # after this release's own "pressed"
    row.visit = Button.new()
    row.visit.name = "Visit" + troop
    row.visit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.visit.mouse_filter = Control.MOUSE_FILTER_PASS
    row.visit.pressed.connect(func() -> void: building_requested.emit(Production.LINES[troop].building))
    line.add_child(row.visit)
    return row

func size_words(troop: String) -> String:
    return tr("Each takes %d leadership or garrison room") % Movement.TROOPS[troop].leadership

## A tap on minus or plus. A hold has already counted by the time the finger lifts.
func _tapped(troop: String, step: int) -> void:
    if not _repeated:
        _add(troop, step)

func _control(parent: Container, text: String, node_name: String, action: Callable) -> Button:
    var button := Button.new()
    button.name = node_name
    button.text = text
    button.mouse_filter = Control.MOUSE_FILTER_PASS
    button.pressed.connect(func() -> void:
        action.call())
    parent.add_child(button)
    return button

func open(game_state, tile: Vector2i, troop := "") -> void:
    for row: Row in rows.values():
        row.info.button_pressed = false
    state = game_state
    gate = tile
    army_id = state.visiting_army_id(gate)
    focus_troop = troop
    quantities.clear()
    _repeat.stop()  # a finger still on + does not count on in another city
    _message = ""
    refresh()

func city() -> Dictionary:
    return state.settlement_at(gate)

## The player's armies at this gate: the one the map has selected first, then the others.
func _armies() -> Array[int]:
    var found: Array[int] = []
    var first: int = state.visiting_army_id(gate)
    if first != 0:
        found.append(first)
        for id: int in state.factions[state.player].armies:
            if id != first and state.factions[state.player].armies[id].tile == gate:
                found.append(id)
    return found

## Serves the next army in the city. The order stays and is divided again; the map keeps its selection.
func _next_army() -> void:
    var here := _armies()
    if here.size() < 2:
        return
    army_id = here[(here.find(army_id) + 1) % here.size()]
    _message = ""
    if not quantities.is_empty() and not state.preview_recruit_split(state.player, gate, army_id, quantities).available:
        quantities.clear()
        _message = tr("The order does not fit with %s. Choose again.") % _army_name()
    refresh()

func _army_name() -> String:
    var others: int = state.factions[state.player].armies.get(army_id, {}).get("heroes", []).size() - 1
    return _hero_name() + (" +%d" % others if others > 0 else "")

func _hero_name() -> String:
    var heroes: Array = state.factions[state.player].armies.get(army_id, {}).get("heroes", [])
    return tr("Army") if heroes.is_empty() else str(heroes.front().name)

func _line(troop: String) -> Dictionary:
    for line: Dictionary in preview.get("lines", []):
        if line.troop == troop:
            return line
    return {}

func _choose(troop: String, count: int) -> void:
    if count < 0 or count > int(_line(troop).get("maximum", 0)):
        return
    quantities[troop] = count
    _message = ""
    refresh()

func _add(troop: String, step: int) -> void:
    _choose(troop, int(quantities.get(troop, 0)) + step)

func _maximum(troop: String) -> void:
    _choose(troop, int(_line(troop).get("maximum", 0)))

func _all_selected() -> bool:
    return _count() > 0 and preview.lines.all(func(line: Dictionary) -> bool: return line.selected == line.maximum)

## Fills the rows with everything the engine would sell, or empties them again. Nothing is spent.
func _select_everything() -> void:
    _message = ""
    if _all_selected():
        quantities.clear()
    else:
        var offer: Dictionary = state.preview_recruit_split(state.player, gate, army_id)
        if offer.available:
            quantities = offer.quantities.duplicate()
            _reveal_selection.call_deferred()
    refresh()

## Where the list has to scroll, the first troop just filled in comes into view, so the order can be read before paying.
func _reveal_selection() -> void:
    var holder := get_parent()
    while holder != null and not holder is ScrollContainer:
        holder = holder.get_parent()
    if holder == null or not is_visible_in_tree():
        return
    for troop: String in rows:
        if int(quantities.get(troop, 0)) > 0:
            (holder as ScrollContainer).ensure_control_visible(rows[troop])
            return

func _commit() -> void:
    if not preview.get("available", false):
        return
    var bought := preview
    var result: Dictionary = state.recruit_split(state.player, gate, army_id, preview)
    quantities.clear()
    if result.get("success", false):
        var parts := PackedStringArray()
        if bought.hero.get("cost", 0) > 0:
            parts.append(tr("%d joined %s") % [_sum(bought.hero.quantities), _army_name()])
        if bought.garrison.cost > 0:
            parts.append(tr("%d joined the garrison") % _sum(bought.garrison.quantities))
        _message = ", ".join(parts) + "."
        purchased.emit(_message)
        return
    _message = tr("Nothing was bought. Finish the decision waiting on the map first.") if result.get("reason", "") == "mandatory_decision" else tr("The city changed, so nothing was bought. Choose again.")
    refresh()

func _count() -> int:
    return _sum(quantities)

func _sum(amounts: Dictionary) -> int:
    var sum := 0
    for troop: String in amounts:
        sum += int(amounts[troop])
    return sum

func refresh() -> void:
    var site := city()
    if site.is_empty():
        return
    var points := CityUi.unit(self)
    var occupied := Economy.is_occupied(site)
    var here := _armies()
    if army_id not in here and (army_id != 0 or not here.is_empty()):
        army_id = 0 if here.is_empty() else here.front()
        quantities.clear()
    preview = state.preview_recruit_split(state.player, gate, army_id, quantities)
    if not preview.available and not quantities.is_empty():
        quantities.clear()
        preview = state.preview_recruit_split(state.player, gate, army_id, quantities)
    add_theme_constant_override("separation", int((2 if CityUi.compact(self) else 4) * points))
    for troop: String in rows:
        _show_row(rows[troop], troop, site, occupied, points)
    _show_footer(site, here, occupied, points)
    changed.emit()

func _show_row(row: Row, troop: String, site: Dictionary, occupied: bool, points: float) -> void:
    var made: Dictionary = Production.LINES[troop]
    var stock: Dictionary = site.get("production", {}).get(troop, {})
    var built: bool = site.buildings.has(made.building) and not stock.is_empty()
    var reserve := int(stock.get("reserve", 0))
    var chosen := int(quantities.get(troop, 0))
    var focused := focus_troop == troop
    var tight := CityUi.compact(self)
    row.add_theme_stylebox_override("panel", CityUi.box(RealmUi.PLATE if chosen > 0 else (RealmUi.PLATE_DOWN if built else RealmUi.PAGE),
        RealmUi.GOLD if chosen > 0 or focused else RealmUi.EDGE, int((3 if focused or chosen > 0 else 2) * points), int(8 * points), (1.5 if tight else 3.0) * points))
    row.custom_minimum_size.y = (47 if tight else 52) * points
    row.title.get_parent().add_theme_constant_override("separation", int(-2 * points) if tight else 1)
    var line_box: BoxContainer = row.get_child(0)
    line_box.vertical = CityUi.narrow(self)
    row.controls.alignment = BoxContainer.ALIGNMENT_END
    line_box.get_child(0).add_theme_constant_override("separation", int(5 * points))
    line_box.add_theme_constant_override("separation", int(3 * points))
    row.portrait.texture = ArtAssets.troop_portrait(troop, site.civilization)
    # The smallest iPhones give the picture less, so that "Ballista Squads" is whole.
    var slim := UiStyle.room(self).x / points < 389.0
    row.portrait.custom_minimum_size = Vector2(44 if slim else 50, 44) * points
    row.portrait.material = null if built else CityUi.grey_material()
    row.title.text = SettlementSummary.troop_name(troop, site.civilization)
    row.info.get_child(0).add_theme_font_size_override("font_size", int(12 * points))
    row.info.accessibility_name = tr("Details for %s") % row.title.text
    row.details.add_theme_font_size_override("font_size", int(14 * points))
    row.details.text = _details(troop)
    row.minus.accessibility_name = tr("Fewer %s") % row.title.text
    row.plus.accessibility_name = tr("More %s") % row.title.text
    row.plus.accessibility_description = size_words(troop)
    row.most.accessibility_name = tr("Max %s") % row.title.text
    row.title.add_theme_font_size_override("font_size", int((14 if slim else 15) * points))
    row.title.add_theme_color_override("font_color", RealmUi.TEXT if built else RealmUi.QUIET)
    CityUi.clear(row.cost)
    row.cost.add_theme_constant_override("separation", int(7 * points))
    row.cost.add_child(CityUi.price(made.price, 13 * points))
    if built:
        row.cost.add_child(CityUi.label(tr("%d ready") % reserve if reserve > 0 else tr("None ready"), 13 * points, RealmUi.GOOD if reserve > 0 else RealmUi.BAD, true))
    else:
        row.cost.add_child(CityUi.label(tr("Needs %s") % made.building, 13 * points, RealmUi.QUIET))
    row.supply.visible = built
    row.supply.get_parent().add_theme_constant_override("separation", int(3 * points))
    row.size_icon.custom_minimum_size = Vector2(12, 12) * points
    row.size_label.add_theme_font_size_override("font_size", int(12 * points))
    row.supply.add_theme_font_size_override("font_size", int(12 * points))
    row.supply.add_theme_color_override("font_color", RealmUi.TEXT)
    var left := int(stock.get("days_remaining", 0))
    if occupied:
        row.supply.text = tr("Paused")
    elif reserve >= int(made.cap):
        row.supply.text = tr("Full")
    else:
        row.supply.text = tr("+%d in %s") % [mini(made.batch, int(made.cap) - reserve), CityUi.days_text(left)]
    row.controls.visible = built and reserve > 0
    row.controls.add_theme_constant_override("separation", int(3 * points))
    row.count.text = str(chosen)
    row.count.custom_minimum_size.x = (21 if slim else 25) * points
    row.count.add_theme_font_size_override("font_size", int(18 * points))
    for button: Button in [row.minus, row.plus, row.most]:
        RealmUi.style_button(button, false, int((14 if button == row.most else 22) * points))
        for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
            button.get_theme_stylebox(style).set_content_margin_all(2 * points)
        button.get_theme_stylebox("focus").set_expand_margin_all(2)
        button.custom_minimum_size = Vector2(44, 44) * points
    row.minus.disabled = chosen <= 0
    # The engine's limit for the whole order, so a button is live exactly when a tap would add a troop.
    var can_add: bool = chosen < int(_line(troop).get("maximum", 0))
    row.plus.disabled = not can_add
    row.most.disabled = not can_add
    row.visit.visible = not built
    row.visit.text = tr("View")
    row.visit.accessibility_name = tr("View %s") % made.building
    RealmUi.style_button(row.visit, false, int(14 * points))
    row.visit.custom_minimum_size = Vector2(64, 44) * points

func _details(troop: String) -> String:
    var lines := PackedStringArray([_details_text.describe(troop)])
    var line := _line(troop)
    if line.is_empty() or not preview.available or line.exclusion == "production_unavailable":
        return "\n".join(lines)
    lines.append(tr("Ready %d · Max %d in this order") % [line.reserve, line.maximum])
    var limits := PackedStringArray()
    if "stock" in line.limits:
        limits.append(tr("stock"))
    if "gold" in line.limits:
        limits.append(tr("gold"))
    if "room" in line.limits:
        limits.append(tr("room"))
    lines.append(tr("Limited by %s") % ", ".join(limits))
    if line.selected > 0:
        lines.append(_details_text.stack(line))
        lines.append(tr("To hero %d · To garrison %d") % [line.hero, line.garrison])
    if preview.total_cost > 0:
        lines.append(tr("Whole order · Gold %d to %d") % [preview.gold, preview.gold_remaining])
        if preview.hero.get("cost", 0) > 0:
            lines.append(_details_text.changes(preview.hero))
        if preview.garrison.cost > 0:
            lines.append(_details_text.changes(preview.garrison))
    return "\n".join(lines)

func _show_footer(site: Dictionary, here: Array[int], occupied: bool, points: float) -> void:
    footer.add_theme_stylebox_override("panel", CityUi.box(RealmUi.PAGE, RealmUi.GOLD, 2, int(8 * points), 7 * points))
    footer_box.vertical = not CityUi.shallow(self)
    footer_box.add_theme_constant_override("separation", int((10 if not footer_box.vertical else (3 if CityUi.compact(self) else 5)) * points))
    sides.size_flags_stretch_ratio = 1.0 if footer_box.vertical else 1.4
    footer_box.get_child(1).add_theme_constant_override("separation", int(2 * points))
    sides.add_theme_constant_override("separation", int(5 * points))
    var hero: Dictionary = preview.hero
    hero_side.visible = not hero.is_empty()
    if not hero.is_empty():
        var place := PackedStringArray()
        var others: int = state.factions[state.player].armies[army_id].heroes.size() - 1
        if others > 0:
            place.append("+%d" % others)
        if here.size() > 1:
            place.append("%d/%d" % [here.find(army_id) + 1, here.size()])
        _show_side(hero_side, "1 · " + _hero_name(), " ".join(place), tr("Leadership"), hero, tr("Gets troops first"), tr("Over leadership"), points)
        if here.size() > 1:
            hero_side.accessibility_name += ". " + tr("Shows the next army in the city")
    _show_side(garrison_side, tr("Garrison") if hero.is_empty() else "2 · " + tr("Garrison"), "", tr("Room"), preview.garrison,
        tr("The crown: room one troop takes") if hero.is_empty() else tr("Gets the rest"), tr("Over its room"), points)
    # Only a hero's box with another army behind it answers a tap.
    hero_side.disabled = here.size() < 2
    garrison_side.disabled = true
    var count := _count()
    totals.text = tr("%d selected") % count
    totals.visible = footer_box.vertical  # in landscape the button beside it says the number
    totals.add_theme_font_size_override("font_size", int(16 * points))
    remaining.text = tr("%d gold left") % int(preview.gold_remaining)
    remaining.accessibility_name = tr("Treasury after purchase")
    remaining.add_theme_font_size_override("font_size", int(15 * points))
    note.add_theme_font_size_override("font_size", int(13 * points))
    note.text = _message if not _message.is_empty() else _advice(site, occupied)
    note.visible = not note.text.is_empty()
    RealmUi.style_button(select_button, false, int(16 * points))
    RealmUi.style_button(recruit_button, true, int(17 * points))
    select_button.text = tr("Clear") if _all_selected() else tr("Select all")
    select_button.disabled = count == 0 and not preview.lines.any(func(line: Dictionary) -> bool: return line.maximum > 0)
    recruit_button.text = tr("Choose troops") if count == 0 else tr("Recruit %d · %d gold") % [count, int(preview.total_cost)]
    recruit_button.disabled = count == 0
    for button: Button in [recruit_button, select_button]:
        button.custom_minimum_size.y = 48 * points

func _show_side(side: ArmyBox, title: String, place: String, room_name: String, part: Dictionary, idle: String, over: String, points: float) -> void:
    var skin := CityUi.box(RealmUi.PLATE, RealmUi.GOLD if part.cost > 0 else RealmUi.EDGE, int(2 * points), int(8 * points), 0)
    for style: String in ["normal", "hover", "pressed", "disabled"]:
        side.add_theme_stylebox_override(style, skin)
    side.get_node("Margin").custom_minimum_size.y = 44 * points
    for edge: String in ["left", "right"]:
        side.get_node("Margin").add_theme_constant_override("margin_" + edge, int(7 * points))
    for edge: String in ["top", "bottom"]:
        side.get_node("Margin").add_theme_constant_override("margin_" + edge, int(3 * points))
    side.get_node("Margin/Column").add_theme_constant_override("separation", 0)
    side.title.text = title
    side.place.text = place
    side.place.visible = not place.is_empty()
    side.place.get_parent().add_theme_constant_override("separation", int(4 * points))
    for label: Label in [side.title, side.place]:
        label.add_theme_font_size_override("font_size", int(14 * points))
    var full: bool = part.capacity_after >= part.capacity
    var numbers := "%d/%d" % [part.capacity_after, part.capacity]
    # Small boxes show the crown and the numbers, never a number cut in half.
    var small := CityUi.narrow(self) or CityUi.shallow(self)
    side.room.text = numbers if small else room_name + " " + numbers
    # There the box is never narrower than its numbers, whatever the button beside it needs. A hero's name may be cut.
    side.room.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if small else TextServer.OVERRUN_TRIM_ELLIPSIS
    side.title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if small and side == garrison_side else TextServer.OVERRUN_TRIM_ELLIPSIS
    side.title.custom_minimum_size.x = 45 * points if small and side == hero_side else 0.0
    side.room.add_theme_font_size_override("font_size", int(13 * points))
    side.crown.custom_minimum_size = Vector2(13, 13) * points
    side.crown.get_parent().add_theme_constant_override("separation", int(3 * points))
    side.room.add_theme_color_override("font_color", RealmUi.BAD if part.capacity_after > part.capacity else (RealmUi.GOLD if full else RealmUi.TEXT))
    CityUi.clear(side.troops)
    side.troops.add_theme_constant_override("h_separation", int(5 * points))
    side.troops.add_theme_constant_override("v_separation", 0)
    var spoken := PackedStringArray()
    for troop: String in part.quantities:
        var joining := int(part.quantities[troop])
        if joining == 0:
            continue
        spoken.append("%d %s" % [joining, CityUi.counted(rows[troop].title.text, joining)])
        var pair := HBoxContainer.new()
        pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pair.add_theme_constant_override("separation", int(2 * points))
        pair.add_child(CityUi.picture(rows[troop].portrait.texture, 17 * points, 17 * points))
        pair.add_child(CityUi.label(str(joining), 13 * points, RealmUi.TEXT, true))
        side.troops.add_child(pair)
    if spoken.is_empty():
        var words := over if part.capacity_after > part.capacity else (tr("Full") if full else idle)
        side.troops.add_child(CityUi.label(words, 12 * points, RealmUi.QUIET))
        spoken.append(words)
    side.accessibility_name = "%s. %s %s. %s" % [(title + " " + place).strip_edges(), room_name, numbers, ", ".join(spoken)]

## One or two names; more would crowd out the rows, whose plus buttons show which troops are meant.
func _names(troops: PackedStringArray) -> String:
    return ", ".join(troops) if troops.size() < 3 else tr("troops")

## The one or two things worth knowing about this order before paying.
func _advice(site: Dictionary, occupied: bool) -> String:
    if occupied:
        return tr("City occupied. Recruiting resumes on Day %d.") % Economy.resume_day(site, state.day)
    if CityUi.reserve_total(site) == 0:
        return tr("No troops are ready to recruit.")
    var said := PackedStringArray()
    var hero: Dictionary = preview.hero
    if hero.is_empty():
        said.append(tr("No hero here. Troops join the garrison."))
    elif hero.movement_after < hero.movement_before:
        said.append(tr("%s will move %d a day, not %d.") % [_army_name(), hero.movement_after, hero.movement_before])
    var slower := not said.is_empty() and not hero.is_empty()  # then the rest is brief, to stay on one line
    var garrison: Dictionary = preview.garrison
    var short := {"capacity": PackedStringArray(), "gold": PackedStringArray(), "pushes": PackedStringArray()}
    for line: Dictionary in preview.get("lines", []):
        if line.selected == line.maximum and short.has(line.exclusion):
            # The garrison has room for one, but it would join the hero and send smaller troops there instead.
            var pushes: bool = line.exclusion == "capacity" and garrison.capacity - garrison.capacity_after >= Movement.TROOPS[line.troop].leadership
            short["pushes" if pushes else line.exclusion].append(rows[line.troop].title.text)
    if not short.capacity.is_empty():
        if garrison.capacity_after >= garrison.capacity and (hero.is_empty() or hero.capacity_after >= hero.capacity):
            said.append(tr("The garrison is full.") if hero.is_empty() else tr("Both are full.") if slower else tr("%s and the garrison are full.") % _army_name())
        else:
            said.append(tr("Room is short.") if slower else tr("No room for more %s.") % _names(short.capacity))
    if not short.pushes.is_empty():
        said.append(tr("More %s would push smaller troops out.") % _names(short.pushes))
    if not short.gold.is_empty():
        said.append(tr("Gold is short.") if slower else tr("Not enough gold for more %s.") % _names(short.gold))
    if said.is_empty() and _count() == 0:
        return tr("The crown: leadership or room one troop takes")
    return " ".join(said)
