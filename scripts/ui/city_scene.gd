extends Control

## The illustrated city (TAD v0.13 7.1): a tall painted town with one plot per building. Built plots are in full colour,
## available ones are cleared ground with a golden plus, work in progress stands in scaffolding and locked plots are grey
## with a padlock. Every plot is a button, so a tap acts on release and assistive technology can reach it.
signal building_selected(building: String)

const Construction = preload("res://scripts/core/construction.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
## Plot centres: x as a fraction of the stage, the row (0 at the keep, 3 at the gate) and a small nudge down in rows.
const LAYOUT := {
    "Town Hall": [0.18, 0, 0.10], "City Hall": [0.50, 0, 0.0], "Aerie": [0.83, 0, 0.06],
    "Barracks": [0.18, 1, 0.06], "Market": [0.51, 1, 0.0], "Archery Range": [0.83, 1, 0.04],
    "Stables": [0.18, 2, 0.02], "Tavern": [0.50, 2, 0.0], "Siege Workshop": [0.83, 2, 0.02],
    "City Walls": [0.50, 3, -0.03],
}
const ROWS := 4
## The same for a scene much wider than high (landscape iPad, desktop): two rows of five keep the buildings large.
const WIDE_LAYOUT := {
    "Town Hall": [0.11, 0, 0.06], "Barracks": [0.30, 0, 0.0], "City Hall": [0.50, 0, 0.0], "Market": [0.70, 0, 0.0], "Aerie": [0.89, 0, 0.04],
    "Stables": [0.11, 1, 0.0], "Archery Range": [0.30, 1, -0.02], "Tavern": [0.50, 1, 0.0], "Siege Workshop": [0.70, 1, -0.02], "City Walls": [0.89, 1, 0.0],
}
const WIDE_ROWS := 2
const WIDE_SHAPE := 1.35  # width over height; no phone in portrait reaches it
const HORIZON := 0.2  # where the ground starts in the backdrop

class Plot extends Button:
    var picture: TextureRect
    var works: Control
    var badge: StatusBadge
    var tag: Label
    var note: Label
    var status := "locked"
    var points := 1.0
    var room := Vector2(-1e6, 1e6)  # how far left and right the name may reach inside the scene

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_PASS
        for style: String in ["normal", "hover", "pressed", "disabled"]:
            add_theme_stylebox_override(style, StyleBoxEmpty.new())
        picture = CityUi.picture(null, 0, 0)
        add_child(picture)
        works = Control.new()
        works.mouse_filter = Control.MOUSE_FILTER_IGNORE
        works.draw.connect(_draw_works)
        add_child(works)
        badge = StatusBadge.make("locked", 1.0)
        add_child(badge)
        tag = CityUi.label("", 12, RavenTheme.INK, true)
        tag.add_theme_constant_override("shadow_offset_y", 0)
        tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        add_child(tag)
        note = CityUi.label("", 12, RavenTheme.CREAM, true)
        note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        add_child(note)
        button_down.connect(func() -> void: modulate = Color(1.3, 1.25, 1.1))
        button_up.connect(func() -> void: modulate = Color.WHITE)

    func arrange() -> void:
        var tag_height := 17.0 * points
        picture.position = Vector2(0, -0.10 * size.y)
        picture.size = Vector2(size.x, size.y * 1.10 - tag_height * 0.8)
        works.position = picture.position
        works.size = picture.size
        works.queue_redraw()
        tag.add_theme_font_size_override("font_size", int(12.0 * points))
        tag.reset_size()
        tag.position = Vector2(clampf((size.x - tag.size.x) * 0.5, room.x, maxf(room.x, room.y - tag.size.x)), size.y - tag.size.y)
        var side := (32.0 if status == "available" else 26.0) * points
        badge.size = Vector2(side, side)
        badge.position = picture.position + Vector2(picture.size.x * 0.5, picture.size.y * 0.56) - badge.size * 0.5
        note.add_theme_font_size_override("font_size", int(13.0 * points))
        note.reset_size()
        # Troops in reserve, or days left, hang just above the building's own name and never over it.
        note.position = Vector2((size.x - note.size.x) * 0.5, tag.position.y - note.size.y + 1.0 * points)
        if note.visible and (status == "built" or status != "available" and size.y < 95.0 * points):
            # A short window has no height to spare: the sign joins the words so the building behind stays visible.
            badge.size = Vector2.ONE * 18.0 * points
            note.position.x = clampf(note.position.x + 7.0 * points, room.x + 14.0 * points, maxf(room.x + 14.0 * points, room.y - note.size.x))
            badge.position = Vector2(note.position.x - 13.0 * points, note.position.y + (note.size.y - badge.size.y) * 0.5)
        elif note.visible:
            badge.position.y = minf(badge.position.y, note.position.y - side + 2.0 * points)

    func _draw_works() -> void:
        var area := works.size
        var center := Vector2(area.x * 0.5, area.y * 0.84)
        if status in ["available", "queued", "need_gold", "occupied"]:
            var ring := PackedVector2Array()
            for step in 33:
                ring.append(center + Vector2(cos(step * TAU / 32.0) * area.x * 0.40, sin(step * TAU / 32.0) * area.y * 0.15))
            works.draw_colored_polygon(ring.slice(0, 32), Color(0.16, 0.11, 0.05, 0.45))
            var gold := RavenTheme.BRASS_LIGHT if status == "available" else Color(RavenTheme.PARCHMENT_DARK, 0.55)
            for step in range(0, 32, 2):
                works.draw_line(ring[step], ring[step + 1], gold, 2.4 * points, true)
        elif status == "building":
            var wood := Color("a9793f")
            var left := area.x * 0.5 - area.y * 0.56
            var right := area.x * 0.5 + area.y * 0.56
            var bottom := area.y * 0.93
            var top := area.y * 0.16
            for pole in 5:
                var x := lerpf(left, right, pole / 4.0)
                works.draw_line(Vector2(x + points, top), Vector2(x + points, bottom), Color(0, 0, 0, 0.45), 3.0 * points)
                works.draw_line(Vector2(x, top), Vector2(x, bottom), wood, 2.4 * points)
            for level in 3:
                var y := lerpf(top, bottom, 0.12 + level * 0.32)
                works.draw_line(Vector2(left - 4.0 * points, y + points), Vector2(right + 4.0 * points, y + points), Color(0, 0, 0, 0.45), 4.0 * points)
                works.draw_line(Vector2(left - 4.0 * points, y), Vector2(right + 4.0 * points, y), wood.lightened(0.2), 3.2 * points)
                if level < 2:
                    var step := (right - left) / 4.0
                    works.draw_line(Vector2(left + step * (level * 3), y), Vector2(left + step * (level * 3 + 1), y + (bottom - top) * 0.32), wood, 1.8 * points)

var city: Dictionary = {}
var state
var plots: Dictionary = {}
var stage := Rect2()

func _ready() -> void:
    clip_contents = true
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    for building: String in LAYOUT:
        var plot := Plot.new()
        plot.name = "Plot" + building.replace(" ", "")
        plot.pressed.connect(func() -> void: building_selected.emit(building))
        add_child(plot)
        plots[building] = plot
    resized.connect(_layout)
    CityUi.on_resize(self, _layout)

func show_city(game_state, site: Dictionary) -> void:
    state = game_state
    city = site
    for building: String in plots:
        var plot: Plot = plots[building]
        var now := CityUi.building_state(state, city, building)
        plot.status = now.id
        plot.picture.texture = CityUi.building_art(building, site.get("civilization", "Human"))
        plot.picture.material = CityUi.grey_material() if now.id == "locked" else null
        plot.picture.modulate = {"built": Color.WHITE, "building": Color(0.86, 0.80, 0.72, 0.8), "locked": Color(1, 1, 1, 0.85)}.get(now.id, Color(0.75, 0.70, 0.60, 0.40))
        plot.badge.visible = now.id != "built"
        plot.badge.status_id = CityUi.BADGES[now.id]
        plot.tag.text = building
        var quiet: bool = now.id == "locked"
        var parchment := CityUi.box(Color("b9ae96") if quiet else RavenTheme.PARCHMENT, RavenTheme.BRASS_DARK, 1, 5, 1.0)
        parchment.content_margin_left = 8.0
        parchment.content_margin_right = 8.0
        plot.tag.add_theme_stylebox_override("normal", parchment)
        var troop := CityUi.troop_of(building)
        plot.note.text = ""
        var spoken := "%s, %s" % [building, now.text]
        if now.id == "building":
            plot.note.text = CityUi.days_text(CityUi.days_left(state, city))
        elif now.id != "built":
            plot.note.text = tr("Build") if now.id == "available" else now.text
        elif not troop.is_empty():
            var reserve := int(city.get("production", {}).get(troop, {}).get("reserve", 0))
            plot.note.text = tr("%d ready") % reserve
            spoken += ", %d %s in reserve" % [reserve, SettlementSummary.troop_name(troop, city.civilization)]
        var hiring: bool = building == "Tavern" and now.id == "built" and CityUi.can_hire(state, city)
        if hiring:
            plot.badge.visible = true
            plot.badge.status_id = "visitor"
            plot.note.text = tr("Hire a hero")
            spoken += ", " + tr("a hero can be hired")
        plot.note.visible = not plot.note.text.is_empty()
        var empty_reserve: bool = now.id == "built" and plot.note.text.begins_with("0 ")
        plot.note.add_theme_color_override("font_color", RavenTheme.INK if hiring else CityUi.MUTED if empty_reserve else RavenTheme.CREAM)
        var fill: Color = {"available": Color("5a3d0c"), "locked": Color("33353a"), "need_gold": Color("5b2a1a"), "queued": Color("3a3222")}.get(now.id, RavenTheme.BRASS_LIGHT if hiring else RavenTheme.NAVY)
        var pill := CityUi.box(fill, RavenTheme.BRASS_DARK if empty_reserve or now.id in ["locked", "queued"] else RavenTheme.BRASS, 2, 9, 1.0)
        pill.content_margin_left = 8.0
        pill.content_margin_right = 8.0
        plot.note.add_theme_stylebox_override("normal", pill)
        plot.accessibility_name = spoken
    _layout()

const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")

func status_of(building: String) -> String:
    return CityUi.building_state(state, city, building).id if not city.is_empty() else "locked"

func _layout() -> void:
    if not is_inside_tree():
        return
    var points := CityUi.unit(self)
    custom_minimum_size.y = (400.0 if CityUi.shallow(self) else 290.0) * points
    # On a wide window the town keeps a sensible width in the middle.
    var wide := minf(size.x, size.y * 1.9)
    stage = Rect2((size.x - wide) * 0.5, 0, wide, size.y)
    var ground := _backdrop_rect().position.y + _backdrop_rect().size.y * HORIZON * 0.92
    var wide_shape := size.x > size.y * WIDE_SHAPE
    if not wide_shape:  # the sky keeps room for the world map in a corner
        ground = maxf(ground, 57.0 * points)
    var spots := WIDE_LAYOUT if wide_shape else LAYOUT
    var row_height := (size.y - ground) / (WIDE_ROWS if wide_shape else ROWS)
    for building: String in plots:
        var spot: Array = spots[building]
        var plot: Plot = plots[building]
        plot.points = points
        plot.size = Vector2(wide * (0.2 if wide_shape else 0.325), row_height - 3.0 * points)
        plot.position = Vector2(stage.position.x + wide * spot[0] - plot.size.x * 0.5, ground + (spot[1] + spot[2] * 0.6) * row_height)
        plot.position.y = minf(plot.position.y, size.y - plot.size.y - 3.0 * points)
        plot.room = Vector2(3.0 * points, size.x - 3.0 * points) - Vector2.ONE * plot.position.x
        plot.arrange()
    queue_redraw()

## The largest square between `least` and `most` points that lies in an upper corner clear of every building, its sign and
## its name; empty if there is none.
func free_corner(least: float, most: float) -> Rect2:
    var points := CityUi.unit(self)
    var taken: Array[Rect2] = []
    for plot: Plot in plots.values():
        var art := plot.picture.texture
        var box := Rect2(plot.picture.position, plot.picture.size)
        if art != null:
            var drawn := art.get_size() * minf(box.size.x / art.get_width(), box.size.y / art.get_height())
            box = Rect2(box.get_center() - drawn * 0.5, drawn)
        for part: Rect2 in [box, plot.badge.get_rect() if plot.badge.visible else box, plot.note.get_rect() if plot.note.visible else box, plot.tag.get_rect()]:
            taken.append(Rect2(plot.position + part.position, part.size).grow(2.0 * points))
    var side := most
    while side >= least:
        for right: bool in [true, false]:
            var corner := Rect2(Vector2(size.x - (side + 4.0) * points if right else 4.0 * points, 4.0 * points), Vector2.ONE * side * points)
            if not taken.any(func(other: Rect2) -> bool: return other.intersects(corner)):
                return corner
        side -= 4.0
    return Rect2()

func _backdrop_rect() -> Rect2:
    var texture := ArtAssets.texture("city_backdrop_human")
    var ratio := texture.get_height() / float(texture.get_width()) if texture != null else 1.5
    var high := maxf(stage.size.x * ratio, size.y)
    # A short window loses some sky rather than ground.
    return Rect2(stage.get_center().x - high / ratio * 0.5, -minf(high - size.y, high * 0.09), high / ratio, high)

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), RavenTheme.WOOD_DARK)
    var texture := ArtAssets.texture("city_backdrop_orc" if city.get("civilization", "Human") == "Orc" else "city_backdrop_human")
    if texture != null:
        draw_texture_rect(texture, _backdrop_rect(), false)
