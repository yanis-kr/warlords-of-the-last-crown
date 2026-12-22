extends CenterContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")

signal split_requested(hero_ids: Array, troops: Dictionary)
signal canceled

var hero_buttons: Dictionary  # hero ID -> toggle, pressed when the hero leaves
var hero_rows: VBoxContainer
var split_button: Button
var troop_rows: GridContainer
var quantities: Dictionary

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 520
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    var hero_label := Label.new()
    hero_label.text = "Tap the heroes who leave"
    box.add_child(hero_label)
    hero_rows = VBoxContainer.new()
    hero_rows.add_theme_constant_override("separation", 6)
    box.add_child(hero_rows)
    var troop_label := Label.new()
    troop_label.text = "Troops who leave with them"
    box.add_child(troop_label)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size.y = 340
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    troop_rows = GridContainer.new()
    troop_rows.columns = 2
    troop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(troop_rows)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    _button(actions, "Cancel", func() -> void: canceled.emit())
    split_button = _button(actions, "Split", _request_split)

func open(army: Dictionary) -> void:
    for child in hero_rows.get_children():
        hero_rows.remove_child(child)
        child.queue_free()
    hero_buttons.clear()
    for hero: Dictionary in army.heroes:
        var button := _button(hero_rows, "", _refresh_heroes)
        button.toggle_mode = true
        button.set_meta("hero", str(hero.get("name", hero.class)))
        hero_buttons[hero.id] = button
    # The last hero to join is the likeliest to leave.
    if not army.heroes.is_empty():
        hero_buttons[army.heroes.back().id].button_pressed = true
    _refresh_heroes()
    for child in troop_rows.get_children():
        troop_rows.remove_child(child)
        child.queue_free()
    quantities.clear()
    var troop_names: Array = army.troops.keys()
    troop_names.sort()
    for troop: String in troop_names:
        var label := Label.new()
        label.text = RosterNames.troop_name(troop, "")
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        troop_rows.add_child(label)
        var quantity := QuantityPicker.new()
        quantity.compact = true
        quantity.min_value = 0
        quantity.max_value = army.troops[troop]
        quantity.value = 0
        troop_rows.add_child(quantity)
        quantities[troop] = quantity
    show()

## Somebody has to leave and somebody has to stay.
func _refresh_heroes() -> void:
    for button: Button in hero_buttons.values():
        button.text = "%s %s" % [button.get_meta("hero"), "leaves" if button.button_pressed else "stays"]
    split_button.disabled = departing_hero_ids().size() in [0, hero_buttons.size()]

func departing_hero_ids() -> Array:
    return hero_buttons.keys().filter(func(id: int) -> bool: return hero_buttons[id].button_pressed)

func _button(parent: BoxContainer, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = label
    UiStyle.keep_touch_height(button)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _request_split() -> void:
    var troops := {}
    for troop: String in quantities:
        var amount: int = int(quantities[troop].value)
        if amount > 0:
            troops[troop] = amount
    split_requested.emit(departing_hero_ids(), troops)
