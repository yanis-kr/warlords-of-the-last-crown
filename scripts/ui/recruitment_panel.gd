extends MarginContainer

## Recruiting at a neutral site: hamlet, lair or camp. Cities recruit in City Management (TAD v0.15 9.1), and this
## screen looks like theirs (#742).
const ChoiceStrip = preload("res://scripts/ui/choice_strip.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")

signal finished
signal purchase_completed

var _details_text := preload("res://scripts/ui/recruitment_details.gd").new()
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
var size_icon: HeroIcon
var troop_size: Label  # what one troop takes of the hero's leadership
var capacity: Label
var feedback: Label
var restrictions: Label
var to_army: Button
var done: Button
var shell: ResponsiveShell
var card: PanelContainer

## Opaque like the city screen, so no map shows around it.
func _draw() -> void:
    var beside := get_viewport_rect().size.x > UiStyle.PANEL_SIZE.x
    draw_rect(Rect2(Vector2.ZERO, size) if beside else Rect2(-global_position, get_viewport_rect().size), RavenTheme.WOOD_DARK)

func _ready() -> void:
    resized.connect(queue_redraw)
    visibility_changed.connect(queue_redraw)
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
    card = PanelContainer.new()
    box.add_child(card)
    var details := HBoxContainer.new()
    details.add_theme_constant_override("separation", 14)
    card.add_child(details)
    troop_portrait = TextureRect.new()
    troop_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    troop_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    troop_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    details.add_child(troop_portrait)
    summary = Label.new()
    summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var facts := VBoxContainer.new()
    facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.add_child(facts)
    facts.add_child(summary)
    var size_row := HBoxContainer.new()
    size_row.add_theme_constant_override("separation", 6)
    facts.add_child(size_row)
    size_icon = HeroIcon.make("leadership", 24)
    size_row.add_child(size_icon)
    troop_size = Label.new()
    troop_size.name = "TroopSize"
    size_row.add_child(troop_size)
    quantity = QuantityPicker.new()
    quantity.sentence = "%d to hire (of %d)"
    quantity.min_value = 1
    quantity.prefix = "Quantity"
    quantity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    quantity.value_changed.connect(func(_value: float) -> void: _refresh())
    box.add_child(quantity)
    shell.track_touch(quantity)
    maximum = CheckButton.new()
    maximum.name = "RecruitMaximum"
    maximum.text = tr("As many as possible")
    maximum.toggled.connect(func(_pressed: bool) -> void: _refresh())
    box.add_child(maximum)
    shell.track_action(maximum)
    to_army = _button(shell.actions, "BuyArmyTroops", "Buy for Army", _buy)
    capacity = Label.new()
    capacity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(capacity)
    restrictions = Label.new()
    restrictions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    shell.add_footer(restrictions)  # always in view, however short the screen
    feedback = Label.new()
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    shell.add_footer(feedback)
    done = _button(shell.actions, "RecruitmentDone", "Done", func() -> void: finished.emit())
    CityUi.on_resize(self, _style)
    _style()

