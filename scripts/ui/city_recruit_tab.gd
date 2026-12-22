extends VBoxContainer

## Recruit tab (TAD v0.13 7.1): one row per troop type and a fixed purchase summary (`footer`, placed under the scroll
## area by the city screen). Every number, limit and purchase comes from preview_recruit_all / recruit_all.
signal purchased(message: String)
signal building_requested(building: String)
signal changed

const Production = preload("res://scripts/core/production.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Movement = preload("res://scripts/core/movement.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const HOLD_SECONDS := 0.4
const REPEAT_SECONDS := 0.09

class Row extends PanelContainer:
    var portrait: TextureRect
    var title: Label
    var supply: Label
    var cost: HBoxContainer
    var controls: HBoxContainer
    var minus: Button
    var plus: Button
    var most: Button
    var count: Label
    var visit: Button

var state
var gate := Vector2i.ZERO
var destination := 0
var quantities: Dictionary = {}
var preview: Dictionary = {}
var rows: Dictionary = {}
var footer: PanelContainer
var garrison_button: Button
var army_button: Button
var destination_row: HBoxContainer
var footer_box: BoxContainer
var note: Label
var totals: Label
var remaining: Label
var recruit_selected: Button
var recruit_everything: Button
var focus_troop := ""
var blocked: Dictionary = {}  # why some rows cannot take one more: "gold", "capacity"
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
    destination_row = HBoxContainer.new()
    destination_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer_box.add_child(destination_row)
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.alignment = BoxContainer.ALIGNMENT_CENTER
    footer_box.add_child(box)
    garrison_button = _destination_button("RecruitToGarrison", 0)
    army_button = _destination_button("RecruitToArmy", 1)
    note = CityUi.label("", 13, RavenTheme.BRASS_LIGHT)
    note.name = "RecruitNote"
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(note)
    var sums := HBoxContainer.new()
    box.add_child(sums)
    totals = CityUi.label("", 16, RavenTheme.CREAM, true)
    totals.name = "RecruitTotals"
    totals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sums.add_child(totals)
    remaining = CityUi.label("", 14)
    remaining.name = "RecruitRemaining"
    sums.add_child(remaining)
    var buttons := HBoxContainer.new()
    buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer_box.add_child(buttons)
    recruit_everything = Button.new()
    recruit_everything.name = "RecruitAll"
    recruit_everything.text = tr("Recruit All")
    recruit_everything.pressed.connect(_select_everything)
    recruit_selected = Button.new()
    recruit_selected.name = "RecruitSelected"
    recruit_selected.pressed.connect(_commit)
    for button: Button in [recruit_everything, recruit_selected]:
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        buttons.add_child(button)
    recruit_selected.size_flags_stretch_ratio = 1.5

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
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_PASS
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 1)
    head.add_child(column)
    row.title = CityUi.label("", 15, RavenTheme.CREAM, true)
    row.title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # a long name never widens the page
    column.add_child(row.title)
    row.cost = HBoxContainer.new()
    row.cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(row.cost)
    row.supply = CityUi.label("", 12, CityUi.MUTED)
    row.supply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(row.supply)
    row.controls = HBoxContainer.new()
    row.controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    line.add_child(row.controls)
    row.minus = _control(row.controls, "−", "Less" + troop, func() -> void: _tapped(troop, -1))
    row.count = CityUi.label("0", 18, RavenTheme.CREAM, true)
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

func _destination_button(node_name: String, side: int) -> Button:
    var button := Button.new()
    button.name = node_name
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.clip_text = true
    button.pressed.connect(func() -> void:
        destination = state.visiting_army_id(gate) if side == 1 else 0
        quantities.clear()
        note.text = ""
        refresh())
    destination_row.add_child(button)
    return button

func open(game_state, tile: Vector2i, troop := "") -> void:
    state = game_state
    if gate != tile:
        destination = 0
    gate = tile
    focus_troop = troop
    quantities.clear()
    note.text = ""
    refresh()

func city() -> Dictionary:
    return state.settlement_at(gate)

## The engine's quote for these quantities; empty when it refuses them.
func _quote(wanted: Dictionary) -> Dictionary:
    var quote: Dictionary = state.preview_recruit_all(state.player, gate, destination, wanted)
    return quote if quote.get("available", false) else {}

func _with(troop: String, count: int) -> Dictionary:
    var wanted: Dictionary = quantities.duplicate()
    wanted[troop] = count
    return wanted

