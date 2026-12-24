extends VBoxContainer

## A visiting army shares one roster; these tabs only inspect its heroes. The framed card names the selected
## hero and the troops they bring, as in the approved City Details mockup (#472).
signal presentation_changed
signal transfer_pressed
signal meet_pressed
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const TAP_SLACK := 0.25  # of a touch target, as in item_drag.gd
const UiStyle = preload("res://scripts/ui/ui_style.gd")

var tabs: HFlowContainer
var details: Label
var heading: Label
var card: PanelContainer
var card_portrait: TextureRect
var card_title: Label
var card_troops: Label
var heroes: Array = []
var selected_id := -1
var civilization := "Human"
var troop_line := ""
var details_open := false
var _press := Vector2.INF
var transfer_button: Button
## Another own hero is within reach of the visitor.
var meet_button: Button

func _ready() -> void:
    heading = Label.new()
    heading.text = tr("Visiting heroes")
    heading.add_theme_font_size_override("font_size", 12)
    heading.add_theme_color_override("font_color", Color("9fb0c4"))
    add_child(heading)
    tabs = HFlowContainer.new()
    tabs.add_theme_constant_override("h_separation", 8)
    tabs.add_theme_constant_override("v_separation", 8)
    add_child(tabs)
    card = PanelContainer.new()
    card.name = "VisitingHeroCard"
    var box := StyleBoxFlat.new()
    box.bg_color = Color("101b2b")
    box.border_color = Color("a68b3f")
    box.set_border_width_all(2)
    box.set_corner_radius_all(12)
    box.set_content_margin_all(8)
    card.add_theme_stylebox_override("panel", box)
    add_child(card)
    card.gui_input.connect(_card_input)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    card.add_child(row)
    card_portrait = TextureRect.new()
    card_portrait.custom_minimum_size = Vector2(56, 56)
    card_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    card_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    row.add_child(card_portrait)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_child(column)
    card_title = Label.new()
    card_title.add_theme_font_size_override("font_size", 18)
    card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(card_title)
    card_troops = Label.new()
    card_troops.add_theme_font_size_override("font_size", 12)
    card_troops.add_theme_color_override("font_color", Color("9fb0c4"))
    card_troops.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(card_troops)
    transfer_button = Button.new()
    transfer_button.name = "TransferTroops"
    transfer_button.text = tr("Transfer troops")
    transfer_button.custom_minimum_size = Vector2(176, 56)
    UiStyle.gold_button(transfer_button)
    transfer_button.add_theme_font_size_override("font_size", 18)
    transfer_button.pressed.connect(func() -> void: transfer_pressed.emit())
    row.add_child(transfer_button)
    meet_button = Button.new()
    meet_button.name = "MeetFromCity"
    meet_button.text = tr("Meet Hero")
    meet_button.pressed.connect(meet_pressed.emit)
    meet_button.hide()
    add_child(meet_button)
    details = Label.new()
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.add_theme_font_size_override("font_size", 13)
    details.visible = false  # tap the selected hero again to read the full sheet
    add_child(details)
    get_window().size_changed.connect(_resize_tabs)

func show_heroes(visitors: Array, army_civilization: String = "Human", troops_summary: String = "") -> void:
    heroes = visitors
    civilization = army_civilization
    troop_line = troops_summary
    for child: Node in tabs.get_children():
        tabs.remove_child(child)
        child.queue_free()
    var selected: Dictionary = {}
    for hero: Dictionary in heroes:
        var button := Button.new()
        button.text = "%s · %s %d" % [hero.name, hero.class, hero.level]
        button.accessibility_name = hero.name
        button.toggle_mode = true
        button.custom_minimum_size = Vector2(104, 56)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.icon = HeroPresentation.portrait(hero, civilization)
        button.expand_icon = true
        button.clip_text = true
        button.add_theme_font_size_override("font_size", 13)
        button.pressed.connect(_select.bind(hero.id))
        tabs.add_child(button)
        if hero.id == selected_id:
            selected = hero
    if selected.is_empty() and not heroes.is_empty():
        selected = heroes.front()
        selected_id = selected.id
    if selected.is_empty():
        selected_id = -1
        details.text = tr("No visiting heroes.")
        details.visible = true
    else:
        details.text = HeroPresentation.details(selected)
        details.visible = details_open
    for index in tabs.get_child_count():
        var button: Button = tabs.get_child(index)
        button.button_pressed = heroes[index].id == selected_id
    heading.visible = heroes.size() > 1
    tabs.visible = heroes.size() > 1
    _show_card(selected)
    _resize_tabs()

func _show_card(hero: Dictionary) -> void:
    card.visible = not hero.is_empty()
    if hero.is_empty():
        return
    var points := CityUi.unit(self)
    card.get_theme_stylebox("panel").set_content_margin_all(4 * points)
    card_portrait.custom_minimum_size = Vector2(42, 42) * points
    card_title.add_theme_font_size_override("font_size", int(15 * points))
    card_troops.add_theme_font_size_override("font_size", int(12 * points))
    RavenTheme.apply_brass_button(transfer_button, int(15 * points))
    transfer_button.custom_minimum_size = Vector2(124, 44) * points
    RavenTheme.apply_wood_button(meet_button, int(15 * points))
    meet_button.custom_minimum_size.y = 44 * points
    heading.add_theme_font_size_override("font_size", int(12 * points))
    details.add_theme_font_size_override("font_size", int(14 * points))
    card_portrait.texture = HeroPresentation.portrait(hero, civilization)
    card_title.text = tr("%s is visiting") % hero.name
    card_troops.text = troop_line

## Tapping the card toggles the selected hero's full sheet, so a lone visitor's details stay reachable.
## A tap opens or closes the details; a drag that starts here scrolls the page. The button on the card has its own tap,
## which also arrives here because it lets a drag through.
func _card_input(event: InputEvent) -> void:
    if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
        return
    if event.pressed:
        var on_button := transfer_button.visible and transfer_button.get_global_rect().has_point(event.global_position)
        _press = Vector2.INF if on_button else event.global_position
        return
    var tapped := _press.distance_to(event.global_position) < UiStyle.touch_px(card) * TAP_SLACK
    _press = Vector2.INF
    if tapped and selected_id >= 0:
        details_open = not details_open
        details.visible = details_open
        presentation_changed.emit()

func _select(hero_id: int) -> void:
    for index in heroes.size():
        if heroes[index].id != hero_id:
            continue
        details_open = (details_open and selected_id == hero_id) if selected_id != hero_id else not details_open
        selected_id = hero_id
        details.text = HeroPresentation.details(heroes[index])
        details.visible = details_open
        for tab_index in tabs.get_child_count():
            var button: Button = tabs.get_child(tab_index)
            button.button_pressed = tab_index == index
        _show_card(heroes[index])
        presentation_changed.emit()
        return

func _resize_tabs() -> void:
    var height := float(get_window().size.y)
    if OS.has_feature("web"):
        height = float(JavaScriptBridge.eval("window.innerHeight"))
    var target := maxf(44.0, ceilf(44.0 * get_viewport_rect().size.y / maxf(height, 1.0)))
    for button: Button in tabs.get_children():
        button.custom_minimum_size.y = maxf(56.0, target)
    if transfer_button != null:
        transfer_button.custom_minimum_size.y = maxf(56.0, target)
