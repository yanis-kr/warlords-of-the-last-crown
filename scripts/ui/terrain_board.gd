extends Control

const TerrainGround = preload("res://scripts/ui/terrain_ground.gd")
const WatchtowerMarker = preload("res://scripts/ui/watchtower_marker.gd")

signal tile_pressed(tile: Vector2i)
signal camera_adjusted

const Movement = preload("res://scripts/core/movement.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Visibility = GameState.Visibility
const Landmark = GameState.Landmark
const Terrain = Movement.Terrain
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SOFT_TERRAIN := [Terrain.GRASSLAND, Terrain.FOREST, Terrain.HILLS, Terrain.SWAMP, Terrain.SNOW]
const CARDINAL_DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const BRIDGE_AXES := [Vector2i.RIGHT, Vector2i.DOWN]
const IMPROVEMENT_SITE_KEYS := {"defense_bonus": "fountain", "scouting": "lodge", "experience": "library", "leadership": "academy",
    "shrine": "shrine", "tome": "ancient_tome"}
const RECRUITMENT_SITE_KEYS := {"Eagle Nest": "eagle_nest", "Eagle Roost": "eagle_nest", "Dragon Lair": "dragon_lair",
    "Mercenary Camp": "mercenary_camp", "Forest Encampment": "forest_encampment", "Wyvern Roost": "wyvern_roost"}

const BattleForecast = preload("res://scripts/ui/battle_forecast.gd")
const CROSSED_SWORDS = preload("res://assets/map-markers/crossed-swords.png")
const MARKER_ATLAS = preload("res://assets/map-markers/extra-small.webp")
const ARMY_MARKER := Rect2(0, 0, 64, 64)
# 3x3 castle art, one illustration per gate orientation, resolved through the art manifest (assets/art-manifest.json).
const CASTLE_FACINGS := {
    Vector2i.UP: "north", Vector2i.RIGHT: "east", Vector2i.DOWN: "south", Vector2i.LEFT: "west",
}
const CASTLE_FOOTPRINT := 3
# Sand tones sampled from the gate aprons of the settlement art, so a road continues the ground in front of each gate.
const FOCUS_SPAN := 8.0
var focus_touch_size := 0.0
const MAP_EDGE := Color("8d7a4a")
const CLOSE_SPAN := 5.5
## Larger screens show more squares, not larger ones: a phone's square is just under this size.
const FOCUS_CELL := 80.0
const CLOSE_CELL := 160.0
const SMALLEST_MAP := 24  # Extra Small
const FAR_MARKER := 11.0
## City names (#928): the letters grow with the zoom between these sizes. Below this square size (about 24 CSS pixels on a phone, 30 on larger screens) they are hidden.
const CITY_NAME_CELL := 40.0
const CITY_NAME_SHARE := 0.24
const CITY_NAME_SMALLEST := 18
const CITY_NAME_LARGEST := 26
const SELECTION := Color("ffd84a")
const SELECTION_INK := Color("2b1a05")
const DOUBLE_TAP_MSEC := 450
## On a slow screen one frame can last longer than that: a tap handled this few frames after the first is its second.
const DOUBLE_TAP_FRAMES := 2
const DRAG_THRESHOLD := 8.0
const WHEEL_ZOOM := 1.2
const NO_FOCUS := Vector2i(-1, -1)
## Badge text of 13 points and a badge of 22 points on the 390-point phone, at every map zoom.
const FORECAST_FONT := 21
const FORECAST_HEIGHT := 36.0


var state
var ground := TerrainGround.new()
var known_tower_spurs: Dictionary = {}
var known_tower_sites: Dictionary = {}
var selected := false
var tutorial_target := NO_FOCUS
var focus_tile := NO_FOCUS
var used_ticks := 0  # places drawn as used in the last frame
var reachable: Dictionary
var preview: Dictionary
# Authoritative combat preview (GameState.preview_combat_route): route up to the battle tile, drawn with crossed swords.
var combat_preview: Dictionary
## GameState.battle_forecasts for the tapped square: [{tile, category, kind, offer}], one badge and one tile
## outline each (#562). Set by the owner of the tap; drawing them never starts anything.
var forecasts: Array = []
## The part of the map under the one-line hint, in board coordinates; badges keep clear of it.
var hint_area := Rect2():
    set(value):
        if hint_area != value:
            hint_area = value
            queue_redraw()
## Transient presentation of the computer's visible turn: [{kind: move|attack, from, to, color}] (drawn last).
var enemy_cues: Array = []
# Tapped destination with no legal route: drawn as an unreachable marker (never color alone).
var unreachable_tile := NO_FOCUS

var camera_is_adjusted := false
var _view_center := Vector2.ZERO
var _zoom := 1.0
var _flight: Tween  # the view on its way to a place the player asked for
var _ring := 0.0  # 1 to 0: how far the ring around that place still has to close
var _whole := false  # the whole map is shown, whatever the size of the screen becomes
var _mouse_down := false
const BlockingWindow = preload("res://scripts/ui/blocking_window.gd")
const PowerSheet = preload("res://scripts/ui/army_power_sheet.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const BURIAL_GOLD := Color("efd675")
var hold_opens := Callable()  # asked with the held square; true when it opened a screen instead of the note
var _hold := Timer.new()
var _preview := Label.new()
var _touches: Dictionary[int, Vector2] = {}
var _press_position := Vector2.ZERO
var _dragging := false
# The last tap and the view it was made in, for a second tap that follows before the player can aim in a view that jumped.
var _tapped := NO_FOCUS
var _tapped_origin := Vector2.ZERO
var _tapped_cell := 0.0
var _tapped_msec := 0
var _tapped_frame := 0
var _tap_drawn := true

func _init() -> void:
    ground.setup(self)
    add_child(ground)
    _hold.one_shot = true
    _hold.wait_time = 0.5
    _hold.timeout.connect(_inspect_square)
    add_child(_hold)
    _preview.hide()
    _preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _preview.z_index = 5
    _preview.add_theme_font_size_override("font_size", 16)
    _preview.add_theme_color_override("font_color", Color("fff0cc"))
    var panel := StyleBoxFlat.new()
    panel.bg_color = Color("18212bf5")
    panel.set_corner_radius_all(8)
    panel.set_content_margin_all(10)
    _preview.add_theme_stylebox_override("normal", panel)
    add_child(_preview)

func _ready() -> void:
    clip_contents = true
    resized.connect(ground.queue_redraw)
    resized.connect(queue_redraw)
    visibility_changed.connect(_cancel_pointers)

func camera_snapshot() -> Dictionary:
    return {"tile": focus_tile, "adjusted": camera_is_adjusted, "center": _view_center,
        "zoom": _zoom, "whole": _whole}

func restore_camera(view: Dictionary) -> bool:
    if view.is_empty() or (view.tile != NO_FOCUS and not state.terrain.has(view.tile)):
        return false
    if view.adjusted and not Rect2(Vector2.ZERO, Vector2(state.map_size)).has_point(view.center):
        return false
    focus_region(view.tile, true)
    camera_is_adjusted = view.adjusted
    _view_center = view.center
    _zoom = view.zoom
    _whole = view.whole
    return true

## Takes the player to a place: the view draws back until both ends are on the screen, comes down on the square, and a ring
## closes in on it. Works for undiscovered land as well (#897).
func fly_to(tile: Vector2i) -> void:
    var from_cell := _cell_size()
    if ReducedMotion.enabled() or from_cell <= 0.0 or not is_visible_in_tree():
        focus_region(tile, true)
        return
    var from := (size / 2.0 - _origin(from_cell)) / from_cell
    focus_region(tile, true)
    _flight = create_tween()
    _flight.tween_method(_fly.bind(from, from_cell, tile), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    for ring in 2:
        _flight.tween_method(_set_ring, 1.0, 0.0, 0.6)

func _fly(way: float, from: Vector2, from_cell: float, tile: Vector2i) -> void:
    var to := Vector2(tile) + Vector2(0.5, 0.5)
    var to_cell := _default_cell_size()
    var both := maxf(_overview_cell_size(), minf(size.x, size.y) / (from.distance_to(to) + 3.0))
    var back := lerpf(1.0, minf(1.0, both / minf(from_cell, to_cell)), sin(PI * way))
    var cell_size := lerpf(from_cell, to_cell, way) * back
    _zoom = cell_size / to_cell
    _view_center = _clamp_to_map(from.lerp(to, way), cell_size)
    camera_is_adjusted = way < 1.0
    if way >= 1.0:
        _zoom = 1.0
    queue_redraw()

func _set_ring(value: float) -> void:
    _ring = value
    queue_redraw()

func _end_flight() -> void:
    if _flight != null:
        _flight.kill()
        _flight = null
    _ring = 0.0

func focus_region(tile := NO_FOCUS, reset := false) -> void:
    if reset or tile != focus_tile:
        _end_flight()
        camera_is_adjusted = false
        _zoom = 1.0
        _whole = false
    focus_tile = tile
    queue_redraw()

## Puts this square in the middle and keeps the player's zoom: the view goes with the hero who moves (#746).
func follow_region(tile: Vector2i) -> void:
    _end_flight()
    var cell_size := _cell_size() if state != null else 0.0
    focus_tile = tile
    if camera_is_adjusted and cell_size > 0.0:  # the normal size depends on whether a square is followed
        _zoom = cell_size / _default_cell_size()
        _view_center = _clamp_to_map(Vector2(tile) + Vector2(0.5, 0.5), cell_size)
    queue_redraw()

## A map that does not fit the screen at a readable size: larger than Extra Small.
func is_large_map() -> bool:
    return state != null and state.map_size.x > SMALLEST_MAP and _overview_cell_size() < _normal_cell_size() * 0.5

## True while the whole map is on the screen, or its squares are too small to play on. The map is then only for finding
## the way.
func is_far() -> bool:
    return is_large_map() and _cell_size() < maxf(TerrainGround.OVERVIEW_CELL, _overview_cell_size() * 1.01)

## Zooms out until the whole map is visible. The selection stays.
func show_whole_map() -> void:
    _set_view(_overview_cell_size(), Vector2(state.map_size) * 0.5)
    _whole = true

## Zooms to the normal size with this square in the middle. The selection stays.
func look_at_tile(tile: Vector2i) -> void:
    _set_view(_normal_cell_size(), Vector2(tile) + Vector2(0.5, 0.5))

func _set_view(cell_size: float, center: Vector2) -> void:
    _end_flight()
    _whole = false
    _zoom = cell_size / _default_cell_size()
    _view_center = _clamp_to_map(center, cell_size)
    camera_is_adjusted = true
    camera_adjusted.emit()
    queue_redraw()

func is_centered() -> bool:
    return focus_tile != NO_FOCUS

func _overview_cell_size() -> float:
    return minf(size.x / state.map_size.x, size.y / state.map_size.y)

func _default_cell_size() -> float:
    return _normal_cell_size() if is_centered() else _overview_cell_size()

func _normal_cell_size() -> float:
    # A small map on a wide screen is drawn larger, so no empty band stands beside it.
    var filled := minf(size.x / state.map_size.x, CLOSE_CELL)
    var focus := maxf(focus_touch_size, minf(floorf(minf(size.x, size.y) / FOCUS_SPAN), FOCUS_CELL))
    return maxf(maxf(_overview_cell_size(), filled), focus)

func _cell_size() -> float:
    return _overview_cell_size() if _whole else _default_cell_size() * _zoom

## Global screen rectangle of a map tile (clipped to the board); Rect2() when off the map.
func tile_screen_rect(tile: Vector2i) -> Rect2:
    if state == null or not state.terrain.has(tile):
        return Rect2()
    var cell_size := _cell_size()
    var rect := Rect2(get_global_rect().position + _origin(cell_size) + Vector2(tile) * cell_size, Vector2.ONE * cell_size)
    return rect.intersection(get_global_rect())

func _origin(cell_size: float) -> Vector2:
    var center := Vector2(state.map_size) / 2.0
    if camera_is_adjusted:
        center = _view_center
    elif is_centered():
        center = Vector2(focus_tile) + Vector2(0.5, 0.5)
    return size / 2.0 - _clamp_to_map(center, cell_size) * cell_size

## Keep the view inside the map: a map larger than the viewport never shows the empty band beyond its edge (#474).
func _clamp_to_map(center: Vector2, cell_size: float) -> Vector2:
    var half := size / (2.0 * cell_size)
    var map := Vector2(state.map_size)
    var clamped := center
    for axis in 2:
        clamped[axis] = map[axis] / 2.0 if half[axis] * 2.0 >= map[axis] else clampf(center[axis], half[axis], map[axis] - half[axis])
    return clamped

func _adjust_camera(previous_focal: Vector2, focal: Vector2, factor := 1.0) -> void:
    _end_flight()
    _tapped = NO_FOCUS
    var previous_cell := _cell_size()
    var anchor := (previous_focal - _origin(previous_cell)) / previous_cell
    # In a very wide window the normal zoom is already close; there is always one step closer.
    var closest := maxf(_default_cell_size() * 1.25, minf(minf(size.x, size.y) / CLOSE_SPAN, CLOSE_CELL))
    var next_cell := clampf(previous_cell * factor, _overview_cell_size(), closest)
    _whole = false
    _zoom = next_cell / _default_cell_size()
    var world_center := anchor + (size / 2.0 - focal) / next_cell
    var inner_edge := Vector2(0.5, 0.5)
    _view_center = _clamp_to_map(world_center.clamp(inner_edge, Vector2(state.map_size) - inner_edge), next_cell)
    camera_is_adjusted = true
    camera_adjusted.emit()
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if state == null or _cell_size() <= 0.0:
        return
    if event is InputEventScreenTouch:
        _screen_touch(event)
    elif event is InputEventScreenDrag:
        _screen_drag(event)
    elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION and _touches.is_empty():
        _mouse_input(event)

func _cancel_pointers() -> void:
    _end_hold()
    _touches.clear()
    _mouse_down = false
    _dragging = false

func _end_hold() -> void:
    _hold.stop()
    _preview.hide()

func _inspect_square() -> void:
    if state == null or not (_touches.size() == 1 or _touches.is_empty() and _mouse_down) or _dragging or _cell_size() <= 0 \
            or BlockingWindow.front() != null:  # a window that came up under the finger, such as the rivals' turn
        return
    var tile := Vector2i(((_press_position - _origin(_cell_size())) / _cell_size()).floor())
    if not state.terrain.has(tile):
        return
    _dragging = true # Consume release even if the preview is dismissed by a pinch.
    _tapped = NO_FOCUS
    if hold_opens.is_valid() and hold_opens.call(tile):
        return
    _preview.text = _square_text(tile)
    _preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _preview.size = Vector2(minf(310, size.x), 0)
    _preview.size.y = _preview.get_minimum_size().y
    _preview.position = _inspection_position(_press_position, _preview.size)
    _preview.show()

func _inspection_position(point: Vector2, panel: Vector2) -> Vector2:
    const GAP := 36.0
    var above := point.y - GAP - panel.y
    var y := above if above >= 0 else point.y + GAP
    return Vector2(clampf(point.x - panel.x / 2, 0, maxf(0, size.x - panel.x)),
        clampf(y, 0, maxf(0, size.y - panel.y)))

func _square_text(tile: Vector2i) -> String:
    var viewer: int = state.player
    var sight: int = state.tile_visibility(viewer, tile)
    if sight == Visibility.UNEXPLORED:
        return "Unexplored"
    var lines := PackedStringArray()
    if sight == Visibility.EXPLORED:
        lines.append("Last seen")
    var gate: Vector2i = state._known_settlement_gate(tile)
    var town: Dictionary = state.settlement_at(gate)
    if not town.is_empty():
        lines.append(state.settlement_name(town) + (" - Wall" if tile != gate else " - Gate"))
    var kind: int = state.terrain[tile]
    var towers: Dictionary = state.known_towers(viewer)
    if towers.has(tile):
        lines.append("Watchtower")
    var army: Dictionary = state.selected_army(viewer)
    var approaches: Dictionary = state._known_access(army)[Movement.TOWER_APPROACH]
    var axial := approaches.has(tile) and (army.is_empty() or not Movement.can_fly(army.troops))
    if axial:
        kind = Terrain.ROAD
    lines.append(Terrain.keys()[kind].capitalize())
    # Quote terrain entry in isolation, independent of adjacent obstacles and route length.
    var sample := {Vector2i.ZERO: kind, Vector2i.LEFT: Terrain.GRASSLAND, Vector2i(-1, -1): Terrain.GRASSLAND}
    var costs := PackedStringArray()
    for start: Vector2i in [Vector2i.LEFT, Vector2i(-1, -1)]:
        var units := Movement.step_cost(sample, start, Vector2i.ZERO) if army.is_empty() else Movement.army_step_cost(sample, start, Vector2i.ZERO, army)
        costs.append(str(float(units) / Movement.UNITS_PER_POINT))
    if tile != gate or costs[0] == "0":
        lines.append("Impassable")
    elif axial:
        lines.append("%s MP straight only" % costs[0])
    else:
        lines.append("%s MP straight - %s diagonal" % [costs[0], costs[1]])
    var marker: Dictionary = state.scouted_landmarks(viewer).get(tile, {})
    if not marker.is_empty():
        var site: Dictionary = state.locations.get(tile, {})
        if marker.kind == Landmark.IMPROVEMENT:
            lines.append("%s - %s" % [site.name, site.improvement.description])
            if _improvement_spent(tile):
                lines.append("Already used by selected heroes")
        elif marker.kind == Landmark.FRAGMENT:
            lines.append("Obelisk")
            if state.has_fragment(viewer, tile):
                lines.append("Already visited by your kingdom")
        elif sight == Visibility.VISIBLE:
            lines.append(site.get("name", "Site"))
        else:
            lines.append(Landmark.keys()[marker.kind].capitalize() if marker.kind != Landmark.OTHER else "Site")
    if sight == Visibility.VISIBLE:
        var ids: Array[int] = state.army_ids_at(viewer, tile)
        if not ids.is_empty():
            var total := 0
            for id: int in ids:
                total += int(state.army_power(viewer, id).total)
            lines.append(("Army power - %d" if ids.size() == 1 else "Combined army power - %d") % total)
        var garrison: Dictionary = state.garrison_power(viewer, gate)
        if garrison.get("total", 0) > 0:
            lines.append("Garrison power - %d" % garrison.total)
        var power := PowerSheet.known_text(state.known_army_power(viewer, tile))
        if not power.is_empty():
            lines.append("Defender power - " + power)
        elif state.army_faction_seen(viewer, tile) != 0 or marker.get("guarded", false):
            lines.append("Defender power unknown")
    return "\n".join(lines)

func _screen_touch(event: InputEventScreenTouch) -> void:
    if event.pressed:
        if _touches.is_empty():
            _mouse_down = false
            _start_pointer(event.position)
            _hold.start()
        else:
            _end_hold()
        _touches[event.index] = event.position
        _dragging = _dragging or _touches.size() > 1
    elif _touches.erase(event.index):
        _end_hold()
        if _touches.is_empty() and not event.canceled:
            _finish_pointer(event.position)
    accept_event()

func _screen_drag(event: InputEventScreenDrag) -> void:
    if not _touches.has(event.index):
        return
    var previous: Vector2 = _touches[event.index]
    _touches[event.index] = event.position
    if _touches.size() == 1:
        if _preview.visible and event.position.distance_to(_press_position) < DRAG_THRESHOLD:
            accept_event()
            return
        _drag_pointer(previous, event.position)
        if _dragging:
            _end_hold()
    elif _touches.size() == 2:
        for other_index: int in _touches:
            if other_index == event.index:
                continue
            var other: Vector2 = _touches[other_index]
            var previous_span := previous.distance_to(other)
            if previous_span > 1.0:
                _adjust_camera((previous + other) / 2.0, (event.position + other) / 2.0,
                    event.position.distance_to(other) / previous_span)
    accept_event()

func _mouse_input(event: InputEventMouse) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _mouse_down = true
                _start_pointer(event.position)
                _hold.start()
            elif _mouse_down:
                _mouse_down = false
                _end_hold()
                _finish_pointer(event.position)
            accept_event()
        elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
            var factor := WHEEL_ZOOM if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL_ZOOM
            _dragging = _dragging or _mouse_down
            _end_hold()
            _adjust_camera(event.position, event.position, factor)
            accept_event()
    elif event is InputEventMouseMotion and _mouse_down:
        if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
            if not _preview.visible or event.position.distance_to(_press_position) >= DRAG_THRESHOLD:
                _drag_pointer(event.position - event.relative, event.position)
                if _dragging:
                    _end_hold()
            accept_event()
        else:
            _mouse_down = false
            _end_hold()

func _start_pointer(position: Vector2) -> void:
    _press_position = position
    _dragging = false

func _drag_pointer(previous: Vector2, position: Vector2) -> void:
    if _dragging:
        _adjust_camera(previous, position)
    elif position.distance_to(_press_position) >= DRAG_THRESHOLD:
        _dragging = true
        _adjust_camera(_press_position, position)

func _finish_pointer(position: Vector2) -> void:
    if _dragging or position.distance_to(_press_position) >= DRAG_THRESHOLD:
        return
    var cell_size := _cell_size()
    var origin := _origin(cell_size)
    var tile := Vector2i(((position - origin) / cell_size).floor())
    var first := _second_tap_tile(position)
    if first != NO_FOCUS:
        tile = first
    _tapped = tile if first == NO_FOCUS else NO_FOCUS
    _tapped_origin = origin
    _tapped_cell = cell_size
    _tapped_msec = Time.get_ticks_msec()
    _tapped_frame = Engine.get_process_frames()
    _tap_drawn = false
    if not state.terrain.has(tile):
        return
    if is_far():
        look_at_tile(tile)
    else:
        tile_pressed.emit(tile)

## Whether a tap now is still in time to be the second one of a tap answered at `msec` and handled in `frame`.
static func in_double_tap(msec: int, frame: int) -> bool:
    return Time.get_ticks_msec() - msec <= DOUBLE_TAP_MSEC or Engine.get_process_frames() - frame <= DOUBLE_TAP_FRAMES

## The square meant by the second tap of a double tap when the first one moved the view: the finger is still where that
## square, or another one of the same city, was. NO_FOCUS for every other tap, which counts in the view as it is now.
func _second_tap_tile(position: Vector2) -> Vector2i:
    if _tapped == NO_FOCUS or not in_double_tap(_tapped_msec, _tapped_frame) \
            or is_equal_approx(_tapped_cell, _cell_size()) and _tapped_origin.is_equal_approx(_origin(_tapped_cell)):
        return NO_FOCUS
    var tile := Vector2i(((position - _tapped_origin) / _tapped_cell).floor())
    var cells: Dictionary = state.footprint_cells
    return tile if cells.get(tile, tile) == cells.get(_tapped, _tapped) else NO_FOCUS

func _draw() -> void:
    if not _tap_drawn:  # the time for a second tap starts when the answer to the first is on the screen
        _tap_drawn = true
        _tapped_msec = Time.get_ticks_msec()
    if state == null:
        return
    var cell_size := _cell_size()
    ground.visible = cell_size >= 2.0
    if cell_size < 2.0:
        return
    var origin := _origin(cell_size)
    ground.show_view(origin, cell_size)
    var map_rect := Rect2(origin, Vector2(state.map_size) * cell_size)
    draw_rect(map_rect, MAP_EDGE, false, 2.0)
    _draw_movement_boundary(origin, cell_size)
    var cells_by_gate := _known_castle_cells()
    # On the ground, below every site, hero, route and forecast.
    _draw_city_names(origin, cell_size, cells_by_gate)
    _draw_locations(origin, cell_size)
    _draw_watchtowers(origin, cell_size)
    for tile: Vector2i in state.artifact_bags:
        if state.tile_visibility(state.player, tile) == Visibility.VISIBLE:
            var center := _tile_center(tile, origin, cell_size)
            draw_circle(center, cell_size * 0.28, Color("dcc4ff"), false, 2.0, true)
    for marker: Dictionary in state.fallen_heroes.values():
        if state.tile_visibility(state.player, marker.tile) == Visibility.VISIBLE:
            var head := _tile_center(marker.tile, origin, cell_size) + Vector2(0.27, -0.22) * cell_size
            var arm := cell_size * 0.10
            var color: Color = state.faction_color(marker.faction)
            draw_line(head - Vector2(arm, 0), head + Vector2(arm, 0), color, 2.0, true)
            draw_line(head - Vector2(0, arm), head + Vector2(0, arm * 1.5), color, 2.0, true)
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    if state.terrain.has(burial):
        _draw_burial_site(_tile_center(burial, origin, cell_size), cell_size)
    var forge: Vector2i = state.known_forge_tile(state.player)
    if state.terrain.has(forge):
        var center := _tile_center(forge, origin, cell_size)
        var visible_now: bool = state.tile_visibility(state.player, forge) == Visibility.VISIBLE
        var color := Color("ffb85f") if visible_now else Color("9c744b")
        draw_circle(center, cell_size * 0.43, color, false, 2.0, true)
    for settlement: Dictionary in state.settlements():
        _draw_settlement(settlement, origin, cell_size, cells_by_gate.get(settlement.tile, []))
    if not combat_preview.is_empty():
        _draw_combat_route(origin, cell_size)
    elif not preview.is_empty():
        _draw_route(origin, cell_size)
    elif unreachable_tile != NO_FOCUS:
        _draw_unreachable_marker(origin, cell_size)
    for faction_id: int in state.factions:
        _draw_faction(state.factions[faction_id], state.faction_color(faction_id), origin, cell_size)

    if is_far():
        _draw_far_markers(origin, cell_size, cells_by_gate)
    _draw_selection_pointer()
    _draw_enemy_cues(origin, cell_size)
    _draw_forecasts(origin, cell_size)
    # Draw after armies and cities so an occupied bag remains visible.
    for tile: Vector2i in state.artifact_bags:
        if state.tile_visibility(state.player, tile) == Visibility.VISIBLE:
            var badge := _tile_center(tile, origin, cell_size) + Vector2(-0.26, 0.24) * cell_size
            draw_circle(badge, cell_size * 0.23, Color("271d34"))
            draw_circle(badge, cell_size * 0.23, Color("f6d783"), false, 1.5, true)
            _draw_site("treasure_chest", badge, cell_size * 0.42, false)
    if state.terrain.has(tutorial_target):
        var cell := Rect2(origin + Vector2(tutorial_target) * cell_size, Vector2.ONE * cell_size)
        draw_rect(cell, Color("fff5b5"), false, 2.0)

func _watchtower_colors() -> Dictionary:
    var colors := {}
    for faction: int in state.factions:
        colors[faction] = banner_color(state.faction_color(faction))
    return colors

func _draw_watchtowers(origin: Vector2, cell_size: float) -> void:
    var colors := _watchtower_colors()
    var towers: Dictionary = state.known_towers(state.player)
    for tile: Vector2i in towers:
        var tower: Dictionary = towers[tile]
        var axis: Vector2i = tower.get("approach", Vector2i.ZERO)
        if axis != Vector2i.ZERO:
            var bridge := ArtAssets.texture("bridge_ew" if axis.x != 0 else "bridge_ns")
            for part: Vector2i in tower.get("bridge_tiles", []):
                var bounds := Rect2(origin + Vector2(part) * cell_size, Vector2.ONE * cell_size)
                draw_texture_rect(bridge, bounds, false)
        WatchtowerMarker.paint(self, _tile_center(tile, origin, cell_size), cell_size * 0.88,
            tower, colors, is_far())

## Known cities as squares and visible heroes as discs in the color of their kingdom, at one size however far the zoom.
## The player's own have a light rim, the selected hero a gold ring and the arrow.
func _draw_far_markers(origin: Vector2, cell_size: float, cells_by_gate: Dictionary) -> void:
    for settlement: Dictionary in state.settlements():
        if state.tile_visibility(state.player, settlement.tile) == Visibility.UNEXPLORED:
            continue
        var owner: int = state.scouted_settlement_owner(state.player, settlement)
        var color: Color = Color("81909c") if owner < 0 else (Color("edca73") if owner == 0 else banner_color(state.faction_color(owner)))
        var middle := _tile_center(settlement.tile, origin, cell_size)
        var cells: Array = cells_by_gate.get(settlement.tile, [])
        if not cells.is_empty():  # on the walls, so that a hero in the gate does not hide it
            middle = cells.reduce(func(sum: Vector2, tile: Vector2i) -> Vector2: return sum + _tile_center(tile, origin, cell_size),
                Vector2.ZERO) / cells.size()
        var box := Rect2(middle, Vector2.ZERO).grow(FAR_MARKER * 0.8)
        draw_rect(box.grow(3.0), Color.WHITE if owner == state.player else Color("25313b"))
        draw_rect(box, color)
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    if state.terrain.has(burial):  # a diamond, unlike the round heroes and the square cities
        var middle := _tile_center(burial, origin, cell_size)
        for layer: Array in [[FAR_MARKER * 1.9, Color("25313b")], [FAR_MARKER * 1.4, BURIAL_GOLD]]:
            draw_colored_polygon(PackedVector2Array([middle + Vector2.UP * layer[0], middle + Vector2.RIGHT * layer[0],
                middle + Vector2.DOWN * layer[0], middle + Vector2.LEFT * layer[0]]), layer[1])
    var active: Dictionary = state.selected_army(state.player)
    for faction_id: int in state.factions:
        for army: Dictionary in state.factions[faction_id].armies.values():
            if state.tile_visibility(state.player, army.tile) != Visibility.VISIBLE:
                continue
            var center := _tile_center(army.tile, origin, cell_size)
            if selected and army == active:
                draw_circle(center, FAR_MARKER + 8.0, SELECTION_INK, false, 9.0, true)
                draw_circle(center, FAR_MARKER + 8.0, SELECTION, false, 5.0, true)
            draw_circle(center, FAR_MARKER + 3.0, Color.WHITE if faction_id == state.player else Color("25313b"), true, -1, true)
            draw_circle(center, FAR_MARKER, banner_color(state.faction_color(faction_id)), true, -1, true)

# The computer's visible movement: a trail from where an army began to where it stopped, ending in a pawn, and
# crossed swords where it struck. Shapes plus colour, so the cue never relies on colour alone.
func _draw_enemy_cues(origin: Vector2, cell_size: float) -> void:
    for cue: Dictionary in enemy_cues:
        var color: Color = cue.get("color", Color("e07a5f"))
        var to: Vector2 = _tile_center(cue.to, origin, cell_size)
        if cue.kind == "attack":
            _draw_combat_marker(to, cell_size)
            continue
        var from: Vector2 = _tile_center(cue.from, origin, cell_size)
        var direction := (to - from)
        draw_line(from, to, Color(0.05, 0.05, 0.05, 0.65), maxf(4.0, cell_size * 0.12), true)
        draw_line(from, to, color, maxf(2.5, cell_size * 0.07), true)
        var steps := maxi(1, int(direction.length() / cell_size))
        for step in range(1, steps):
            draw_circle(from + direction * float(step) / float(steps), cell_size * 0.07, color)
        draw_circle(to, cell_size * 0.30, Color(0.05, 0.05, 0.05, 0.7))
        draw_circle(to, cell_size * 0.24, color)
        draw_arc(to, cell_size * 0.30, 0, TAU, 24, Color("f6e7c1"), 2.0, true)

func _is_known_wet(tile: Vector2i) -> bool:
    var known := _known_terrain(tile)
    return known == Terrain.WATER or (known == Terrain.ROAD and _bridge_axis(tile) != Vector2i.ZERO)

func _is_known_dry(tile: Vector2i) -> bool:
    return _known_terrain(tile) != -1 and not _is_known_wet(tile)

func _blend_neighbor(tile: Vector2i, visibility: int) -> int:
    if visibility == Visibility.UNEXPLORED or state.tile_visibility(state.player, tile) != visibility:
        return -1
    var kind: int = state.terrain.get(tile, -1)
    return kind if kind in SOFT_TERRAIN else -1

func _known_terrain(tile: Vector2i) -> int:
    if not state.terrain.has(tile) or state.tile_visibility(state.player, tile) == Visibility.UNEXPLORED:
        return -1
    return state.terrain[tile]

func _known_road_tile(tile: Vector2i) -> bool:
    return _known_terrain(tile) == Terrain.ROAD or known_tower_spurs.has(tile)

func _bridge_axis(tile: Vector2i) -> Vector2i:
    for axis: Vector2i in BRIDGE_AXES:
        var water := Vector2i(axis.y, axis.x)
        if _known_terrain(tile - water) == Terrain.WATER and _known_terrain(tile + water) == Terrain.WATER:
            return axis
    return Vector2i.ZERO

func _known_road_connections(tile: Vector2i) -> Array[Vector2i]:
    var connections: Array[Vector2i] = []
    for direction: Vector2i in CARDINAL_DIRECTIONS:
        var next := tile + direction
        # A road also runs into the gate cell of a settlement, so every track reaches its castle or hamlet door.
        if _known_road_tile(next) or (known_tower_sites.has(next) and known_tower_spurs.has(tile)) \
                or (_known_terrain(next) != -1 and state.footprint_cells.get(next, NO_FOCUS) == next):
            connections.append(direction)
    return connections

func _draw_locations(origin: Vector2, cell_size: float) -> void:
    used_ticks = 0
    var landmarks: Dictionary = state.scouted_landmarks(state.player)
    for tile: Vector2i in landmarks:
        var visibility: int = state.tile_visibility(state.player, tile)
        if visibility == Visibility.UNEXPLORED:
            continue
        var marker: Dictionary = landmarks[tile]
        var center := _tile_center(tile, origin, cell_size)
        var dimmed := visibility == Visibility.EXPLORED
        var guarded: bool = marker.guarded
        match marker.kind:
            Landmark.FRAGMENT:
                var visited: bool = state.has_fragment(state.player, tile)
                _draw_site("fragment_obelisk", center, cell_size * 0.80, dimmed or visited)
                if visited:
                    _draw_used_tick(center, cell_size)
            Landmark.CHEST:
                _draw_site("treasure_chest", center, cell_size * 0.80, dimmed)
            Landmark.GOLD:
                _draw_site("gold_pile", center, cell_size * 0.72, dimmed)
            Landmark.TOME:
                _draw_site("ancient_tome", center, cell_size * 0.80, dimmed)
            Landmark.IMPROVEMENT:
                # A site every hero of the selected army has already used reads as spent (#470).
                _draw_improvement_site(str(marker.get("improves", "")), center, cell_size, dimmed, _improvement_spent(tile))
            Landmark.ARTIFACT:
                _draw_site("artifact_ultimate" if marker.get("ultimate", false) else "artifact_standard", center, cell_size, dimmed)
            _:
                var recruitment_art := _recruitment_site_art(tile)
                if recruitment_art != null:
                    var site_extent := Vector2.ONE * cell_size * 0.98
                    draw_texture_rect(recruitment_art, Rect2(center - site_extent / 2.0, site_extent), false,
                        Color("828a92") if dimmed else Color.WHITE)
                    if guarded or marker.get("hostile", false):
                        _draw_site_guard(marker, center, cell_size, dimmed)
                    continue
                if _draw_neutral_army(marker, center, cell_size, dimmed):
                    continue
                _draw_site("neutral_guard" if guarded else "neutral_encounter", center, cell_size, dimmed)
                continue
        if guarded:
            _draw_site_guard(marker, center, cell_size, dimmed)

## The figure of the troop the observation names, which the engine picks by rank (#613); null when it names none.
func _neutral_sprite(marker: Dictionary) -> Texture2D:
    var troop := str(marker.get("leader", ""))
    return ArtAssets.neutral_army(troop) if not troop.is_empty() else null

## A neutral army on open ground fills its tile, whether it fights or offers to join. False when the observation names no troop.
func _draw_neutral_army(marker: Dictionary, center: Vector2, cell_size: float, dimmed: bool) -> bool:
    var art := _neutral_sprite(marker)
    if art == null:
        return false
    var extent := Vector2.ONE * cell_size * 1.04
    draw_texture_rect(art, Rect2(center - extent / 2.0, extent), false, Color("828a92") if dimmed else Color.WHITE)
    return true

## Guards stand at the lower right corner of what they guard, so the site itself stays recognizable.
func _draw_site_guard(marker: Dictionary, center: Vector2, cell_size: float, dimmed: bool) -> void:
    var art := _neutral_sprite(marker)
    if art == null:
        _draw_site("neutral_guard", center + Vector2(0.24, -0.24) * cell_size, cell_size * 0.52, dimmed)
        return
    var extent := Vector2.ONE * cell_size * 0.66
    draw_texture_rect(art, Rect2(center + Vector2(0.21, 0.2) * cell_size - extent / 2.0, extent), false,
        Color("828a92") if dimmed else Color.WHITE)

## One recognisable building per kind of improvement (#470): fountain (troop defense), lodge (scouting),
## library (experience), academy (leadership), shrine (experience too). Full colour while available, grey once every hero of the
## selected army has used it or while only remembered. The tick marks it spent, also under fog (#929).
func _draw_improvement_site(improves: String, center: Vector2, cell_size: float, remembered: bool, spent: bool) -> void:
    var art := ArtAssets.site(IMPROVEMENT_SITE_KEYS.get(improves, "shrine"))
    var extent := Vector2.ONE * cell_size * 0.96
    var tint := Color.WHITE
    if remembered or spent:
        tint = Color("7f858c")
    draw_texture_rect(art, Rect2(center - extent / 2.0, extent), false, tint)
    if spent:
        _draw_used_tick(center, cell_size)

## A place with nothing left to give: an obelisk the kingdom has read, or an improvement the selected heroes have used.
func _draw_used_tick(center: Vector2, cell_size: float) -> void:
    used_ticks += 1
    var tick := center + Vector2(0.28, -0.28) * cell_size
    draw_circle(tick, cell_size * 0.16, Color("25313b"), true, -1, true)
    draw_circle(tick, cell_size * 0.13, Color("5fbf6e"), true, -1, true)
    var r := cell_size * 0.07
    draw_polyline(PackedVector2Array([tick + Vector2(-r, 0.0), tick + Vector2(-r * 0.2, r * 0.8), tick + Vector2(r, -r * 0.7)]),
        Color.WHITE, maxf(1.5, cell_size * 0.035), true)

func _improvement_spent(tile: Vector2i) -> bool:
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty() or army.heroes.is_empty():
        return false
    for hero: Dictionary in army.heroes:
        if not hero.get("visited_improvements", {}).has(tile):
            return false
    return true

## Raven Crown art for a recruitment site the player has observed. The site's identity (its name) is fixed map data
## that was seen when the landmark entered memory, so remembered markers disclose nothing new.
func _recruitment_site_art(tile: Vector2i) -> Texture2D:
    var site: Dictionary = state.locations.get(tile, {})
    if not site.has("production"):
        return null
    return ArtAssets.site(RECRUITMENT_SITE_KEYS.get(String(site.get("name", "")), ""))

func _draw_movement_boundary(origin: Vector2, cell_size: float) -> void:
    var army: Dictionary = state.selected_army(state.player)
    for tile: Vector2i in reachable:
        for direction: Vector2i in CARDINAL_DIRECTIONS:
            var neighbor := tile + direction
            if reachable.has(neighbor) or neighbor == army.tile:
                continue
            var edge := _tile_center(tile, origin, cell_size) + Vector2(direction) * cell_size / 2.0
            var span := Vector2(direction.y, direction.x) * cell_size / 2.0
            draw_line(edge - span, edge + span, Color("151e2699"), 3.0, true)
            draw_line(edge - span, edge + span, Color("f2dc9ad0"), 1.5, true)

func _draw_army_marker(center: Vector2, size_px: float) -> void:
    draw_texture_rect_region(MARKER_ATLAS, Rect2(center - Vector2.ONE * size_px / 2.0, Vector2.ONE * size_px), ARMY_MARKER)

## Where the obelisks say the relic lies. The frame and the picture are as bright in undiscovered darkness as on seen land.
func _draw_burial_site(center: Vector2, cell_size: float) -> void:
    var frame := Rect2(center, Vector2.ZERO).grow(cell_size * 0.44)
    draw_rect(frame, Color("25313bb0"))
    _draw_site("buried_relic", center, cell_size * 0.82, false)
    draw_rect(frame, Color("25313b"), false, maxf(4.0, cell_size * 0.10))
    draw_rect(frame, BURIAL_GOLD, false, maxf(2.0, cell_size * 0.05))
    if _ring > 0.0:
        draw_circle(center, cell_size * (0.65 + 1.6 * _ring), Color(BURIAL_GOLD, 1.0 - _ring * 0.6), false, maxf(3.0, cell_size * 0.06), true)

## The picture of a map site such as "treasure_chest"; gray while dimmed.
func _draw_site(key: String, center: Vector2, size_px: float, dimmed: bool) -> void:
    draw_texture_rect(ArtAssets.site(key), Rect2(center - Vector2.ONE * size_px / 2.0, Vector2.ONE * size_px), false,
        Color("828a92") if dimmed else Color.WHITE)

func _draw_route(origin: Vector2, cell_size: float) -> void:
    # TAD 31.2. Shapes differ by turn so the preview never relies on color alone:
    # filled dots = reached this turn, hollow diamonds = later turns, labelled turn boundaries.
    # A route that ends in combat uses the same red as the direct-attack preview, so both read as one thing (V-5).
    var combat_route: bool = not preview.get("encounters", []).is_empty()
    var today_color := Color("ff8a80") if combat_route else Color("ffe08a")
    var later_color := Color("ffb8b0") if combat_route else Color("9cc7ff")
    var ink := Color("25313b")
    var start: Vector2i = state.selected_army(state.player).tile
    var start_day: int = preview.get("day", 0)
    var previous := _tile_center(start, origin, cell_size)
    for step: Dictionary in preview.steps:
        var next := _tile_center(step.tile, origin, cell_size)
        # A dark casing under a brighter core keeps the route readable over the painted meadow (01-map.png).
        var core := maxf(2.5, cell_size * 0.06)
        if step.day == start_day:
            draw_line(previous, next, Color(ink, 0.75), core + 2.5, true)
            draw_line(previous, next, today_color, core, true)
        else:
            draw_dashed_line(previous, next, Color(ink, 0.75), core + 2.5, cell_size * 0.12, true)
            draw_dashed_line(previous, next, later_color, core, cell_size * 0.12, true)
        previous = next
    var last: int = preview.steps.size() - 1
    for index in preview.steps.size():
        var step: Dictionary = preview.steps[index]
        if index == last:
            break
        var center := _tile_center(step.tile, origin, cell_size)
        if step.day == start_day:
            draw_circle(center, cell_size * 0.15, ink, true, -1, true)
            draw_circle(center, cell_size * 0.12, today_color.darkened(0.25), true, -1, true)
            draw_circle(center - Vector2.ONE * cell_size * 0.02, cell_size * 0.08, today_color, true, -1, true)
        else:
            var r := cell_size * 0.15
            var diamond := PackedVector2Array([center + Vector2(0, -r), center + Vector2(r, 0),
                center + Vector2(0, r), center + Vector2(-r, 0), center + Vector2(0, -r)])
            draw_colored_polygon(diamond, ink)
            draw_polyline(diamond, later_color, 2.0, true)
    var font := ThemeDB.fallback_font
    var font_size := int(maxf(9.0, cell_size * 0.28))
    var day_labels: Array = []  # drawn after the end marker so the swords never cover them (V-5)
    for stop: Dictionary in preview.stops:
        if stop.tile == start or stop.day == preview.steps[last].day and stop.tile == preview.destination:
            continue
        # A day ends here: mark the tile where the army will rest and label the next day.
        var rest := _tile_center(stop.tile, origin, cell_size)
        draw_arc(rest, cell_size * 0.26, 0, TAU, 24, later_color, 2.0, true)
        var label := "Day +%d" % (stop.day - start_day + 1)
        var lift := 0.7 if stop.tile == preview.steps[last].tile else 0.32  # clear of the marker on the end tile
        day_labels.append([rest + Vector2(-cell_size * 0.45, -cell_size * lift), label])
    var end: Dictionary = preview.steps[last]
    var finish: bool = preview.encounters.is_empty()
    var later: bool = end.day != start_day
    var badge_color := later_color if later else today_color
    var marker := _tile_center(end.tile, origin, cell_size)
    draw_circle(marker, cell_size * 0.36, ink, true, -1, true)
    draw_arc(marker, cell_size * 0.34, 0, TAU, 28, badge_color, 2.5, true)
    if not finish:
        _draw_combat_marker(marker, cell_size)  # the route ends where a guardian zone triggers combat
    elif preview.get("flies", false):
        _draw_wings_icon(marker, cell_size * 0.26, badge_color)
    else:
        _draw_boots_icon(marker, cell_size * 0.26, badge_color)
    if later and finish:
        _draw_label(font, marker + Vector2(-cell_size * 0.5, cell_size * 0.62), "Day +%d" % (end.day - start_day),
            cell_size, font_size)
    for entry: Array in day_labels:
        _draw_label(font, entry[0], entry[1], cell_size * 0.9, font_size)

func _forecast_at(tile: Vector2i) -> String:
    for forecast: Dictionary in forecasts:
        if forecast.tile == tile:
            return forecast.category
    return ""

## Crossed swords and a few words next to each target, and its tile outlined in the same color (#562).
func _draw_forecasts(origin: Vector2, cell_size: float) -> void:
    var taken := _forecast_obstacles(origin, cell_size)
    var shown := _forecasts_in_view(origin, cell_size)
    for forecast: Dictionary in shown:
        var color := BattleForecast.color(forecast.get("category", BattleForecast.UNKNOWN))
        var cell := Rect2(origin + Vector2(forecast.tile) * cell_size, Vector2.ONE * cell_size)
        var line := maxf(3.0, cell_size * 0.07)
        draw_rect(cell.grow(line * 0.5), Color("14100a"), false, line + 3.0)
        draw_rect(cell.grow(line * 0.5), color, false, line)
    for forecast: Dictionary in shown:
        var category: String = forecast.get("category", BattleForecast.UNKNOWN)
        var cell := Rect2(origin + Vector2(forecast.tile) * cell_size, Vector2.ONE * cell_size)
        var rect := _forecast_badge_rect(cell, category, taken)
        taken.append(rect)
        _draw_forecast_badge(rect, category)

## What a badge must leave readable: the hint over the map, and the marker where the route ends or the battle starts.
func _forecast_obstacles(origin: Vector2, cell_size: float) -> Array[Rect2]:
    var kept: Array[Rect2] = []
    if hint_area.has_area():
        kept.append(hint_area)
    var steps: Array = preview.get("steps", [])
    var marked: Array = [steps.back().tile] if not steps.is_empty() else []
    if combat_preview.has("battle_tile") and _forecast_at(combat_preview.battle_tile).is_empty():
        marked.append(combat_preview.battle_tile)
    for tile: Vector2i in marked:
        kept.append(Rect2(origin + Vector2(tile) * cell_size, Vector2.ONE * cell_size).grow(-cell_size * 0.12))
    return kept

## A target panned out of view takes its badge along instead of leaving it at the edge.
func _forecasts_in_view(origin: Vector2, cell_size: float) -> Array:
    return forecasts.filter(func(forecast: Dictionary) -> bool:
        return state.terrain.has(forecast.get("tile")) and Rect2(Vector2.ZERO, size).intersects(
            Rect2(origin + Vector2(forecast.tile) * cell_size, Vector2.ONE * cell_size)))

## Above the target, or below it when there is no room; never outside the map view and never over another badge.
func _forecast_badge_rect(cell: Rect2, category: String, taken: Array[Rect2]) -> Rect2:
    var words := BattleForecast.label(category)
    var width := RavenTheme.body_font(true).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FORECAST_FONT).x
    var extent := Vector2(width + FORECAST_HEIGHT + 18.0, FORECAST_HEIGHT)
    var gap := maxf(6.0, cell.size.x * 0.12)
    var above := Vector2(cell.get_center().x - extent.x / 2.0, cell.position.y - extent.y - gap)
    var places := [above, Vector2(above.x, cell.end.y + gap)]
    for step in range(1, 4):
        places.append(above - Vector2(0, step * (extent.y + 4.0)))
        places.append(places[1] + Vector2(0, step * (extent.y + 4.0)))
    var limit := (size - extent).max(Vector2.ZERO)
    var fallback := Rect2(above.clamp(Vector2.ZERO, limit), extent)
    for place: Vector2 in places:
        var rect := Rect2(Vector2(clampf(place.x, 0.0, limit.x), place.y), extent)
        if rect.position.y < 0.0 or rect.position.y > limit.y:
            continue
        if not taken.any(func(other: Rect2) -> bool: return other.intersects(rect)):
            return rect
    return fallback

func _draw_forecast_badge(rect: Rect2, category: String) -> void:
    var pill := StyleBoxFlat.new()
    pill.bg_color = BattleForecast.color(category)
    pill.border_color = Color("14100a")
    pill.set_border_width_all(3)
    pill.set_corner_radius_all(int(rect.size.y / 2.0))
    pill.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
    pill.shadow_size = 4
    draw_style_box(pill, rect)
    var disc := rect.position + Vector2.ONE * rect.size.y / 2.0
    draw_circle(disc, rect.size.y * 0.5, Color("14100a"), true, -1, true)
    draw_circle(disc, rect.size.y * 0.42, Color("f0dfb4"), true, -1, true)
    var swords := Vector2.ONE * rect.size.y * 0.92
    draw_texture_rect(CROSSED_SWORDS, Rect2(disc - swords / 2.0, swords), false)
    var font := RavenTheme.body_font(true)
    var baseline := rect.get_center().y + (font.get_ascent(FORECAST_FONT) - font.get_descent(FORECAST_FONT)) / 2.0
    draw_string(font, Vector2(rect.position.x + rect.size.y + 5.0, baseline), BattleForecast.label(category),
        HORIZONTAL_ALIGNMENT_LEFT, -1, FORECAST_FONT, BattleForecast.text_color(category))

func _draw_combat_marker(center: Vector2, cell_size: float) -> void:
    var extent := Vector2.ONE * cell_size * 0.95
    draw_circle(center, cell_size * 0.4, Color("25313bd0"), true, -1, true)
    draw_arc(center, cell_size * 0.4, 0, TAU, 28, Color("ff8a80"), 2.5, true)
    draw_texture_rect(CROSSED_SWORDS, Rect2(center - extent / 2.0, extent), false)

# Path to the battle tile: dots along the way, crossed swords where combat will occur (never colour alone).
func _draw_combat_route(origin: Vector2, cell_size: float) -> void:
    var red := Color("ff8a80")
    var ink := Color("25313b")
    var previous := _tile_center(combat_preview.start, origin, cell_size)
    var path: Array = combat_preview.path
    for tile: Vector2i in path:
        var next := _tile_center(tile, origin, cell_size)
        draw_line(previous, next, red, 2.5, true)
        previous = next
    for index in path.size():
        if path[index] == combat_preview.battle_tile:
            break
        var center := _tile_center(path[index], origin, cell_size)
        draw_circle(center, cell_size * 0.13, ink, true, -1, true)
        draw_circle(center, cell_size * 0.09, red, true, -1, true)
    # The badge already carries the swords beside its target; a disc on top would only hide the enemy.
    if _forecast_at(combat_preview.battle_tile).is_empty():
        _draw_combat_marker(_tile_center(combat_preview.battle_tile, origin, cell_size), cell_size)

func _draw_label(font: Font, at: Vector2, text: String, width: float, font_size: int) -> void:
    draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 4, Color("25313b"))
    draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color.WHITE)

