extends VBoxContainer

## A visiting army shares one roster; these tabs only inspect its heroes.
signal presentation_changed
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")

var tabs: HFlowContainer
var details: Label
var heroes: Array = []
var selected_id := -1

func _ready() -> void:
    var heading := Label.new()
    heading.text = tr("Visiting heroes")
    add_child(heading)
    tabs = HFlowContainer.new()
    add_child(tabs)
    details = Label.new()
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(details)
    get_window().size_changed.connect(_resize_tabs)

func show_heroes(visitors: Array) -> void:
    heroes = visitors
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
    else:
        details.text = HeroPresentation.details(selected)
    for index in tabs.get_child_count():
        var button: Button = tabs.get_child(index)
        button.button_pressed = heroes[index].id == selected_id
    _resize_tabs()

func _select(hero_id: int) -> void:
    for index in heroes.size():
        if heroes[index].id != hero_id:
            continue
        selected_id = hero_id
        details.text = HeroPresentation.details(heroes[index])
        for tab_index in tabs.get_child_count():
            var button: Button = tabs.get_child(tab_index)
            button.button_pressed = tab_index == index
        presentation_changed.emit()
        return

func _resize_tabs() -> void:
    var height := float(get_window().size.y)
    if OS.has_feature("web"):
        height = float(JavaScriptBridge.eval("window.innerHeight"))
    var target := maxf(44.0, ceilf(44.0 * get_viewport_rect().size.y / maxf(height, 1.0)))
    for button: Button in tabs.get_children():
        button.custom_minimum_size.y = maxf(56.0, target)
