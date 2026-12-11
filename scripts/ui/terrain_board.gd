extends Control

signal tile_pressed(tile: Vector2i)

const Movement = preload("res://scripts/core/movement.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Visibility = GameState.Visibility
const Landmark = GameState.Landmark
const Terrain = Movement.Terrain
const TERRAIN_ATLAS = preload("res://assets/terrain/painterly-v2.png")
const ATLAS_CELL := 64
const CARDINAL_DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const BRIDGE_AXES := [Vector2i.RIGHT, Vector2i.DOWN]
enum Marker { ARMY, CAPITAL, CHEST, OBELISK }

const MARKER_ATLAS = preload("res://assets/map-markers/extra-small.webp")
const MARKER_REGIONS := [
    Rect2(0, 0, 64, 64), Rect2(64, 0, 64, 64),
    Rect2(0, 64, 64, 64), Rect2(64, 64, 64, 64),
]
const FACTION_COLORS := [Color("a2ceff"), Color("ffab85")]
const FOCUS_SPAN := 11.0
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
    var overview := minf(size.x / state.map_size.x, size.y / state.map_size.y)
    if not is_centered():
        return overview
    return maxf(overview, floorf(minf(size.x, size.y) / FOCUS_SPAN))

func _origin(cell_size: float) -> Vector2:
    if is_centered():
        return size / 2.0 - (Vector2(focus_tile) + Vector2(0.5, 0.5)) * cell_size
    return (size - Vector2(state.map_size) * cell_size) / 2.0

func _gui_input(event: InputEvent) -> void:
    if state != null and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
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
    var viewport := Rect2(Vector2.ZERO, size)
    draw_rect(viewport, Color("1b2939") if is_centered() else Color("101b29"))
    if not is_centered():
        draw_rect(Rect2(origin, Vector2(state.map_size) * cell_size), Color("1b2939"))
    for tile: Vector2i in state.terrain:
        var cell := Rect2(origin + Vector2(tile) * cell_size, Vector2.ONE * cell_size)
        if not viewport.intersects(cell):
            continue
        var visibility: int = state.tile_visibility(state.player, tile)
        if visibility == Visibility.UNEXPLORED:
            continue
        _draw_terrain(tile, cell, visibility == Visibility.EXPLORED)
        draw_rect(cell, Color("111b2350"), false, 1.0)
    _draw_movement_boundary(origin, cell_size)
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
    var forge: Vector2i = state.known_forge_tile(state.player)
    if state.terrain.has(forge):
        var center := _tile_center(forge, origin, cell_size)
        var visible_now: bool = state.tile_visibility(state.player, forge) == Visibility.VISIBLE
        var color := Color("ffb85f") if visible_now else Color("9c744b")
        draw_circle(center, cell_size * 0.43, color, false, 2.0, true)
    if not preview.is_empty():
        _draw_route(origin, cell_size)
    for settlement: Dictionary in state.settlements():
        _draw_settlement(settlement, origin, cell_size)
    for player: int in state.factions:
        _draw_faction(state.factions[player], FACTION_COLORS[player - 1], origin, cell_size)

    if state.terrain.has(tutorial_target):
        var cell := Rect2(origin + Vector2(tutorial_target) * cell_size, Vector2.ONE * cell_size)
        draw_rect(cell, Color("fff5b5"), false, 2.0)

func _draw_terrain(tile: Vector2i, cell: Rect2, explored: bool) -> void:
    var kind: int = state.terrain[tile]
    if kind != Terrain.ROAD:
        _draw_ground(cell, kind)
    else:
        var bridge_axis := _bridge_axis(tile)
        _draw_ground(cell, Terrain.WATER if bridge_axis != Vector2i.ZERO else Terrain.GRASSLAND)
        if bridge_axis == Vector2i.ZERO:
            _draw_road(tile, cell)
        else:
            _draw_bridge(cell, bridge_axis)
    if explored:
        draw_rect(cell, Color(0.04, 0.07, 0.11, 0.45))

func _draw_ground(cell: Rect2, kind: int) -> void:
    @warning_ignore("integer_division")
    var atlas_origin := Vector2(kind % 4, kind / 4) * ATLAS_CELL
    draw_texture_rect_region(TERRAIN_ATLAS, cell, Rect2(atlas_origin, Vector2.ONE * ATLAS_CELL))

func _known_terrain(tile: Vector2i) -> int:
    if not state.terrain.has(tile) or state.tile_visibility(state.player, tile) == Visibility.UNEXPLORED:
        return -1
    return state.terrain[tile]

func _bridge_axis(tile: Vector2i) -> Vector2i:
    for axis: Vector2i in BRIDGE_AXES:
        var water := Vector2i(axis.y, axis.x)
        if _known_terrain(tile - water) == Terrain.WATER and _known_terrain(tile + water) == Terrain.WATER:
            return axis
    return Vector2i.ZERO

func _draw_road(tile: Vector2i, cell: Rect2) -> void:
    var center := cell.get_center()
    var half_width := cell.size.x * 0.20
    _draw_ground(Rect2(center - Vector2.ONE * half_width, Vector2.ONE * half_width * 2.0), Terrain.ROAD)
    for direction: Vector2i in CARDINAL_DIRECTIONS:
        if _known_terrain(tile + direction) != Terrain.ROAD:
            continue
        var tip := center + Vector2(direction) * cell.size / 2.0
        var strip := Rect2(center, Vector2.ZERO).expand(tip).grow(half_width).intersection(cell)
        _draw_ground(strip, Terrain.ROAD)

func _draw_bridge(cell: Rect2, axis: Vector2i) -> void:
    var center := cell.get_center()
    var side := Vector2(axis.y, axis.x)
    var span := Vector2(axis) * cell.size / 2.0
    draw_line(center - span, center + span, Color("392a24"), cell.size.x * 0.62)
    draw_line(center - span, center + span, Color("c39361"), cell.size.x * 0.48)
    for plank in range(-2, 3):
        var seam := center + span * (float(plank) + 0.5) / 3.0
        var half_plank := side * cell.size.x * 0.22
        draw_line(seam - half_plank, seam + half_plank, Color("815637"), maxf(1.0, cell.size.x * 0.045))

func _draw_locations(origin: Vector2, cell_size: float) -> void:
    var landmarks: Dictionary = state.scouted_landmarks(state.player)
    for tile: Vector2i in landmarks:
        var visibility: int = state.tile_visibility(state.player, tile)
        var marker: Dictionary = landmarks[tile]
        var center := _tile_center(tile, origin, cell_size)
        var dimmed := visibility == Visibility.EXPLORED
        if marker.kind == Landmark.FRAGMENT:
            _draw_marker(Marker.OBELISK, center, cell_size * 0.80,
                dimmed or state.has_fragment(state.player, tile))
            continue
        if marker.kind == Landmark.CHEST and not marker.guarded:
            _draw_marker(Marker.CHEST, center, cell_size * 0.80, dimmed)
            continue
        var radius := cell_size * 0.22
        var color := Color("dd895e") if marker.guarded else Color("edca73")
        match marker.kind:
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

func _draw_movement_boundary(origin: Vector2, cell_size: float) -> void:
    var army: Dictionary = state.selected_army(state.player)
    for tile: Vector2i in reachable:
        for direction: Vector2i in CARDINAL_DIRECTIONS:
            var neighbor := tile + direction
            if reachable.has(neighbor) or neighbor == army.tile:
                continue
            var edge := _tile_center(tile, origin, cell_size) + Vector2(direction) * cell_size / 2.0
            var span := Vector2(direction.y, direction.x) * cell_size / 2.0
            draw_line(edge - span, edge + span, Color("151e26cc"), 3.0, true)
            draw_line(edge - span, edge + span, Color("ead397"), 1.5, true)

func _draw_marker(marker: Marker, center: Vector2, size_px: float, dimmed: bool = false) -> void:
    var extent := Vector2.ONE * size_px
    var tint := Color("828a92") if dimmed else Color.WHITE
    draw_texture_rect_region(MARKER_ATLAS, Rect2(center - extent / 2.0, extent),
        MARKER_REGIONS[marker], tint)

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
        draw_circle(center, cell_size * 0.21, Color("25313b"), true, -1, true)
        draw_arc(center, cell_size * 0.20, 0, TAU, 24, color, 1.5, true)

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
    draw_rect(Rect2(center - half_square, half_square * 2.0), Color("25313bc0"))
    if not state.hamlets.has(settlement.tile):
        _draw_marker(Marker.CAPITAL, center, cell_size * 0.76, visibility == Visibility.EXPLORED)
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
        var badge := marker
        var radius := cell_size * 0.37
        if army.tile == faction.capital.tile:
            badge += Vector2(-0.18, 0.18) * cell_size
            radius = cell_size * 0.26
        draw_circle(badge, radius, Color("25313b"), true, -1, true)
        draw_arc(badge, radius, 0, TAU, 24, color, 1.5, true)
        _draw_marker(Marker.ARMY, badge, radius * 2.0)
        if selected and army == active:
            draw_arc(marker, cell_size * 0.42, 0, TAU, 24, Color("fff4c2"), 2.0, true)
        if faction == state.factions[state.player] and army.heroes.any(func(hero: Dictionary) -> bool:
                return not hero.get("level_options", []).is_empty()):
            _draw_notice(marker + Vector2(0.35, -0.35) * cell_size, cell_size)