func _draw_boots_icon(center: Vector2, extent: float, color: Color) -> void:
    var points := PackedVector2Array([Vector2(-0.45, -0.9), Vector2(0.15, -0.9), Vector2(0.15, 0.1),
        Vector2(0.95, 0.4), Vector2(0.95, 0.9), Vector2(-0.45, 0.9)])
    for index in points.size():
        points[index] = center + points[index] * extent
    draw_colored_polygon(points, color)
    var ink := Color("25313b")
    draw_line(center + Vector2(-0.45, -0.55) * extent, center + Vector2(0.15, -0.55) * extent, ink, 2.0)  # cuff
    draw_line(center + Vector2(-0.5, 0.6) * extent, center + Vector2(0.95, 0.6) * extent, ink, 2.0)  # sole

func _draw_wings_icon(center: Vector2, extent: float, color: Color) -> void:
    for side in [-1.0, 1.0]:
        var points := PackedVector2Array([Vector2(0.05 * side, 0.7), Vector2(0.35 * side, -0.1),
            Vector2(1.0 * side, -0.8), Vector2(0.85 * side, 0.1), Vector2(0.6 * side, 0.55)])
        for index in points.size():
            points[index] = center + points[index] * extent
        draw_colored_polygon(points, color)

func _draw_unreachable_marker(origin: Vector2, cell_size: float) -> void:
    var center := _tile_center(unreachable_tile, origin, cell_size)
    var red := Color("ff8a80")
    draw_circle(center, cell_size * 0.34, Color("25313b"), true, -1, true)
    draw_arc(center, cell_size * 0.33, 0, TAU, 28, red, 2.5, true)
    var r := cell_size * 0.16
    draw_line(center + Vector2(-r, -r), center + Vector2(r, r), red, 3.0, true)
    draw_line(center + Vector2(-r, r), center + Vector2(r, -r), red, 3.0, true)

