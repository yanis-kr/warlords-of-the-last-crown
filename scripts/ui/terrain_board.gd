extends Control

signal tile_pressed(tile: Vector2i)

const Movement = preload("res://scripts/core/movement.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Visibility = GameState.Visibility
const Landmark = GameState.Landmark
const TERRAIN_COLORS := [
    Color("607844"), Color("ab8c62"), Color("315640"), Color("8a6b50"),
    Color("5b6250"), Color("b8c8c7"), Color("484e5b"), Color("324f72"),
]
const FACTION_COLORS := [Color("a2ceff"), Color("ffab85")]
const NO_FOCUS := Vector2i(-1, -1)
const NOTICE_COLOR := Color("ffe3a6")

var state
var selected := false
var tutorial_target := NO_FOCUS
var focus_tile := NO_FOCUS
var reachable: Dictionary
var preview: Dictionary

func _ready() -> void:
    clip_contents = true
    resized.connect(queue_redraw)

func focus_region(tile := NO_FOCUS) -> void:
    focus_tile = tile
    queue_redraw()

func is_centered() -> bool:
    return focus_tile != NO_FOCUS

func _cell_size() -> float:
    var fitted := minf(size.x / state.map_size.x, size.y / state.map_size.y)
    return fitted * 2.0 if is_centered() else fitted

func _origin(cell_size: float) -> Vector2:
    if is_centered():
        return size / 2.0 - (Vector2(focus_tile) + Vector2(0.5, 0.5)) * cell_size
    return (size - Vector2(state.map_size) * cell_size) / 2.0

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        var cell_size := _cell_size()
        if cell_size <= 0:
            return
        var tile := Vector2i(((event.position - _origin(cell_size)) / cell_size).floor())
        if state.terrain.has(tile):
            accept_event()
            tile_pressed.emit(tile)

func _draw() -> void:
    if state == null:
        return
    var cell_size := _cell_size()
    if cell_size < 2.0:
        return
    var origin := _origin(cell_size)
    for tile: Vector2i in state.terrain:
        var cell := Rect2(origin + Vector2(tile) * cell_size, Vector2.ONE * cell_size)
        var visibility: int = state.tile_visibility(state.player, tile)
        if visibility == Visibility.UNEXPLORED:
            draw_rect(cell, Color("253347"))
            continue
        var color: Color = TERRAIN_COLORS[state.terrain[tile]]
        draw_rect(cell, color.darkened(0.5) if visibility == Visibility.EXPLORED else color)
        if reachable.has(tile):
            _draw_reachable(cell, reachable[tile])
    _draw_grid(origin, cell_size)
    _draw_locations(origin, cell_size)
    for tile: Vector2i in state.artifact_bags:
        if state.tile_visibility(state.player, tile) == Visibility.VISIBLE:
            var center := _tile_center(tile, origin, cell_size)
            draw_circle(center, cell_size * 0.28, Color("dcc4ff"), false, 2.0, true)
    for marker: Dictionary in state.fallen_heroes.values():
        if state.tile_visibility(state.player, marker.tile) == Visibility.VISIBLE:
            var head := _tile_center(marker.tile, origin, cell_size) + Vector2(0.27, -0.22) * cell_size
            var arm := cell_size * 0.10
            var color: Color = FACTION_COLORS[marker.faction - 1]
            draw_line(head - Vector2(arm, 0), head + Vector2(arm, 0), color, 2.0, true)
            draw_line(head - Vector2(0, arm), head + Vector2(0, arm * 1.5), color, 2.0, true)
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    if state.terrain.has(burial):
        var offset := Vector2.ONE * cell_size * 0.36
        draw_rect(Rect2(_tile_center(burial, origin, cell_size) - offset, offset * 2.0),
            Color("efd675"), false, 2.0)
    if not preview.is_empty():
        _draw_route(origin, cell_size)
    for settlement: Dictionary in state.settlements():
        _draw_settlement(settlement, origin, cell_size)
    for player: int in state.factions:
        _draw_faction(state.factions[player], FACTION_COLORS[player - 1], origin, cell_size)

    if state.terrain.has(tutorial_target):
        var cell := Rect2(origin + Vector2(tutorial_target) * cell_size, Vector2.ONE * cell_size)
        draw_rect(cell, Color("fff5b5"), false, 2.0)

func _draw_locations(origin: Vector2, cell_size: float) -> void:
    var landmarks: Dictionary = state.scouted_landmarks(state.player)
    for tile: Vector2i in landmarks:
        var visibility: int = state.tile_visibility(state.player, tile)
        var marker: Dictionary = landmarks[tile]
        var center := _tile_center(tile, origin, cell_size)
        var radius := cell_size * 0.22
        var color := Color("dd895e") if marker.guarded else Color("edca73")
        match marker.kind:
            Landmark.FRAGMENT:
                color = Color("869c9c") if state.has_fragment(state.player, tile) else Color("88e5e4")
            Landmark.IMPROVEMENT:
                color = Color("a4e984")
            Landmark.ARTIFACT:
                color = Color("e6a5ec") if marker.guarded else Color("dcc4ff")
        if visibility == Visibility.EXPLORED:
            color = color.darkened(0.45)
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(0, -radius), center + Vector2(radius, 0),
            center + Vector2(0, radius), center + Vector2(-radius, 0),
        ]), color)

