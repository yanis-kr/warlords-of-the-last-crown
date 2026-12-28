class_name ArmyStacks
extends VBoxContainer

## The hero's own army as a framed row of graphical stack tiles (#471/#473), in view as soon as the hero screen opens
## (#659). Tapping a tile selects that troop: its values, Disband and the transfer controls.

signal stack_selected(troop: String)
signal power_pressed

const Movement = preload("res://scripts/core/movement.gd")
const ArmyPace = preload("res://scripts/ui/army_pace.gd")
const StackTile = preload("res://scripts/ui/stack_tile.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
## Every troop kind has a place, Dragons included (#556).
const SLOTS_PER_ROW := 6

var selected_troop := ""
var tiles: SlotRow
var heading: Label
## The army's power, the one large number of the screen; it opens to what it consists of (#651).
var power_button: Button

func _init() -> void:
    name = "ArmyStacks"
    add_theme_constant_override("separation", 2)
    heading = RealmUi.section(tr("Army"))
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.size_flags_vertical = Control.SIZE_FILL
    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 6)
    add_child(top)
    top.add_child(heading)
    power_button = Button.new()
    power_button.name = "ArmyPower"
    RealmUi.style_button(power_button, false, 28)
    power_button.custom_minimum_size.x = 210.0
    power_button.pressed.connect(power_pressed.emit)
    top.add_child(power_button)
    tiles = SlotRow.new()
    tiles.tile_size = Vector2(88, 88)
    tiles.caption_height = 44.0 + StackTile.PACE_HEIGHT
    add_child(tiles)

func show_power(total: int) -> void:
    power_button.text = tr("Power %d") % total
    power_button.accessibility_name = tr("Army Power %d, show what it consists of") % total
    power_button.custom_minimum_size.y = UiStyle.touch_px(self)

func show_army(troops: Dictionary, origins: Dictionary) -> void:
    for child: Node in tiles.get_children():
        tiles.remove_child(child)
        child.queue_free()
    if troops.get(selected_troop, 0) <= 0:
        selected_troop = ""
    var slowest: Array = ArmyPace.describe({"troops": troops}).slowest
    var total := 0
    for count: int in troops.values():
        total += count
    heading.text = tr("Army · %d troops") % total if total != 1 else tr("Army · 1 troop")
    var keys := ArtAssets.ranked(troops.keys().filter(func(key: String) -> bool: return troops[key] > 0))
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
        var pace: int = Movement.TROOPS[troop].points
        tile.pace_limit = slowest.has(troop)
        tile.pace_label = tr("Slowest %d") % pace if tile.pace_limit else tr("Move %d") % pace
        tile.accessibility_name += " · " + tile.pace_label
        tile.tooltip_text = tile.accessibility_name
        tile.caption_lines = 2
        tile.caption_size = 17
        tile.caption_color = RealmUi.TEXT
        tile.set_meta("troop", troop)
        tile.selected = troop == selected_troop
        tile.pressed.connect(_choose.bind(troop))
        tiles.add_child(tile)
    # One line for the names unless one of them needs two, such as "Giant Eagles".
    tiles.caption_height = StackTile.PACE_HEIGHT + (44.0 if _long_names(keys) else 24.0)
    var shown := tiles.get_child_count()
    for _i in range(maxi(SLOTS_PER_ROW - shown, 1 if shown < ArtAssets.TROOP_ORDER.size() else 0)):
        tiles.add_child(StackTile.placeholder())

func _long_names(troops: Array) -> bool:
    return troops.any(func(troop: String) -> bool: return " " in SettlementSummary.troop_name(troop, "") or " " in SettlementSummary.troop_name(troop, "Orc"))

func _choose(troop: String) -> void:
    select(troop)
    stack_selected.emit(troop)

## Highlight this stack without announcing it; "" highlights none.
func select(troop: String) -> void:
    selected_troop = troop
    for tile: Node in tiles.get_children():
        if tile is StackTile and tile.has_meta("troop"):
            tile.selected = not troop.is_empty() and tile.get_meta("troop") == troop

func clear_selection() -> void:
    select("")
