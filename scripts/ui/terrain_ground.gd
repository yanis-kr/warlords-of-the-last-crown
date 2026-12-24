extends Node2D

## The ground of the adventure map (TAD v0.15 §3): terrain, rivers, roads, bridges and mist. It is drawn once, in blocks
## of squares; panning and zooming only move the finished drawing, and a block is drawn again only when what the player
## knows of it changes or it comes back into view. Zoomed far out, the blocks are painted into one picture, so the cost never grows with the map.
## The board draws everything that stands on the ground.

const TerrainDecals = preload("res://scripts/ui/terrain_decals.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Visibility = preload("res://scripts/core/game_state.gd").Visibility
const Terrain = Movement.Terrain
const TERRAIN_ATLAS = preload("res://assets/terrain/illustrated-v3.png")
const ATLAS_CELL := 128
const BLOCK := 8  # squares along one side of a block
const SIDE := 80.0  # the size of a square in a block's own coordinates; the view scales it
const REACH := 2  # how many squares beyond a block can change how it is drawn (the banks of a wide river)
const OVERVIEW_CELL := 24.0  # smaller squares are shown from the picture
const PICTURE_CELL := 16  # pixels of a square in the picture
const PICTURE_BATCH := 8  # blocks painted into the picture in one frame
const TERRAIN_BLEND_WIDTH := 0.26
const CARDINAL_DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const ROAD_EDGE := Color("7d5a2e")
const ROAD_BODY := Color("bd935a")
const ROAD_LIGHT := Color("d2ad74")
const FOG_OUTSIDE := Color("160f09")
const FOG_CELL_LINE := Color(0.62, 0.68, 0.76, 0.07)
const FOG_FEATHER := 0.38
const REMEMBERED_SHADE := Color(0.04, 0.07, 0.11, 0.45)
const GROUND_SHADES := {
    Terrain.FOREST: Color(0.10, 0.22, 0.05, 0.30), Terrain.MOUNTAINS: Color(0.45, 0.44, 0.40, 0.45),
    Terrain.HILLS: Color(0.45, 0.36, 0.18, 0.25),
}

## Open land changes its character over some twelve squares: green and damp, plain, or sunny (#750). The tint stays off the
## brown of hills, and no detail looks like a site: it must never be read as a rule. Each entry: picture, share, size in squares.
const LAND_SPAN := 9.0
const GROUP_SPAN := 3.5
const LUSH_TINT := Color(0.05, 0.27, 0.09, 0.34)
const SUNNY_TINT := Color(0.86, 0.66, 0.08, 0.17)
const LUSH_DETAILS := [["fern_a", 0.30, 0.92], ["lush_grass_a", 0.22, 0.85], ["bush_a", 0.26, 0.84], ["bush_b", 0.22, 0.74]]
const PLAIN_DETAILS := [["flowers_a", 0.32, 0.95], ["bush_a", 0.26, 0.76], ["lush_grass_a", 0.22, 0.80], ["rock_a", 0.20, 0.72]]
const SUNNY_DETAILS := [["tall_grass_a", 0.38, 0.92], ["gorse_a", 0.28, 0.78], ["flowers_a", 0.18, 0.95], ["rock_a", 0.16, 0.70]]
const HILL_DETAILS := [["rock_a", 0.55, 0.86], ["tall_grass_a", 0.30, 0.84], ["gorse_a", 0.15, 0.70]]
const EDGE_DETAILS := [["fern_a", 0.38, 0.86], ["stump_a", 0.24, 0.66], ["log_a", 0.20, 0.76], ["bush_b", 0.18, 0.74]]
const REEDS := [["reeds_a", 1.0, 0.92]]

var board  # the terrain board: the campaign, and what the player knows of each square
var world: Node2D  # map coordinates, SIDE per square
var mist: Node2D
var lands: Node2D
var tracks: Node2D
var overview: Sprite2D
var picture: SubViewport
var painters: Array[Array] = []  # pairs of blocks that are reused to paint the picture
var blocks := {}  # block position -> [land Block, track Block]
var painting := 0  # frames until the batch of blocks now on its way is in the picture
var painted := {}  # block position -> what the player knew when it was painted into the picture
var _knowledge := []
var _signatures := {}  # block position -> what the player knows of it, for the present _knowledge

## One layer of one block. The land is drawn for every block before any track, so roads and mist lie over all of it.
class Block extends Node2D:
    var ground
    var at := Vector2i.ZERO
    var is_track := false
    var known := PackedByteArray()  # empty until drawn

    func _draw() -> void:
        if known.is_empty():
            return
        if is_track:
            ground.draw_tracks(self)
        else:
            ground.draw_land(self)

func setup(owner_board: Control) -> void:
    board = owner_board
    show_behind_parent = true
    world = Node2D.new()
    add_child(world)
    # The mist lies under the whole map as one repeated picture; the blocks cover it where the land is known.
    mist = Node2D.new()
    mist.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
    mist.scale = Vector2.ONE * SIDE * TerrainDecals.MIST_SPAN / TerrainDecals.MIST_SIZE
    mist.draw.connect(func() -> void:
        mist.draw_texture_rect(TerrainDecals.mist(), Rect2(Vector2.ZERO, Vector2(board.state.map_size) * SIDE / mist.scale), true))
    world.add_child(mist)
    overview = Sprite2D.new()
    overview.centered = false
    overview.scale = Vector2.ONE * SIDE / PICTURE_CELL
    overview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    world.add_child(overview)
    lands = Node2D.new()
    world.add_child(lands)
    tracks = Node2D.new()
    world.add_child(tracks)

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, board.size), FOG_OUTSIDE)