func _add(troop: String, step: int) -> void:
    var count: int = quantities.get(troop, 0) + step
    if count < 0 or _quote(_with(troop, count)).is_empty():
        return
    quantities[troop] = count
    note.text = ""
    refresh()

func _maximum(troop: String) -> void:
    var low := 0
    var high := int(city().production.get(troop, {}).get("reserve", 0))
    while low < high:
        @warning_ignore("integer_division")
        var middle := (low + high + 1) / 2
        if _quote(_with(troop, middle)).is_empty():
            high = middle - 1
        else:
            low = middle
    quantities[troop] = low
    note.text = ""
    refresh()

## Fills the rows with what the engine would buy. Nothing is spent until Recruit Selected.
func _select_everything() -> void:
    var offer: Dictionary = state.preview_recruit_all(state.player, gate, destination)
    if not offer.get("available", false):
        refresh()
        return
    quantities = offer.quantities.duplicate()
    var total := 0
    var left_out := {}
    for line: Dictionary in offer.lines:
        total += int(line.selected)
        if int(line.excluded) > 0 and not line.exclusions.is_empty():
            left_out.get_or_add(_reasons(line.exclusions), PackedStringArray()).append(_counted_out(line))
    note.text = "" if not left_out.is_empty() else (tr("Review, then press Recruit Selected.") if total > 0 else tr("Nothing can be recruited."))
    if not left_out.is_empty():
        for why: String in left_out:
            note.text += (" " if not note.text.is_empty() else "") + tr("Left out, %s: %s.") % [why, ", ".join(left_out[why])]
    refresh()
    _reveal_selection.call_deferred()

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

## "6 Archers (2 room each)" when room is what they lack; the size comes from the rule that fills armies.
func _counted_out(line: Dictionary) -> String:
    var words := "%d %s" % [line.excluded, SettlementSummary.troop_name(line.troop, city().civilization)]
    var room := Movement.leadership_used({line.troop: 1})
    return words + (tr(" (%d room each)") % room if "capacity" in line.exclusions and room > 1 else "")

func _reasons(ids: Array) -> String:
    var words := PackedStringArray()
    for id: String in ids:
        words.append({"gold": tr("not enough gold"), "capacity": tr("no room"), "no_reserve": tr("none in reserve"), "production_unavailable": tr("no building")}.get(id, id))
    return ", ".join(words)

func _commit() -> void:
    if preview.is_empty() or not preview.get("available", false):
        return
    var result: Dictionary = state.recruit_all(state.player, gate, destination, preview)
    if result.get("success", false):
        var count := _count()
        quantities.clear()
        note.text = (tr("%d troop joined the %s for %d gold.") if count == 1 else tr("%d troops joined the %s for %d gold.")) % [count, tr("garrison") if destination == 0 else tr("visiting army"), int(result.total_cost)]
        purchased.emit(note.text)
        return
    quantities.clear()
    note.text = tr("Nothing was bought. Finish the decision waiting on the map first.") if result.get("reason", "") == "mandatory_decision" else tr("The city changed, so nothing was bought. Choose again.")
    refresh()

func _count() -> int:
    var count := 0
    for troop: String in quantities:
        count += int(quantities[troop])
    return count

func refresh() -> void:
    var site := city()
    if site.is_empty():
        return
    var points := CityUi.unit(self)
    var occupied := Economy.is_occupied(site)
    var visitor: int = state.visiting_army_id(gate)
    if destination != 0 and destination != visitor:
        destination = 0
        quantities.clear()
    preview = _quote(quantities)
    if preview.is_empty() and not quantities.is_empty():
        quantities.clear()
        preview = _quote(quantities)
    add_theme_constant_override("separation", int((2 if CityUi.compact(self) else 4) * points))
    blocked.clear()
    for troop: String in rows:
        _show_row(rows[troop], troop, site, occupied, points)
    _show_footer(site, visitor, occupied, points)
    changed.emit()

