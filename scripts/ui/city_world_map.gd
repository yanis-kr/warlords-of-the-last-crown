extends Button

## The world in City Management (TAD v0.15 9.3): one pixel for each square the player knows, and the player's own cities.
## Small, a tap asks for the large one (`pressed`); large, a tap chooses the nearest own city.
signal city_chosen(gate: Vector2i)

const Movement = preload("res://scripts/core/movement.gd")
const Terrain = Movement.Terrain
const Visibility = preload("res://scripts/core/game_state.gd").Visibility
const MIST := Color("1b2430")
const REMEMBERED := Color(0.04, 0.07, 0.11, 0.45)
const LAND := {
    Terrain.GRASSLAND: Color("6c8a3c"), Terrain.ROAD: Color("c9a469"), Terrain.FOREST: Color("3a5f2e"), Terrain.HILLS: Color("94804a"),
    Terrain.SWAMP: Color("5d6845"), Terrain.SNOW: Color("dfe6ea"), Terrain.MOUNTAINS: Color("84807a"), Terrain.WATER: Color("41769a"),
}
const REACH := 22.0  # points around a city that still mean it

var state
var gate := Vector2i(-1, -1)
var large := false
var cities: Array = []
var picture: Image
var drawings := 0  # how often the land was drawn, for the tests
var _texture: ImageTexture
var _known := []
var _pressed_at := Vector2.ZERO
var _tapped := Vector2.ZERO

func _init() -> void:
    for style: String in ["normal", "hover", "pressed", "disabled"]:
        add_theme_stylebox_override(style, StyleBoxEmpty.new())
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    pressed.connect(_choose)
    resized.connect(_arrange)

func show_world(game_state, tile: Vector2i) -> void:
    state = game_state
    gate = tile
    cities = state.settlement_roster(state.player, state.player)
    accessibility_name = "" if large else tr("World map: where %s lies") % state.settlement_name(state.settlement_at(gate))
    tooltip_text = accessibility_name
    var known := [state.get_instance_id(), state.player, state.map_size, state.terrain.hash(),
        state._explored.get(state.player, {}).hash(), state._visible.get(state.player, {}).hash()]
    if known != _known:
        _known = known
        _draw_land()
    if large:
        _name_cities()
    _arrange()

func _draw_land() -> void:
    drawings += 1
    var wide: int = state.map_size.x
    var pixels := PackedByteArray()
    pixels.resize(wide * state.map_size.y * 3)
    for y: int in state.map_size.y:
        for x in wide:
            var tile := Vector2i(x, y)
            var color := MIST
            var seen: int = state.tile_visibility(state.player, tile)
            if seen != Visibility.UNEXPLORED and state.terrain.has(tile):
                color = LAND.get(state.terrain[tile], MIST)
                if seen == Visibility.EXPLORED:
                    color = color.blend(REMEMBERED)
            var at := (y * wide + x) * 3
            pixels[at] = color.r8
            pixels[at + 1] = color.g8
            pixels[at + 2] = color.b8
    picture = Image.create_from_data(wide, state.map_size.y, false, Image.FORMAT_RGB8, pixels)
    _texture = ImageTexture.create_from_image(picture)

## The land in its true proportions, in the middle of the control.
func land_rect() -> Rect2:
    if state == null:
        return Rect2()
    var edge := 2.0 * CityUi.unit(self)
    var room := size - Vector2.ONE * edge * 2.0
    var side := minf(room.x / state.map_size.x, room.y / state.map_size.y)
    var land := Vector2(state.map_size) * side
    return Rect2((size - land) * 0.5, land)

func spot(tile: Vector2i) -> Vector2:
    var land := land_rect()
    return land.position + (Vector2(tile) + Vector2.ONE * 0.5) * land.size / Vector2(state.map_size)