func _draw_grid(origin: Vector2, cell_size: float) -> void:
    var line_color := Color("1b252b")
    for x in range(state.map_size.x + 1):
        var top := origin + Vector2(x * cell_size, 0)
        draw_line(top, top + Vector2(0, state.map_size.y * cell_size), line_color, 1.0, true)
    for y in range(state.map_size.y + 1):
        var left := origin + Vector2(0, y * cell_size)
        draw_line(left, left + Vector2(state.map_size.x * cell_size, 0), line_color, 1.0, true)

func _draw_reachable(cell: Rect2, cost: int) -> void:
    draw_rect(cell.grow(-1.0), Color("202c22c0"))
    draw_rect(cell.grow(-1.0), Color("dbd69a"), false, 1.0)
    var font_size := floori(cell.size.x * 0.38)
    if font_size < 9:
        return
    var label := str(cost / float(Movement.UNITS_PER_POINT))
    _draw_label(label, cell.get_center(), font_size)

func _draw_route(origin: Vector2, cell_size: float) -> void:
    var color := Color("fff4c2")
    var start: Vector2i = state.selected_army(state.player).tile
    var previous := _tile_center(start, origin, cell_size)
    for tile: Vector2i in preview.path:
        var next := _tile_center(tile, origin, cell_size)
        draw_line(previous, next, color, 2.0, true)
        previous = next
    for stop: Dictionary in preview.stops:
        if stop.tile == start:
            continue
        var center := _tile_center(stop.tile, origin, cell_size)
        draw_circle(center, cell_size * 0.47, Color("25313b"), true, -1, true)
        draw_arc(center, cell_size * 0.45, 0, TAU, 24, color, 1.0, true)
        _draw_label(str(stop.day), center, maxi(8, floori(cell_size * 0.48)))

func _draw_label(label: String, center: Vector2, font_size: int) -> void:
    var font := get_theme_default_font()
    var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    var baseline := (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
    draw_string(font, center + Vector2(-label_width / 2.0, baseline), label,
        HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("fff4c2"))

func _tile_center(tile: Vector2i, origin: Vector2, cell_size: float) -> Vector2:
    return origin + (Vector2(tile) + Vector2(0.5, 0.5)) * cell_size

func _draw_settlement(settlement: Dictionary, origin: Vector2, cell_size: float) -> void:
    var visibility: int = state.tile_visibility(state.player, settlement.tile)
    if visibility == Visibility.UNEXPLORED:
        return
    var center := _tile_center(settlement.tile, origin, cell_size)
    var half_square := Vector2.ONE * cell_size * 0.38
    var owner: int = state.scouted_settlement_owner(state.player, settlement)
    var owner_color := Color("81909c")
    if owner >= 0:
        owner_color = Color("edca73") if owner == 0 else FACTION_COLORS[owner - 1]
    var outline := owner_color.darkened(0.5) if visibility == Visibility.EXPLORED else owner_color
    draw_rect(Rect2(center - half_square, half_square * 2.0), Color("25313b"))
    draw_rect(Rect2(center - half_square, half_square * 2.0), outline, false, 2.0)
    if visibility == Visibility.VISIBLE and not state.settlement_notices(settlement).is_empty():
        _draw_notice(center + Vector2(-0.35, -0.35) * cell_size, cell_size)

func _draw_notice(center: Vector2, cell_size: float) -> void:
    var radius := maxf(2.0, cell_size * 0.18)
    draw_circle(center, radius + 1.0, Color("25313b"))
    draw_circle(center, radius, NOTICE_COLOR)

func _draw_faction(faction: Dictionary, color: Color, origin: Vector2, cell_size: float) -> void:
    var active: Dictionary = state.selected_army(state.player)
    for army: Dictionary in faction.armies.values():
        if state.tile_visibility(state.player, army.tile) != Visibility.VISIBLE:
            continue
        var marker := _tile_center(army.tile, origin, cell_size)
        draw_circle(marker, cell_size * 0.43, Color("25313b"))
        draw_circle(marker, cell_size * 0.28, color)
        if selected and army == active:
            draw_arc(marker, cell_size * 0.42, 0, TAU, 24, Color("fff4c2"), 2.0, true)
        if faction == state.factions[state.player] and army.heroes.any(func(hero: Dictionary) -> bool:
                return not hero.get("level_options", []).is_empty()):
            _draw_notice(marker + Vector2(0.35, -0.35) * cell_size, cell_size)
