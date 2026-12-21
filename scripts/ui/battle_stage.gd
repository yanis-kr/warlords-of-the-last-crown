class_name BattleStage
extends Control

## Animated battle presentation (TAD v0.12 section 6, #534): both armies on one portrait screen as troop tiles.
## It only draws counts handed to it by BattleReport, which folds the same frozen report rounds whether playback
## is animated, fast, skipped or replayed, so the final picture is identical by construction and no combat or
## reward logic lives here. Reduced motion swaps the flash and lunge for an instant state change.

const Battle = preload("res://scripts/core/battle.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const StackTileScript = preload("res://scripts/ui/stack_tile.gd")
const FLASH_SECONDS := 0.45

var reduced_motion := false
var side_columns: Array[VBoxContainer] = []
var side_titles: Array[Label] = []
var _flash := [0.0, 0.0]
var _tiles: Array[Dictionary] = [{}, {}]

func _init() -> void:
    custom_minimum_size.y = 170
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reduced_motion = ReducedMotion.enabled()

func _ready() -> void:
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
        title.add_theme_font_size_override("font_size", 15)
        title.add_theme_color_override("font_color", Color("e9c46a"))
        column.add_child(title)
        var flow := HFlowContainer.new()
        flow.alignment = FlowContainer.ALIGNMENT_CENTER
        flow.add_theme_constant_override("h_separation", 4)
        flow.add_theme_constant_override("v_separation", 4)
        column.add_child(flow)
        side_titles.append(title)
        side_columns.append(column)
    set_process(false)

func _flow(side: int) -> HFlowContainer:
    return side_columns[side].get_child(1)

## Rebuild both rosters from counts. `hit_sides` lists the sides that lost troops this step; they flash
## unless reduced motion is on.
func show_state(names: Array, forces: Array, initial: Array, hit_sides: Array) -> void:
    for side in 2:
        side_titles[side].text = "%s · %s" % [names[side], _heroes_text(int(forces[side].heroes))]
        var flow := _flow(side)
        for child in flow.get_children():
            flow.remove_child(child)
            child.queue_free()
        _tiles[side] = {}
        var keys: Array = initial[side].troops.keys()
        keys.sort()
        for troop: String in keys:
            if int(initial[side].troops[troop]) <= 0:
                continue
            var cohort: Dictionary = initial[side].get("troop_origins", {}).get(troop, {})
            var origin := SettlementTroopSlots.dominant_origin(cohort)
            var left := int(forces[side].troops.get(troop, 0))
            var tile: Button = StackTileScript.new().setup(troop.replace("_", " ").capitalize(), left,
                SettlementTroopSlots.portrait_for(troop, origin), "%s · %d left of %d" % [
                    troop.replace("_", " ").capitalize(), left, int(initial[side].troops[troop])])
            tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
            tile.focus_mode = Control.FOCUS_NONE
            if left == 0:
                tile.modulate = Color(1, 1, 1, 0.35)
            flow.add_child(tile)
            _tiles[side][troop] = tile
    for side: int in hit_sides:
        if not reduced_motion:
            _flash[side] = FLASH_SECONDS
    set_process(not reduced_motion and (_flash[0] > 0.0 or _flash[1] > 0.0))

func _heroes_text(heroes: int) -> String:
    return "%d hero%s" % [heroes, "" if heroes == 1 else "es"]

func _process(delta: float) -> void:
    advance(delta)

## Deterministic animation step; also called directly by tests so no frame loop is needed.
func advance(delta: float) -> void:
    var active := false
    for side in 2:
        _flash[side] = maxf(_flash[side] - delta, 0.0)
        var strength: float = _flash[side] / FLASH_SECONDS
        var lunge := Vector2((1.0 if side == 0 else -1.0) * 8.0 * strength, 0.0)
        for tile: Button in _tiles[side].values():
            if tile.count > 0:
                tile.modulate = Color(1.0, 1.0 - 0.55 * strength, 1.0 - 0.55 * strength, 1.0)
                tile.position.x = lunge.x * (-1.0)
        if strength > 0.0:
            active = true
    set_process(active)

func flash_remaining(side: int) -> float:
    return _flash[side]