func _tile_center(tile: Vector2i, origin: Vector2, cell_size: float) -> Vector2:
    return origin + (Vector2(tile) + Vector2(0.5, 0.5)) * cell_size

func _draw_settlement(settlement: Dictionary, origin: Vector2, cell_size: float, cells: Array) -> void:
    var visibility: int = state.tile_visibility(state.player, settlement.tile)
    # Every settlement owns a 3x3 walled footprint (TAD 14.7); hamlets share the castle art so
    # their impassable walls are never invisible.
    var is_castle := true
    var stage := _settlement_stage(settlement, visibility, cells)
    if stage == "castle":
        _draw_castle(settlement.tile, cells, origin, cell_size)
    else:
        _draw_stage_art(settlement, stage, cells, origin, cell_size, visibility)
    if visibility == Visibility.UNEXPLORED:
        return
    var center := _tile_center(settlement.tile, origin, cell_size)
    var half_square := Vector2.ONE * cell_size * 0.38
    var owner: int = state.scouted_settlement_owner(state.player, settlement)
    var owner_color := Color("81909c")
    if owner >= 0:
        owner_color = Color("edca73") if owner == 0 else state.faction_color(owner)
    var outline := owner_color.darkened(0.5) if visibility == Visibility.EXPLORED else owner_color
    var bounds := Rect2(center - half_square, half_square * 2.0)
    if not is_castle:
        draw_rect(bounds, Color("25313bc0"))
    if not is_castle:
        var tint := Color("828a92") if visibility == Visibility.EXPLORED else Color.WHITE
        draw_texture_rect(ArtAssets.texture("hamlet_marker"), bounds, false, tint)
    else:
        # Reveal gate facing only after the full footprint is known.
        var facing: Vector2i = state.settlement_gate_facing(settlement.tile) if cells.size() == 9 else Vector2i.ZERO
        # The painted gate shows the facing, so a complete castle carries no extra gate badge.
        if cells.size() != 9:
            var gate_badge := center + Vector2(facing) * 0.32 * cell_size
            draw_circle(gate_badge, maxf(3.0, cell_size * 0.15), Color("25313b"))
            draw_circle(gate_badge, maxf(2.0, cell_size * 0.10), outline)
        if cells.size() != 9:
            # A settlement seen only in part is a banner on its stone footprint, never partial wall art.
            var pole_base := center + Vector2(0.0, 0.28) * cell_size
            var pole_top := center + Vector2(0.0, -0.30) * cell_size
            draw_line(pole_base, pole_top, Color("2b2118"), maxf(2.0, cell_size * 0.05), true)
            draw_colored_polygon(PackedVector2Array([pole_top, pole_top + Vector2(0.30, 0.10) * cell_size,
                pole_top + Vector2(0.0, 0.22) * cell_size]), outline)
    if cells.size() == 9 and owner >= 1:
        _draw_ownership_banner(cells, origin, cell_size, outline)
    else:
        draw_rect(bounds, Color(outline, 0.45) if is_castle else outline, false, 1.5 if is_castle else 2.0)
    if visibility == Visibility.VISIBLE:
        var kinds := _notice_kinds(state.settlement_notices(settlement))
        for index in kinds.size():
            _draw_settlement_glyph(center + Vector2(-0.35 + 0.30 * index, -0.35) * cell_size, cell_size, kinds[index])

