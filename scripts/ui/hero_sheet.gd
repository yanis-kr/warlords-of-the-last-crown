class_name HeroSheet
extends VBoxContainer

## Hero stat tiles and artifact slots for the Hero and Army panel (#471), in the approved mockup's
## style: four framed stat tiles, then the equipment slots and backpack. Presentation only.
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

const SLOTS := [["helmet", "Helm"], ["weapon", "Weapon"], ["armor", "Armor"], ["shield", "Shield"],
    ["ring", "Ring"], ["amulet", "Amulet"], ["boots", "Boots"]]
const GOLD := Color("e9c46a")
const EDGE := Color("3f5876")
const FILL := Color("101b2b")

## A slot tile was tapped: equip the first fitting backpack item, or put the worn one back (#471).
signal slot_pressed(slot: String)

var tiles: Dictionary = {}
var slot_tiles: Dictionary = {}
var backpack_label: Label
var _stats: GridContainer
var _slots: HFlowContainer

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
        tiles[entry[0]] = _stat_tile(entry[1])
    var heading := Label.new()
    heading.text = "ARTIFACTS"
    heading.add_theme_font_size_override("font_size", 12)
    heading.add_theme_color_override("font_color", Color("9fb0c4"))
    add_child(heading)
    _slots = HFlowContainer.new()
    _slots.name = "HeroArtifactSlots"
    _slots.add_theme_constant_override("h_separation", 6)
    _slots.add_theme_constant_override("v_separation", 6)
    add_child(_slots)
    for slot: Array in SLOTS:
        slot_tiles[slot[0]] = _slot_tile(slot[1])
        var tapped: String = slot[0]
        slot_tiles[slot[0]].panel.gui_input.connect(_slot_input.bind(tapped))
    backpack_label = Label.new()
    backpack_label.name = "HeroBackpack"
    backpack_label.add_theme_font_size_override("font_size", 12)
    backpack_label.add_theme_color_override("font_color", Color("9fb0c4"))
    backpack_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(backpack_label)

func _slot_input(event: InputEvent, slot: String) -> void:
    var mouse := event as InputEventMouseButton
    var touch := event as InputEventScreenTouch
    if (mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT) or (touch != null and touch.pressed):
        slot_pressed.emit(slot)

func _frame(border: Color) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = FILL
    box.border_color = border
    box.set_border_width_all(2)
    box.set_corner_radius_all(8)
    box.content_margin_left = 10
    box.content_margin_right = 10
    box.content_margin_top = 6
    box.content_margin_bottom = 6
    return box

func _stat_tile(caption: String) -> Dictionary:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", _frame(EDGE))
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 0)
    panel.add_child(column)
    var value := Label.new()
    value.add_theme_font_size_override("font_size", 22)
    value.add_theme_color_override("font_color", GOLD)
    column.add_child(value)
    var label := Label.new()
    label.text = caption
    label.add_theme_font_size_override("font_size", 11)
    label.add_theme_color_override("font_color", Color("9fb0c4"))
    column.add_child(label)
    _stats.add_child(panel)
    return {"panel": panel, "value": value}

func _slot_tile(caption: String) -> Dictionary:
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(72, 74)
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.accessibility_name = caption
    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 0)
    panel.add_child(column)
    var item := Label.new()
    item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    item.max_lines_visible = 2
    item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    item.add_theme_font_size_override("font_size", 11)
    item.custom_minimum_size.x = 60
    column.add_child(item)
    var label := Label.new()
    label.text = caption.to_upper()
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 10)
    label.add_theme_color_override("font_color", Color("9fb0c4"))
    column.add_child(label)
    _slots.add_child(panel)
    return {"panel": panel, "item": item, "caption": caption}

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
    for slot: Array in SLOTS:
        var tile: Dictionary = slot_tiles[slot[0]]
        var artifact_id: String = equipment.get(slot[0], "")
        var filled := not artifact_id.is_empty()
        tile.panel.add_theme_stylebox_override("panel", _frame(GOLD if filled else EDGE))
        tile.item.text = Artifacts.ITEMS[artifact_id].name if filled else "—"
        tile.panel.tooltip_text = "%s · %s" % [tile.caption, Artifacts.ITEMS[artifact_id].description] if filled \
            else "%s · empty" % tile.caption
        tile.panel.modulate = Color.WHITE if filled else Color(1, 1, 1, 0.65)
    var backpack: Array = hero.get("backpack", [])
    backpack_label.text = "BACKPACK · %s" % (", ".join(PackedStringArray(backpack.map(
        func(id: String) -> String: return Artifacts.ITEMS[id].name))) if not backpack.is_empty() else "empty")
