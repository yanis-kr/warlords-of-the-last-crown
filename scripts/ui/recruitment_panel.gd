extends MarginContainer

## Recruiting at a neutral site: hamlet, lair or camp. Cities recruit in City Management (TAD v0.15 9.1).
const ChoiceStrip = preload("res://scripts/ui/choice_strip.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")

signal finished
signal purchase_completed

const Production = preload("res://scripts/core/production.gd")
const Movement = preload("res://scripts/core/movement.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")

var state
var tile: Vector2i
var neutral_site_name: String
var civilization: String
var scroll: ScrollContainer
var box: VBoxContainer
var troop_option: ChoiceStrip
var troop_portrait: TextureRect
var quantity: QuantityPicker
var maximum: CheckButton
var summary: Label
var troop_size: Label  # what one troop takes of the hero's leadership
var capacity: Label
var feedback: Label
var restrictions: Label
var to_army: Button
var done: Button
var shell: ResponsiveShell

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    shell.heading.text = tr("Recruit Troops")
    scroll = shell.content
    box = VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_theme_constant_override("separation", 5)
    scroll.add_child(box)
    troop_option = ChoiceStrip.new()
    troop_option.item_selected.connect(func(_index: int) -> void: _refresh())
    box.add_child(troop_option)
    shell.track_touch(troop_option)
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
    var facts := VBoxContainer.new()
    facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.add_child(facts)
    facts.add_child(summary)
    var size_row := HBoxContainer.new()
    size_row.add_theme_constant_override("separation", 6)
    facts.add_child(size_row)
    size_row.add_child(HeroIcon.make("leadership", 24))
    troop_size = Label.new()
    troop_size.name = "TroopSize"
    size_row.add_child(troop_size)
    var amount_controls := HBoxContainer.new()
    box.add_child(amount_controls)
    quantity = QuantityPicker.new()
    quantity.min_value = 1
    quantity.prefix = "Quantity"
    quantity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    quantity.value_changed.connect(func(_value: float) -> void: _refresh())
    amount_controls.add_child(quantity)
    shell.track_touch(quantity)
    maximum = CheckButton.new()
    maximum.text = "Max"
    maximum.toggled.connect(func(_pressed: bool) -> void: _refresh())
    amount_controls.add_child(maximum)
    shell.track_action(maximum)
    to_army = _button(shell.actions, "BuyArmyTroops", "Buy for Army", _buy)
    capacity = Label.new()
    capacity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(capacity)
    restrictions = Label.new()
    restrictions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(restrictions)
    feedback = Label.new()
    box.add_child(feedback)
    done = _button(shell.actions, "RecruitmentDone", "Done", func() -> void: finished.emit())

func open(game_state, recruitment_tile: Vector2i, site_name: String) -> void:
    state = game_state
    tile = recruitment_tile
    neutral_site_name = site_name
    shell.show()
    troop_option.clear()
    civilization = state.neutral_recruitment_site(state.player).get("civilization", "")
    for troop: String in state.recruitment_stock(state.player, tile):
        troop_option.add_item(SettlementSummary.troop_name(troop, civilization))
        troop_option.set_item_metadata(troop_option.item_count - 1, troop)
    quantity.set_value_no_signal(1)
    maximum.set_pressed_no_signal(false)
    feedback.hide()
    _refresh()
    show()
    scroll.scroll_vertical = 0

func _button(parent: Container, node_name: String, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.name = node_name
    button.text = label
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)
    shell.track_action(button)
    return button

func _refresh() -> void:
    if state == null or troop_option.selected < 0:
        summary.text = "No troops available to recruit here."
        troop_portrait.hide()
        capacity.hide()
        troop_size.get_parent().hide()
        restrictions.hide()
        to_army.disabled = true
        return
    var troop: String = troop_option.get_selected_metadata()
    _show_portrait(troop)
    troop_size.text = tr("Each takes %d leadership") % Movement.TROOPS[troop].leadership
    troop_size.get_parent().show()
    var stock: Dictionary = state.recruitment_stock(state.player, tile)[troop]
    var line: Dictionary = Production.NEUTRAL_LINES[troop]
    quantity.set_block_signals(true)
    quantity.max_value = maxi(1, stock.reserve)
    quantity.set_block_signals(false)
    var count := int(quantity.value)
    var gold: int = state.factions[state.player].gold
    var army_quote: Dictionary = state.recruitment_quote(state.player, tile, troop, true)
    var army_limit: int = army_quote.get("maximum", 0)
    quantity.editable = not maximum.button_pressed
    var price_detail := "%d gold each · %d gold total" % [line.price, line.price * count]
    if maximum.button_pressed:
        price_detail = "%d gold each\nMax army %d · %d gold" % [line.price, army_limit, line.price * army_limit]
    var batch_detail := "Replenishes %d in %d days" % [line.batch, stock.days_remaining]
    summary.text = "%s\nAvailable · %d / %d\n%s\n%s\nTreasury · %d gold" % [
        neutral_site_name, stock.reserve, line.cap, batch_detail, price_detail, gold,
    ]
    var requested := 1 if maximum.button_pressed else count
    to_army.disabled = requested > army_limit
    var rooms := PackedStringArray()
    var army: Dictionary = state.selected_army(state.player)
    rooms.append(tr("In army %d") % army.troops.get(troop, 0))
    rooms.append(tr("Leadership %d/%d") % [Movement.leadership_used(army.troops), state.leadership(army)])
    if army_quote.has("capacity"):
        rooms.append(tr("%d more fit") % army_quote.capacity)
    capacity.text = " · ".join(rooms)
    capacity.show()
    restrictions.text = _purchase_warning(army_quote, requested)
    restrictions.visible = not restrictions.text.is_empty()

func _show_portrait(troop: String) -> void:
    troop_portrait.texture = SettlementTroopSlots.portrait_for(troop, civilization)
    troop_portrait.show()

func _purchase_warning(quote: Dictionary, requested: int) -> String:
    if quote.has("restriction"):
        return quote.restriction
    if requested > quote.get("maximum", 0):
        if quote.reserve == 0:
            return "The recruitment reserve is empty."
        if requested > quote.capacity:
            return "Army leadership allows %d more." % quote.capacity
        if requested > quote.affordable:
            return "Treasury can afford %d." % quote.affordable
    return ""

func _buy() -> void:
    if troop_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    var count := int(quantity.value)
    if maximum.button_pressed:
        count = state.recruitment_limit(state.player, tile, troop, true)
    if state.recruit_troops(state.player, tile, troop, count, true):
        feedback.text = "%d troops recruited." % count
        purchase_completed.emit()
    else:
        feedback.text = "Recruitment unavailable."
    feedback.show()
    _refresh()
