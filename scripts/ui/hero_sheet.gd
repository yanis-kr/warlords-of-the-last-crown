class_name HeroSheet
extends VBoxContainer

## Hero characteristics and artifact slots for the Hero and Army panel (#471), in the approved mockup style:
## four framed characteristic tiles with icons, then a framed artifact panel with equipment slots and a
## backpack row. Presentation only; equipping goes through the panel signals.
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")

const SLOTS := [["helmet", "Helm"], ["weapon", "Weapon"], ["armor", "Armor"], ["shield", "Shield"],
    ["ring", "Ring"], ["amulet", "Amulet"], ["boots", "Boots"]]
const GOLD := Color("e9c46a")
const EDGE := Color("3f5876")
const FILL := Color("101b2b")

## A slot tile was tapped: equip the first fitting backpack item, or put the worn one back (#471).
signal slot_pressed(slot: String)
## A backpack item was tapped: wear it.
signal backpack_pressed(artifact_id: String)

var tiles: Dictionary = {}
var slot_tiles: Dictionary = {}
var backpack_label: Label
var backpack_row: HFlowContainer
var equipped_label: Label
var _stats: GridContainer
var _slots: SlotRow

func _init() -> void:
    name = "HeroSheet"
    add_theme_constant_override("separation", 8)
    _stats = GridContainer.new()
    _stats.name = "HeroStatTiles"
    _stats.columns = 2
    _stats.add_theme_constant_override("h_separation", 8)
    _stats.add_theme_constant_override("v_separation", 8)
    add_child(_stats)
    for entry: Array in [["attack", "ATTACK"], ["defense", "DEFENSE"], ["leadership", "LEADERSHIP"], ["scouting", "SCOUTING"]]:
        tiles[entry[0]] = _stat_tile(entry[0], entry[1])
    var panel := PanelContainer.new()
    panel.name = "HeroArtifactPanel"
    panel.add_theme_stylebox_override("panel", _frame(EDGE, Color("0c1626"), 10, 10))
    add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    panel.add_child(column)
    var header := HFlowContainer.new()
    column.add_child(header)
    header.add_child(_small_label("ARTIFACTS", Color("9fb0c4"), 12))
    header.add_child(_small_label("  TAP A SLOT TO EQUIP", Color("6c819c"), 11))
    _slots = SlotRow.new()
    _slots.name = "HeroArtifactSlots"
    _slots.gap = 4.0
    _slots.tile_size = Vector2(72, 76)
    column.add_child(_slots)
    for slot: Array in SLOTS:
        slot_tiles[slot[0]] = _slot_tile(slot[0], slot[1])
        slot_tiles[slot[0]].panel.gui_input.connect(_slot_input.bind(slot[0]))
    equipped_label = _small_label("", Color("c5d0de"), 12)
    equipped_label.name = "HeroEquipped"
    equipped_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(equipped_label)
    backpack_row = HFlowContainer.new()
    backpack_row.name = "HeroBackpackRow"
    backpack_row.add_theme_constant_override("h_separation", 6)
    backpack_row.add_theme_constant_override("v_separation", 6)
    column.add_child(backpack_row)
    backpack_label = _small_label("", Color("9fb0c4"), 12)
    backpack_label.name = "HeroBackpack"
    backpack_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(backpack_label)

func _small_label(text: String, color: Color, font_size: int) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    return label

func _pressed_event(event: InputEvent) -> bool:
    var mouse := event as InputEventMouseButton
    var touch := event as InputEventScreenTouch
    return (mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT) or (touch != null and touch.pressed)

func _slot_input(event: InputEvent, slot: String) -> void:
    if _pressed_event(event):
        slot_pressed.emit(slot)

func _frame(border: Color, fill: Color = FILL, radius: int = 10, margin: int = 8) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = fill
    box.border_color = border
    box.set_border_width_all(2)
    box.set_corner_radius_all(radius)
    box.set_content_margin_all(margin)
    return box

