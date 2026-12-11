extends CenterContainer

signal finished

const Movement = preload("res://scripts/core/movement.gd")

var state
var summary: Label
var troop_option: OptionButton
var quantity: SpinBox
var feedback: Label

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 300
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    summary = Label.new()
    box.add_child(summary)
    troop_option = OptionButton.new()
    troop_option.name = "TransferTroop"
    troop_option.custom_minimum_size.y = 44
    box.add_child(troop_option)
    quantity = SpinBox.new()
    quantity.name = "TransferQuantity"
    quantity.min_value = 1
    quantity.max_value = 99
    quantity.value = 1
    quantity.prefix = "Quantity"
    quantity.custom_minimum_size.y = 44
    box.add_child(quantity)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    _add_button(actions, "ToArmy", "To Army", _transfer.bind(true))
    _add_button(actions, "ToGarrison", "To Garrison", _transfer.bind(false))
    feedback = Label.new()
    feedback.text = " "
    box.add_child(feedback)
    _add_button(box, "CapitalDone", "Done", func() -> void: finished.emit())

func open(game_state) -> void:
    state = game_state
    quantity.value = 1
    feedback.text = " "
    _refresh()
    show()

func _add_button(parent: Container, node_name: String, label: String, action: Callable) -> void:
    var button := Button.new()
    button.name = node_name
    button.text = label
    button.custom_minimum_size.y = 44
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)

func _refresh() -> void:
    var faction: Dictionary = state.factions[state.player]
    var army: Dictionary = faction.hero.army
    var garrison: Dictionary = faction.capital.garrison
    var troops := army.merged(garrison).keys()
    troops.sort()
    var selected: String = troop_option.get_selected_metadata() if troop_option.selected >= 0 else ""
    troop_option.clear()
    var lines := PackedStringArray([
        "Army %d / %d leadership" % [Movement.leadership_used(army), faction.hero.leadership],
        "Garrison %d / %d leadership" % [Movement.leadership_used(garrison), faction.capital.garrison_capacity],
        "",
    ])
    for troop: String in troops:
        var label := troop.capitalize()
        lines.append("%s · Army %d · Garrison %d" % [label, army.get(troop, 0), garrison.get(troop, 0)])
        troop_option.add_item(label)
        troop_option.set_item_metadata(troop_option.item_count - 1, troop)
        if troop == selected:
            troop_option.select(troop_option.item_count - 1)
    summary.text = "\n".join(lines)

func _transfer(to_army: bool) -> void:
    if troop_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    if state.transfer_at_capital(state.player, troop, int(quantity.value), to_army):
        feedback.text = "Troops transferred."
        _refresh()
    else:
        feedback.text = "Check troop count and capacity."
