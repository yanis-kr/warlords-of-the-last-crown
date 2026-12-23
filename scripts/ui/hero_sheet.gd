class_name HeroSheet
extends VBoxContainer

## Hero characteristics, equipment and backpack for the Hero and Army panel (#471, #556) on Raven Crown parchment.
## A tap on an item only selects it: the line below names it and says what it does, and its button wears it or takes
## it off. Presentation only; equipping goes through the panel signals.
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")

const SLOTS := [["helmet", "Helm"], ["weapon", "Weapon"], ["armor", "Armor"], ["shield", "Shield"],
    ["ring", "Ring"], ["amulet", "Amulet"], ["boots", "Boots"]]
const CAPTION := 18
const BODY := 21

## Wear the first fitting backpack item in this slot, or put the worn one back (#471).
signal slot_pressed(slot: String)
## Wear this backpack item.
signal backpack_pressed(artifact_id: String)

var tiles: Dictionary = {}
var slot_tiles: Dictionary = {}
var backpack_label: Label
var backpack_row: HFlowContainer
## What the selected slot or backpack item is and does, with the one action it allows.
var item_name: Label
var item_effect: Label
var item_action: Button
var _stats: HBoxContainer
var _slots: SlotRow
var _hero: Dictionary = {}
var _hero_id := -1
var _selected_slot := ""
var _selected_item := ""

func _init() -> void:
    name = "HeroSheet"
    add_theme_constant_override("separation", 6)
    var stat_panel := PanelContainer.new()
    stat_panel.name = "HeroStatTiles"
    stat_panel.add_theme_stylebox_override("panel", RavenTheme.page_style())
    add_child(stat_panel)
    _stats = HBoxContainer.new()
    _stats.add_theme_constant_override("separation", 4)
    stat_panel.add_child(_stats)
    for entry: Array in [["attack", "Attack"], ["defense", "Defense"], ["leadership", "Leadership"], ["scouting", "Scouting"]]:
        if not tiles.is_empty():
            _stats.add_child(_divider())
        tiles[entry[0]] = _stat_tile(entry[0], tr(entry[1]))
    add_child(RavenTheme.ribbon(tr("Equipment")))
    var panel := PanelContainer.new()
    panel.name = "HeroArtifactPanel"
    # Seven slots in a row need the full width to stay 44 points wide.
    var frame: StyleBoxTexture = RavenTheme.page_style().duplicate()
    frame.content_margin_left = 16.0
    frame.content_margin_right = 16.0
    panel.add_theme_stylebox_override("panel", frame)
    add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    panel.add_child(column)
    _slots = SlotRow.new()
    _slots.name = "HeroArtifactSlots"
    _slots.gap = 4.0
    _slots.tile_size = Vector2(84, 84)
    _slots.caption_height = 24.0
    column.add_child(_slots)
    for slot: Array in SLOTS:
        slot_tiles[slot[0]] = _slot_tile(slot[0], tr(slot[1]))
        slot_tiles[slot[0]].panel.pressed.connect(select_artifact.bind(slot[0]))
    backpack_label = _label("", BODY)
    backpack_label.name = "HeroBackpack"
    column.add_child(backpack_label)
    backpack_row = HFlowContainer.new()
    backpack_row.name = "HeroBackpackRow"
    backpack_row.add_theme_constant_override("h_separation", 6)
    backpack_row.add_theme_constant_override("v_separation", 6)
    column.add_child(backpack_row)
    var detail := HBoxContainer.new()
    detail.name = "HeroItemDetail"
    detail.add_theme_constant_override("separation", 10)
    column.add_child(detail)
    var words := VBoxContainer.new()
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    words.add_theme_constant_override("separation", 0)
    detail.add_child(words)
    item_name = _label("", BODY, true)
    item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    words.add_child(item_name)
    item_effect = _label("", 20)
    item_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    words.add_child(item_effect)
    item_action = Button.new()
    item_action.name = "HeroItemAction"
    item_action.custom_minimum_size = Vector2(150, 72)
    item_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    UiStyle.keep_touch_height(item_action)
    RavenTheme.apply_wood_button(item_action, 21)
    item_action.pressed.connect(_act)
    detail.add_child(item_action)

