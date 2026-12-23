extends HBoxContainer

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")

## The troops are divided in fair shares; the exchange screen follows to adjust them.
signal split_requested(hero_ids: Array)
signal canceled
signal presentation_changed

var hero_buttons: Dictionary  # hero ID -> toggle, pressed when the hero leaves
var hero_rows: BoxContainer
var split_button: Button
var feedback: Label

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
    hero_label.text = tr("Tap the heroes who leave")
    hero_label.add_theme_font_size_override("font_size", 24)
    box.add_child(hero_label)
    hero_rows = BoxContainer.new()
    hero_rows.add_theme_constant_override("separation", 6)
    box.add_child(hero_rows)
    var troop_label := Label.new()
    troop_label.text = tr("The troops are shared out by leadership. You can move them between the armies next.")
    troop_label.add_theme_font_size_override("font_size", 24)
    troop_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(troop_label)
    feedback = Label.new()
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback.hide()
    box.add_child(feedback)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    RavenTheme.apply_wood_button(_button(actions, tr("Cancel"), func() -> void: canceled.emit()), 24)
    split_button = _button(actions, tr("Split"), _request_split)
    RavenTheme.apply_brass_button(split_button, 24)
    get_viewport().size_changed.connect(_arrange_heroes)
    _arrange_heroes()

## A wide screen is short, so the heroes stand side by side there.
func _arrange_heroes() -> void:
    var view := get_viewport_rect().size
    hero_rows.vertical = view.y >= view.x

func open(army: Dictionary, civilization := "Human") -> void:
    refuse("")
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
    show()

func _on_hero_toggled() -> void:
    refuse("")
    _refresh_heroes()

func refuse(reason: String) -> void:
    feedback.text = reason
    feedback.visible = reason != ""

## Somebody has to leave and somebody has to stay.
func _refresh_heroes() -> void:
    for button: Button in hero_buttons.values():
        button.text = "%s %s" % [button.get_meta("hero"), tr("leaves") if button.button_pressed else tr("stays")]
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
    split_requested.emit(departing_hero_ids())