## Shows the map with square 0,0 at `origin` and squares of `cell` logical pixels.
func show_view(origin: Vector2, cell: float) -> void:
    world.position = origin
    world.scale = Vector2.ONE * cell / SIDE
    _read_knowledge()
    var far := cell < OVERVIEW_CELL
    overview.visible = far
    lands.visible = not far
    tracks.visible = not far
    if far:
        _paint_picture()
        return
    var first := (Vector2i((-origin / cell).floor()).max(Vector2i.ZERO)) / BLOCK
    var last := (Vector2i(((board.size - origin) / cell).ceil()).min(board.state.map_size) - Vector2i.ONE) / BLOCK
    var seen := Rect2i(first, last - first + Vector2i.ONE)
    for at: Vector2i in blocks:
        for block: Block in blocks[at]:
            block.visible = seen.has_point(at)
    for y in range(first.y, last.y + 1):
        for x in range(first.x, last.x + 1):
            var at := Vector2i(x, y)
            if not blocks.has(at):
                blocks[at] = [_make_block(lands, false), _make_block(tracks, true)]
                # Peaks reach over the square above them, so the blocks lie in reading order, however the player got here.
                var before := blocks.keys().filter(func(other: Vector2i) -> bool:
                    return other.y < at.y or (other.y == at.y and other.x < at.x)).size()
                lands.move_child(blocks[at][0], before)
                tracks.move_child(blocks[at][1], before)
            _show_block(blocks[at], at, _signature(at))

func _make_block(parent: Node, is_track: bool) -> Block:
    var block := Block.new()
    block.ground = self
    block.is_track = is_track
    parent.add_child(block)
    return block

func _show_block(pair: Array, at: Vector2i, known: PackedByteArray) -> void:
    for block: Block in pair:
        if block.at != at or block.known != known:
            block.at = at
            block.known = known
            block.position = Vector2(at * BLOCK) * SIDE
            block.queue_redraw()

## The signatures are worth reading again only after the player learned something, changed or loaded another campaign.
func _read_knowledge() -> void:
    var state = board.state
    var now := [state.get_instance_id(), state.match_seed, state.scenario_id, state.player, state._visible.get(state.player, {}).hash(),
        state._explored.get(state.player, {}).size()]
    if now == _knowledge:
        return
    if _knowledge.is_empty() or now.slice(0, 4) != _knowledge.slice(0, 4):
        _forget()
    _knowledge = now
    board.known_tower_spurs.clear()
    board.known_tower_sites.clear()
    var towers: Dictionary = state.known_towers(state.player)
    for tile: Vector2i in towers:
        var tower: Dictionary = towers[tile]
        if tower.get("variant", "") != "mountain":
            continue
        board.known_tower_sites[tile] = true
        for part: Vector2i in tower.get("spur_tiles", []):
            board.known_tower_spurs[part] = true
    _signatures.clear()

## Another campaign or another player's view: nothing drawn so far may be shown.
func _forget() -> void:
    for pair: Array in blocks.values():
        for block: Block in pair:
            block.queue_free()
    blocks.clear()
    painted.clear()
    if picture != null:
        overview.texture = null
        picture.queue_free()
        picture = null
        painters.clear()
    queue_redraw()
    mist.queue_redraw()

