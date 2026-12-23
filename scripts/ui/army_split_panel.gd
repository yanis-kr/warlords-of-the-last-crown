extends HBoxContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")

const CityUi = preload("res://scripts/ui/city_ui.gd")

signal split_requested(hero_ids: Array, troops: Dictionary)
signal canceled
signal presentation_changed

var hero_buttons: Dictionary  # hero ID -> toggle, pressed when the hero leaves
var hero_rows: BoxContainer
var split_button: Button
var feedback: Label
var suggest: Callable  # departing hero IDs -> troop counts
var troop_rows: GridContainer
var quantities: Dictionary

func _ready() -> void:
    alignment = BoxContainer.ALIGNMENT_CENTER
    var frame := PanelContainer.new()
    frame.add_theme_stylebox_override("panel", RavenTheme.panel_style("wood"))
    add_child(frame)
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 560
    box.add_theme_constant_override("separation", 8)
    frame.add_child(box)
    var title := Label.new()
    title.text = tr("Split army")
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    RavenTheme.title_label(title, 40)
    box.add_child(title)
    var hero_label := Label.new()
    hero_label.text = "Tap the heroes who leave"
    hero_label.add_theme_font_size_override("font_size", 24)
    box.add_child(hero_label)
    hero_rows = BoxContainer.new()
    hero_rows.add_theme_constant_override("separation", 6)
    box.add_child(hero_rows)
    var troop_label := Label.new()
    troop_label.text = "Troops who leave with them. The rest stay."
    troop_label.add_theme_font_size_override("font_size", 24)
    troop_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(troop_label)
    var scroll := ScrollContainer.new()
    # The list takes whatever height is left, so Split and Cancel stay on a short screen.
    scroll.custom_minimum_size.y = 96
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    troop_rows = GridContainer.new()
    troop_rows.columns = 3
    troop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(troop_rows)
    feedback = Label.new()
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback.hide()
    box.add_child(feedback)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    RavenTheme.apply_wood_button(_button(actions, "Cancel", func() -> void: canceled.emit()), 24)
    split_button = _button(actions, "Split", _request_split)
    RavenTheme.apply_brass_button(split_button, 24)
    get_viewport().size_changed.connect(_arrange_heroes)
    _arrange_heroes()

## A wide screen is short, so the heroes stand side by side there.
func _arrange_heroes() -> void:
    var view := get_viewport_rect().size
    hero_rows.vertical = view.y >= view.x

func open(army: Dictionary, suggestion := Callable(), civilization := "Human") -> void:
    suggest = suggestion
    for child in hero_rows.get_children():
        hero_rows.remove_child(child)
        child.queue_free()
    hero_buttons.clear()
    for hero: Dictionary in army.heroes:
        var button := _button(hero_rows, "", _on_hero_toggled)
        button.toggle_mode = true
        button.set_meta("hero", str(hero.get("name", hero.class)))
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.icon = ArtAssets.hero_portrait(hero, civilization)
        button.add_theme_constant_override("icon_max_width", 52)
        hero_buttons[hero.id] = button
    # The last hero to join is the likeliest to leave.
    if not army.heroes.is_empty():
        hero_buttons[army.heroes.back().id].button_pressed = true
    _refresh_heroes()
    for child in troop_rows.get_children():
        troop_rows.remove_child(child)
        child.queue_free()
    quantities.clear()
    # The ribbon's tier order; a type that only an old save holds comes last.
    var troop_names: Array = ArtAssets.TROOP_ORDER.filter(func(troop: String) -> bool: return army.troops.has(troop))
    troop_names.append_array(army.troops.keys().filter(func(troop: String) -> bool: return not troop_names.has(troop)))
    for troop: String in troop_names:
        troop_rows.add_child(CityUi.picture(ArtAssets.troop_portrait(troop, civilization), 64, 64))
        var label := Label.new()
        label.text = RosterNames.troop_name(troop, "")
        label.add_theme_font_size_override("font_size", 22)
        troop_rows.add_child(label)
        var quantity := QuantityPicker.new()
        quantity.compact = true
        quantity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        quantity.min_value = 0
        quantity.max_value = army.troops[troop]
        quantity.value = 0
        quantity.minus.accessibility_name = "Fewer %s leave" % label.text
        quantity.plus.accessibility_name = "More %s leave" % label.text
        quantity.slider.accessibility_name = "%s who leave" % label.text
        quantity.value_changed.connect(func(_value: float) -> void: presentation_changed.emit())
        troop_rows.add_child(quantity)
        quantities[troop] = quantity
    _suggest_troops()
    show()

func _on_hero_toggled() -> void:
    _refresh_heroes()
    _suggest_troops()

## Starts from a fair share for whoever leaves; the player can change it.
func _suggest_troops() -> void:
    refuse("")
    if not suggest.is_valid() or split_button.disabled:
        return
    var share: Dictionary = suggest.call(departing_hero_ids())
    for troop: String in quantities:
        quantities[troop].value = share.get(troop, 0)

func refuse(reason: String) -> void:
    feedback.text = reason
    feedback.visible = reason != ""

## Somebody has to leave and somebody has to stay.
func _refresh_heroes() -> void:
    for button: Button in hero_buttons.values():
        button.text = "%s %s" % [button.get_meta("hero"), "leaves" if button.button_pressed else "stays"]
        # Gold marks who leaves; the word says it too.
        if button.button_pressed:
            RavenTheme.apply_brass_button(button, 22)
        else:
            RavenTheme.apply_wood_button(button, 22)
    split_button.disabled = departing_hero_ids().size() in [0, hero_buttons.size()]
    presentation_changed.emit()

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
