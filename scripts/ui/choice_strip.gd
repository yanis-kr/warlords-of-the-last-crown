class_name ChoiceStrip
extends HFlowContainer

## Touch replacement for a dropdown (#473): every choice is a visible, framed toggle button, so a
## stack, hero or approach is picked with one tap. It keeps the OptionButton API the panels and
## tests already use (add_item, select, selected, get_selected_id/metadata, item_selected, ...).

signal item_selected(index: int)

const TOUCH_HEIGHT := 48.0

var selected: int:
    get:
        return _selected
    set(index):
        select(index)
var disabled := false:
    set(value):
        disabled = value
        for button: Button in _buttons:
            button.disabled = disabled or _locked.get(button, false)
var item_count: int:
    get:
        return _buttons.size()

var _selected := -1
var _buttons: Array[Button] = []
var _ids: Array[int] = []
var _meta: Array = []
var _locked: Dictionary = {}
var _group := ButtonGroup.new()

func _init() -> void:
    add_theme_constant_override("h_separation", 6)
    add_theme_constant_override("v_separation", 6)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL

func add_item(label: String, id: int = -1) -> void:
    add_icon_item(null, label, id)

func add_icon_item(icon: Texture2D, label: String, id: int = -1) -> void:
    var button := Button.new()
    button.text = label
    button.icon = icon
    button.expand_icon = icon != null
    button.toggle_mode = true
    button.button_group = _group
    button.clip_text = true
    button.custom_minimum_size = Vector2(96, TOUCH_HEIGHT)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.focus_mode = Control.FOCUS_NONE
    button.disabled = disabled
    var index := _buttons.size()
    button.pressed.connect(func() -> void: _pick(index))
    add_child(button)
    _buttons.append(button)
    _ids.append(id if id >= 0 else index)
    _meta.append(null)
    if _selected < 0:
        select(0)

func clear() -> void:
    for button: Button in _buttons:
        remove_child(button)
        button.queue_free()
    _buttons.clear()
    _ids.clear()
    _meta.clear()
    _locked.clear()
    _group = ButtonGroup.new()
    _selected = -1

func select(index: int) -> void:
    _selected = index
    for position in _buttons.size():
        _buttons[position].set_pressed_no_signal(position == index)

func _pick(index: int) -> void:
    select(index)
    item_selected.emit(index)

func get_selected_id() -> int:
    return _ids[selected] if selected >= 0 and selected < _ids.size() else -1

func get_selected_metadata() -> Variant:
    return _meta[selected] if selected >= 0 and selected < _meta.size() else null

func get_item_text(index: int) -> String:
    return _buttons[index].text

func set_item_text(index: int, text: String) -> void:
    _buttons[index].text = text

func get_item_id(index: int) -> int:
    return _ids[index]

func get_item_index(id: int) -> int:
    return _ids.find(id)

func get_item_metadata(index: int) -> Variant:
    return _meta[index]

func set_item_metadata(index: int, metadata: Variant) -> void:
    _meta[index] = metadata

func set_item_disabled(index: int, off: bool) -> void:
    _locked[_buttons[index]] = off
    _buttons[index].disabled = disabled or off

func is_item_disabled(index: int) -> bool:
    return _buttons[index].disabled

func set_item_tooltip(index: int, text: String) -> void:
    _buttons[index].tooltip_text = text

func set_item_icon(index: int, icon: Texture2D) -> void:
    _buttons[index].icon = icon
    _buttons[index].expand_icon = icon != null