## What the drawing of a block depends on: the visibility of its squares and of those around it, and how far the bridges
## that cross it are known.
func _signature(at: Vector2i) -> PackedByteArray:
    if _signatures.has(at):
        return _signatures[at]
    var state = board.state
    var seen: Dictionary = state._visible.get(state.player, {})
    var explored: Dictionary = state._explored.get(state.player, {})
    var known := PackedByteArray()
    var from := at * BLOCK - Vector2i.ONE * REACH
    var side := BLOCK + REACH * 2
    known.resize(side * side)
    for y in side:
        for x in side:
            var tile := from + Vector2i(x, y)
            known[y * side + x] = 2 if seen.has(tile) else (1 if explored.has(tile) else 0)
            known[y * side + x] += 4 if board.known_tower_spurs.has(tile) else 0
            known[y * side + x] += 8 if board.known_tower_sites.has(tile) else 0
    for y in BLOCK:
        for x in BLOCK:
            var tile := at * BLOCK + Vector2i(x, y)
            if board._known_terrain(tile) == Terrain.ROAD:
                var axis: Vector2i = board._bridge_axis(tile)
                if axis != Vector2i.ZERO:
                    var span := _bridge_span(tile, axis)
                    known.append_array([span.position.x, span.position.y, span.size.x, span.size.y])
    _signatures[at] = known
    return known

## Paints the blocks that changed into the picture, a few in every frame, so zooming out never stops the game.
func _paint_picture() -> void:
    var state = board.state
    if picture == null:
        picture = SubViewport.new()
        picture.disable_3d = true
        picture.transparent_bg = true
        picture.size = state.map_size * PICTURE_CELL
        picture.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
        picture.render_target_update_mode = SubViewport.UPDATE_ONCE
        add_child(picture)
        painting = 0
        var canvas := Node2D.new()
        canvas.scale = Vector2.ONE * PICTURE_CELL / SIDE
        picture.add_child(canvas)
        for index in PICTURE_BATCH:
            painters.append([_make_block(canvas, false)])
        for index in PICTURE_BATCH:
            painters[index].append(_make_block(canvas, true))
        overview.texture = picture.get_texture()
    if painting > 0:
        return
    var unknown := PackedByteArray()  # a block without a known square stays mist
    unknown.resize((BLOCK + REACH * 2) * (BLOCK + REACH * 2))
    var waiting: Array[Vector2i] = []
    var count: Vector2i = (state.map_size + Vector2i.ONE * (BLOCK - 1)) / BLOCK
    for y in count.y:
        for x in count.x:
            var at := Vector2i(x, y)
            if painted.get(at, unknown) != _signature(at):
                waiting.append(at)
    if waiting.is_empty():
        return
    for index in PICTURE_BATCH:
        var used := index < waiting.size()
        for block: Block in painters[index]:
            block.visible = used
        if used:
            _show_block(painters[index], waiting[index], _signature(waiting[index]))
            painted[waiting[index]] = _signature(waiting[index])
    # The blocks draw themselves after this; only the frame after that can take their picture. Until it has, they stay.
    painting = 3
    set_process(true)

func _process(_delta: float) -> void:
    painting = maxi(painting - 1, 0) if picture != null else 0
    if painting == 2:
        picture.render_target_update_mode = SubViewport.UPDATE_ONCE
    elif painting == 0:
        set_process(false)
        board.queue_redraw()

# ---- drawing a block ---------------------------------------------------------------------------------------------
# Everything of one kind is drawn together. The renderer joins neighbours that share a picture into one command, which
# is most of the speed of the map.

func _tiles(block: Block) -> Array[Vector2i]:
    var tiles: Array[Vector2i] = []
    var from := block.at * BLOCK
    var limit: Vector2i = (from + Vector2i.ONE * BLOCK).min(board.state.map_size)
    for y in range(from.y, limit.y):
        for x in range(from.x, limit.x):
            tiles.append(Vector2i(x, y))
    return tiles

func _cell(block: Block, tile: Vector2i) -> Rect2:
    return Rect2(Vector2(tile - block.at * BLOCK) * SIDE, Vector2.ONE * SIDE)