## The name of every city whose gate has been explored, below its walls (#928). It is no tap target: the board handles taps.
func _draw_city_names(origin: Vector2, cell_size: float, cells_by_gate: Dictionary) -> void:
    var font := RavenTheme.body_font(true)
    var font_size := _city_name_size(cell_size)
    for label: Dictionary in city_names(origin, cell_size, cells_by_gate):
        var at := Vector2(label.rect.position.x, label.rect.position.y + font.get_ascent(font_size))
        draw_string_outline(font, at, label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(4, font_size / 3), Color("14100a", 0.75 if label.dimmed else 0.95))
        draw_string(font, at, label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("b3aa98") if label.dimmed else Color("fff3d6"))

static func _city_name_size(cell_size: float) -> int:
    return clampi(roundi(cell_size * CITY_NAME_SHARE), CITY_NAME_SMALLEST, CITY_NAME_LARGEST)

## [{"text", "rect", "dimmed"}] for the names in view; none when zoomed out so far that they would run together.
func city_names(origin: Vector2, cell_size: float, cells_by_gate: Dictionary) -> Array[Dictionary]:
    var labels: Array[Dictionary] = []
    if cell_size < CITY_NAME_CELL:
        return labels
    var font := RavenTheme.body_font(true)
    var font_size := _city_name_size(cell_size)
    var view := Rect2(Vector2.ZERO, size)
    var map := Rect2(origin, Vector2(state.map_size) * cell_size)
    for settlement: Dictionary in state.settlements():
        var visibility: int = state.tile_visibility(state.player, settlement.tile)
        if visibility == Visibility.UNEXPLORED:
            continue
        var low: Vector2i = settlement.tile
        var high: Vector2i = settlement.tile
        for tile: Vector2i in cells_by_gate.get(settlement.tile, []):
            low = low.min(tile)
            high = high.max(tile)
        var walls := Rect2(origin + Vector2(low) * cell_size, Vector2(high - low + Vector2i.ONE) * cell_size)
        if not view.intersects(walls.grow(cell_size * 2.0)):
            continue
        var text: String = state.settlement_name(settlement)
        var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
        var at := Vector2(walls.get_center().x - extent.x / 2.0, walls.end.y - cell_size * 0.04)
        at.x = clampf(at.x, map.position.x + 4.0, maxf(map.position.x + 4.0, map.end.x - extent.x - 4.0))
        at.y = minf(at.y, map.end.y - extent.y)
        labels.append({"text": text, "rect": Rect2(at, extent), "dimmed": visibility == Visibility.EXPLORED})
    return labels