func _show_row(row: Row, troop: String, site: Dictionary, occupied: bool, points: float) -> void:
    var made: Dictionary = Production.LINES[troop]
    var stock: Dictionary = site.get("production", {}).get(troop, {})
    var built: bool = site.buildings.has(made.building) and not stock.is_empty()
    var reserve := int(stock.get("reserve", 0))
    var chosen := int(quantities.get(troop, 0))
    var focused := focus_troop == troop
    var tight := CityUi.compact(self)
    row.add_theme_stylebox_override("panel", CityUi.box(Color("4a3413") if chosen > 0 else (Color("33261a") if built else Color("1c1a19")),
        RavenTheme.BRASS_LIGHT if chosen > 0 or focused else (RavenTheme.BRASS_DARK if built else Color("4b4a4e")), int((3 if focused or chosen > 0 else 2) * points), int(8 * points), (1.5 if tight else 3.0) * points))
    row.custom_minimum_size.y = (47 if tight else 52) * points
    row.title.get_parent().add_theme_constant_override("separation", int(-2 * points) if tight else 1)
    var line_box: BoxContainer = row.get_child(0)
    line_box.vertical = CityUi.narrow(self)
    row.controls.alignment = BoxContainer.ALIGNMENT_END
    line_box.get_child(0).add_theme_constant_override("separation", int(5 * points))
    line_box.add_theme_constant_override("separation", int(3 * points))
    row.portrait.texture = ArtAssets.troop_portrait(troop, site.civilization)
    row.portrait.custom_minimum_size = Vector2(50, 44) * points
    row.portrait.material = null if built else CityUi.grey_material()
    row.title.text = SettlementSummary.troop_name(troop, site.civilization)
    row.minus.accessibility_name = tr("Fewer %s") % row.title.text
    row.plus.accessibility_name = tr("More %s") % row.title.text
    row.most.accessibility_name = tr("Max %s") % row.title.text
    row.title.add_theme_font_size_override("font_size", int(15 * points))
    row.title.add_theme_color_override("font_color", RavenTheme.CREAM if built else CityUi.MUTED)
    CityUi.clear(row.cost)
    row.cost.add_theme_constant_override("separation", int(7 * points))
    row.cost.add_child(CityUi.price(made.price, 13 * points))
    if built:
        row.cost.add_child(CityUi.label(tr("%d ready") % reserve if reserve > 0 else tr("None ready"), 13 * points, CityUi.GOOD if reserve > 0 else CityUi.SHORT, true))
    else:
        row.cost.add_child(CityUi.label(tr("Needs %s") % made.building, 13 * points, CityUi.MUTED))
    row.supply.visible = built
    row.supply.add_theme_font_size_override("font_size", int(12 * points))
    row.supply.add_theme_color_override("font_color", RavenTheme.PARCHMENT_DARK)
    var left := int(stock.get("days_remaining", 0))
    if occupied:
        row.supply.text = tr("Production paused")
    elif reserve >= int(made.cap):
        row.supply.text = tr("Full · +%d/%d days") % [made.batch, Production.CYCLE_DAYS]
    else:
        row.supply.text = tr("+%d in %s") % [mini(made.batch, int(made.cap) - reserve), CityUi.days_text(left)]
    row.controls.visible = built and reserve > 0
    row.controls.add_theme_constant_override("separation", int(3 * points))
    row.count.text = str(chosen)
    row.count.custom_minimum_size.x = 25 * points
    row.count.add_theme_font_size_override("font_size", int(18 * points))
    for button: Button in [row.minus, row.plus, row.most]:
        RavenTheme.apply_wood_button(button, int((14 if button == row.most else 22) * points))
        button.custom_minimum_size = Vector2(44, 44) * points
    row.minus.disabled = chosen <= 0
    # Asked of the engine for the whole order, so a button is live exactly when a tap would add a troop.
    var can_add: bool = built and chosen < reserve and not _quote(_with(troop, chosen + 1)).is_empty()
    if built and chosen < reserve and not can_add:
        blocked["gold" if int(made.price) > int(preview.get("gold_remaining", 0)) else "capacity"] = true
    row.plus.disabled = not can_add
    row.most.disabled = not can_add
    row.visit.visible = not built
    row.visit.text = tr("View")
    row.visit.accessibility_name = tr("View %s") % made.building
    RavenTheme.apply_wood_button(row.visit, int(14 * points))
    row.visit.custom_minimum_size = Vector2(64, 44) * points