func draw_land(block: Block) -> void:
    var state = board.state
    var remembered: Array[Rect2] = []
    var meadows := {}  # picture -> cells
    var shades: Array = []
    var details := {}  # picture -> places
    var tints := {"points": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array()}
    var rivers: Array = []  # [picture, cell, part]
    var others: Array = []  # squares painted from the terrain atlas
    var scenery: Array = []
    var grid := {Visibility.VISIBLE: PackedVector2Array(), Visibility.EXPLORED: PackedVector2Array(), Visibility.UNEXPLORED: PackedVector2Array()}
    var blends := {"points": PackedVector2Array(), "colors": PackedColorArray(), "uvs": PackedVector2Array(), "indices": PackedInt32Array()}
    for tile in _tiles(block):
        var cell := _cell(block, tile)
        var visibility: int = state.tile_visibility(state.player, tile) if state.terrain.has(tile) else Visibility.UNEXPLORED
        _outline(grid[visibility], cell)
        if visibility == Visibility.UNEXPLORED:
            continue
        if visibility == Visibility.EXPLORED:
            remembered.append(cell)
        var kind: int = state.terrain[tile]
        var meadow := true
        if kind == Terrain.WATER:
            meadow = _add_river(tile, cell, rivers)
        elif kind == Terrain.ROAD:
            var axis: Vector2i = board._bridge_axis(tile)
            if axis != Vector2i.ZERO:
                meadow = _add_bridged_river(tile, cell, axis, rivers)
        elif kind == Terrain.FOREST:
            var leafy := _field(Vector2(tile), GROUP_SPAN, 63) > 0.56
            scenery.append(["forest_leaf_grove" if leafy else "forest_fir_cluster", tile, cell, 0.12])
        elif kind == Terrain.MOUNTAINS:
            scenery.append(["mountain_clump", tile, cell, 0.22])
        elif kind != Terrain.GRASSLAND and kind != Terrain.HILLS:
            others.append([cell, kind])
            meadow = false
        if meadow:
            var ids := ArtAssets.group("meadow_ground")
            var id: String = ids[int(TerrainDecals.hash01(tile, 41) * float(ids.size())) % ids.size()]
            meadows.get_or_add(id, []).append(cell)
            _add_tint(tints, tile, cell)
            if kind == Terrain.GRASSLAND or kind == Terrain.HILLS:
                _add_details(tile, cell, kind, details)
        if GROUND_SHADES.has(kind):
            shades.append([cell, GROUND_SHADES[kind]])
        if kind in board.SOFT_TERRAIN:
            for direction: Vector2i in CARDINAL_DIRECTIONS:
                var neighbor: int = board._blend_neighbor(tile + direction, visibility)
                if neighbor >= 0 and neighbor != kind:
                    _add_blend(blends, cell, Vector2(direction), neighbor)
    for id: String in meadows:
        for cell: Rect2 in meadows[id]:
            block.draw_texture_rect(ArtAssets.texture(id), cell, false)
    if not tints.indices.is_empty():
        RenderingServer.canvas_item_add_triangle_array(block.get_canvas_item(), tints.indices, tints.points, tints.colors)
    for square: Array in others:
        block.draw_texture_rect_region(TERRAIN_ATLAS, square[0], Rect2(_atlas_origin(square[1]), Vector2.ONE * ATLAS_CELL))
    for shade: Array in shades:
        block.draw_rect(shade[0], shade[1])
    if not blends.indices.is_empty():
        RenderingServer.canvas_item_add_triangle_array(block.get_canvas_item(), blends.indices, blends.points, blends.colors, blends.uvs,
            PackedInt32Array(), PackedFloat32Array(), TERRAIN_ATLAS.get_rid())
    for id: String in details:
        for spot: Rect2 in details[id]:
            block.draw_texture_rect(ArtAssets.texture(id), spot, false)
    for river: Array in rivers:
        block.draw_texture_rect_region(river[0], river[1], river[2])
    for piece: Array in scenery:
        _draw_scenery(block, piece[0], piece[1], piece[2], piece[3])
    for cell in remembered:
        block.draw_rect(cell, REMEMBERED_SHADE)
    if block.get_viewport() == picture:
        return  # lines would only blur the small picture
    for shown: Array in [[Visibility.VISIBLE, Color(0.10, 0.14, 0.04, 0.16)], [Visibility.EXPLORED, Color(0.10, 0.14, 0.04, 0.10)], [Visibility.UNEXPLORED, FOG_CELL_LINE]]:
        if not grid[shown[0]].is_empty():
            block.draw_multiline(grid[shown[0]], shown[1], 1.0)

func _outline(lines: PackedVector2Array, cell: Rect2) -> void:
    var right := Vector2(cell.end.x, cell.position.y)
    var below := Vector2(cell.position.x, cell.end.y)
    lines.append_array([cell.position, right, right, cell.end, cell.end, below, below, cell.position])

## A smooth value from 0 to 1 that changes over about `span` squares. The same place of the same map always gives the same value.
func _field(at: Vector2, span: float, salt: int) -> float:
    var place := at / span
    var corner := Vector2i(place.floor())
    var part := place - Vector2(corner)
    part = part * part * (Vector2.ONE * 3.0 - part * 2.0)
    var from := corner + Vector2i.ONE * (int(board.state.match_seed) % 9973)
    var top := lerpf(TerrainDecals.hash01(from, salt), TerrainDecals.hash01(from + Vector2i.RIGHT, salt), part.x)
    var low := lerpf(TerrainDecals.hash01(from + Vector2i.DOWN, salt), TerrainDecals.hash01(from + Vector2i.ONE, salt), part.x)
    return lerpf(top, low, part.y)