static func _label(text: String, font_size: int, bold := false) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", RavenTheme.INK)
    label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    if bold:
        label.add_theme_font_override("font", RavenTheme.body_font(true))
    return label

func _divider() -> Control:
    var line := ColorRect.new()
    line.color = Color(RavenTheme.BRASS_DARK, 0.45)
    line.custom_minimum_size = Vector2(2, 0)
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return line

## An item to tap. A Button, so a swipe that starts on it scrolls the screen and selects nothing.
func _item_button() -> Button:
    var button := Button.new()
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_PASS
    for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
        button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    return button

## Crown relics shine in gold, so they are never taken for ordinary finds.
func _tile_style(filled: bool, chosen: bool, crown := false) -> StyleBox:
    var box := StyleBoxFlat.new()
    box.bg_color = Color("4a3410") if crown else RavenTheme.NAVY_DEEP if filled else Color(RavenTheme.PARCHMENT_DARK, 0.7)
    box.border_color = Color("ffcf4d") if chosen else Color("ffda73") if crown else (RavenTheme.BRASS if filled else Color(RavenTheme.BRASS_DARK, 0.55))
    box.set_border_width_all(5 if chosen else 3)
    box.set_corner_radius_all(4)
    if chosen:
        box.shadow_color = Color(RavenTheme.INK, 0.7)
        box.shadow_size = 3
    return box

func _stat_tile(key: String, caption: String) -> Dictionary:
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation", 0)
    var icon := HeroIcon.make(key, 38.0)
    icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    column.add_child(icon)
    var label := _label(caption, CAPTION)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(label)
    var value := _label("", 28, true)
    value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(value)
    _stats.add_child(column)
    return {"panel": column, "value": value, "icon": icon}

func _slot_tile(slot: String, caption: String) -> Dictionary:
    var button := _item_button()
    var tile := VBoxContainer.new()
    tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(tile)
    tile.add_theme_constant_override("separation", 0)
    var frame := PanelContainer.new()
    frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tile.add_child(frame)
    var icon := HeroIcon.make(slot, 0.0)
    frame.add_child(icon)
    # The item name lives on the tile for assistive tools and tests; the detail line below shows it.
    var item := Label.new()
    item.visible = false
    tile.add_child(item)
    var label := _label(caption, 17)
    label.custom_minimum_size.y = 24
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tile.add_child(label)
    _slots.add_child(button)
    return {"panel": button, "frame": frame, "item": item, "caption": caption, "icon": icon}

## Values shown for one hero; shared with tests so the tiles cannot drift from the engine.
static func stats(hero: Dictionary, leadership_used: int) -> Dictionary:
    var capacity: int = hero.get("leadership", 0) + int(Artifacts.bonus(hero, "leadership"))
    capacity = capacity * (100 + int(Heroes.milestone_bonus(hero, "leadership_percent"))) / 100
    return {
        "attack": Battle.HERO_ATTACK + int(Artifacts.bonus(hero, "attack")),
        "defense": Battle.HERO_DEFENSE + int(Artifacts.bonus(hero, "defense")),
        "leadership": "%d / %d" % [leadership_used, capacity],
        "scouting": Heroes.highest([hero], "scouting"),
    }

## `leadership_limit` is the whole army's limit when several heroes lead it; the hero's own otherwise.
func show_hero(hero: Dictionary, leadership_used: int, leadership_limit := -1) -> void:
    var values := stats(hero, leadership_used)
    if leadership_limit >= 0:
        values.leadership = "%d / %d" % [leadership_used, leadership_limit]
    for key: String in tiles:
        tiles[key].value.text = str(values[key])
    if _hero_id != int(hero.get("id", -1)):
        _selected_slot = ""
        _selected_item = ""
        _hero_id = int(hero.get("id", -1))
    _hero = hero
    var backpack: Array = hero.get("backpack", [])
    if not _selected_item.is_empty() and not backpack.has(_selected_item):
        # The chosen item was just put on: keep it chosen where it now is.
        _selected_slot = Artifacts.ITEMS[_selected_item].slot
        _selected_item = ""
    backpack_label.text = tr("Backpack") if not backpack.is_empty() else tr("Backpack is empty")
    _refresh_items()

