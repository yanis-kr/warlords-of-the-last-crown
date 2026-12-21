extends MarginContainer

signal finished
signal manage_troops_requested

const Artifacts = preload("res://scripts/core/artifacts.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

var state
var hero_picker: OptionButton
var items: OptionButton
var effect: Label
var recipient: OptionButton
var equip_button: Button
var transfer_button: Button
var forge_button: Button
var forge_confirmation: ConfirmationDialog
var manage_troops_button: Button

func _ready() -> void:
    # Mockup treatment shared with the Hero, City and Move troops screens: header with Back and Close, a framed card
    # and gold / steel buttons (v0.11 acceptance review of the Artifacts screen).
    for side: String in ["left", "top", "right", "bottom"]:
        add_theme_constant_override("margin_" + side, 12)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # pinned under the top of the screen like the other management screens
    column.add_theme_constant_override("separation", 12)
    add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    header.add_child(_header_button("back", "Back"))
    var title := Label.new()
    title.text = "Artifacts"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color("e9c46a"))
    header.add_child(title)
    header.add_child(_header_button("close", "Close"))
    var card := PanelContainer.new()
    var frame := StyleBoxFlat.new()
    frame.bg_color = Color("14233a")
    frame.border_color = Color("8d7a4a")
    frame.set_border_width_all(2)
    frame.set_corner_radius_all(14)
    frame.set_content_margin_all(14)
    card.add_theme_stylebox_override("panel", frame)
    column.add_child(card)
    var box := GridContainer.new()
    box.columns = 2
    box.add_theme_constant_override("h_separation", 12)
    box.add_theme_constant_override("v_separation", 10)
    card.add_child(box)
    hero_picker = _picker(box, "Hero")
    items = _picker(box, "Artifact")
    var effect_title := Label.new()
    effect_title.text = "Bonus"
    effect_title.add_theme_font_size_override("font_size", 18)
    effect_title.add_theme_color_override("font_color", Color("b7c4d6"))
    box.add_child(effect_title)
    effect = Label.new()
    effect.add_theme_font_size_override("font_size", 18)
    effect.add_theme_color_override("font_color", Color("e9c46a"))
    box.add_child(effect)
    recipient = _picker(box, "Give to")
    hero_picker.item_selected.connect(func(_index: int) -> void: _refresh_inventory())
    items.item_selected.connect(func(_index: int) -> void: _refresh_actions())
    equip_button = _button(box, "Equip", _toggle_equipment)
    transfer_button = _button(box, "Transfer", _exchange)
    manage_troops_button = _button(box, "Manage Troops", func() -> void: manage_troops_requested.emit())
    manage_troops_button.visible = false
    forge_button = _button(box, "Forge the Lost Crown", _ask_to_forge)
    forge_confirmation = ConfirmationDialog.new()
    forge_confirmation.title = "Ancient Forge"
    forge_confirmation.dialog_text = "Forge the Lost Crown and win the campaign?"
    forge_confirmation.ok_button_text = "Forge the Lost Crown"
    forge_confirmation.confirmed.connect(_confirm_forge)
    add_child(forge_confirmation)
    UiStyle.gold_button(equip_button)
    for secondary: Button in [transfer_button, manage_troops_button, forge_button]:
        UiStyle.steel_button(secondary)

func _header_button(kind: String, accessible: String) -> Button:
    var button := Button.new()
    button.icon = UiStyle.glyph(kind)
    button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.accessibility_name = accessible
    button.tooltip_text = accessible
    button.custom_minimum_size = Vector2(72, 44)
    UiStyle.keep_touch_height(button, 44.0, true)
    UiStyle.steel_button(button)
    button.pressed.connect(func() -> void: finished.emit())
    return button

func open(game_state, preferred_hero_id := 0, preferred_artifact_id := "") -> void:
    state = game_state
    hero_picker.clear()
    for hero: Dictionary in state.selected_army(state.player).heroes:
        hero_picker.add_item(hero.name, hero.id)
        hero_picker.set_item_metadata(hero_picker.item_count - 1, hero)
        if hero.id == preferred_hero_id or (preferred_hero_id == 0
                and (not hero.equipment.is_empty() or not hero.backpack.is_empty())):
            hero_picker.select(hero_picker.item_count - 1)
    if hero_picker.selected < 0 and hero_picker.item_count > 0:
        hero_picker.select(0)
    _refresh_inventory()
    if not preferred_artifact_id.is_empty():
        for index in items.item_count:
            var item: Dictionary = items.get_item_metadata(index)
            if item.get("id", "") == preferred_artifact_id:
                items.select(index)
                break
        _refresh_actions()
    show()