## The color of open land at a corner of a square. Neighbours share their corners, so no edge shows.
func _land_tint(at: Vector2) -> Color:
    var land := _field(at, LAND_SPAN, 61)
    var tint := LUSH_TINT if land < 0.5 else SUNNY_TINT
    return Color(tint, tint.a * smoothstep(0.06, 0.30, absf(land - 0.5)))

func _add_tint(tints: Dictionary, tile: Vector2i, cell: Rect2) -> void:
    var first: int = tints.points.size()
    for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
        tints.points.append(cell.position + corner * SIDE)
        tints.colors.append(_land_tint(Vector2(tile) + corner))
    for index: int in [0, 1, 2, 0, 2, 3]:
        tints.indices.append(first + index)

## Small things on open land, in loose groups with empty ground between them. They keep to the sides of a square, clear of
## whoever stands in its middle.
func _add_details(tile: Vector2i, cell: Rect2, kind: int, details: Dictionary) -> void:
    var many := smoothstep(0.42, 0.72, _field(Vector2(tile), GROUP_SPAN, 62))
    var shore := _known_beside(tile, Terrain.WATER)
    var wood := _known_beside(tile, Terrain.FOREST)
    var likely := maxf(lerpf(0.16, 0.80, many), 0.45 if shore or wood or kind == Terrain.HILLS else 0.0)
    for index in 2:
        if TerrainDecals.hash01(tile, 42 + index * 10) >= (likely if index == 0 else 0.45 * many):
            continue
        var land := _field(Vector2(tile), LAND_SPAN, 61)
        var choice := LUSH_DETAILS if land < 0.40 else (SUNNY_DETAILS if land > 0.60 else PLAIN_DETAILS)
        if kind == Terrain.HILLS:
            choice = HILL_DETAILS
        elif index == 0 and shore:
            choice = REEDS
        elif index == 0 and wood:
            choice = EDGE_DETAILS
        var roll := TerrainDecals.hash01(tile, 45 + index * 10)
        for entry: Array in choice:
            roll -= entry[1]
            if roll < 0.0:
                if ArtAssets.file_exists(entry[0]):
                    var side := (TerrainDecals.hash01(tile, 43) + index * 0.5) * TAU
                    var spot := cell.get_center() + Vector2(cos(side), sin(side)) * SIDE * lerpf(0.22, 0.32, TerrainDecals.hash01(tile, 44 + index * 10))
                    var extent := Vector2.ONE * SIDE * float(entry[2])
                    details.get_or_add(entry[0], []).append(Rect2(spot - extent * 0.5, extent))
                break

func _known_beside(tile: Vector2i, kind: int) -> bool:
    return CARDINAL_DIRECTIONS.any(func(direction: Vector2i) -> bool: return board._known_terrain(tile + direction) == kind)

## Adds the picture of a water square. True when meadow banks show through it.
func _add_river(tile: Vector2i, cell: Rect2, rivers: Array) -> bool:
    var mask := _river_mask(tile)
    if not mask.is_empty() and ArtAssets.file_exists("river_" + mask):
        var texture := ArtAssets.texture("river_" + mask)
        rivers.append([texture, cell, Rect2(Vector2.ZERO, texture.get_size())])
        return true
    return _add_wide_river(tile, cell, rivers) or _add_open_water(cell, rivers)

## The river under a bridge. Banks are painted only where both sides along the bridge are known dry land.
func _add_bridged_river(tile: Vector2i, cell: Rect2, axis: Vector2i, rivers: Array) -> bool:
    if _add_wide_river(tile, cell, rivers):
        return true
    if board._is_known_dry(tile - axis) and board._is_known_dry(tile + axis):
        var texture := ArtAssets.texture("river_ew" if axis == Vector2i.DOWN else "river_ns")
        rivers.append([texture, cell, Rect2(Vector2.ZERO, texture.get_size())])
        return true
    return _add_open_water(cell, rivers)

## Which cell edges a river continues through. Unexplored or off-map neighbours count as connected so the art never
## depends on hidden terrain, and a bridge continues the river it spans. Returns "" for a lake interior.
func _river_mask(tile: Vector2i) -> String:
    var mask := ""
    for entry: Array in [[Vector2i.UP, "n"], [Vector2i.RIGHT, "e"], [Vector2i.DOWN, "s"], [Vector2i.LEFT, "w"]]:
        if board._known_terrain(tile + entry[0]) == -1 or board._is_known_wet(tile + entry[0]):
            mask += entry[1]
    return mask if mask.length() >= 1 and mask.length() <= 2 else ""