## Show one equipment slot in the detail line.
func select_artifact(slot: String) -> void:
    _selected_slot = slot
    _selected_item = ""
    _refresh_items()

func _select_backpack(artifact_id: String) -> void:
    _selected_item = artifact_id
    _selected_slot = ""
    _refresh_items()

func _refresh_items() -> void:
    var equipment: Dictionary = _hero.get("equipment", {})
    for slot: Array in SLOTS:
        var tile: Dictionary = slot_tiles[slot[0]]
        var artifact_id: String = equipment.get(slot[0], "")
        var filled := not artifact_id.is_empty()
        tile.frame.add_theme_stylebox_override("panel", _tile_style(filled, _selected_slot == slot[0],
            filled and Artifacts.ITEMS[artifact_id].ultimate))
        tile.item.text = Artifacts.ITEMS[artifact_id].name if filled else "—"
        tile.panel.accessibility_name = "%s: %s" % [tile.caption, tr(Artifacts.ITEMS[artifact_id].name) if filled else tr("empty")]
        tile.icon.tint = Color.WHITE if filled else Color(RavenTheme.INK, 0.45)
        tile.icon.art = ArtAssets.artifact_icon(artifact_id) if filled else null
    for child: Node in backpack_row.get_children():
        backpack_row.remove_child(child)
        child.queue_free()
    for artifact_id: String in _hero.get("backpack", []):
        backpack_row.add_child(_backpack_tile(artifact_id))
    backpack_row.visible = backpack_row.get_child_count() > 0
    _show_detail(equipment)

func _show_detail(equipment: Dictionary) -> void:
    item_action.show()
    if not _selected_item.is_empty():
        var item: Dictionary = Artifacts.ITEMS[_selected_item]
        var worn: String = equipment.get(item.slot, "")
        item_name.text = tr(item.name)
        item_name.show()
        item_effect.text = tr(item.description)
        if not worn.is_empty():
            item_effect.text += "\n" + tr("Replaces %s (%s)") % [tr(Artifacts.ITEMS[worn].name), tr(Artifacts.ITEMS[worn].description)]
        item_action.text = tr("Wear")
        return
    var worn_id: String = equipment.get(_selected_slot, "")
    if not worn_id.is_empty():
        item_name.text = tr(Artifacts.ITEMS[worn_id].name)
        item_name.show()
        item_effect.text = tr(Artifacts.ITEMS[worn_id].description)
        item_action.text = tr("Take Off")
        return
    item_action.hide()
    item_name.text = tr("Empty slot") if not _selected_slot.is_empty() else ""
    item_name.visible = not item_name.text.is_empty()
    if _selected_slot.is_empty():
        item_effect.text = tr("Tap an item to see what it does.")
        return
    item_effect.text = tr("Nothing in the backpack fits here.")
    for artifact_id: String in _hero.get("backpack", []):
        if Artifacts.ITEMS[artifact_id].slot == _selected_slot:
            item_effect.text = "%s · %s" % [tr(Artifacts.ITEMS[artifact_id].name), tr(Artifacts.ITEMS[artifact_id].description)]
            item_action.text = tr("Wear")
            item_action.show()
            return

## What came of Wear or Take Off, under the item, where the player is looking.
func show_answer(answer: String) -> void:
    item_effect.text = "%s\n%s" % [answer, item_effect.text]

func _act() -> void:
    if not _selected_item.is_empty():
        backpack_pressed.emit(_selected_item)
    elif not _selected_slot.is_empty():
        slot_pressed.emit(_selected_slot)

func _backpack_tile(artifact_id: String) -> Control:
    var item: Dictionary = Artifacts.ITEMS[artifact_id]
    var button := _item_button()
    button.custom_minimum_size = Vector2.ONE * maxf(76.0, UiStyle.touch_px(self) if is_inside_tree() else 0.0)
    button.accessibility_name = tr(item.name)
    var panel := PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_theme_stylebox_override("panel", _tile_style(true, _selected_item == artifact_id, item.ultimate))
    button.add_child(panel)
    var icon := HeroIcon.make(item.slot, 0.0)
    icon.art = ArtAssets.artifact_icon(artifact_id)
    panel.add_child(icon)
    button.pressed.connect(_select_backpack.bind(artifact_id), CONNECT_DEFERRED)
    return button
