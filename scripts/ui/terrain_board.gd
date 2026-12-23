extends Control

const TerrainDecals = preload("res://scripts/ui/terrain_decals.gd")

signal tile_pressed(tile: Vector2i)
signal camera_adjusted

const Movement = preload("res://scripts/core/movement.gd")
const MovementRing = preload("res://scripts/ui/movement_ring.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Visibility = GameState.Visibility
const Landmark = GameState.Landmark
const Terrain = Movement.Terrain
const TERRAIN_ATLAS = preload("res://assets/terrain/illustrated-v3.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const ATLAS_CELL := 128
const SOFT_TERRAIN := [Terrain.GRASSLAND, Terrain.FOREST, Terrain.HILLS, Terrain.SWAMP, Terrain.SNOW]
const TERRAIN_BLEND_WIDTH := 0.26
const MIN_BLEND_CELL := 8.0
const MIN_PEBBLE_CELL := 40.0  # smaller squares would draw road pebbles below one screen pixel
const CARDINAL_DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const BRIDGE_AXES := [Vector2i.RIGHT, Vector2i.DOWN]
enum Marker { ARMY, CAPITAL, CHEST, OBELISK }
const SITE_ART := {
    "defense_bonus": preload("res://assets/map-markers/site-fountain.png"),
    "scouting": preload("res://assets/map-markers/site-lodge.png"),
    "experience": preload("res://assets/map-markers/site-library.png"),
    "leadership": preload("res://assets/map-markers/site-academy.png"),
}
enum RewardMarker { ARTIFACT, IMPROVEMENT, ENCOUNTER, GUARD }
const IMPROVEMENT_SITE_KEYS := {"defense_bonus": "fountain", "scouting": "lodge", "experience": "library", "leadership": "academy"}
const RECRUITMENT_SITE_KEYS := {"Eagle Nest": "eagle_nest", "Eagle Roost": "eagle_nest", "Dragon Lair": "dragon_lair",
    "Mercenary Camp": "mercenary_camp", "Forest Encampment": "forest_encampment", "Wyvern Roost": "wyvern_roost"}

const REWARD_ATLAS = preload("res://assets/map-markers/landmark-rewards.png")
const BattleForecast = preload("res://scripts/ui/battle_forecast.gd")
const REWARD_CELLS := [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]
const ARTIFACT_ATLAS = preload("res://assets/map-markers/artifact-rewards.png")
const ARTIFACT_ATLAS_REGIONS := [Rect2(0, 0, 128, 128), Rect2(128, 0, 128, 128)]
const CHEST_REWARD = preload("res://assets/map-markers/treasure-chest.png")
const OBELISK_REWARD = preload("res://assets/map-markers/obelisk-reward.png")
const CROSSED_SWORDS = preload("res://assets/map-markers/crossed-swords.png")
const MARKER_ATLAS = preload("res://assets/map-markers/extra-small.webp")
# 3x3 castle art, one illustration per gate orientation, resolved through the art manifest (assets/art-manifest.json).
const CASTLE_FACINGS := {
    Vector2i.UP: "north", Vector2i.RIGHT: "east", Vector2i.DOWN: "south", Vector2i.LEFT: "west",
}
const CASTLE_FOOTPRINT := 3
const MARKER_REGIONS := [
    Rect2(0, 0, 64, 64), Rect2(64, 0, 64, 64),
    Rect2(0, 64, 64, 64), Rect2(64, 64, 64, 64),
]
# Sand tones sampled from the gate aprons of the settlement art, so a road continues the ground in front of each gate.
const ROAD_EDGE := Color("7d5a2e")
const ROAD_BODY := Color("bd935a")
const ROAD_LIGHT := Color("d2ad74")
const FOCUS_SPAN := 8.0
const FOG_OUTSIDE := Color("160f09")
const FOG_INSIDE := Color("2a2217")
const FOG_CELL_LINE := Color(0.62, 0.68, 0.76, 0.07)
const FOG_FEATHER := 0.38
const MAP_EDGE := Color("8d7a4a")
const CLOSE_SPAN := 5.5
## Larger screens show more squares, not larger ones: a phone's square is just under this size.
const FOCUS_CELL := 80.0
const CLOSE_CELL := 160.0
const DRAG_THRESHOLD := 8.0
const WHEEL_ZOOM := 1.2
const NO_FOCUS := Vector2i(-1, -1)
## Badge text of 13 points and a badge of 22 points on the 390-point phone, at every map zoom.
const FORECAST_FONT := 21
const FORECAST_HEIGHT := 36.0

static var _edge_blend_colors := PackedColorArray([
    Color(1.0, 1.0, 1.0, 0.5), Color(1.0, 1.0, 1.0, 0.5),
    Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.0),
])

var state
var selected := false
var tutorial_target := NO_FOCUS
var focus_tile := NO_FOCUS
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
var _mouse_down := false
var _touches: Dictionary[int, Vector2] = {}
var _press_position := Vector2.ZERO
var _dragging := false

func _ready() -> void:
    clip_contents = true
    resized.connect(queue_redraw)
    visibility_changed.connect(_cancel_pointers)

func focus_region(tile := NO_FOCUS, reset := false) -> void:
    if reset or tile != focus_tile:
        camera_is_adjusted = false
        _zoom = 1.0
    focus_tile = tile
    queue_redraw()

## Follow the same selected army without discarding the player's zoom or pan.
func follow_region(tile: Vector2i) -> void:
    focus_tile = tile
    queue_redraw()

func is_centered() -> bool:
    return focus_tile != NO_FOCUS

func _overview_cell_size() -> float:
    return minf(size.x / state.map_size.x, size.y / state.map_size.y)

func _default_cell_size() -> float:
    var overview := _overview_cell_size()
    if not is_centered():
        return overview
    # A small map on a wide screen is drawn larger, so no empty band stands beside it.
    var filled := minf(size.x / state.map_size.x, CLOSE_CELL)
    return maxf(maxf(overview, filled), minf(floorf(minf(size.x, size.y) / FOCUS_SPAN), FOCUS_CELL))

func _cell_size() -> float:
    return _default_cell_size() * _zoom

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
    var previous_cell := _cell_size()
    var anchor := (previous_focal - _origin(previous_cell)) / previous_cell
    # In a very wide window the normal zoom is already close; there is always one step closer.
    var closest := maxf(_default_cell_size() * 1.25, minf(minf(size.x, size.y) / CLOSE_SPAN, CLOSE_CELL))
    var next_cell := clampf(previous_cell * factor, _overview_cell_size(), closest)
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
    _touches.clear()
    _mouse_down = false
    _dragging = false

func _screen_touch(event: InputEventScreenTouch) -> void:
    if event.pressed:
        if _touches.is_empty():
            _mouse_down = false
            _start_pointer(event.position)
        _touches[event.index] = event.position
        _dragging = _dragging or _touches.size() > 1
    elif _touches.erase(event.index) and _touches.is_empty() and not event.canceled:
        _finish_pointer(event.position)
    accept_event()

func _screen_drag(event: InputEventScreenDrag) -> void:
    if not _touches.has(event.index):
        return
    var previous: Vector2 = _touches[event.index]
    _touches[event.index] = event.position
    if _touches.size() == 1:
        _drag_pointer(previous, event.position)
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
            elif _mouse_down:
                _mouse_down = false
                _finish_pointer(event.position)
            accept_event()
        elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
            var factor := WHEEL_ZOOM if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL_ZOOM
            _dragging = _dragging or _mouse_down
            _adjust_camera(event.position, event.position, factor)
            accept_event()
    elif event is InputEventMouseMotion and _mouse_down:
        if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
            _drag_pointer(event.position - event.relative, event.position)
            accept_event()
        else:
            _mouse_down = false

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
    var tile := Vector2i(((position - _origin(cell_size)) / cell_size).floor())
    if state.terrain.has(tile):
        tile_pressed.emit(tile)

var _bridge_cells: Array[Dictionary] = []
var _road_cells: Array[Dictionary] = []

func _draw() -> void:
    if state == null:
        return
    _bridge_cells.clear()
    _road_cells.clear()
    var cell_size := _cell_size()
    if cell_size < 2.0:
        return
    var origin := _origin(cell_size)
    var viewport := Rect2(Vector2.ZERO, size)
    # Beyond the map edge is near-black; unexplored ground inside the map is a visible fog, so the
    # player can read where the world ends and where unexplored land begins.
    draw_rect(viewport, FOG_OUTSIDE)
    var map_rect := Rect2(origin, Vector2(state.map_size) * cell_size)
    draw_rect(map_rect, FOG_INSIDE)
    var first := Vector2i((-origin / cell_size).floor()).max(Vector2i.ZERO)
    var limit := Vector2i(((size - origin) / cell_size).ceil()).min(state.map_size)
    for y in range(first.y, limit.y):
        for x in range(first.x, limit.x):
            var tile := Vector2i(x, y)
            var visibility: int = state.tile_visibility(state.player, tile)
            if visibility == Visibility.UNEXPLORED or not state.terrain.has(tile):
                # Unexplored land is drifting mist with a faint grid, so the whole viewport still reads as map (V-3).
                var fog_cell := Rect2(origin + Vector2(tile) * cell_size, Vector2.ONE * cell_size)
                draw_texture_rect_region(TerrainDecals.mist(), fog_cell, TerrainDecals.mist_region(tile))
                if cell_size >= 12.0:
                    draw_rect(fog_cell, FOG_CELL_LINE, false, 1.0)
                continue
            var cell := Rect2(origin + Vector2(tile) * cell_size, Vector2.ONE * cell_size)
            _draw_terrain(tile, cell, visibility)
            if visibility != Visibility.UNEXPLORED and cell_size >= 10.0:
                draw_rect(cell, Color(0.10, 0.14, 0.04, 0.16 if visibility == Visibility.VISIBLE else 0.10), false, 1.0)
    _draw_deferred_roads()
    _draw_deferred_bridges()
    if cell_size >= MIN_BLEND_CELL:
        for y in range(first.y, limit.y):
            for x in range(first.x, limit.x):
                _draw_fog_edges(Vector2i(x, y), origin, cell_size)
    draw_rect(map_rect, MAP_EDGE, false, 2.0)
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
            var color: Color = state.faction_color(marker.faction)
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
    var cells_by_gate := _known_castle_cells()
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

    _draw_enemy_cues(origin, cell_size)
    _draw_forecasts(origin, cell_size)
    # Draw after armies and cities so an occupied bag remains visible.
    for tile: Vector2i in state.artifact_bags:
        if state.tile_visibility(state.player, tile) == Visibility.VISIBLE:
            var badge := _tile_center(tile, origin, cell_size) + Vector2(-0.26, 0.24) * cell_size
            draw_circle(badge, cell_size * 0.23, Color("271d34"))
            draw_circle(badge, cell_size * 0.23, Color("f6d783"), false, 1.5, true)
            _draw_chest_marker(badge, cell_size * 0.42, false)
    if state.terrain.has(tutorial_target):
        var cell := Rect2(origin + Vector2(tutorial_target) * cell_size, Vector2.ONE * cell_size)
        draw_rect(cell, Color("fff5b5"), false, 2.0)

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

func _draw_terrain(tile: Vector2i, cell: Rect2, visibility: int) -> void:
    var kind: int = state.terrain[tile]
    var painted := _has_painted_meadow()
    # With the painted meadow, every forest square is fir clusters on meadow (01-map.png) instead of a dark texture.
    var decorated := kind == Terrain.FOREST and (painted or posmod(tile.x * 31 + tile.y * 17, 7) < 3)
    if kind != Terrain.ROAD:
        var river_mask := _river_mask(tile) if kind == Terrain.WATER and painted else ""
        if not river_mask.is_empty() and ArtAssets.file_exists("river_" + river_mask):
            # Delivered river art is a transparent overlay: meadow banks underneath, water and shore stones on top.
            _draw_painted_meadow(tile, cell)
            draw_texture_rect(ArtAssets.texture("river_" + river_mask), cell, false)
        elif kind == Terrain.WATER and painted and ArtAssets.file_exists("river_ew"):
            if not _draw_wide_river(tile, cell):
                _draw_open_water(cell)
        elif kind == Terrain.GRASSLAND and painted:
            _draw_painted_meadow(tile, cell)
        elif painted and (kind == Terrain.FOREST or kind == Terrain.MOUNTAINS or kind == Terrain.HILLS):
            _draw_painted_meadow(tile, cell)
            var shade := {Terrain.FOREST: Color(0.10, 0.22, 0.05, 0.30), Terrain.MOUNTAINS: Color(0.45, 0.44, 0.40, 0.45),
                Terrain.HILLS: Color(0.45, 0.36, 0.18, 0.25)}
            draw_rect(cell, shade[kind])
        else:
            _draw_ground(cell, kind)
        if kind == Terrain.GRASSLAND and not painted:
            _draw_meadow(tile, cell)
        if cell.size.x >= MIN_BLEND_CELL and kind in SOFT_TERRAIN and not (painted and kind == Terrain.WATER):
            for direction: Vector2i in CARDINAL_DIRECTIONS:
                var neighbor := _blend_neighbor(tile + direction, visibility)
                if neighbor >= 0 and neighbor != kind:
                    _draw_ground_edge(cell, Vector2(direction), neighbor)
    else:
        var bridge_axis := _bridge_axis(tile)
        if bridge_axis != Vector2i.ZERO and painted and ArtAssets.file_exists("river_ew"):
            # The bridge crosses a river tile: paint the river first; the bridge itself is drawn after the terrain pass.
            # Banks are painted only where both sides along the bridge are known dry land; otherwise it is open water.
            if not _draw_wide_river(tile, cell):
                if _is_known_dry(tile - bridge_axis) and _is_known_dry(tile + bridge_axis):
                    _draw_painted_meadow(tile, cell)
                    draw_texture_rect(ArtAssets.texture("river_ew" if bridge_axis == Vector2i.DOWN else "river_ns"), cell, false)
                else:
                    _draw_open_water(cell)
            _bridge_cells.append({"tile": tile, "cell": cell, "axis": bridge_axis})
        elif bridge_axis != Vector2i.ZERO:
            _draw_ground(cell, Terrain.WATER)
            _draw_bridge(cell, bridge_axis)
        elif painted:
            _draw_painted_meadow(tile, cell)
            _road_cells.append({"tile": tile, "cell": cell, "visibility": visibility})
        else:
            _draw_ground(cell, Terrain.GRASSLAND)
            draw_texture_rect_region(TerrainDecals.meadow(), cell, TerrainDecals.meadow_region(tile))
            _road_cells.append({"tile": tile, "cell": cell, "visibility": visibility})
    # Decoration is derived only from this already-known terrain cell. It does
    # not inspect neighboring hidden tiles or participate in hit testing.
    if kind == Terrain.MOUNTAINS and not painted:
        draw_rect(cell, Color(0.37, 0.40, 0.43, 0.4))
    if decorated:
        if not painted:
            draw_rect(cell, Color(0.53, 0.68, 0.30, 0.35))
        _draw_scenery("forest_fir_cluster", tile, cell, 0.12)
    if kind == Terrain.MOUNTAINS and (painted or posmod(tile.x * 73 + tile.y * 151 + tile.x * tile.y * 31, 13) < 3):
        _draw_scenery("mountain_clump", tile, cell, 0.22)
    if visibility == Visibility.EXPLORED:
        draw_rect(cell, Color(0.04, 0.07, 0.11, 0.45))

## True once A1's painted meadow tiles are in the repository; the older procedural ground is the fallback.
func _has_painted_meadow() -> bool:
    return ArtAssets.file_exists("meadow_ground_1")

## One painted meadow tile per cell, chosen by a tile hash, with sparse deterministic flowers and boulders.
func _draw_painted_meadow(tile: Vector2i, cell: Rect2) -> void:
    var ids := ArtAssets.group("meadow_ground")
    var pick := int(TerrainDecals.hash01(tile, 41) * float(ids.size())) % ids.size()
    draw_texture_rect(ArtAssets.texture(ids[pick]), cell, false)
    if cell.size.x < 20.0:
        return
    var roll := TerrainDecals.hash01(tile, 42)
    var decoration := "flowers_a" if roll < 0.10 else ("rock_a" if roll < 0.16 else "")
    if decoration != "" and ArtAssets.file_exists(decoration):
        var offset := Vector2(TerrainDecals.hash01(tile, 43) - 0.5, TerrainDecals.hash01(tile, 44) - 0.5) * cell.size * 0.5
        var extent := cell.size.x * (0.55 if decoration == "flowers_a" else 0.42)
        draw_texture_rect(ArtAssets.texture(decoration), Rect2(cell.get_center() + offset - Vector2(extent, extent) * 0.5, Vector2(extent, extent)), false)

## Which cell edges a river continues through. Unexplored or off-map neighbours count as connected so the art never
## depends on hidden terrain, and a bridge continues the river it spans. Returns "" for a lake interior, which keeps
## the plain water ground.
func _river_mask(tile: Vector2i) -> String:
    var mask := ""
    for entry: Array in [[Vector2i.UP, "n"], [Vector2i.RIGHT, "e"], [Vector2i.DOWN, "s"], [Vector2i.LEFT, "w"]]:
        var next: Vector2i = tile + entry[0]
        var known := _known_terrain(next)
        if known == -1 or known == Terrain.WATER or (known == Terrain.ROAD and _bridge_axis(next) != Vector2i.ZERO):
            mask += entry[1]
    return mask if mask.length() >= 1 and mask.length() <= 2 else ""

## A river two squares wide (the Extra Small crossing): one straight river illustration stretched across both rows, so
## the banks sit on the outer edges and the water runs through the middle instead of two parallel streams. Only known
## terrain decides the band. Returns false when the square is not one row of a two-wide straight band.
func _draw_wide_river(tile: Vector2i, cell: Rect2) -> bool:
    var wet := _is_known_wet
    var known_side := func(at: Vector2i) -> bool: return _known_terrain(at) != -1
    var north: bool = wet.call(tile + Vector2i.UP)
    var south: bool = wet.call(tile + Vector2i.DOWN)
    var east: bool = wet.call(tile + Vector2i.RIGHT)
    var west: bool = wet.call(tile + Vector2i.LEFT)
    var texture: Texture2D = null
    var half := Rect2()
    if north != south and (east or west) and known_side.call(tile + Vector2i.UP) and known_side.call(tile + Vector2i.DOWN) \
            and not (wet.call(tile + Vector2i.UP * 2) if north else wet.call(tile + Vector2i.DOWN * 2)):
        texture = ArtAssets.texture("river_ew")
        var size := texture.get_size()
        half = Rect2(0.0, size.y * 0.5 if north else 0.0, size.x, size.y * 0.5)
    elif east != west and (north or south) and known_side.call(tile + Vector2i.LEFT) and known_side.call(tile + Vector2i.RIGHT) \
            and not (wet.call(tile + Vector2i.LEFT * 2) if west else wet.call(tile + Vector2i.RIGHT * 2)):
        texture = ArtAssets.texture("river_ns")
        var size := texture.get_size()
        half = Rect2(size.x * 0.5 if west else 0.0, 0.0, size.x * 0.5, size.y)
    if texture == null:
        return false
    _draw_painted_meadow(tile, cell)
    draw_texture_rect_region(texture, cell, half)
    return true

func _is_known_wet(tile: Vector2i) -> bool:
    var known := _known_terrain(tile)
    return known == Terrain.WATER or (known == Terrain.ROAD and _bridge_axis(tile) != Vector2i.ZERO)

func _is_known_dry(tile: Vector2i) -> bool:
    return _known_terrain(tile) != -1 and not _is_known_wet(tile)

## Open water without banks, cut from the middle of the river illustration so every water square shares one texture.
func _draw_open_water(cell: Rect2) -> void:
    var texture := ArtAssets.texture("river_ew")
    var extent := texture.get_size()
    draw_texture_rect_region(texture, cell, Rect2(0.0, extent.y * 0.28, extent.x, extent.y * 0.46))

## Roads are drawn after the whole terrain pass, one layer at a time across every square, so the track is continuous:
## no square's darker border is ever painted over its neighbour's surface. Remembered squares keep the explored shade.
## Within a layer all strokes come before all round joints: the joints share one small texture, so they batch together
## (vector circles cost hundreds of triangles each and made every pan and pinch redraw slow).
func _draw_deferred_roads() -> void:
    if _road_cells.is_empty():
        return
    var side: float = _road_cells[0].cell.size.x
    var shades := {}
    for road: Dictionary in _road_cells:
        road.connections = _known_road_connections(road.tile)
        road.hub = _road_hub(road.tile, road.cell.get_center(), side)
        road.remembered = road.visibility == Visibility.EXPLORED
        shades[road.tile] = road.remembered
    for road: Dictionary in _road_cells:
        # Where a seen square meets a remembered one, a round joint of either shade would bulge over the other as a dark
        # crescent: the two strokes simply meet on the shared edge.
        road.joints = road.connections.filter(func(direction: Vector2i) -> bool:
            return shades.get(road.tile + direction, road.remembered) == road.remembered)
    for layer in 3:
        for road: Dictionary in _road_cells:
            _draw_road_strokes(road, layer)
        for road: Dictionary in _road_cells:
            _draw_road_joints(road, layer)
    if side >= MIN_PEBBLE_CELL:
        for road: Dictionary in _road_cells:
            _draw_road_pebbles(road)

## One span per crossing. It reaches a little onto each known bank and never past the edge of what is known.
func _draw_deferred_bridges() -> void:
    var axes := {}
    for bridge: Dictionary in _bridge_cells:
        axes[bridge.tile] = bridge.axis
    for bridge: Dictionary in _bridge_cells:
        var tile: Vector2i = bridge.tile
        var axis: Vector2i = bridge.axis
        if axes.get(tile - axis, Vector2i.ZERO) == axis:
            continue  # part of the span that starts at an earlier square
        var length := 1
        while axes.get(tile + axis * length, Vector2i.ZERO) == axis:
            length += 1
        var side: float = bridge.cell.size.x
        var before := 0.25 if _known_terrain(tile - axis) != -1 else 0.0
        var after := 0.25 if _known_terrain(tile + axis * length) != -1 else 0.0
        var along := Vector2(axis)
        var span := Rect2(bridge.cell.position - along * side * before,
            Vector2.ONE * side + along * side * (float(length - 1) + before + after))
        draw_texture_rect(ArtAssets.texture("bridge_ew" if axis == Vector2i.RIGHT else "bridge_ns"), span, false)

## The mist thins out over the first part of a known square instead of ending on a hard line. It depends only on which
## squares are known, never on what is hidden.
func _draw_fog_edges(tile: Vector2i, origin: Vector2, cell_size: float) -> void:
    if not state.terrain.has(tile) or state.tile_visibility(state.player, tile) == Visibility.UNEXPLORED:
        return
    var center := origin + (Vector2(tile) + Vector2.ONE * 0.5) * cell_size
    var dense := Color(TerrainDecals.MIST_DARK.lerp(TerrainDecals.MIST_LIGHT, 0.4), 0.85)
    var clear := Color(dense, 0.0)
    for direction: Vector2i in CARDINAL_DIRECTIONS:
        var next := tile + direction
        if not state.terrain.has(next) or state.tile_visibility(state.player, next) != Visibility.UNEXPLORED:
            continue
        var outer := center + Vector2(direction) * cell_size * 0.5
        var half_edge := Vector2(-direction.y, direction.x) * cell_size * 0.5
        var inset := Vector2(direction) * cell_size * FOG_FEATHER
        draw_polygon(PackedVector2Array([outer - half_edge, outer + half_edge, outer + half_edge - inset, outer - half_edge - inset]),
            PackedColorArray([dense, dense, clear, clear]))

## Scenery from the art manifest. Delivered artwork may overscan its cell (trees and peaks overlap neighbours); the
## temporary fallbacks fit the cell exactly. Variants are chosen from the tile so the map never flickers.
func _draw_scenery(group_name: String, tile: Vector2i, cell: Rect2, overscan: float) -> void:
    var seed_value := tile.x * 7919 + tile.y * 104729
    var ids := ArtAssets.group(group_name)
    if ids.is_empty():
        return
    var id: String = ids[absi(seed_value) % ids.size()]
    var texture := ArtAssets.texture(id)
    if texture == null:
        return
    var grow := cell.size.x * overscan if ArtAssets.file_exists(id) else 0.0
    var target := Rect2(cell.position - Vector2(grow, grow * 1.6), cell.size + Vector2(grow * 2.0, grow * 2.6))
    draw_texture_rect(texture, target, false)

# Painted meadow detail (TAD v0.13 A4): a faint per-tile tone shift plus deterministic tufts, flowers and stones.
func _draw_meadow(tile: Vector2i, cell: Rect2) -> void:
    draw_texture_rect_region(TerrainDecals.meadow(), cell, TerrainDecals.meadow_region(tile), Color(1, 1, 1, 0.9))
    if cell.size.x < 20.0:
        return
    for decal: Dictionary in TerrainDecals.scatter(tile):
        var extent: float = cell.size.x * decal.scale
        var center: Vector2 = cell.position + decal.offset * cell.size
        draw_texture_rect_region(TerrainDecals.atlas(), Rect2(center - Vector2(extent, extent) * 0.5, Vector2(extent, extent)),
            TerrainDecals.region(decal.kind))

func _draw_ground(cell: Rect2, kind: int) -> void:
    draw_texture_rect_region(TERRAIN_ATLAS, cell, Rect2(_ground_atlas_origin(kind), Vector2.ONE * ATLAS_CELL))

func _ground_atlas_origin(kind: int) -> Vector2:
    @warning_ignore("integer_division")
    return Vector2(kind % 4, kind / 4) * ATLAS_CELL

func _blend_neighbor(tile: Vector2i, visibility: int) -> int:
    if visibility == Visibility.UNEXPLORED or state.tile_visibility(state.player, tile) != visibility:
        return -1
    var kind: int = state.terrain.get(tile, -1)
    return kind if kind in SOFT_TERRAIN else -1

func _draw_ground_edge(cell: Rect2, direction: Vector2, neighbor: int) -> void:
    var tangent := Vector2(-direction.y, direction.x)
    var outer := cell.get_center() + direction * cell.size.x / 2.0
    var half_edge := tangent * cell.size.x / 2.0
    var inset := direction * cell.size.x * TERRAIN_BLEND_WIDTH
    var points := PackedVector2Array([
        outer - half_edge, outer + half_edge, outer + half_edge - inset, outer - half_edge - inset,
    ])
    # Offset samples by half a texel so linear filtering never picks up a different atlas tile.
    var source := _ground_atlas_origin(neighbor) + Vector2.ONE * ATLAS_CELL / 2.0
    var sample_edge := (ATLAS_CELL - 1.0) / 2.0
    var near := source - direction * sample_edge
    var side := tangent * sample_edge
    var far := near + direction * ATLAS_CELL * TERRAIN_BLEND_WIDTH
    var atlas_size := TERRAIN_ATLAS.get_size()
    var uvs := PackedVector2Array([
        (near - side) / atlas_size, (near + side) / atlas_size,
        (far + side) / atlas_size, (far - side) / atlas_size,
    ])
    draw_polygon(points, _edge_blend_colors, uvs, TERRAIN_ATLAS)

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

func _known_road_connections(tile: Vector2i) -> Array[Vector2i]:
    var connections: Array[Vector2i] = []
    for direction: Vector2i in CARDINAL_DIRECTIONS:
        var next := tile + direction
        # A road also runs into the gate cell of a settlement, so every track reaches its castle or hamlet door.
        if _known_terrain(next) == Terrain.ROAD or (_known_terrain(next) != -1 and state.footprint_cells.get(next, NO_FOCUS) == next):
            connections.append(direction)
    return connections

## One layer of a sandy dirt track (0 border, 1 body, 2 worn middle), drawn from the road topology: every arm runs from
## the square's centre to the midpoint of the shared edge, so neighbours always meet. Two-arm squares bend through a
## smooth curve and the centre carries a small deterministic wobble so a road never looks ruled.
func _draw_road_strokes(road: Dictionary, layer: int) -> void:
    var center: Vector2 = road.cell.get_center()
    var side: float = road.cell.size.x
    var hub: Vector2 = road.hub
    var connections: Array[Vector2i] = road.connections
    var color := _road_layer_color(layer, road.remembered)
    var width := _road_layer_width(layer, side)
    if connections.size() == 2:
        var a := center + Vector2(connections[0]) * side * 0.5
        var c := center + Vector2(connections[1]) * side * 0.5
        var curve := PackedVector2Array()
        for step in 11:
            var t := float(step) / 10.0
            curve.append(a.lerp(hub, t).lerp(hub.lerp(c, t), t))
        draw_polyline(curve, color, width, true)
    else:
        for direction: Vector2i in connections:
            draw_line(center + Vector2(direction) * side * 0.5, hub, color, width, true)

## Round joints where two squares meet, and at the centre of ends and junctions.
func _draw_road_joints(road: Dictionary, layer: int) -> void:
    var center: Vector2 = road.cell.get_center()
    var side: float = road.cell.size.x
    var color := _road_layer_color(layer, road.remembered)
    var radius := _road_layer_width(layer, side) * 0.5
    if road.connections.size() != 2:
        _draw_dot(road.hub, radius, color)
    for direction: Vector2i in road.joints:
        _draw_dot(center + Vector2(direction) * side * 0.5, radius, color)

func _road_layer_width(layer: int, side: float) -> float:
    var width := maxf(2.0, side * 0.27)
    return [width + maxf(2.0, side * 0.045), width, width * 0.45][layer]

func _road_layer_color(layer: int, remembered: bool) -> Color:
    return _road_tone([ROAD_EDGE, ROAD_BODY, ROAD_LIGHT.lerp(ROAD_BODY, 0.45)][layer], remembered)

## A filled soft-edged circle as one textured quad.
func _draw_dot(center: Vector2, radius: float, color: Color) -> void:
    var reach := radius * TerrainDecals.DOT_REACH
    draw_texture_rect(TerrainDecals.dot(), Rect2(center - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, color)

func _road_tone(color: Color, remembered: bool) -> Color:
    return color.lerp(Color(0.04, 0.07, 0.11), 0.45) if remembered else color

func _road_hub(tile: Vector2i, center: Vector2, side: float) -> Vector2:
    return center + Vector2(TerrainDecals.hash01(tile, 61) - 0.5, TerrainDecals.hash01(tile, 62) - 0.5) * side * 0.10

func _draw_road_pebbles(road: Dictionary) -> void:
    var tile: Vector2i = road.tile
    var side: float = road.cell.size.x
    var center: Vector2 = road.cell.get_center()
    var dark := Color(_road_tone(ROAD_EDGE.lerp(ROAD_BODY, 0.35), road.remembered), 0.8)
    var light := Color(_road_tone(ROAD_LIGHT.lightened(0.15), road.remembered), 0.8)
    var arms: Array[Vector2i] = road.connections
    for arm in arms.size():
        var direction := Vector2(arms[arm])
        var across := Vector2(-direction.y, direction.x)
        for pebble in 7:
            var salt := 100 + arm * 40 + pebble
            var spot: Vector2 = road.hub.lerp(center + direction * side * 0.5, 0.15 + TerrainDecals.hash01(tile, salt) * 0.8)
            spot += across * (TerrainDecals.hash01(tile, salt + 10) - 0.5) * side * 0.21
            _draw_dot(spot, side * (0.008 + 0.010 * TerrainDecals.hash01(tile, salt + 20)), dark if pebble % 3 != 0 else light)

func _draw_bridge(cell: Rect2, axis: Vector2i) -> void:
    var center := cell.get_center()
    var side := cell.size.x
    draw_set_transform(center, Vector2.RIGHT.angle_to(Vector2(axis)))
    var plank := ArtAssets.texture("bridge_plank")
    if ArtAssets.file_exists("bridge_plank"):
        # Delivered art spans a little past both banks and keeps its own aspect.
        var width := side * 1.3
        draw_texture_rect(plank, Rect2(-width / 2.0, -width * plank.get_height() / plank.get_width() / 2.0,
            width, width * plank.get_height() / plank.get_width()), false)
    else:
        draw_texture_rect(plank, Rect2(-side / 2.0, -side / 2.0, side, side), false)
    draw_set_transform(Vector2.ZERO)

func _draw_locations(origin: Vector2, cell_size: float) -> void:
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
                _draw_obelisk_marker(center, cell_size * 0.80,
                    dimmed or state.has_fragment(state.player, tile))
            Landmark.CHEST:
                _draw_chest_marker(center, cell_size * 0.80, dimmed)
            Landmark.IMPROVEMENT:
                # A site every hero of the selected army has already used reads as spent (#470).
                _draw_improvement_site(str(marker.get("improves", "")), center, cell_size, dimmed, _improvement_spent(tile))
            Landmark.ARTIFACT:
                _draw_artifact_marker(marker.get("ultimate", false), center, cell_size, dimmed)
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
                var icon := RewardMarker.GUARD if guarded else RewardMarker.ENCOUNTER
                _draw_reward_marker(icon, center, cell_size, dimmed)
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
        _draw_reward_marker(RewardMarker.GUARD, center + Vector2(0.24, -0.24) * cell_size, cell_size * 0.52, dimmed)
        return
    var extent := Vector2.ONE * cell_size * 0.66
    draw_texture_rect(art, Rect2(center + Vector2(0.21, 0.2) * cell_size - extent / 2.0, extent), false,
        Color("828a92") if dimmed else Color.WHITE)

## One recognisable building per kind of improvement (#470): fountain (troop defense), lodge (scouting),
## library (experience), academy (leadership). Full colour while available; once every hero of the selected
## army has used it, or while only remembered, it is greyed and a tick marks it spent.
func _draw_improvement_site(improves: String, center: Vector2, cell_size: float, remembered: bool, spent: bool) -> void:
    var art: Texture2D = ArtAssets.site(IMPROVEMENT_SITE_KEYS.get(improves, ""))
    if art == null:
        art = SITE_ART.get(improves)
    if art == null:
        _draw_reward_marker(RewardMarker.IMPROVEMENT, center, cell_size, remembered or spent)
        return
    var extent := Vector2.ONE * cell_size * 0.96
    var tint := Color.WHITE
    if remembered or spent:
        tint = Color("7f858c")
    draw_texture_rect(art, Rect2(center - extent / 2.0, extent), false, tint)
    if spent and not remembered:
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

func _draw_marker(marker: Marker, center: Vector2, size_px: float, dimmed: bool = false) -> void:
    var extent := Vector2.ONE * size_px
    var tint := Color("828a92") if dimmed else Color.WHITE
    draw_texture_rect_region(MARKER_ATLAS, Rect2(center - extent / 2.0, extent),
        MARKER_REGIONS[marker], tint)

func _draw_reward_marker(marker: RewardMarker, center: Vector2, size_px: float, dimmed: bool) -> void:
    var painted: Texture2D = ArtAssets.site({RewardMarker.GUARD: "neutral_guard", RewardMarker.ENCOUNTER: "neutral_encounter",
        RewardMarker.ARTIFACT: "artifact_standard"}.get(marker, ""))
    if painted != null:
        draw_texture_rect(painted, Rect2(center - Vector2.ONE * size_px / 2.0, Vector2.ONE * size_px), false,
            Color("828a92") if dimmed else Color.WHITE)
        return
    var sprite_size := REWARD_ATLAS.get_size() / 2.0
    var region := Rect2(REWARD_CELLS[marker] * sprite_size, sprite_size)
    var extent := Vector2.ONE * size_px
    var tint := Color("828a92") if dimmed else Color.WHITE
    draw_texture_rect_region(REWARD_ATLAS, Rect2(center - extent / 2.0, extent), region, tint)

func _draw_artifact_marker(ultimate: bool, center: Vector2, size_px: float, dimmed: bool) -> void:
    var extent := Vector2.ONE * size_px
    var tint := Color("828a92") if dimmed else Color.WHITE
    var painted := ArtAssets.site("artifact_ultimate" if ultimate else "artifact_standard")
    if painted != null:
        draw_texture_rect(painted, Rect2(center - extent / 2.0, extent), false, tint)
        return
    draw_texture_rect_region(ARTIFACT_ATLAS, Rect2(center - extent / 2.0, extent),
        _artifact_marker_region(ultimate), tint)

func _draw_chest_marker(center: Vector2, size_px: float, dimmed: bool) -> void:
    var extent := Vector2.ONE * size_px
    var tint := Color("828a92") if dimmed else Color.WHITE
    draw_texture_rect(_site_or(CHEST_REWARD, "treasure_chest"), Rect2(center - extent / 2.0, extent), false, tint)

func _draw_obelisk_marker(center: Vector2, size_px: float, dimmed: bool) -> void:
    var extent := Vector2.ONE * size_px
    var tint := Color("828a92") if dimmed else Color.WHITE
    draw_texture_rect(_site_or(OBELISK_REWARD, "fragment_obelisk"), Rect2(center - extent / 2.0, extent), false, tint)

func _site_or(fallback: Texture2D, key: String) -> Texture2D:
    var painted := ArtAssets.site(key)
    return painted if painted != null else fallback

func _artifact_marker_region(ultimate: bool) -> Rect2:
    return ARTIFACT_ATLAS_REGIONS[1 if ultimate else 0]

func _draw_route(origin: Vector2, cell_size: float) -> void:
    # TAD v0.10 section 4. Shapes differ by turn so the preview never relies on color alone:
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
    # Every settlement owns a 3x3 walled footprint (TAD v0.10 section 5); hamlets share the castle art so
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

## Faction colours are pale so they read as text on dark panels; painted cloth needs the saturated hue of the same colour.
static func banner_color(color: Color) -> Color:
    return Color.from_hsv(color.h, maxf(color.s, 0.86), clampf(color.v, 0.60, 0.95))

## TAD v0.14: every kingdom shares the Human settlement art, so ownership is a live banner in the owner's colour flown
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
        var sprite: Texture2D = _castle_sprite_for_facing(part.facing, _castle_civilization(gate))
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
    var cell_px: Vector2 = _castle_sprite_for_facing(facing, _castle_civilization(gate)).get_size() / float(CASTLE_FOOTPRINT)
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
            # repeated wall fragments appear (owner playtest, TAD v0.11 #466).
            source = Rect2()
        parts.append({"tile": tile, "source": source, "tint": tint, "facing": facing})
    return parts

## The scouted owner's civilization (fog-safe), so an Orc stronghold can use its own palisade art once delivered.
func _castle_civilization(gate: Vector2i) -> String:
    var owner: int = state.scouted_settlement_owner(state.player, state.settlement_at(gate))
    return String(state.factions[owner].civilization) if owner >= 1 and state.factions.has(owner) else "Human"

func _castle_sprite_for_facing(facing: Vector2i, civilization := "Human") -> Texture2D:
    var direction: String = CASTLE_FACINGS.get(facing, "south")
    if civilization == "Orc" and ArtAssets.file_exists("fort_orc_" + direction):
        return ArtAssets.texture("fort_orc_" + direction)
    return ArtAssets.texture("castle_human_" + direction)

## Marker taxonomy (TAD v0.12 3.5): green tick = completed construction, gold pennant = troops ready,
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
            _draw_army(faction, group[index], (index - (group.size() - 1) / 2.0) * 0.3, active, color, origin, cell_size,
                _pips_fit(group.size(), cell_size))
        if group.size() > 1 and cell_size >= 14.0:
            _draw_army_count(_tile_center(tile, origin, cell_size) + Vector2(0.36, _army_count_y(cell_size)) * cell_size, group.size(), cell_size)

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
        origin: Vector2, cell_size: float, pips: bool) -> void:
    var marker := _tile_center(army.tile, origin, cell_size)
    var badge := _army_badge_center(faction, army, origin, cell_size) + Vector2(shift * cell_size, 0)
    var radius := cell_size * 0.37
    var is_gate_visitor: bool = state.footprint_cells.get(army.tile, Vector2i(-1, -1)) == army.tile
    if army.tile == faction.capital.tile and not is_gate_visitor:
        radius = cell_size * 0.26
    var hero_art := _hero_marker_art(faction, army)
    if hero_art:
        _draw_mounted_hero(hero_art, badge, radius, color, cell_size)
    else:
        draw_circle(badge, radius, Color("25313b"), true, -1, true)
        _draw_marker(Marker.ARMY, badge, radius * 2.0)
        draw_arc(badge, radius, 0, TAU, 24, color, 1.5, true)
    if selected and army == active:
        var half := cell_size * 0.46
        var frame := Rect2(badge - Vector2.ONE * half, Vector2.ONE * half * 2.0)
        draw_rect(frame.grow(1.5), Color(0.18, 0.12, 0.02, 0.55), false, 2.0)
        draw_rect(frame, Color("f4cf62"), false, maxf(2.0, cell_size * 0.04))
    if faction == state.factions[state.player] and army.heroes.any(func(hero: Dictionary) -> bool:
            return not hero.get("level_options", []).is_empty()):
        _draw_notice(marker + Vector2(0.35, -0.35) * cell_size, cell_size)
    if faction == state.factions[state.player] and army.heroes.size() > 1 and pips:
        # A merged army is one rider with a pip per hero; armies that only share a square are separate riders.
        var pip := _hero_pip_radius(cell_size)
        for spot: Vector2 in _hero_pips(army.heroes.size(), shift, cell_size):
            draw_circle(badge + spot, pip + 1.5, Color("25313b"), true, -1, true)
            draw_circle(badge + spot, pip, Color("f4cf62"), true, -1, true)

func _hero_pip_radius(cell_size: float) -> float:
    return maxf(2.0, cell_size * 0.055)

## Offsets from the army's badge. Rows spread further apart than their riders, so two rows never read as one.
func _hero_pips(heroes: int, shift: float, cell_size: float) -> Array:
    return range(heroes).map(func(index: int) -> Vector2:
        return Vector2((index - (heroes - 1) / 2.0) * _hero_pip_radius(cell_size) * 2.5 + shift * 0.8 * cell_size, cell_size * 0.42))

## An unframed mounted hero: contact shadow, the painted rider, and a swallow-tailed banner on a lance in the faction
## colour. Sized from the tile so it works at every zoom (presentation only).
func _draw_mounted_hero(art: Texture2D, center: Vector2, radius: float, color: Color, cell_size: float) -> void:
    var span := maxf(radius * 2.5, cell_size * 0.7)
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
    draw_texture_rect(art, rect, false)
    if cell_size < 14.0:
        return
    var pole_base := rect.position + Vector2(span * 0.50, span * 0.30)
    var pole_top := pole_base + Vector2(0, -span * 0.46)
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

## Every visible hero rides the shared mounted art (TAD v0.14); the lance banner carries the owner's colour. A rival
## army always shows the generic rider, so its marker never discloses the enemy's hero classes.
func _hero_marker_art(faction: Dictionary, army: Dictionary) -> Texture2D:
    if army.heroes.is_empty():
        return null
    if faction != state.factions[state.player]:
        return ArtAssets.hero_sprite(faction.civilization)
    match faction.civilization:
        "Human", "Orc": return ArtAssets.hero_sprite(faction.civilization, String(army.heroes[0].get("class", "Warlord")))
    return null
