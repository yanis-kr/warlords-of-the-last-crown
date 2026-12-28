class_name BattleStage
extends Control

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

## Animated battle presentation (TAD v0.12 section 6, #534): both armies on one portrait screen as troop tiles.
## It only draws counts handed to it by BattleReport, which folds the same frozen report rounds whether playback
## is animated, fast, skipped or replayed, so the final picture is identical by construction and no combat or
## reward logic lives here. Reduced motion swaps the flash and lunge for an instant state change.

const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const StackTileScript = preload("res://scripts/ui/stack_tile.gd")
const FLASH_SECONDS := 0.45
const LUNGE_PIXELS := 16.0
## Three tiles to a row on each side of a phone screen.
const TILE_SCALE := 1.35

var reduced_motion := false
## Smaller troops, six in a row, for a phone held sideways. Set before show_state().
var compact := false
var side_columns: Array[VBoxContainer] = []
var side_titles: Array[Label] = []
var _flash := [0.0, 0.0]
var _strike := 0.0
var _tiles: Array[Dictionary] = [{}, {}]

func _init() -> void:
    custom_minimum_size.y = 340  # two rows of tiles, the side titles and the roles
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reduced_motion = ReducedMotion.enabled()

func _ready() -> void:
    var field := TextureRect.new()
    field.texture = ArtAssets.plate("battle_field")
    field.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    field.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    field.modulate = Color(0.62, 0.62, 0.62)
    field.mouse_filter = Control.MOUSE_FILTER_IGNORE
    field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    clip_contents = true
    add_child(field)
    var row := HBoxContainer.new()
    row.name = "BattleSides"
    row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    row.add_theme_constant_override("separation", 14)
    add_child(row)
    for side in 2:
        var column := VBoxContainer.new()
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        column.add_theme_constant_override("separation", 4)
        row.add_child(column)
        var title := Label.new()
        title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        title.add_theme_font_override("font", RavenTheme.body_font(true))
        title.add_theme_font_size_override("font_size", 23)
        title.add_theme_color_override("font_color", Color("ffe9b0"))
        title.add_theme_color_override("font_outline_color", Color("14100a"))
        title.add_theme_constant_override("outline_size", 6)
        column.add_child(title)
        var flow := HFlowContainer.new()
        flow.alignment = FlowContainer.ALIGNMENT_CENTER
        flow.add_theme_constant_override("h_separation", 4)
        flow.add_theme_constant_override("v_separation", 4)
        column.add_child(flow)
        side_titles.append(title)
        side_columns.append(column)
    set_process(false)

func _tile_scale() -> float:
    return 0.85 if compact else TILE_SCALE

func _flow(side: int) -> HFlowContainer:
    return side_columns[side].get_child(1)

## Rebuild both rosters from counts. `hit_sides` lists the sides that lost troops this step; they flash
## unless reduced motion is on.
## `powers` holds the recorded Army Power of each side at the start of the battle; a side that is not in it is not known.
func show_state(names: Array, forces: Array, initial: Array, hit_sides: Array, powers := {}, kingdoms := ["", ""]) -> void:
    # Read for every battle picture: Settings may have changed since this stage was built.
    reduced_motion = ReducedMotion.enabled()
    var kinds := maxi(initial[0].troops.size(), initial[1].troops.size())
    custom_minimum_size.y = (74.0 if powers.is_empty() else 106.0) + ceilf(maxf(kinds, 1.0) / (6.0 if compact else 3.0)) * (StackTileScript.SIZE.y * _tile_scale() + 4.0)
    for side in 2:
        side_titles[side].text = "%s\n%s" % [names[side], tr("Attacker") if side == 0 else tr("Defender")]
        if int(initial[side].get("heroes", 0)) > 0:
            side_titles[side].text += " · " + _heroes_text(int(forces[side].heroes))
        if powers.has(side):
            side_titles[side].text += "\n" + tr("Starting power %d") % powers[side]
        elif not powers.is_empty():
            side_titles[side].text += "\n"  # both rows of troops stay level
        var flow := _flow(side)
        for child in flow.get_children():
            flow.remove_child(child)
            child.queue_free()
        _tiles[side] = {}
        var keys := ArtAssets.ranked(initial[side].troops.keys())
        for troop: String in keys:
            if int(initial[side].troops[troop]) <= 0:
                continue
            var cohort: Dictionary = initial[side].get("troop_origins", {}).get(troop, {})
            var origin := SettlementTroopSlots.dominant_origin(cohort)
            var left := int(forces[side].troops.get(troop, 0))
            var tile: Button = StackTileScript.new().setup(RosterNames.troop_name(troop, ""), left,
                SettlementTroopSlots.portrait_for(troop, origin, kingdoms[side]), "%s · %d left of %d" % [
                    RosterNames.troop_name(troop, ""), left, int(initial[side].troops[troop])])
            tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
            tile.focus_mode = Control.FOCUS_NONE
            if left == 0:
                tile.modulate = Color(1, 1, 1, 0.5)
            # The tile sits in a plain Control: the flow container owns its children's positions and would silently
            # undo the lunge, but it leaves the holder's own child alone.
            var holder := Control.new()
            holder.custom_minimum_size = StackTileScript.SIZE * _tile_scale()
            tile.scale = Vector2.ONE * _tile_scale()
            holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
            holder.add_child(tile)
            tile.position = Vector2.ZERO
            flow.add_child(holder)
            _tiles[side][troop] = tile
    if not reduced_motion and not hit_sides.is_empty():
        # Rounds are simultaneous: both armies strike toward each other, the sides that lost troops also flash.
        _strike = FLASH_SECONDS
    for side: int in hit_sides:
        if not reduced_motion:
            _flash[side] = FLASH_SECONDS
    if not reduced_motion:
        advance(0.0)
    set_process(not reduced_motion and _strike > 0.0)

func _heroes_text(heroes: int) -> String:
    return "%d hero%s" % [heroes, "" if heroes == 1 else "es"]

func _process(delta: float) -> void:
    advance(delta)

## Deterministic animation step; also called directly by tests so no frame loop is needed.
func advance(delta: float) -> void:
    _strike = maxf(_strike - delta, 0.0)
    var progress := 1.0 - _strike / FLASH_SECONDS if _strike > 0.0 else 0.0
    var reach := sin(progress * PI) * LUNGE_PIXELS if _strike > 0.0 else 0.0
    for side in 2:
        _flash[side] = maxf(_flash[side] - delta, 0.0)
        var strength: float = _flash[side] / FLASH_SECONDS
        for tile: Button in _tiles[side].values():
            if tile.count > 0:
                tile.modulate = Color(1.0, 1.0 - 0.55 * strength, 1.0 - 0.55 * strength, 1.0)
                tile.position.x = (1.0 if side == 0 else -1.0) * reach
                tile.position.y = -sin(progress * PI * 2.0) * 4.0 * strength  # a short recoil for the side that lost troops
    set_process(_strike > 0.0)

## Horizontal offset of a side's first drawn tile from its resting place (tests and the browser spec read this).
func lunge_offset(side: int) -> float:
    for tile: Button in _tiles[side].values():
        return tile.position.x
    return 0.0

func flash_remaining(side: int) -> float:
    return _flash[side]