## Faction colours are pale so they read as text on dark panels; painted cloth needs the saturated hue of the same colour.
static func banner_color(color: Color) -> Color:
    return Color.from_hsv(color.h, maxf(color.s, 0.86), clampf(color.v, 0.60, 0.95))

## TAD 3: every kingdom shares the Human settlement art, so ownership is a live banner in the owner's colour flown
## above the keep. It follows the scouted owner, so a capture (or what fog still remembers) updates it.
func _draw_ownership_banner(cells: Array, origin: Vector2, cell_size: float, color: Color) -> void:
    var low: Vector2i = cells[0]
    for tile: Vector2i in cells:
        low = low.min(tile)
    var base := origin + (Vector2(low) + Vector2(1.5, 0.62)) * cell_size
    var top := base - Vector2(0.0, cell_size * 0.78)
    var width := maxf(1.5, cell_size * 0.05)
    draw_line(base, top, Color("2b2118"), width + 1.0, true)
    draw_line(base, top, Color("6b4a2a"), width, true)
    var flag := PackedVector2Array([top + Vector2(width * 0.5, 0.0), top + Vector2(cell_size * 0.62, cell_size * 0.04),
        top + Vector2(cell_size * 0.48, cell_size * 0.17), top + Vector2(cell_size * 0.62, cell_size * 0.30),
        top + Vector2(width * 0.5, cell_size * 0.34)])
    var cloth := banner_color(color)
    draw_colored_polygon(flag, cloth)
    draw_polyline(flag + PackedVector2Array([flag[0]]), cloth.darkened(0.55), maxf(1.0, cell_size * 0.025), true)
    draw_circle(top, maxf(1.5, cell_size * 0.045), Color("e8c25a"), true, -1, true)