func _show_footer(site: Dictionary, visitor: int, occupied: bool, points: float) -> void:
    footer.add_theme_stylebox_override("panel", CityUi.box(RavenTheme.NAVY_DEEP, RavenTheme.BRASS, 2, int(8 * points), 7 * points))
    footer_box.vertical = not CityUi.shallow(self)
    footer_box.add_theme_constant_override("separation", int((10 if not footer_box.vertical else (3 if CityUi.compact(self) else 5)) * points))
    footer_box.get_child(1).add_theme_constant_override("separation", int(2 * points))
    destination_row.add_theme_constant_override("separation", int(5 * points))
    var army: Dictionary = state.factions[state.player].armies.get(visitor, {})
    garrison_button.text = tr("To garrison %d/%d") % [_used(site.get("garrison", {}), destination == 0), int(site.garrison_capacity)]
    army_button.visible = not army.is_empty()
    if not army.is_empty():
        var leader: String = tr("army") if army.heroes.is_empty() else str(army.heroes.front().name)
        army_button.text = tr("To %s %d/%d") % [leader, _used(army.troops, destination != 0), state.leadership(army)]
    for button: Button in [garrison_button, army_button]:
        var on := (button == army_button) == (destination != 0)
        RavenTheme.apply_wood_button(button, int(14 * points))
        button.custom_minimum_size.y = 44 * points
        var cramped := CityUi.shallow(self) or CityUi.narrow(self)
        button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if cramped else TextServer.AUTOWRAP_OFF
        button.add_theme_font_size_override("font_size", int((12 if cramped else 14) * points))
        button.accessibility_description = tr("Selected destination") if on else ""
        button.set_meta("chosen", on)
        if on:
            var skin := CityUi.box(RavenTheme.PARCHMENT, RavenTheme.BRASS, 3, int(8 * points), 4)
            for style: String in ["normal", "hover", "pressed"]:
                button.add_theme_stylebox_override(style, skin)
            for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
                button.add_theme_color_override(color_name, RavenTheme.INK)
    var count := _count()
    var gold: int = state.factions[state.player].gold
    totals.text = tr("%d selected · %d gold") % [count, int(preview.get("total_cost", 0))]
    totals.add_theme_font_size_override("font_size", int(16 * points))
    remaining.text = tr("%d gold left") % int(preview.get("gold_remaining", gold))
    remaining.accessibility_name = tr("Treasury after purchase")
    remaining.add_theme_font_size_override("font_size", int(15 * points))
    note.add_theme_font_size_override("font_size", int(13 * points))
    var advice := _advice(site, occupied)
    if note.text.is_empty() or note.get_meta("advice", "") == note.text:
        note.text = advice
        note.set_meta("advice", advice)
    note.visible = not note.text.is_empty()
    RavenTheme.apply_wood_button(recruit_everything, int(16 * points))
    RavenTheme.apply_brass_button(recruit_selected, int(17 * points))
    recruit_selected.text = tr("Recruit Selected")
    recruit_selected.disabled = count == 0
    recruit_everything.disabled = occupied or not _can_buy_any()
    for button: Button in [recruit_selected, recruit_everything]:
        button.custom_minimum_size.y = 48 * points

## Leadership the destination holds, including what is selected for it.
func _used(pool: Dictionary, chosen: bool) -> int:
    if chosen and preview.has("capacity_remaining"):
        return int(preview.capacity) - int(preview.capacity_remaining)
    return Movement.leadership_used(pool)

func _can_buy_any() -> bool:
    for line: Dictionary in preview.get("lines", []):
        if int(line.selected) > 0 or line.exclusions == ["unselected"]:
            return true
    return false

func _advice(site: Dictionary, occupied: bool) -> String:
    if occupied:
        return tr("City occupied. Recruiting resumes on Day %d.") % Economy.resume_day(site, state.day)
    if CityUi.reserve_total(site) == 0:
        return tr("No troops are ready to recruit.")
    if preview.is_empty() and str(state.preview_recruit_all(state.player, gate, destination, {}).get("reason", "")) == "capacity":
        return tr("Already over capacity. Move troops out first.")
    var room := PackedStringArray()
    for troop: String in quantities:
        var each := Movement.leadership_used({troop: 1})
        if each > 1 and int(quantities[troop]) > 0:
            room.append("%d %s = %d" % [quantities[troop], rows[troop].title.text, each * int(quantities[troop])])
    var filled := "" if room.is_empty() else tr("Room used: %s. ") % ", ".join(room)
    if blocked.has("capacity"):
        return filled + tr("No room for some troops here.")
    if blocked.has("gold"):
        return filled + tr("Not enough gold for more of some troops.")
    return filled