## A river two squares wide (the Extra Small crossing): one straight river illustration stretched across both rows, so
## the banks sit on the outer edges and the water runs through the middle instead of two parallel streams. Only known
## terrain decides the band. Returns false when the square is not one row of a two-wide straight band.
func _add_wide_river(tile: Vector2i, cell: Rect2, rivers: Array) -> bool:
    var wet: Callable = board._is_known_wet
    var known_side := func(at: Vector2i) -> bool: return board._known_terrain(at) != -1
    var north: bool = wet.call(tile + Vector2i.UP)
    var south: bool = wet.call(tile + Vector2i.DOWN)
    var east: bool = wet.call(tile + Vector2i.RIGHT)
    var west: bool = wet.call(tile + Vector2i.LEFT)
    if north != south and (east or west) and known_side.call(tile + Vector2i.UP) and known_side.call(tile + Vector2i.DOWN) \
            and not (wet.call(tile + Vector2i.UP * 2) if north else wet.call(tile + Vector2i.DOWN * 2)):
        var texture := ArtAssets.texture("river_ew")
        var extent := texture.get_size()
        rivers.append([texture, cell, Rect2(0.0, extent.y * 0.5 if north else 0.0, extent.x, extent.y * 0.5)])
        return true
    if east != west and (north or south) and known_side.call(tile + Vector2i.LEFT) and known_side.call(tile + Vector2i.RIGHT) \
            and not (wet.call(tile + Vector2i.LEFT * 2) if west else wet.call(tile + Vector2i.RIGHT * 2)):
        var texture := ArtAssets.texture("river_ns")
        var extent := texture.get_size()
        rivers.append([texture, cell, Rect2(extent.x * 0.5 if west else 0.0, 0.0, extent.x * 0.5, extent.y)])
        return true
    return false

## Open water without banks, cut from the middle of the river illustration so every water square shares one texture.
func _add_open_water(cell: Rect2, rivers: Array) -> bool:
    var texture := ArtAssets.texture("river_ew")
    var extent := texture.get_size()
    rivers.append([texture, cell, Rect2(0.0, extent.y * 0.28, extent.x, extent.y * 0.46)])
    return false

func _atlas_origin(kind: int) -> Vector2:
    @warning_ignore("integer_division")
    return Vector2(kind % 4, kind / 4) * ATLAS_CELL

## A soft edge where another kind of ground begins.
func _add_blend(blends: Dictionary, cell: Rect2, direction: Vector2, neighbor: int) -> void:
    var tangent := Vector2(-direction.y, direction.x)
    var outer := cell.get_center() + direction * SIDE / 2.0
    var half_edge := tangent * SIDE / 2.0
    var inset := direction * SIDE * TERRAIN_BLEND_WIDTH
    # Offset samples by half a texel so linear filtering never picks up a different atlas tile.
    var source := _atlas_origin(neighbor) + Vector2.ONE * ATLAS_CELL / 2.0
    var sample_edge := (ATLAS_CELL - 1.0) / 2.0
    var near := source - direction * sample_edge
    var side := tangent * sample_edge
    var far := near + direction * ATLAS_CELL * TERRAIN_BLEND_WIDTH
    var atlas := TERRAIN_ATLAS.get_size()
    _add_quad(blends, [outer - half_edge, outer + half_edge, outer + half_edge - inset, outer - half_edge - inset],
        Color(1.0, 1.0, 1.0, 0.5), Color(1.0, 1.0, 1.0, 0.0))
    blends.uvs.append_array([(near - side) / atlas, (near + side) / atlas, (far + side) / atlas, (far - side) / atlas])

## A quad whose first two corners have one color and whose last two have another.
func _add_quad(mesh: Dictionary, corners: Array, outer: Color, inner: Color) -> void:
    var start: int = mesh.points.size()
    mesh.points.append_array(corners)
    mesh.colors.append_array([outer, outer, inner, inner])
    mesh.indices.append_array([start, start + 1, start + 2, start, start + 2, start + 3])

## Scenery from the art manifest. Delivered artwork may overscan its cell (trees and peaks overlap neighbours); the
## temporary fallbacks fit the cell exactly. Variants are chosen from the tile so the map never flickers.
func _draw_scenery(block: Block, group_name: String, tile: Vector2i, cell: Rect2, overscan: float) -> void:
    var ids := ArtAssets.group(group_name)
    if ids.is_empty():
        return
    var id: String = ids[absi(tile.x * 7919 + tile.y * 104729) % ids.size()]
    var texture := ArtAssets.texture(id)
    if texture == null:
        return
    var grow := SIDE * overscan if ArtAssets.file_exists(id) else 0.0
    block.draw_texture_rect(texture, Rect2(cell.position - Vector2(grow, grow * 1.6), cell.size + Vector2(grow * 2.0, grow * 2.6)), false)