## Village, town or castle (#467). Capitals are castles. A hamlet is a village until it has a building;
## its buildings only change the art for its owner or while it is in view, so fog never leaks development.
func _settlement_stage(settlement: Dictionary, visibility: int, cells: Array) -> String:
    if cells.size() != 9:
        return "castle"  # partly seen: the plain-ground plan in _draw_castle applies
    for faction: Dictionary in state.factions.values():
        if faction.capital.tile == settlement.tile:
            return "castle"
    var may_see_buildings: bool = settlement.get("owner", -1) == state.player or visibility == Visibility.VISIBLE
    if may_see_buildings and not settlement.get("buildings", []).is_empty():
        return "town"
    return "village"

func _draw_stage_art(settlement: Dictionary, stage: String, cells: Array, origin: Vector2, cell_size: float, visibility: int) -> void:
    var low: Vector2i = cells[0]
    for tile: Vector2i in cells:
        low = low.min(tile)
    var side := cell_size * 3.0
    var center := origin + (Vector2(low) + Vector2(1.5, 1.5)) * cell_size
    # Always upright: the viewing perspective stays the same for every settlement. Villages and towns carry four
    # authored gate facings like castles, so the painted gate itself shows the facing.
    var tint := Color("828a92") if visibility == Visibility.EXPLORED else Color.WHITE
    var direction: String = CASTLE_FACINGS.get(state.settlement_gate_facing(settlement.tile), "south")
    draw_texture_rect(ArtAssets.settlement_sprite("town_3x3" if stage == "town" else "hamlet_3x3", direction),
        Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), false, tint)

