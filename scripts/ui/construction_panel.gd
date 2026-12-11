extends CenterContainer

signal finished

const Construction = preload("res://scripts/core/construction.gd")
const BuildingIllustration = preload("res://scripts/ui/building_illustration.gd")

var state
var capital: Dictionary
var building_option: OptionButton
var summary: Label
var illustration: BuildingIllustration
var start_button: Button
var done_button: Button

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 320
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    building_option = OptionButton.new()
    building_option.custom_minimum_size.y = 44
    for building: String in Construction.BUILDINGS:
        building_option.add_item(building)
    building_option.item_selected.connect(func(_index: int) -> void: _refresh())
    box.add_child(building_option)
    var details := HBoxContainer.new()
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
    button.custom_minimum_size.y = 44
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
    var lines := PackedStringArray([
        "%s · %s" % [state.settlement_name(capital), capital.civilization],
        "Cost · %d gold" % plan.cost,
        "Duration · %d %s" % [plan.days, "day" if plan.days == 1 else "days"],
        "Treasury · %d gold" % state.factions[state.player].gold,
    ])
    if not plan.requires.is_empty():
        lines.append("Requires · %s" % ", ".join(plan.requires))
    var completed_day: int = state.military_completion_day(capital, building)
    if completed_day > 0:
        lines.append("Completed on Day %d." % completed_day)
    if not pending.is_empty():
        lines.append("%s completes on Day %d." % [pending.building, pending.completes_day])
    elif not restriction.is_empty():
        lines.append(restriction)
    summary.text = "\n".join(lines)
    start_button.disabled = not restriction.is_empty()

func _start_construction() -> void:
    state.start_construction(state.player, capital.tile, building_option.get_item_text(building_option.selected))
    _refresh()
