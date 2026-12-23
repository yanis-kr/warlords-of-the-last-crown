class_name ArmyStacks
extends VBoxContainer

## The hero's own army as a framed row of graphical stack tiles (#471/#473), shown when the army is not in a
## settlement (inside one, the settlement rosters use the same tiles). Tapping a tile selects that troop for
## the transfer, split and disband controls.

signal stack_selected(troop: String)

const StackTile = preload("res://scripts/ui/stack_tile.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
## Every troop kind has a place, Dragons included (#556).
const SLOTS_PER_ROW := 6

var selected_troop := ""
var tiles: SlotRow
var heading: Label

func _init() -> void:
    name = "ArmyStacks"
    add_theme_constant_override("separation", 6)
    heading = RavenTheme.ribbon(tr("Army"))
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    heading.get_theme_stylebox("normal").content_margin_bottom = 10.0
    add_child(heading)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", RavenTheme.page_style())
    add_child(panel)
    tiles = SlotRow.new()
    tiles.tile_size = Vector2(92, 92)
    tiles.caption_height = 44.0
    panel.add_child(tiles)

func show_army(troops: Dictionary, origins: Dictionary) -> void:
    for child: Node in tiles.get_children():
        tiles.remove_child(child)
        child.queue_free()
    if not troops.has(selected_troop):
        selected_troop = ""
    var keys := ArtAssets.ranked(troops.keys())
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
        tile.caption_lines = 2
        tile.caption_size = 17
        tile.caption_color = RavenTheme.INK
        tile.set_meta("troop", troop)
        tile.selected = troop == selected_troop
        tile.pressed.connect(_choose.bind(troop))
        tiles.add_child(tile)
    var shown := tiles.get_child_count()
    for _i in range(maxi(SLOTS_PER_ROW - shown, 1 if shown < SettlementTroopSlots.CELLS.size() else 0)):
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