# Paint each footprint cell only at its own known visibility; an image must not
# disclose a castle wall or its terrain through unexplored fog. The gate is the
# stable settlement key and the engine remains authoritative for interaction.
func _known_castle_cells() -> Dictionary:
    var groups := {}
    for tile: Vector2i in state.footprint_cells:
        if state.tile_visibility(state.player, tile) == Visibility.UNEXPLORED:
            continue
        var gate: Vector2i = state.footprint_cells[tile]
        if not groups.has(gate):
            groups[gate] = []
        groups[gate].append(tile)
    return groups

func _draw_castle(gate: Vector2i, cells: Array, origin: Vector2, cell_size: float) -> void:
    for part: Dictionary in _castle_art_plan(gate, cells):
        var target := Rect2(origin + Vector2(part.tile) * cell_size, Vector2.ONE * cell_size)
        if not part.source.has_area():
            draw_rect(target, Color("8c8472") * part.tint)
            draw_rect(target.grow(-cell_size * 0.08), Color("a39b86") * part.tint, false, maxf(1.0, cell_size * 0.02))
            continue
        var sprite: Texture2D = _castle_sprite_for_facing(part.facing)
        draw_texture_rect_region(sprite, target, part.source, part.tint)

func _castle_art_plan(gate: Vector2i, known_cells: Array) -> Array:
    var cells := known_cells.duplicate()
    if cells.is_empty():
        cells.append(gate)
    var first: Vector2i = cells[0]
    for tile: Vector2i in cells:
        first = first.min(tile)
    # Every castle has nine footprint cells. The display choice depends only on the number of
    # observed cells, never on the geometry of hidden cells.
    var all_known := cells.size() == CASTLE_FOOTPRINT * CASTLE_FOOTPRINT
    # Keep partial art orientation-neutral to avoid exposing unseen footprint cells.
    var facing: Vector2i = state.settlement_gate_facing(gate) if all_known else Vector2i.ZERO
    var cell_px: Vector2 = _castle_sprite_for_facing(facing).get_size() / float(CASTLE_FOOTPRINT)
    var parts := []
    for tile: Vector2i in cells:
        var visibility: int = state.tile_visibility(state.player, tile)
        if visibility == Visibility.UNEXPLORED:
            continue
        var tint := Color("828a92") if visibility == Visibility.EXPLORED else Color.WHITE
        var source := Rect2(Vector2(tile - first) * cell_px, cell_px)
        if not all_known:
            # When any cell is unknown, paint no wall art at all: an empty source means plain paved ground
            # in each known cell, so hidden bounds and the gate position cannot be inferred and no
            # repeated wall fragments appear (owner playtest, #466).
            source = Rect2()
        parts.append({"tile": tile, "source": source, "tint": tint, "facing": facing})
    return parts

func _castle_sprite_for_facing(facing: Vector2i) -> Texture2D:
    var direction: String = CASTLE_FACINGS.get(facing, "south")
    return ArtAssets.texture("castle_human_" + direction)

## Marker taxonomy (TAD 31.7): green tick = completed construction, gold pennant = troops ready,
## red slashed shield = undefended. Colour is never the only signal; each has its own shape.
static func _notice_kinds(notices: PackedStringArray) -> Array[String]:
    var kinds: Array[String] = []
    for text in notices:
        var kind := "undefended" if text == "Undefended" else "completed" if text.ends_with("completed") else "troops"
        if kind not in kinds:
            kinds.append(kind)
    return kinds

func _draw_settlement_glyph(center: Vector2, cell_size: float, kind: String) -> void:
    var radius := maxf(3.0, cell_size * 0.17)
    draw_circle(center, radius + 1.0, Color("25313b"))
    match kind:
        "completed":
            draw_circle(center, radius, Color("2f8f4e"))
            draw_polyline(PackedVector2Array([center + Vector2(-0.5, 0.0) * radius, center + Vector2(-0.1, 0.45) * radius,
                center + Vector2(0.55, -0.45) * radius]), Color.WHITE, maxf(1.5, radius * 0.28), true)
        "undefended":
            draw_circle(center, radius, Color("b23a3a"))
            draw_line(center + Vector2(-0.55, 0.55) * radius, center + Vector2(0.55, -0.55) * radius, Color.WHITE,
                maxf(1.5, radius * 0.28), true)
        _:
            draw_circle(center, radius, Color("d9a93c"))
            draw_line(center + Vector2(-0.25, 0.6) * radius, center + Vector2(-0.25, -0.6) * radius, Color("2b2118"), maxf(1.2, radius * 0.2), true)
            draw_colored_polygon(PackedVector2Array([center + Vector2(-0.25, -0.6) * radius, center + Vector2(0.6, -0.25) * radius,
                center + Vector2(-0.25, 0.1) * radius]), Color("2b2118"))

## A decision waits for this hero: the purple arrow of the level-up badge on the hero card.
func _draw_notice(center: Vector2, cell_size: float) -> void:
    var radius := maxf(2.0, cell_size * 0.18)
    draw_circle(center, radius + 1.0, Color("25313b"))
    draw_circle(center, radius, Color("7a4fb0"))
    draw_line(center + Vector2(0, 0.6) * radius, center + Vector2(0, -0.1) * radius, Color.WHITE, maxf(1.5, radius * 0.34), true)
    draw_colored_polygon(PackedVector2Array([center + Vector2(0, -0.65) * radius, center + Vector2(0.55, 0.0) * radius,
        center + Vector2(-0.55, 0.0) * radius]), Color.WHITE)

func _draw_faction(faction: Dictionary, color: Color, origin: Vector2, cell_size: float) -> void:
    var active: Dictionary = state.selected_army(state.player)
    var squares := {}
    for army: Dictionary in faction.armies.values():
        if state.tile_visibility(state.player, army.tile) != Visibility.VISIBLE:
            continue
        if not squares.has(army.tile):
            squares[army.tile] = []
        squares[army.tile].insert(0 if army == active else squares[army.tile].size(), army)
    for tile: Vector2i in squares:
        # Armies on one square ride side by side, the selected one in front, with their number beside them.
        var group: Array = squares[tile]
        for index in range(group.size() - 1, -1, -1):
            _draw_army(faction, group[index], _ride_shift(index, group.size()), active, color, origin, cell_size)
        # After every rider, so that the ring of the selected hero covers no pip of another army.
        if faction == state.factions[state.player] and _pips_fit(group.size(), cell_size):
            for index in group.size():
                _draw_hero_pips(faction, group[index], _ride_shift(index, group.size()), origin, cell_size)
        if group.size() > 1 and cell_size >= 14.0:
            _draw_army_count(_tile_center(tile, origin, cell_size) + Vector2(0.36, _army_count_y(cell_size)) * cell_size, group.size(), cell_size)

## Armies on one square ride this far beside its middle, in squares; the selected one is the first.
static func _ride_shift(index: int, armies: int) -> float:
    return (index - (armies - 1) / 2.0) * 0.3

## Zoomed out further than this, the pips of two armies on one square would run together, so only their number shows.
const PIPS_SHARED_CELL := 32.0

## Hero pips have room on a square with one army, or with two when zoomed in; three rows would leave the square.
static func _pips_fit(armies: int, cell_size: float) -> bool:
    return armies < 3 and cell_size >= (PIPS_SHARED_CELL if armies == 2 else 14.0)

## Above the hero pips while they show; without them lower down, clear of the level-up notice.
static func _army_count_y(cell_size: float) -> float:
    return 0.12 if cell_size >= PIPS_SHARED_CELL else 0.3

func _draw_army_count(center: Vector2, count: int, cell_size: float) -> void:
    var radius := maxf(7.0, cell_size * 0.17)
    var font_size := int(radius * 1.5)
    draw_circle(center, radius + 1.5, Color("f4cf62"), true, -1, true)
    draw_circle(center, radius, Color("25313b"), true, -1, true)
    draw_string(ThemeDB.fallback_font, center + Vector2(-radius, font_size * 0.36), str(count),
        HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size, Color.WHITE)

func _draw_army(faction: Dictionary, army: Dictionary, shift: float, active: Dictionary, color: Color,
        origin: Vector2, cell_size: float) -> void:
    var marker := _tile_center(army.tile, origin, cell_size)
    var badge := _army_badge_center(faction, army, origin, cell_size) + Vector2(shift * cell_size, 0)
    var radius := cell_size * 0.37
    var is_gate_visitor: bool = state.footprint_cells.get(army.tile, Vector2i(-1, -1)) == army.tile
    if army.tile == faction.capital.tile and not is_gate_visitor:
        radius = cell_size * 0.26
    if selected and army == active:
        _draw_selection_ring(badge, _rider_span(radius, cell_size), cell_size)
    var hero_art := _hero_marker_art(faction, army)
    if hero_art:
        _draw_mounted_hero(hero_art, badge, radius, color, cell_size)
    else:
        draw_circle(badge, radius, Color("25313b"), true, -1, true)
        _draw_army_marker(badge, radius * 2.0)
        draw_arc(badge, radius, 0, TAU, 24, color, 1.5, true)
    if faction == state.factions[state.player] and army.heroes.any(func(hero: Dictionary) -> bool:
            return not hero.get("level_options", []).is_empty()):
        _draw_notice(marker + Vector2(0.35, -0.35) * cell_size, cell_size)

