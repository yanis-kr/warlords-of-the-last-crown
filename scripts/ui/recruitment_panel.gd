extends CenterContainer

signal finished

const Production = preload("res://scripts/core/production.gd")

var state
var tile: Vector2i
var troop_option: OptionButton
var quantity: SpinBox
var summary: Label
var feedback: Label
var to_army: Button
var to_garrison: Button

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 320
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    troop_option = OptionButton.new()
    troop_option.custom_minimum_size.y = 44
    troop_option.item_selected.connect(func(_index: int) -> void: _refresh())
    box.add_child(troop_option)
    summary = Label.new()
    box.add_child(summary)
    quantity = SpinBox.new()
    quantity.min_value = 1
    quantity.prefix = "Quantity"
    quantity.custom_minimum_size.y = 44
    quantity.value_changed.connect(func(_value: float) -> void: _refresh())
    box.add_child(quantity)
    var destinations := HBoxContainer.new()
    box.add_child(destinations)
    to_army = _button(destinations, "BuyArmyTroops", "Buy for Army", _buy.bind(true))
    to_garrison = _button(destinations, "BuyGarrisonTroops", "Buy for Garrison", _buy.bind(false))
    feedback = Label.new()
    box.add_child(feedback)
    _button(box, "RecruitmentDone", "Done", func() -> void: finished.emit())

func open(game_state, capital_tile: Vector2i) -> void:
    state = game_state
    tile = capital_tile
    troop_option.clear()
    for troop: String in state.recruitment_stock(state.player, tile):
        troop_option.add_item(troop.capitalize())
        troop_option.set_item_metadata(troop_option.item_count - 1, troop)
    quantity.set_value_no_signal(1)
    feedback.text = " "
    _refresh()
    show()

func _button(parent: Container, node_name: String, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.name = node_name
    button.text = label
    button.custom_minimum_size.y = 44
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _refresh() -> void:
    if state == null or troop_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    var stock: Dictionary = state.recruitment_stock(state.player, tile)[troop]
    var line: Dictionary = Production.LINES[troop]
    quantity.set_block_signals(true)
    quantity.max_value = maxi(1, stock.reserve)
    quantity.set_block_signals(false)
    var count := int(quantity.value)
    var gold: int = state.factions[state.player].gold
    summary.text = "%s\nAvailable · %d / %d\nReplenishes %d in %d days\n%d gold each · %d gold total\nTreasury · %d gold" % [
        line.building, stock.reserve, line.cap, line.batch, stock.days_remaining, line.price, line.price * count, gold,
    ]
    to_army.disabled = count > state.recruitment_limit(state.player, tile, troop, true)
    to_garrison.disabled = count > state.recruitment_limit(state.player, tile, troop, false)

func _buy(into_army: bool) -> void:
    if troop_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    var count := int(quantity.value)
    if state.recruit_troops(state.player, tile, troop, count, into_army):
        feedback.text = "%d troops recruited." % count
    else:
        feedback.text = "Recruitment unavailable."
    _refresh()