## Roads, then bridges, then the edge of the mist. Roads are drawn one layer at a time across every square, so the track is
## continuous: no square's darker border is ever painted over its neighbour's surface. Within a layer all strokes come
## before all round joints: the joints share one small texture, so they batch together.
func draw_tracks(block: Block) -> void:
    var state = board.state
    var roads: Array[Dictionary] = []
    var bridges: Array[Dictionary] = []
    var edges := {"points": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array()}
    var home := Rect2i(block.at * BLOCK, Vector2i.ONE * BLOCK)
    # A road that comes from another block is drawn from one square earlier. That covers its end there exactly, and the
    # border of the track never crosses its surface.
    var tiles := _tiles(block)
    for step in BLOCK:
        for beside: Vector2i in [Vector2i(step, -1), Vector2i(step, BLOCK), Vector2i(-1, step), Vector2i(BLOCK, step)]:
            if board._known_road_tile(home.position + beside):
                tiles.append(home.position + beside)
    for tile in tiles:
        if board._known_terrain(tile) == -1:
            continue
        var cell := _cell(block, tile)
        var inside := home.has_point(tile)
        if inside:
            _add_mist_edges(tile, cell, edges)
        if not board._known_road_tile(tile):
            continue
        var axis: Vector2i = board._bridge_axis(tile) if state.terrain[tile] == Terrain.ROAD else Vector2i.ZERO
        if axis != Vector2i.ZERO:
            if inside:
                bridges.append({"tile": tile, "cell": cell, "axis": axis})
            continue
        var visibility: int = state.tile_visibility(state.player, tile)
        var road := {"tile": tile, "cell": cell, "connections": board._known_road_connections(tile), "remembered": visibility == Visibility.EXPLORED,
            "inside": inside, "broad": 1.7 if block.get_viewport() == picture else 1.0,  # roads stay visible from far away
            "hub": cell.get_center() + Vector2(TerrainDecals.hash01(tile, 61) - 0.5, TerrainDecals.hash01(tile, 62) - 0.5) * SIDE * 0.10}
        # Where a seen square meets a remembered one, a round joint of either shade would bulge over the other as a dark
        # crescent: the two strokes simply meet on the shared edge.
        road.joints = road.connections.filter(func(direction: Vector2i) -> bool:
            var next: Vector2i = tile + direction
            if not inside and not home.has_point(next):
                return false
            var ends_here: bool = not board._known_road_tile(next) or (state.terrain.get(next, -1) == Terrain.ROAD and board._bridge_axis(next) != Vector2i.ZERO)
            return ends_here or state.tile_visibility(state.player, next) == visibility)
        if inside or road.connections.any(func(direction: Vector2i) -> bool: return home.has_point(tile + direction)):
            roads.append(road)
    for layer in 3:
        for road in roads:
            _draw_road_strokes(block, road, layer)
        for road in roads:
            _draw_road_joints(block, road, layer)
    if block.get_viewport() != picture:
        for road in roads:
            _draw_road_pebbles(block, road)
    for bridge in bridges:
        _draw_bridge(block, bridge)
    if not edges.indices.is_empty():
        RenderingServer.canvas_item_add_triangle_array(block.get_canvas_item(), edges.indices, edges.points, edges.colors)

## The squares of the bridge that crosses this square, as far as they are known, and the known banks at its ends.
func _bridge_span(tile: Vector2i, axis: Vector2i) -> Rect2i:
    var start := tile
    while board._known_terrain(start - axis) == Terrain.ROAD and board._bridge_axis(start - axis) == axis:
        start -= axis
    var length := 1
    while board._known_terrain(start + axis * length) == Terrain.ROAD and board._bridge_axis(start + axis * length) == axis:
        length += 1
    var banks := int(board._known_terrain(start - axis) != -1) + 2 * int(board._known_terrain(start + axis * length) != -1)
    return Rect2i(start, Vector2i(length, banks))

## One span per crossing. It reaches a little onto each known bank and never past the edge of what is known. A span that
## two blocks share is drawn whole by both, so neither covers a part of it.
func _draw_bridge(block: Block, bridge: Dictionary) -> void:
    var axis: Vector2i = bridge.axis
    var crossing := _bridge_span(bridge.tile, axis)
    var start := crossing.position
    var length := crossing.size.x
    var first_here: Vector2i = bridge.tile - axis
    if start != bridge.tile and first_here / BLOCK == block.at and first_here.x >= 0 and first_here.y >= 0:
        return  # drawn from an earlier square of this block
    var before := 0.25 if crossing.size.y & 1 else 0.0
    var after := 0.25 if crossing.size.y & 2 else 0.0
    var along := Vector2(axis)
    var corner: Vector2 = Vector2(start - block.at * BLOCK) * SIDE
    var span := Rect2(corner - along * SIDE * before, Vector2.ONE * SIDE + along * SIDE * (float(length - 1) + before + after))
    block.draw_texture_rect(ArtAssets.texture("bridge_ew" if axis == Vector2i.RIGHT else "bridge_ns"), span, false)