func _stat_tile(key: String, caption: String) -> Dictionary:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", _frame(EDGE, FILL, 12, 8))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    panel.add_child(row)
    var icon := HeroIcon.make(key, 30.0)
    icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(icon)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 0)
    row.add_child(column)
    var value := Label.new()
    value.add_theme_font_size_override("font_size", 22)
    value.add_theme_color_override("font_color", GOLD)
    column.add_child(value)
    column.add_child(_small_label(caption, Color("9fb0c4"), 11))
    _stats.add_child(panel)
    return {"panel": panel, "value": value, "icon": icon}

func _slot_tile(slot: String, caption: String) -> Dictionary:
    var panel := PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.accessibility_name = caption
    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 2)
    panel.add_child(column)
    var icon := HeroIcon.make(slot, 34.0)
    icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    column.add_child(icon)
    # The item name lives on the tile for assistive tools and tests; the icon and summary line show it.
    var item := Label.new()
    item.visible = false
    column.add_child(item)
    var label := _small_label(caption.to_upper(), Color("9fb0c4"), 10)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(label)
    _slots.add_child(panel)
    return {"panel": panel, "item": item, "caption": caption, "icon": icon}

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

func show_hero(hero: Dictionary, leadership_used: int) -> void:
    var values := stats(hero, leadership_used)
    for key: String in tiles:
        tiles[key].value.text = str(values[key])
    var equipment: Dictionary = hero.get("equipment", {})
    var worn := PackedStringArray()
    for slot: Array in SLOTS:
        var tile: Dictionary = slot_tiles[slot[0]]
        var artifact_id: String = equipment.get(slot[0], "")
        var filled := not artifact_id.is_empty()
        tile.panel.add_theme_stylebox_override("panel", _frame(GOLD if filled else EDGE, Color("2a2312") if filled else FILL, 10, 4))
        tile.item.modulate = Color("ffdc80") if filled and Artifacts.ITEMS[artifact_id].ultimate else Color.WHITE
        tile.item.text = Artifacts.ITEMS[artifact_id].name if filled else "—"
        tile.panel.tooltip_text = "%s · %s" % [tile.caption, Artifacts.ITEMS[artifact_id].description] if filled \
            else "%s · empty" % tile.caption
        tile.icon.tint = Color.WHITE if filled else Color(1, 1, 1, 0.38)
        tile.icon.art = ArtAssets.artifact_icon(artifact_id) if filled else null
        tile.icon.custom_minimum_size = Vector2.ONE * (46.0 if tile.icon.art != null else 34.0)
        if filled:
            worn.append("%s: %s" % [tile.caption, Artifacts.ITEMS[artifact_id].name])
    equipped_label.text = " · ".join(worn)
    equipped_label.visible = not worn.is_empty()
    for child: Node in backpack_row.get_children():
        backpack_row.remove_child(child)
        child.queue_free()
    var backpack: Array = hero.get("backpack", [])
    for artifact_id: String in backpack:
        backpack_row.add_child(_backpack_tile(artifact_id))
    backpack_row.visible = not backpack.is_empty()
    backpack_label.text = "BACKPACK · %s" % (", ".join(PackedStringArray(backpack.map(
        func(id: String) -> String: return Artifacts.ITEMS[id].name))) if not backpack.is_empty() else "empty")

func _backpack_tile(artifact_id: String) -> Control:
    var item: Dictionary = Artifacts.ITEMS[artifact_id]
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(56, 56)
    panel.add_theme_stylebox_override("panel", _frame(Color("ffda73") if item.ultimate else Color("8a7a3a"), Color("36240d") if item.ultimate else Color("1a1f24"), 10, 4))
    panel.tooltip_text = "%s · %s (tap to wear)" % [item.name, item.description]
    panel.accessibility_name = item.name
    var icon := HeroIcon.make(item.slot, 32.0)
    icon.art = ArtAssets.artifact_icon(artifact_id)
    if icon.art != null:
        icon.custom_minimum_size = Vector2.ONE * 46.0
    icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    panel.add_child(icon)
    panel.gui_input.connect(func(event: InputEvent) -> void:
        if _pressed_event(event):
            backpack_pressed.emit(artifact_id))
    return panel
