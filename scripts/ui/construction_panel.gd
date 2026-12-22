extends MarginContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

signal finished
signal presentation_changed

const Construction = preload("res://scripts/core/construction.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Production = preload("res://scripts/core/production.gd")
const BuildingIllustration = preload("res://scripts/ui/building_illustration.gd")
const PURPOSES := {
    "Barracks": "Trains infantry", "Archery Range": "Trains archers",
    "Stables": "Trains cavalry", "Aerie": "Trains flying troops",
    "Siege Workshop": "Trains Ballista Squads", "Tavern": "Recruits heroes and expands the garrison",
    "Market": "Increases settlement income", "Town Hall": "Increases income and garrison capacity",
    "City Hall": "Upgrades the Town Hall, income and garrison capacity", "City Walls": "Strengthens settlement defenses and garrison capacity",
}

var state
var capital: Dictionary
var building_option: OptionButton
var summary: Label
var illustration: BuildingIllustration
var start_button: Button
var done_button: Button
var cards: Dictionary = {}
var status_row: HBoxContainer
var status_badge: StatusBadge
var status_label: Label
var project_bar: ProgressBar

func _ready() -> void:
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 320
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    building_option = OptionButton.new()
    building_option.custom_minimum_size.y = 44
    for building: String in Construction.BUILDINGS:
        building_option.add_item(building)
    building_option.item_selected.connect(func(_index: int) -> void: _refresh())
    box.add_child(building_option)
    var details := HBoxContainer.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.add_theme_constant_override("separation", 10)
    box.add_child(details)
    illustration = BuildingIllustration.new()
    illustration.custom_minimum_size = Vector2(80, 80)
    illustration.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    details.add_child(illustration)
    summary = Label.new()
    summary.custom_minimum_size.x = 218
    summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.add_child(summary)
    status_row = HBoxContainer.new()
    status_row.add_theme_constant_override("separation", 8)
    box.add_child(status_row)
    status_badge = StatusBadge.make("available", 32.0)
    status_row.add_child(status_badge)
    status_label = Label.new()
    status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_row.add_child(status_label)
    project_bar = ProgressBar.new()
    project_bar.custom_minimum_size.y = 14
    project_bar.show_percentage = false
    project_bar.max_value = 1.0
    box.add_child(project_bar)
    var grid := HFlowContainer.new()
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_child(grid)
    for building: String in Construction.BUILDINGS:
        var card := VBoxContainer.new()
        card.custom_minimum_size.x = 145
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        grid.add_child(card)
        var art := BuildingIllustration.new()
        art.custom_minimum_size = Vector2(80, 80)
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        card.add_child(art)
        var badge := StatusBadge.make("available", 26.0)
        badge.position = Vector2(54, 0)
        art.add_child(badge)
        var button := Button.new()
        button.custom_minimum_size = Vector2(145, 68)
        button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        button.toggle_mode = true
        button.pressed.connect(_select_building.bind(building))
        card.add_child(button)
        cards[building] = {"art": art, "button": button, "badge": badge}
    get_window().size_changed.connect(_resize_cards)
    _resize_cards()
    var controls := HBoxContainer.new()
    box.add_child(controls)
    start_button = _button(controls, "Start Construction", _start_construction)
    done_button = _button(controls, "Done", func() -> void: finished.emit())

func open(game_state, site: Dictionary) -> void:
    state = game_state
    capital = site
    _refresh()
    show()

func _button(parent: Container, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = label
    UiStyle.keep_touch_height(button, 44.0, true)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _refresh() -> void:
    var building := building_option.get_item_text(building_option.selected)
    illustration.show_building(building, capital.civilization)
    var plan: Dictionary = Construction.BUILDINGS[building]
    var pending: Dictionary = capital.get("pending_construction", {})
    var restriction: String = state.construction_restriction(state.player, capital.tile, building)
    var status: Dictionary = Construction.status(capital, building, state.factions[state.player].gold)
    var lines := PackedStringArray([
        "%s · %s" % [state.settlement_name(capital), capital.civilization],
        str(PURPOSES.get(building, "")),
    ])
    if status.id == "built":
        # Built buildings show what they provide instead of price and duration.
        lines.append("Built · in service")
    else:
        lines.append("Cost · %d gold · %d %s" % [plan.cost, plan.days, "day" if plan.days == 1 else "days"])
        lines.append("Treasury · %d gold" % state.factions[state.player].gold)
    if status.id != "locked" and not plan.requires.is_empty():
        lines.append("Requires · %s" % ", ".join(plan.requires))
    lines.append_array(_building_effects(building))
    for troop: String in Production.LINES:
        var line: Dictionary = Production.LINES[troop]
        if line.building == building:
            lines.append("Production · %d %s every %d days · reserve cap %d" % [line.batch, RosterNames.troop_name(troop, ""), Production.CYCLE_DAYS, line.cap])
    var completed_day: int = state.military_completion_day(capital, building)
    if completed_day > 0:
        lines.append("Completed on Day %d." % completed_day)
    # Requirements and refusal reasons are stated once, in the status line.
    status_badge.status_id = status.id
    var status_text: String = status.label
    if not status.reason.is_empty():
        status_text += " · " + status.reason
    if not pending.is_empty():
        var remaining: int = maxi(int(pending.completes_day) - state.day, 0)
        status_text = "Building %s · %d %s left · completes Day %d" % [
            pending.building, remaining, "day" if remaining == 1 else "days", pending.completes_day]
        status_badge.status_id = "building"
        var total: int = maxi(int(Construction.BUILDINGS[pending.building].days), 1)
        project_bar.value = clampf(1.0 - float(remaining) / total, 0.0, 1.0)
    project_bar.visible = not pending.is_empty()
    status_label.text = status_text
    summary.text = "\n".join(lines)
    start_button.disabled = not restriction.is_empty()
    _refresh_cards(building, pending)
    presentation_changed.emit()

func _building_effects(building: String) -> PackedStringArray:
    # Ask the existing rules for the before/after effect; no parallel economy
    # or capacity formula is maintained in the presentation.
    var before: Dictionary = capital.duplicate(true)
    before.occupation_turns = 0
    before.occupied_this_turn = false
    before.buildings.erase(building)
    if building == "City Hall" and not before.buildings.has("Town Hall"):
        before.buildings.append("Town Hall")
    var after: Dictionary = before.duplicate(true)
    if building == "City Hall":
        after.buildings.erase("Town Hall")
    if not after.buildings.has(building):
        after.buildings.append(building)
    var result := PackedStringArray()
    var income := Economy.settlement_income(after) - Economy.settlement_income(before)
    var capacity := Construction._garrison_capacity(after.buildings) - Construction._garrison_capacity(before.buildings)
    if income > 0:
        result.append("Effect · +%d gold per day" % income)
    if capacity > 0:
        result.append("Effect · +%d garrison leadership capacity" % capacity)
    return result

func _select_building(building: String) -> void:
    for index in building_option.item_count:
        if building_option.get_item_text(index) == building:
            building_option.select(index)
            _refresh()
            return

func _refresh_cards(selected: String, pending: Dictionary) -> void:
    for building: String in Construction.BUILDINGS:
        var plan: Dictionary = Construction.BUILDINGS[building]
        var info: Dictionary = Construction.status(capital, building, state.factions[state.player].gold)
        var status: String = tr(info.label)
        var card: Dictionary = cards[building]
        card.art.show_building(building, capital.civilization)
        var button: Button = card.button
        card.badge.status_id = info.id
        if info.id == "built":
            button.text = "%s\n%s" % [building, status]
        else:
            button.text = "%s\n%s · %d gold · %d d" % [building, status, plan.cost, plan.days]
        button.accessibility_name = "%s · %s" % [building, status]
        button.tooltip_text = info.reason if not info.reason.is_empty() else str(PURPOSES.get(building, ""))
        button.accessibility_description = "%d gold · %d days · %s" % [plan.cost, plan.days, button.tooltip_text]
        button.button_pressed = building == selected

func _resize_cards() -> void:
    var height := float(get_window().size.y)
    if OS.has_feature("web"):
        height = float(JavaScriptBridge.eval("window.innerHeight"))
    var target := maxf(44.0, ceilf(44.0 * get_viewport_rect().size.y / maxf(height, 1.0)))
    for card: Dictionary in cards.values():
        card.button.custom_minimum_size.y = maxf(68.0, target)

func _start_construction() -> void:
    state.start_construction(state.player, capital.tile, building_option.get_item_text(building_option.selected))
    _refresh()
