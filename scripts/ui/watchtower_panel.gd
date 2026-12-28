extends VBoxContainer

## #759. The host supplies A2's tower_garrison projection after every command.
## No local inventory, capacity calculation, or optimistic troop movement.
signal transfer_requested(troop: String, count: int, to_army: bool)
signal closed
signal presentation_changed

const Picker = preload("res://scripts/ui/quantity_picker.gd")
const Art = preload("res://scripts/ui/art_assets.gd")
const Names = preload("res://scripts/ui/settlement_summary.gd")
const Tile = preload("res://scripts/ui/stack_tile.gd")
var roster := VBoxContainer.new()
var picker := Picker.new()
var action := Button.new()
var back := Button.new()
var capacity := Label.new()
var choice := ""
var retrieving := false

func _ready() -> void:
    var unit := CityUi.unit(self)
    add_child(CityUi.label(tr("Watchtower"), 22 * unit, RealmUi.GOLD, true))
    capacity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    capacity.add_theme_font_size_override("font_size", int(15 * unit))
    add_child(capacity)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_child(scroll)
    roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(roster)
    add_child(picker)
    for step: Button in picker.find_children("*", "Button", true, false):
        RealmUi.style_button(step, false, int(16 * unit))
    picker.value_changed.connect(func(_value: float) -> void: presentation_changed.emit())
    var buttons := HBoxContainer.new()
    add_child(buttons)
    for button: Button in [back, action]:
        buttons.add_child(button)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.custom_minimum_size.y = 46 * unit
        RealmUi.style_button(button, button == action, int(16 * unit))
    back.text = tr("Back")
    back.pressed.connect(closed.emit)
    action.pressed.connect(_submit)
    hide()

func present(view: Dictionary, defense: int) -> void:
    CityUi.clear(roster)
    choice = ""
    picker.set_idle(true)
    action.text = tr("Transfer")
    action.disabled = true
    capacity.text = ""
    visible = not view.is_empty()
    if not visible:
        return
    capacity.text = tr("Leadership %d / %d · %d free") % [view.used, view.maximum, view.free]
    capacity.text += "\n" + tr("Defenders: %+d defense") % defense
    _stacks(tr("Stationed"), view.stationed, view.retrieve_limits, true)
    _stacks(tr("Visiting army"), view.available, view.post_limits, false)
    back.grab_focus()

func _stacks(heading: String, counts: Dictionary, limits: Dictionary, to_army: bool) -> void:
    var unit := CityUi.unit(self)
    roster.add_child(CityUi.label(heading, 16 * unit, RealmUi.GOLD, true))
    var line := HFlowContainer.new()
    roster.add_child(line)
    for troop: String in counts:
        if counts[troop] <= 0:
            continue
        var amount: int = limits.get(troop, 0)
        var title := Names.troop_name(troop, "")
        var label := tr("%s · %d %s · up to %d") % [heading, counts[troop], title, amount]
        var tile := Tile.new().setup(title, counts[troop], Art.troop_portrait(troop), label)
        tile.focus_mode = Control.FOCUS_ALL
        tile.custom_minimum_size = Vector2(72, 96) * unit
        tile.disabled = amount <= 0
        tile.pressed.connect(_select.bind(tile, troop, amount, to_army))
        line.add_child(tile)
    if line.get_child_count() == 0:
        line.add_child(CityUi.label(tr("Empty"), 15 * unit))

func _select(tile: Tile, troop: String, limit: int, to_army: bool) -> void:
    for child in roster.find_children("*", "Button", true, false):
        if child is Tile:
            child.selected = child == tile
    choice = troop
    retrieving = to_army
    action.text = tr("Retrieve") if to_army else tr("Station")
    action.disabled = false
    picker.set_available(limit)
    picker.value = 1
    picker.set_idle(false)
    picker.slider.accessibility_name = tr("%s · %s") % [action.text, Names.troop_name(choice, "")]
    presentation_changed.emit()

func _submit() -> void:
    if action.disabled or choice.is_empty():
        return
    action.disabled = true
    transfer_requested.emit(choice, int(picker.value), retrieving)
