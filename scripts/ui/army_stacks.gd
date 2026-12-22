class_name ArmyStacks
extends PanelContainer

## The hero's own army as a framed row of graphical stack tiles (#471/#473), shown when the army is not in a
## settlement (inside one, the settlement rosters use the same tiles). Tapping a tile selects that troop for
## the transfer, split and disband controls.

signal stack_selected(troop: String)

const StackTile = preload("res://scripts/ui/stack_tile.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const SLOTS_PER_ROW := 4

var selected_troop := ""
var tiles: HFlowContainer
var heading: Label
var hint: Label

func _init() -> void:
    name = "ArmyStacks"
    var box := StyleBoxFlat.new()
    box.bg_color = Color("0c1626")
    box.border_color = Color("3f5876")
    box.set_border_width_all(2)
    box.set_corner_radius_all(10)
    box.set_content_margin_all(10)
    add_theme_stylebox_override("panel", box)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    add_child(column)
    var header := HFlowContainer.new()
    column.add_child(header)
    heading = Label.new()
    heading.text = "ARMY"
    heading.add_theme_font_size_override("font_size", 12)
    heading.add_theme_color_override("font_color", Color("9fb0c4"))
    header.add_child(heading)
    hint = Label.new()
    hint.text = "  TAP A STACK TO SELECT"
    hint.add_theme_font_size_override("font_size", 11)
    hint.add_theme_color_override("font_color", Color("6c819c"))
    header.add_child(hint)
    tiles = HFlowContainer.new()
    tiles.add_theme_constant_override("h_separation", 8)
    tiles.add_theme_constant_override("v_separation", 8)
    column.add_child(tiles)

func show_army(troops: Dictionary, origins: Dictionary) -> void:
    for child: Node in tiles.get_children():
        tiles.remove_child(child)
        child.queue_free()
    if not troops.has(selected_troop):
        selected_troop = ""
    var keys := troops.keys()
    keys.sort()
    for troop: String in keys:
        var cohort: Dictionary = origins.get(troop, {})
        var single_origin: String = cohort.keys().front() if cohort.size() == 1 else ""
        var display_name := SettlementSummary.cohort_name(troop, single_origin) if not single_origin.is_empty() else SettlementSummary.troop_name(troop, "")
        var parts := PackedStringArray()
        for origin: String in TroopRoster.ORIGINS:
            if cohort.get(origin, 0) > 0:
                parts.append("%s %d" % [origin, cohort[origin]])
        var tile := StackTile.new().setup(display_name.replace("Orc ", "").replace("Human ", ""), troops[troop],
            SettlementTroopSlots.portrait_for(troop, single_origin if not single_origin.is_empty() else SettlementTroopSlots.dominant_origin(cohort)),
            "%s · %d (%s)" % [display_name, troops[troop], ", ".join(parts)])
        tile.set_meta("troop", troop)
        tile.selected = troop == selected_troop
        tile.pressed.connect(_choose.bind(troop))
        tiles.add_child(tile)
        UiStyle.keep_touch_height(tile, StackTile.SIZE.y, true)  # at least 44pt wide on small phones
    var shown := tiles.get_child_count()
    for _i in range(maxi(SLOTS_PER_ROW - shown, 1)):
        tiles.add_child(StackTile.placeholder())

func _choose(troop: String) -> void:
    selected_troop = troop
    for tile: Node in tiles.get_children():
        if tile is StackTile and tile.has_meta("troop"):
            tile.selected = tile.get_meta("troop") == troop
    stack_selected.emit(troop)

func clear_selection() -> void:
    selected_troop = ""
    for tile: Node in tiles.get_children():
        if tile is StackTile:
            tile.selected = false
