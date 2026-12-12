extends VBoxContainer

signal started(first_faction: int, seats: Array[Dictionary])
signal cancelled

const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const HUMAN_CONTROLLER := 3

var starter: OptionButton
var colors: Array[OptionButton] = []
var civilizations: Array[OptionButton] = []
var controllers: Array[OptionButton] = []
var feedback: Label

func open(heading: String, seat_count: int) -> void:
    for child in get_children():
        remove_child(child)
        child.queue_free()
    colors.clear()
    civilizations.clear()
    controllers.clear()

    var title := Label.new()
    title.text = heading
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 24)
    add_child(title)

    var first := HBoxContainer.new()
    add_child(first)
    var first_label := Label.new()
    first_label.text = tr("Starting faction")
    first.add_child(first_label)
    starter = _option(first)
    for seat in range(1, seat_count + 1):
        starter.add_item(tr("Faction %d") % seat, seat)
    starter.select(0)

    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    scroll.scroll_deadzone = 12
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_child(scroll)
    var grid := GridContainer.new()
    grid.columns = 4
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    scroll.add_child(grid)
    for header in [tr("Faction"), tr("Color"), tr("Civilization"), tr("Controller")]:
        var column := Label.new()
        column.text = header
        grid.add_child(column)

    var palette: Array = FactionSetup.COLORS.keys()
    var swatches := {}
    for key: String in palette:
        var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
        image.fill(FactionSetup.COLORS[key])
        swatches[key] = ImageTexture.create_from_image(image)
    for index in range(seat_count):
        var label := Label.new()
        label.text = str(index + 1)
        grid.add_child(label)
        var color := _option(grid)
        for key: String in palette:
            color.add_icon_item(swatches[key], tr(key))
        color.select(index)
        colors.append(color)
        var civilization := _option(grid)
        for kind: String in FactionSetup.CIVILIZATIONS:
            civilization.add_item(tr(kind))
        civilization.add_item(tr("Random"))
        civilization.select(0 if index == 0 else FactionSetup.CIVILIZATIONS.size())
        civilizations.append(civilization)
        var controller := _option(grid)
        controller.add_item(tr("Human"), HUMAN_CONTROLLER)
        controller.add_item(tr("AI · Easy"), FactionSetup.AiDifficulty.EASY)
        controller.add_item(tr("AI · Normal"), FactionSetup.AiDifficulty.NORMAL)
        controller.add_item(tr("AI · Hard"), FactionSetup.AiDifficulty.HARD)
        controller.select(0 if index == 0 else controller.get_item_index(FactionSetup.AiDifficulty.NORMAL))
        controllers.append(controller)

    feedback = Label.new()
    feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback.hide()
    add_child(feedback)
    var actions := HBoxContainer.new()
    add_child(actions)
    _add_action(actions, tr("Back"), cancelled.emit)
    _add_action(actions, tr("Start Campaign"), _start)
    show()

func _option(parent: Container) -> OptionButton:
    var option := OptionButton.new()
    option.custom_minimum_size.y = 50
    if parent is GridContainer:
        # Let the scroll container cancel a press when the pointer becomes a drag.
        option.mouse_filter = Control.MOUSE_FILTER_PASS
        option.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
    option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    option.get_popup().add_theme_constant_override("v_separation", 18)
    parent.add_child(option)
    return option

func _add_action(parent: Container, caption: String, action: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 50
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)

func _start() -> void:
    var first := starter.get_selected_id()
    if controllers[first - 1].get_selected_id() != HUMAN_CONTROLLER:
        show_error(tr("Set the starting faction to Human."))
        return
    var seats: Array[Dictionary] = []
    var used_colors := {}
    var palette: Array = FactionSetup.COLORS.keys()
    for index in colors.size():
        var color: String = palette[colors[index].selected]
        if used_colors.has(color):
            show_error(tr("Choose a different color for each faction."))
            return
        used_colors[color] = true
        var choice := civilizations[index].selected
        var civilization: String = FactionSetup.CIVILIZATIONS[choice] \
            if choice < FactionSetup.CIVILIZATIONS.size() else "Random"
        var seat := {"color": color, "civilization": civilization}
        var difficulty := controllers[index].get_selected_id()
        if difficulty != HUMAN_CONTROLLER:
            seat.ai_difficulty = difficulty
        seats.append(seat)
    started.emit(first, seats)

func show_error(message: String) -> void:
    feedback.text = message
    feedback.show()
