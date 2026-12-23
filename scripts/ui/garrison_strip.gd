extends VBoxContainer

## City Details garrison strip (#472): the city's stacks in one row under the castle, as in the approved mockup.
## Tapping a stack asks the city screen to open the Move troops sheet with that stack selected.
signal stack_pressed(troop: String)

const StackTile = preload("res://scripts/ui/stack_tile.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")

var caption: Label
var instruction: Label
var tiles: HBoxContainer

func _ready() -> void:
    name = "GarrisonStrip"
    add_theme_constant_override("separation", 6)
    var heading := HBoxContainer.new()
    add_child(heading)
    caption = Label.new()
    caption.text = tr("Garrison")
    caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    caption.add_theme_font_size_override("font_size", 14)
    caption.add_theme_color_override("font_color", Color("9fb0c4"))
    heading.add_child(caption)
    instruction = Label.new()
    instruction.add_theme_font_size_override("font_size", 14)
    instruction.add_theme_color_override("font_color", Color("9fb0c4"))
    heading.add_child(instruction)
    tiles = HBoxContainer.new()
    tiles.add_theme_constant_override("separation", 6)
    add_child(tiles)

func show_garrison(garrison: Dictionary, origins: Dictionary, can_transfer: bool) -> void:
    for child: Node in tiles.get_children():
        tiles.remove_child(child)
        child.queue_free()
    instruction.text = tr("Tap troops to move them") if can_transfer else tr("No army visiting")
    var points := CityUi.unit(self)
    for label: Label in [caption, instruction]:
        label.add_theme_font_size_override("font_size", int(13 * points))
    add_theme_constant_override("separation", int(2 * points))
    var keys := ArtAssets.ranked(garrison.keys())
    var side := _tile_side()
    for troop: String in keys:
        var cohort: Dictionary = origins.get(troop, {})
        var single_origin: String = cohort.keys().front() if cohort.size() == 1 else ""
        var display := SettlementSummary.cohort_name(troop, single_origin) if not single_origin.is_empty() else SettlementSummary.troop_name(troop, "")
        var tile := StackTile.new()
        tile.show_caption = false
        tile.custom_minimum_size = Vector2(side, side)
        tile.disabled = not can_transfer
        tile.setup(display, garrison[troop], SettlementTroopSlots.portrait_for(troop, single_origin if not single_origin.is_empty() else SettlementTroopSlots.dominant_origin(cohort)), "%s · %d" % [display, garrison[troop]])
        tile.set_meta("troop", troop)
        tile.pressed.connect(func() -> void: stack_pressed.emit(troop))
        tiles.add_child(tile)
    for _empty in range(keys.size(), 5):
        # Plain, dim slots: a plus here would read as one of the city's building plots.
        var slot := Panel.new()
        slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        slot.add_theme_stylebox_override("panel", CityUi.box(Color(0.05, 0.07, 0.12, 0.5), Color("3b4356"), 1, 8, 0))
        slot.custom_minimum_size = Vector2(side, side)
        tiles.add_child(slot)

## Five square tiles in one row, each at least 44 css px: scale with the canvas stretch but stay inside the row.
func _tile_side() -> float:
    return ceilf(46.0 * CityUi.unit(self))