func _picker(parent: Container, label: String) -> OptionButton:
    var title := Label.new()
    title.text = label
    parent.add_child(title)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color("b7c4d6"))
    var select := OptionButton.new()
    select.custom_minimum_size = Vector2(300, 44)
    UiStyle.keep_touch_height(select)
    select.add_theme_font_size_override("font_size", 18)
    select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    UiStyle.steel_button(select)
    parent.add_child(select)
    return select

func _button(parent: Container, label: String, pressed: Callable) -> Button:
    var button := Button.new()
    button.text = label
    UiStyle.keep_touch_height(button)
    button.pressed.connect(pressed)
    parent.add_child(button)
    return button

func _refresh_inventory() -> void:
    manage_troops_button.visible = false
    items.clear()
    recipient.clear()
    var hero: Dictionary = hero_picker.get_selected_metadata()
    for artifact_id: String in hero.equipment.values():
        _add_item(artifact_id, true)
    for artifact_id: String in hero.backpack:
        _add_item(artifact_id, false)
    if items.item_count == 0:
        items.add_item("No artifacts")
        items.disabled = true
    else:
        items.disabled = false
    for index in hero_picker.item_count:
        if index != hero_picker.selected:
            recipient.add_item(hero_picker.get_item_text(index), hero_picker.get_item_id(index))
    recipient.disabled = recipient.item_count == 0
    _refresh_actions()

func _add_item(artifact_id: String, equipped: bool) -> void:
    var location := "Equipped" if equipped else "Backpack"
    items.add_item("%s (%s)" % [Artifacts.ITEMS[artifact_id].name, location])
    items.set_item_metadata(items.item_count - 1, {"id": artifact_id, "equipped": equipped})
    items.set_item_tooltip(items.item_count - 1, Artifacts.ITEMS[artifact_id].description)

func _refresh_actions() -> void:
    var item: Dictionary = {} if items.disabled else items.get_selected_metadata()
    effect.text = "" if item.is_empty() else Artifacts.ITEMS[item.id].description
    forge_button.visible = not items.disabled and state.can_forge_crown(
        state.player, hero_picker.get_selected_id(), item.id)
    equip_button.disabled = items.disabled
    transfer_button.disabled = items.disabled or recipient.disabled
    equip_button.text = "Unequip" if not items.disabled and items.get_selected_metadata().equipped else "Equip"

func _toggle_equipment() -> void:
    if items.disabled:
        return
    var item: Dictionary = items.get_selected_metadata()
    var hero_id := hero_picker.get_selected_id()
    var slot: String = Artifacts.ITEMS[item.id].slot
    var from_place := slot if item.equipped else "backpack"
    var to_place := "backpack" if item.equipped else slot
    var preview: Dictionary = state.preview_artifact(state.player, hero_id, from_place,
        hero_id, to_place, item.id)
    if not preview.available:
        _show_artifact_error(preview)
        return
    var result: Dictionary = state.change_artifact(state.player, hero_id, from_place,
        hero_id, to_place, item.id, preview)
    if result.success:
        _refresh_inventory()
    else:
        effect.text = str(result.get("reason", "Artifact change failed."))

func _exchange() -> void:
    if transfer_button.disabled:
        return
    var item: Dictionary = items.get_selected_metadata()
    var from_id := hero_picker.get_selected_id()
    var to_id := recipient.get_selected_id()
    var slot: String = Artifacts.ITEMS[item.id].slot
    var from_place := slot if item.equipped else "backpack"
    var preview: Dictionary = state.preview_artifact(state.player, from_id, from_place,
        to_id, "backpack", item.id)
    if not preview.available:
        _show_artifact_error(preview)
        return
    var result: Dictionary = state.change_artifact(state.player, from_id, from_place,
        to_id, "backpack", item.id, preview)
    if result.success:
        hero_picker.select(hero_picker.get_item_index(recipient.get_selected_id()))
        _refresh_inventory()
    else:
        effect.text = str(result.get("reason", "Artifact transfer failed."))

func _show_artifact_error(result: Dictionary) -> void:
    effect.text = str(result.get("message", result.get("reason", "Artifact change unavailable.")))
    manage_troops_button.visible = result.get("reason", "") == "capacity"


func _ask_to_forge() -> void:
    forge_confirmation.popup_centered()

func _confirm_forge() -> void:
    if items.disabled:
        return
    var item: Dictionary = items.get_selected_metadata()
    if state.forge_crown(state.player, hero_picker.get_selected_id(), item.id):
        finished.emit()