## Sizes in points, as on the city's Recruit tab.
func _style() -> void:
    var points := CityUi.unit(self)
    RavenTheme.title_label(shell.heading, int(25 * points))
    box.add_theme_constant_override("separation", int(8 * points))
    card.add_theme_stylebox_override("panel", CityUi.box(RavenTheme.NAVY, RavenTheme.BRASS_DARK, 2, 8, 8 * points))
    troop_portrait.custom_minimum_size = Vector2.ONE * (64 if CityUi.narrow(self) else 84) * points
    size_icon.custom_minimum_size = Vector2.ONE * 16 * points
    for label: Label in [summary, troop_size, capacity]:
        label.add_theme_font_size_override("font_size", int(15 * points))
        label.add_theme_color_override("font_color", RavenTheme.CREAM)
    for note: Array in [[restrictions, CityUi.SHORT], [feedback, CityUi.GOOD], [quantity.heading, RavenTheme.BRASS_LIGHT]]:
        note[0].add_theme_font_override("font", RavenTheme.body_font(true))
        note[0].add_theme_font_size_override("font_size", int(15 * points))
        note[0].add_theme_color_override("font_color", note[1])
    for button: Button in [quantity.minus, quantity.plus, quantity.preset_one, quantity.preset_half, quantity.preset_all, done]:
        RavenTheme.apply_wood_button(button, int(16 * points))
    maximum.add_theme_font_size_override("font_size", int(15 * points))
    RavenTheme.apply_brass_button(to_army, int(17 * points))
    var chosen := CityUi.box(RavenTheme.PARCHMENT, RavenTheme.BRASS, 3, 8, 4)
    for choice: Button in troop_option.get_children():
        RavenTheme.apply_wood_button(choice, int(16 * points))
        choice.add_theme_stylebox_override("pressed", chosen)
        choice.add_theme_stylebox_override("hover_pressed", chosen)
        for color_name: String in ["font_pressed_color", "font_hover_pressed_color"]:
            choice.add_theme_color_override(color_name, RavenTheme.INK)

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
    _style()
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
    var count := mini(int(quantity.value), stock.reserve)  # the picker cannot rest on 0
    var gold: int = state.factions[state.player].gold
    var army_quote: Dictionary = state.recruitment_quote(state.player, tile, troop, true)
    var army_limit: int = army_quote.get("maximum", 0)
    quantity.editable = not maximum.button_pressed
    var price_detail := "%d gold each · %d gold total" % [line.price, line.price * count]
    if stock.reserve == 0:
        price_detail = "%d gold each" % line.price
    elif maximum.button_pressed:
        price_detail = "%d gold each\nAt most %d now · %d gold" % [line.price, army_limit, line.price * army_limit]
    var batch_detail := "Replenishes %d in %d days" % [line.batch, stock.days_remaining]
    summary.text = "%s\nAvailable · %d / %d\n%s\n%s\nTreasury · %d gold" % [
        neutral_site_name, stock.reserve, line.cap, batch_detail, price_detail, gold,
    ]
    # The heading names what the button buys, also while the picker rests.
    quantity.heading.text = tr(quantity.sentence) % [army_limit if maximum.button_pressed else count, stock.reserve]
    var requested := 1 if maximum.button_pressed else maxi(count, 1)
    to_army.disabled = requested > army_limit
    var rooms := PackedStringArray()
    var army: Dictionary = state.selected_army(state.player)
    rooms.append(tr("In army %d") % army.troops.get(troop, 0))
    rooms.append(tr("Leadership %d/%d") % [Movement.leadership_used(army.troops), state.leadership(army)])
    if army_quote.has("capacity"):
        rooms.append(tr("%d more fit") % army_quote.capacity)
    capacity.text = " · ".join(rooms)
    capacity.text += "\n" + _details_text.describe(troop)
    var limits := PackedStringArray()
    if army_quote.get("reserve", -1) == army_limit:
        limits.append(tr("stock"))
    if army_quote.get("capacity", -1) == army_limit:
        limits.append(tr("leadership"))
    if army_quote.get("affordable", -1) == army_limit:
        limits.append(tr("gold"))
    if not limits.is_empty():
        capacity.text += "\n" + tr("Max %d · Limited by %s") % [army_limit, ", ".join(limits)]
    var order: Dictionary = state.preview_neutral_purchase(state.player, tile, troop, army_limit if maximum.button_pressed else count)
    if not order.is_empty():
        capacity.text += "\n" + _details_text.stack(order) + "\n" + _details_text.changes(order)
        capacity.text += "\n" + tr("Gold %d to %d") % [gold, order.gold_remaining]
        if order.movement_after < order.movement_before:
            capacity.text += "\n" + tr("These troops slow the army.")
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
    var hired: bool = state.recruit_troops(state.player, tile, troop, count, true)
    feedback.add_theme_color_override("font_color", CityUi.GOOD if hired else CityUi.SHORT)
    if hired:
        feedback.text = tr("%d %s recruited.") % [count, CityUi.counted(SettlementSummary.troop_name(troop, civilization), count)]
        purchase_completed.emit()
    else:
        feedback.text = "Recruitment unavailable."
    feedback.show()
    _refresh()