## The own city meant by a tap: the nearest one within reach of a finger, or (-1, -1).
func city_near(at: Vector2) -> Vector2i:
    var best := Vector2i(-1, -1)
    var closest := REACH * CityUi.unit(self) * sqrt(2.0)
    for city: Vector2i in cities:
        var away := (spot(city) - at).abs()
        if maxf(away.x, away.y) <= REACH * CityUi.unit(self) and away.length() <= closest:
            closest = away.length()
            best = city
    return best

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton or event is InputEventScreenTouch:
        _tapped = event.position
        if event.pressed:
            _pressed_at = event.position

func _choose() -> void:
    var city := city_near(_tapped) if large else Vector2i(-1, -1)
    if city != Vector2i(-1, -1) and city == city_near(_pressed_at):  # not a finger that slid here from elsewhere
        city_chosen.emit(city)

## A button for each city, for the keyboard and the screen reader. The map itself takes the taps, so that where two
## cities lie close together the nearer one is meant.
func _name_cities() -> void:
    focus_mode = Control.FOCUS_NONE
    for old: Node in get_children():
        remove_child(old)
        old.queue_free()
    for city: Vector2i in cities:
        var button := Button.new()
        button.name = "WorldCity%d_%d" % [city.x, city.y]
        button.accessibility_name = state.settlement_name(state.settlement_at(city)) + (", " + tr("shown") if city == gate else "")
        button.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.set_meta("city", city)
        for style: String in ["normal", "hover", "pressed", "disabled"]:
            button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
        button.pressed.connect(func() -> void: city_chosen.emit(city))
        add_child(button)

func _arrange() -> void:
    if state != null and is_inside_tree():
        for button: Node in get_children():
            if button.has_meta("city"):
                button.size = Vector2.ONE * REACH * 2.0 * CityUi.unit(self)
                button.position = (spot(button.get_meta("city")) - button.size * 0.5).clamp(Vector2.ZERO, (size - button.size).max(Vector2.ZERO))
    queue_redraw()

func _draw() -> void:
    if state == null or _texture == null:
        return
    var points := CityUi.unit(self)
    var land := land_rect()
    draw_rect(land.grow(2.0 * points), RavenTheme.BRASS)
    draw_texture_rect(_texture, land, false)
    var scale_of := 1.7 if large else 1.0
    for city: Vector2i in cities:
        if city != gate:
            var box := Rect2(spot(city), Vector2.ZERO).grow(2.6 * scale_of * points)
            draw_rect(box.grow(1.2 * points), Color("20150c"))
            draw_rect(box, RavenTheme.CREAM)
    if cities.has(gate):  # larger and a diamond, so it is not told by its color alone
        for part: Array in [[6.6, Color("20150c")], [4.8, Color("ffcf3f")]]:
            var reach: float = part[0] * scale_of * points
            var at := spot(gate)
            draw_colored_polygon(PackedVector2Array([at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)]), part[1])
    if large:
        _draw_names(points, land)

## The names stand under the cities; one that would cover another name is left out, never that of the city shown.
func _draw_names(points: float, land: Rect2) -> void:
    var font := get_theme_font("font")
    var high := int(13 * points)
    var taken: Array[Rect2] = []
    var order := cities.filter(func(city: Vector2i) -> bool: return city != gate)
    if cities.has(gate):
        order.push_front(gate)
    for city: Vector2i in order:
        var text: String = state.settlement_name(state.settlement_at(city))
        var needs := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high) + Vector2(8, 2) * points
        var at := spot(city)
        var box := Rect2(at + Vector2(-needs.x * 0.5, 13 * points), needs)
        if box.end.y > land.end.y:
            box.position.y = at.y - 13 * points - needs.y
        box.position.x = clampf(box.position.x, land.position.x, maxf(land.position.x, land.end.x - needs.x))
        if taken.any(func(other: Rect2) -> bool: return other.intersects(box)):
            continue
        taken.append(box)
        draw_rect(box, Color(0.08, 0.05, 0.03, 0.82))
        draw_string(font, box.position + Vector2(4 * points, points + font.get_ascent(high)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, high,
            Color("ffd75e") if city == gate else RavenTheme.CREAM)
