extends CenterContainer

signal finished

const Production = preload("res://scripts/core/production.gd")
const Economy = preload("res://scripts/core/economy.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const PORTRAITS = preload("res://assets/troops/troop-portraits.png")
const PORTRAIT_GRID := Vector2(4, 3)
const PORTRAIT_CELLS := {
    "spearmen": [0, 5], "archers": [1, 6], "cavalry": [2, 7],
    "giant_eagles": [3, 8], "heavy_shooters": [4, 9], "dragons": [10, 10],
}

var state
var tile: Vector2i
var neutral_site_name: String
var civilization: String
var scroll: ScrollContainer
var box: VBoxContainer
var troop_option: OptionButton
var troop_portrait: TextureRect
var quantity: SpinBox
var maximum: CheckButton
var summary: Label
var capacity: Label
var feedback: Label
var restrictions: Label
var to_army: Button
var to_garrison: Button

func _ready() -> void:
    scroll = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    add_child(scroll)
    box = VBoxContainer.new()
    box.custom_minimum_size.x = 320
    box.add_theme_constant_override("separation", 5)
    scroll.add_child(box)
    resized.connect(_fit_contents)
    box.minimum_size_changed.connect(func() -> void: _fit_contents.call_deferred())
    troop_option = OptionButton.new()
    troop_option.custom_minimum_size.y = 44
    troop_option.item_selected.connect(func(_index: int) -> void: _refresh())
    box.add_child(troop_option)
    var details := HBoxContainer.new()
    details.add_theme_constant_override("separation", 10)
    box.add_child(details)
    troop_portrait = TextureRect.new()
    troop_portrait.custom_minimum_size = Vector2(82, 82)
    troop_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    troop_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    troop_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    details.add_child(troop_portrait)
    summary = Label.new()
    summary.custom_minimum_size.x = 225
    summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.add_child(summary)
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
    capacity = Label.new()
    capacity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(capacity)
    restrictions = Label.new()
    restrictions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(restrictions)
    feedback = Label.new()
    box.add_child(feedback)
    _button(box, "RecruitmentDone", "Done", func() -> void: finished.emit())

func open(game_state, recruitment_tile: Vector2i, site_name := "") -> void:
    state = game_state
    tile = recruitment_tile
    neutral_site_name = site_name
    to_garrison.visible = site_name.is_empty()
    troop_option.clear()
    var source: Dictionary = state.settlement_at(tile) if site_name.is_empty() \
        else state.neutral_recruitment_site(state.player)
    civilization = source.get("civilization", "")
    for troop: String in state.recruitment_stock(state.player, tile):
        troop_option.add_item(SettlementSummary.troop_name(troop, civilization))
        troop_option.set_item_metadata(troop_option.item_count - 1, troop)
    quantity.set_value_no_signal(1)
    maximum.set_pressed_no_signal(false)
    feedback.hide()
    _refresh()
    show()
    scroll.scroll_vertical = 0

func _fit_contents() -> void:
    var content := box.get_combined_minimum_size()
    var height := minf(size.y, content.y)
    var scrollbar_width := scroll.get_v_scroll_bar().get_combined_minimum_size().x if height < content.y else 0.0
    scroll.custom_minimum_size = Vector2(content.x + scrollbar_width, height)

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
        summary.text = "No troops available to recruit here."
        troop_portrait.hide()
        capacity.hide()
        restrictions.hide()
        to_army.disabled = true
        to_garrison.disabled = true
        return
    var troop: String = troop_option.get_selected_metadata()
    _show_portrait(troop)
    var stock: Dictionary = state.recruitment_stock(state.player, tile)[troop]
    var neutral := not neutral_site_name.is_empty()
    var line: Dictionary = Production.NEUTRAL_LINES[troop] if neutral else Production.LINES[troop]
    var heading: String = neutral_site_name if neutral else line.building
    quantity.set_block_signals(true)
    quantity.max_value = maxi(1, stock.reserve)
    quantity.set_block_signals(false)
    var count := int(quantity.value)
    var gold: int = state.factions[state.player].gold
    var army_quote: Dictionary = state.recruitment_quote(state.player, tile, troop, true)
    var garrison_quote: Dictionary = {} if neutral else state.recruitment_quote(state.player, tile, troop, false)
    var army_limit: int = army_quote.get("maximum", 0)
    var garrison_limit: int = garrison_quote.get("maximum", 0)
    quantity.editable = not maximum.button_pressed
    var price_detail := "%d gold each · %d gold total" % [line.price, line.price * count]
    if maximum.button_pressed:
        price_detail = "%d gold each\nMax army %d · %d gold" % [line.price, army_limit, line.price * army_limit]
        if not neutral:
            price_detail += "\nMax garrison %d · %d gold" % [garrison_limit, line.price * garrison_limit]
    var batch_detail := "Replenishes %d in %d days" % [line.batch, stock.days_remaining]
    if not neutral and Economy.is_occupied(state.settlement_at(tile)):
        batch_detail = "Production paused · %d per batch" % line.batch
    summary.text = "%s\nAvailable · %d / %d\n%s\n%s\nTreasury · %d gold" % [
        heading, stock.reserve, line.cap, batch_detail, price_detail, gold,
    ]
    var requested := 1 if maximum.button_pressed else count
    to_army.disabled = requested > army_limit
    to_garrison.disabled = requested > garrison_limit
    var rooms := PackedStringArray()
    if army_quote.has("capacity"):
        rooms.append("Army room %d" % army_quote.capacity)
    if garrison_quote.has("capacity"):
        rooms.append("Garrison room %d" % garrison_quote.capacity)
    capacity.text = " · ".join(rooms)
    capacity.visible = not rooms.is_empty()
    var army_warning := _purchase_warning(army_quote, requested, true)
    var garrison_warning := "" if neutral else _purchase_warning(garrison_quote, requested, false)
    var messages := PackedStringArray()
    if not army_warning.is_empty():
        messages.append(army_warning)
    if not garrison_warning.is_empty() and garrison_warning != army_warning:
        messages.append(garrison_warning)
    restrictions.text = "\n".join(messages)
    restrictions.visible = not messages.is_empty()

func _show_portrait(troop: String) -> void:
    var index: int = PORTRAIT_CELLS[troop][1 if civilization == "Orc" else 0]
    var cell := PORTRAITS.get_size() / PORTRAIT_GRID
    @warning_ignore("integer_division")
    var position := Vector2(index % int(PORTRAIT_GRID.x), index / int(PORTRAIT_GRID.x))
    var portrait := AtlasTexture.new()
    portrait.atlas = PORTRAITS
    portrait.region = Rect2(position * cell, cell)
    portrait.filter_clip = true
    troop_portrait.texture = portrait
    troop_portrait.show()

func _purchase_warning(quote: Dictionary, requested: int, into_army: bool) -> String:
    if quote.has("restriction"):
        return quote.restriction
    if requested > quote.get("maximum", 0):
        if quote.reserve == 0:
            return "The recruitment reserve is empty."
        if requested > quote.capacity:
            var destination := "Army leadership" if into_army else "Garrison capacity"
            return "%s allows %d more." % [destination, quote.capacity]
        if requested > quote.affordable:
            return "Treasury can afford %d." % quote.affordable
    return ""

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
    feedback.show()
    _refresh()
