extends CenterContainer

signal plotted_multi(hero_ids: Array, troops: Dictionary)
signal canceled

var hero_option: OptionButton
var second_hero_option: OptionButton
var troop_rows: GridContainer
var quantities: Dictionary

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 320
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    hero_option = OptionButton.new()
    hero_option.custom_minimum_size.y = 44
    box.add_child(hero_option)
    second_hero_option = OptionButton.new()
    second_hero_option.custom_minimum_size.y = 44
    second_hero_option.tooltip_text = "Optional second departing hero"
    box.add_child(second_hero_option)
    var troop_label := Label.new()
    troop_label.text = "Troops departing with the selected heroes"
    box.add_child(troop_label)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size.y = 130
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    troop_rows = GridContainer.new()
    troop_rows.columns = 2
    troop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(troop_rows)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    _button(actions, "Cancel", func() -> void: canceled.emit())
    _button(actions, "Choose Tile", _plot)

func open(army: Dictionary) -> void:
    hero_option.clear()
    second_hero_option.clear()
    second_hero_option.add_item("No second hero", 0)
    for hero: Dictionary in army.heroes:
        hero_option.add_item("%s · Hero %d" % [hero.class, hero.id], hero.id)
        second_hero_option.add_item("%s · Hero %d" % [hero.class, hero.id], hero.id)
    for child in troop_rows.get_children():
        troop_rows.remove_child(child)
        child.queue_free()
    quantities.clear()
    var troop_names: Array = army.troops.keys()
    troop_names.sort()
    for troop: String in troop_names:
        var label := Label.new()
        label.text = troop.capitalize()
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        troop_rows.add_child(label)
        var quantity := SpinBox.new()
        quantity.max_value = army.troops[troop]
        quantity.custom_minimum_size.y = 40
        troop_rows.add_child(quantity)
        quantities[troop] = quantity
    show()

func _button(parent: HBoxContainer, label: String, action: Callable) -> void:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 44
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)

func _plot() -> void:
    var troops := {}
    for troop: String in quantities:
        var amount: int = int(quantities[troop].value)
        if amount > 0:
            troops[troop] = amount
    var hero_ids: Array = [hero_option.get_selected_id()]
    if second_hero_option.get_selected_id() > 0 \
            and second_hero_option.get_selected_id() != hero_option.get_selected_id():
        hero_ids.append(second_hero_option.get_selected_id())
    plotted_multi.emit(hero_ids, troops)
