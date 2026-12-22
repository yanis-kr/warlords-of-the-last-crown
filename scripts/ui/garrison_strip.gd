extends VBoxContainer

## City Details garrison strip (#472): the city's stacks in one row under the castle, as in the approved mockup.
## Tapping a stack asks the city screen to open the Move troops sheet with that stack selected.
signal stack_pressed(troop: String)

const StackTile = preload("res://scripts/ui/stack_tile.gd")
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
    caption.text = tr("GARRISON")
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
    instruction.text = tr("TAP A STACK TO MOVE TROOPS") if can_transfer else tr("NO ARMY VISITING")
    var keys := garrison.keys()
    keys.sort()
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
        var slot := StackTile.placeholder()
        slot.show_caption = false
        slot.custom_minimum_size = Vector2(side, side)
        tiles.add_child(slot)

## Five square tiles in one row, each at least 44 css px: scale with the canvas stretch but stay inside the row.
func _tile_side() -> float:
    var height := float(get_window().size.y)
    if OS.has_feature("web"):
        height = float(JavaScriptBridge.eval("window.innerHeight"))
    var target := maxf(44.0, ceilf(44.0 * get_viewport_rect().size.y / maxf(height, 1.0)))
    return clampf(StackTile.SIZE.x * target / 44.0, 76.0, 104.0)