## The mist thins out over the first part of a known square instead of ending on a hard line. It depends only on which
## squares are known, never on what is hidden.
func _add_mist_edges(tile: Vector2i, cell: Rect2, edges: Dictionary) -> void:
    var dense := Color(TerrainDecals.MIST_DARK.lerp(TerrainDecals.MIST_LIGHT, 0.4), 0.85)
    for direction: Vector2i in CARDINAL_DIRECTIONS:
        var next := tile + direction
        if not board.state.terrain.has(next) or board._known_terrain(next) != -1:
            continue
        var outer := cell.get_center() + Vector2(direction) * SIDE * 0.5
        var half_edge := Vector2(-direction.y, direction.x) * SIDE * 0.5
        var inset := Vector2(direction) * SIDE * FOG_FEATHER
        _add_quad(edges, [outer - half_edge, outer + half_edge, outer + half_edge - inset, outer - half_edge - inset], dense, Color(dense, 0.0))

## One layer of a sandy dirt track (0 border, 1 body, 2 worn middle), drawn from the road topology: every arm runs from
## the square's centre to the midpoint of the shared edge, so neighbours always meet. Two-arm squares bend through a
## smooth curve and the centre carries a small deterministic wobble so a road never looks ruled.
func _draw_road_strokes(block: Block, road: Dictionary, layer: int) -> void:
    var center: Vector2 = road.cell.get_center()
    var hub: Vector2 = road.hub
    var connections: Array[Vector2i] = road.connections
    var color := _road_layer_color(layer, road.remembered)
    var width: float = _road_layer_width(layer) * road.broad
    if connections.size() == 2:
        var a := center + Vector2(connections[0]) * SIDE * 0.5
        var c := center + Vector2(connections[1]) * SIDE * 0.5
        var curve := PackedVector2Array()
        for step in 11:
            var t := float(step) / 10.0
            curve.append(a.lerp(hub, t).lerp(hub.lerp(c, t), t))
        block.draw_polyline(curve, color, width, true)
    else:
        for direction: Vector2i in connections:
            block.draw_line(center + Vector2(direction) * SIDE * 0.5, hub, color, width, true)

## Round joints where two squares meet, and at the centre of ends and junctions.
func _draw_road_joints(block: Block, road: Dictionary, layer: int) -> void:
    var color := _road_layer_color(layer, road.remembered)
    var radius: float = _road_layer_width(layer) * 0.5 * road.broad
    if road.connections.size() != 2 and road.inside:
        _draw_dot(block, road.hub, radius, color)
    for direction: Vector2i in road.joints:
        _draw_dot(block, road.cell.get_center() + Vector2(direction) * SIDE * 0.5, radius, color)

func _road_layer_width(layer: int) -> float:
    return SIDE * [0.315, 0.27, 0.1215][layer]

func _road_layer_color(layer: int, remembered: bool) -> Color:
    return _road_tone([ROAD_EDGE, ROAD_BODY, ROAD_LIGHT.lerp(ROAD_BODY, 0.45)][layer], remembered)

## A filled soft-edged circle as one textured quad.
func _draw_dot(block: Block, center: Vector2, radius: float, color: Color) -> void:
    var reach := radius * TerrainDecals.DOT_REACH
    block.draw_texture_rect(TerrainDecals.dot(), Rect2(center - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, color)

func _road_tone(color: Color, remembered: bool) -> Color:
    return color.lerp(Color(REMEMBERED_SHADE, 1.0), REMEMBERED_SHADE.a) if remembered else color

func _draw_road_pebbles(block: Block, road: Dictionary) -> void:
    var tile: Vector2i = road.tile
    var center: Vector2 = road.cell.get_center()
    var dark := Color(_road_tone(ROAD_EDGE.lerp(ROAD_BODY, 0.35), road.remembered), 0.8)
    var light := Color(_road_tone(ROAD_LIGHT.lightened(0.15), road.remembered), 0.8)
    var arms: Array[Vector2i] = road.connections
    for arm in arms.size():
        var direction := Vector2(arms[arm])
        var across := Vector2(-direction.y, direction.x)
        for pebble in 7:
            var salt := 100 + arm * 40 + pebble
            var spot: Vector2 = road.hub.lerp(center + direction * SIDE * 0.5, 0.15 + TerrainDecals.hash01(tile, salt) * 0.8)
            spot += across * (TerrainDecals.hash01(tile, salt + 10) - 0.5) * SIDE * 0.21
            _draw_dot(block, spot, SIDE * (0.008 + 0.010 * TerrainDecals.hash01(tile, salt + 20)), dark if pebble % 3 != 0 else light)