## A merged army is one rider with a pip per hero; armies that only share a square are separate riders.
func _draw_hero_pips(faction: Dictionary, army: Dictionary, shift: float, origin: Vector2, cell_size: float) -> void:
    if army.heroes.size() < 2:
        return
    var badge := _army_badge_center(faction, army, origin, cell_size) + Vector2(shift * cell_size, 0)
    var pip := _hero_pip_radius(cell_size)
    for spot: Vector2 in _hero_pips(army.heroes.size(), shift, cell_size):
        draw_circle(badge + spot, pip + 1.5, Color("25313b"), true, -1, true)
        draw_circle(badge + spot, pip, Color("f4cf62"), true, -1, true)

static func _rider_span(radius: float, cell_size: float) -> float:
    return maxf(radius * 2.5, cell_size * 0.7)

## The selected hero stands in a bold gold ring on the ground, outside the ring in the kingdom's color (#833).
func _draw_selection_ring(center: Vector2, span: float, cell_size: float) -> void:
    var width := maxf(3.0, cell_size * 0.075)
    draw_set_transform(center + Vector2(0, span * 0.36), 0.0, Vector2(1.0, 0.42))
    draw_circle(Vector2.ZERO, span * 0.56, Color(SELECTION, 0.35))
    draw_arc(Vector2.ZERO, span * 0.56, 0.0, TAU, 40, SELECTION_INK, width * 2.0, true)
    draw_arc(Vector2.ZERO, span * 0.56, 0.0, TAU, 40, SELECTION, width * 1.3, true)
    draw_set_transform(Vector2.ZERO)

## The arrow at the selected hero: its tip, and whether it points down from above the banner or up from below. It reaches
## into the next square, so it goes below when the view ends above or that square shows something, and is left out ({})
## when both do, or when no hero is selected. On the whole map of a large campaign it spans several squares and takes the
## side without markers, or above when neither is free. Drawn over every army, and under the battle forecasts.
func selection_pointer() -> Dictionary:
    var army: Dictionary = state.selected_army(state.player) if state != null and selected else {}
    if army.is_empty():
        return {}
    var cell_size := _cell_size()
    var far := is_far()
    var origin := _origin(cell_size)
    var center := _tile_center(army.tile, origin, cell_size)
    if not far:
        var faction: Dictionary = state.factions[state.player]
        var sharing: int = faction.armies.values().filter(func(other: Dictionary) -> bool: return other.tile == army.tile).size()
        center = _army_badge_center(faction, army, origin, cell_size) + Vector2(_ride_shift(0, sharing) * cell_size, 0)
    var length := 24.0 if far else clampf(cell_size * 0.4, 16.0, 44.0)
    var above := FAR_MARKER + 13.0 if far else cell_size * 0.74
    var below := FAR_MARKER + 13.0 if far else cell_size * 0.62
    var down := center.y - above - length >= 0.0
    if far:
        var reach := Rect2(center.x - length * 0.6, center.y - above - length, length * 1.2, length)
        down = down and (not _covers_far_marker(reach, army, origin, cell_size)
            or _covers_far_marker(Rect2(Vector2(reach.position.x, center.y + below), reach.size), army, origin, cell_size))
    else:
        down = down and not _shows_something(army.tile + Vector2i.UP)
        if not down and _shows_something(army.tile + Vector2i.DOWN):
            return {}
    return {"tip": center - Vector2(0, above) if down else center + Vector2(0, below), "down": down, "length": length}

## Whether this part of the whole map holds a city, another army in sight, or the planned route.
func _covers_far_marker(area: Rect2, selected_army: Dictionary, origin: Vector2, cell_size: float) -> bool:
    var tiles: Array = preview.get("steps", []).map(func(step: Dictionary) -> Vector2i: return step.tile) + combat_preview.get("path", [])
    for settlement: Dictionary in state.settlements():
        if state.tile_visibility(state.player, settlement.tile) != Visibility.UNEXPLORED:
            tiles.append(settlement.tile)
    for faction: Dictionary in state.factions.values():
        for army: Dictionary in faction.armies.values():
            if army != selected_army and army.tile != selected_army.tile and state.tile_visibility(state.player, army.tile) == Visibility.VISIBLE:
                tiles.append(army.tile)
    var near := area.grow(FAR_MARKER * 0.8)
    return tiles.any(func(tile: Vector2i) -> bool: return near.has_point(_tile_center(tile, origin, cell_size)))

## Whether a square shows an army, a site, a gate, loot, another mark, or a part of the planned route or battle.
func _shows_something(tile: Vector2i) -> bool:
    if tile in [unreachable_tile, state.revealed_burial_tile(state.player), state.known_forge_tile(state.player)] or tile in combat_preview.get("path", []) or not _forecast_at(tile).is_empty() \
            or preview.get("steps", []).any(func(step: Dictionary) -> bool: return step.tile == tile):
        return true
    if state.tile_visibility(state.player, tile) != Visibility.VISIBLE:
        return false
    return state.locations.has(tile) or state.artifact_bags.has(tile) or not state.settlement_at(tile).is_empty() \
        or state.fallen_heroes.values().any(func(fallen: Dictionary) -> bool: return fallen.tile == tile) \
        or state.known_towers(state.player).has(tile) \
        or state.factions.keys().any(func(faction: int) -> bool: return state.army_id_at(faction, tile) != 0)

func _draw_selection_pointer() -> void:
    var pointer := selection_pointer()
    if pointer.is_empty():
        return
    var back := Vector2(0, -pointer.length if pointer.down else pointer.length)
    var side := Vector2(pointer.length * 0.6, 0)
    var arrow := PackedVector2Array([pointer.tip, pointer.tip + back - side, pointer.tip + back + side])
    draw_polyline(arrow + PackedVector2Array([arrow[0], arrow[1]]), SELECTION_INK, maxf(4.0, pointer.length * 0.22), true)
    draw_colored_polygon(arrow, SELECTION)

func _hero_pip_radius(cell_size: float) -> float:
    return maxf(2.0, cell_size * 0.055)

## Offsets from the army's badge. Rows spread further apart than their riders, so two rows never read as one.
func _hero_pips(heroes: int, shift: float, cell_size: float) -> Array:
    return range(heroes).map(func(index: int) -> Vector2:
        return Vector2((index - (heroes - 1) / 2.0) * _hero_pip_radius(cell_size) * 2.5 + shift * 0.8 * cell_size, cell_size * 0.42))

## Where the lance stands, as a share of the mounted art's width; every rider's head is further right.
const MOUNTED_POLE := 0.27

## An unframed mounted hero: contact shadow, the painted rider, and a swallow-tailed banner on a lance in the faction
## colour. Sized from the tile so it works at every zoom (presentation only).
func _draw_mounted_hero(art: Texture2D, center: Vector2, radius: float, color: Color, cell_size: float) -> void:
    var span := _rider_span(radius, cell_size)
    var cloth := banner_color(color)
    # Owner-coloured ground ring under the rider: the shared art has a painted blue cloak, so ownership must read from
    # live colour around the figure as well as from the pennant.
    draw_set_transform(center + Vector2(0, span * 0.36), 0.0, Vector2(1.0, 0.32))
    draw_circle(Vector2.ZERO, span * 0.40, Color(cloth, 0.45))
    draw_circle(Vector2.ZERO, span * 0.34, Color(0.04, 0.06, 0.02, 0.42))
    draw_arc(Vector2.ZERO, span * 0.40, 0.0, TAU, 32, Color(0.07, 0.05, 0.03, 0.85), maxf(5.0, span * 0.13), true)
    draw_arc(Vector2.ZERO, span * 0.40, 0.0, TAU, 32, cloth, maxf(3.0, span * 0.085), true)
    draw_set_transform(Vector2.ZERO)
    var rect := Rect2(center - Vector2(span, span) * 0.5 + Vector2(0, -span * 0.04), Vector2(span, span))
    if cell_size >= 14.0:
        _draw_lance_banner(rect.position, span, cloth)
    draw_texture_rect(art, rect, false)

## Behind the rider's back and drawn before the rider: the face tells the hero's portrait variants apart (#765).
func _draw_lance_banner(corner: Vector2, span: float, cloth: Color) -> void:
    var pole_base := corner + Vector2(span * MOUNTED_POLE, span * 0.46)
    var pole_top := corner + Vector2(span * MOUNTED_POLE, -span * 0.16)
    draw_line(pole_base, pole_top, Color("4a3220"), maxf(1.2, span * 0.03), true)
    var flag := PackedVector2Array([pole_top + Vector2(0, span * 0.01), pole_top + Vector2(span * 0.50, span * 0.04),
        pole_top + Vector2(span * 0.38, span * 0.14), pole_top + Vector2(span * 0.50, span * 0.25),
        pole_top + Vector2(0, span * 0.26)])
    draw_colored_polygon(flag, cloth)
    draw_polyline(flag + PackedVector2Array([flag[0]]), cloth.darkened(0.75), maxf(1.5, span * 0.025), true)
    draw_circle(pole_top, maxf(1.2, span * 0.03), Color("e8c25a"))

func _army_badge_center(faction: Dictionary, army: Dictionary, origin: Vector2, cell_size: float) -> Vector2:
    var center := _tile_center(army.tile, origin, cell_size)
    var is_gate_visitor: bool = state.footprint_cells.get(army.tile, Vector2i(-1, -1)) == army.tile
    if army.tile == faction.capital.tile and not is_gate_visitor:
        center += Vector2(-0.18, 0.18) * cell_size
    return center

## Every visible hero rides the shared mounted art (TAD 3); the lance banner carries the owner's colour. A rival
## army always shows the generic rider, so its marker never discloses the enemy's hero classes.
func _hero_marker_art(faction: Dictionary, army: Dictionary) -> Texture2D:
    if army.heroes.is_empty():
        return null
    if faction != state.factions[state.player]:
        return ArtAssets.hero_sprite(faction.civilization)
    match faction.civilization:
        "Human": return ArtAssets.hero_sprite(faction.civilization, String(army.heroes[0].get("class", "Warlord")), army.heroes[0])
    return null
