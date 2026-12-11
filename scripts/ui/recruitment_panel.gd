extends CenterContainer

signal finished

const Production = preload("res://scripts/core/production.gd")

var state
var tile: Vector2i
var neutral_site_name: String
var troop_option: OptionButton
var quantity: SpinBox
var maximum: CheckButton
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
    var amount_controls := HBoxContainer.new()
    box.add_child(amount_controls)
    quantity = SpinBox.new()
    quantity.min_value = 1
    quantity.prefix = "Quantity"
    quantity.custom_minimum_size.y = 44
    quantity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    quantity.value_changed.connect(func(_value: float) -> void: _refresh())
    amount_controls.add_child(quantity)
    maximum = CheckButton.new()
    maximum.text = "Max"
    maximum.toggled.connect(func(_pressed: bool) -> void: _refresh())
    amount_controls.add_child(maximum)
    var destinations := HBoxContainer.new()
    box.add_child(destinations)
    to_army = _button(destinations, "BuyArmyTroops", "Buy for Army", _buy.bind(true))
    to_garrison = _button(destinations, "BuyGarrisonTroops", "Buy for Garrison", _buy.bind(false))
    feedback = Label.new()
    box.add_child(feedback)
    _button(box, "RecruitmentDone", "Done", func() -> void: finished.emit())

func open(game_state, recruitment_tile: Vector2i, site_name := "") -> void:
    state = game_state
    tile = recruitment_tile
    neutral_site_name = site_name
    to_garrison.visible = site_name.is_empty()
    troop_option.clear()
    for troop: String in state.recruitment_stock(state.player, tile):
        troop_option.add_item(troop.capitalize())
        troop_option.set_item_metadata(troop_option.item_count - 1, troop)
    quantity.set_value_no_signal(1)
    maximum.set_pressed_no_signal(false)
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
    var neutral := not neutral_site_name.is_empty()
    var line: Dictionary = Production.NEUTRAL_LINES[troop] if neutral else Production.LINES[troop]
    var heading: String = neutral_site_name if neutral else line.building
    quantity.set_block_signals(true)
    quantity.max_value = maxi(1, stock.reserve)
    quantity.set_block_signals(false)
    var count := int(quantity.value)
    var gold: int = state.factions[state.player].gold
    var army_limit: int = state.recruitment_limit(state.player, tile, troop, true)
    var garrison_limit: int = state.recruitment_limit(state.player, tile, troop, false)
    quantity.editable = not maximum.button_pressed
    var price_detail := "%d gold each · %d gold total" % [line.price, line.price * count]
    if maximum.button_pressed:
        price_detail = "%d gold each · Max army %d" % [line.price, army_limit]
        if not neutral:
            price_detail += " · Max garrison %d" % garrison_limit
    summary.text = "%s\nAvailable · %d / %d\nReplenishes %d in %d days\n%s\nTreasury · %d gold" % [
        heading, stock.reserve, line.cap, line.batch, stock.days_remaining, price_detail, gold,
    ]
    to_army.disabled = army_limit == 0 if maximum.button_pressed else count > army_limit
    to_garrison.disabled = garrison_limit == 0 if maximum.button_pressed else count > garrison_limit

func _buy(into_army: bool) -> void:
    if troop_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    var count := int(quantity.value)
    if maximum.button_pressed:
        count = state.recruitment_limit(state.player, tile, troop, into_army)
    if state.recruit_troops(state.player, tile, troop, count, into_army):
        feedback.text = "%d troops recruited." % count
    else:
        feedback.text = "Recruitment unavailable."
    _refresh()
