class_name CityUi
extends RefCounted

## Shared pieces of the city screen (TAD v0.13 7.1): point sizes, building art, and the state of a building in the words
## the screen uses. States come from Construction.status; nothing here decides a rule.

const Construction = preload("res://scripts/core/construction.gd")
const Production = preload("res://scripts/core/production.gd")
const Economy = preload("res://scripts/core/economy.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

const GOOD := Color("8fd694")
const BLUE := Color("8ec1ff")
const SHORT := Color("ff9d7a")
const MUTED := Color("b9ab90")
const COIN = preload("res://assets/ui/hud-gold.svg")

## The StatusBadge shown for each state; every state has its own shape, so colour is never the only signal.
const BADGES := {"built": "built", "available": "plus", "queued": "queued", "building": "building",
    "locked": "locked", "need_gold": "need_gold", "occupied": "occupied"}
const COLORS := {"built": GOOD, "available": RavenTheme.BRASS_LIGHT, "queued": RavenTheme.PARCHMENT_DARK, "building": BLUE,
    "locked": MUTED, "need_gold": SHORT, "occupied": MUTED}

static var _grey: ShaderMaterial

## Logical pixels per CSS point on this phone, so sizes below read as points.
static func unit(node: Node) -> float:
    return UiStyle.touch_px(node) / 44.0

## Narrower than an iPhone SE's 375 points: rows stack and pictures shrink.
static func narrow(node: Node) -> bool:
    return node.get_viewport().get_visible_rect().size.x / unit(node) < 360.0

## Landscape phones and small desktop windows: controls share rows so the content keeps its height.
static func shallow(node: Node) -> bool:
    return node.get_viewport().get_visible_rect().size.y / unit(node) < 500.0

## The area Safari's bars leave on an iPhone 14 (664 points) and anything shorter: rows close up so five troops fit.
static func compact(node: Node) -> bool:
    return node.get_viewport().get_visible_rect().size.y / unit(node) < 720.0

## Raises every smaller label and button under `root` to a readable size; larger text keeps its own.
static func readable(root: Node, points: float, smallest := 14.0) -> void:
    var size := int(smallest * points)
    for node: Node in root.find_children("*", "Control", true, false):
        if (node is Label or node is Button) and node.get_theme_font_size("font_size") < size:
            node.add_theme_font_size_override("font_size", size)

static func building_art(building: String, civilization: String) -> Texture2D:
    return ArtAssets.texture("building_%s_%s" % [building.to_lower().replace(" ", "_"), "orc" if civilization == "Orc" else "human"])

static func grey_material() -> ShaderMaterial:
    if _grey == null:
        var shader := Shader.new()
        shader.code = "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); float l = dot(c.rgb, vec3(0.3, 0.59, 0.11)); COLOR = vec4(vec3(0.50, 0.53, 0.60) * l + 0.04, c.a); }"
        _grey = ShaderMaterial.new()
        _grey.shader = shader
    return _grey

## The engine's status of `building`, with the single construction slot taken out: another project is announced once, in
## the construction status, and every other building keeps its own state plus the day its work could begin.
static func building_state(state, city: Dictionary, building: String) -> Dictionary:
    var gold: int = state.factions[state.player].gold
    var result: Dictionary = Construction.status(city, building, gold)
    result.begins = 0
    if result.id == "busy":
        var free_slot: Dictionary = city.duplicate()
        free_slot.erase("pending_construction")
        result = Construction.status(free_slot, building, gold)
        result.begins = int(city.pending_construction.completes_day)
        if result.id == "available":
            result.id = "queued"
    elif result.id == "locked" and city.has("pending_construction"):
        result.begins = int(city.pending_construction.completes_day)
    var text := ""
    match result.id:
        "built": text = "Built"
        "available": text = "Available"
        "queued": text = "From Day %d" % result.begins
        "building": text = days_text(days_left(state, city)) + " left"
        "need_gold": text = "%d gold short" % (int(Construction.BUILDINGS[building].cost) - gold)
        "occupied": text = "Paused"
        _: text = "Locked"
    result.text = text
    return result

static func days_left(state, city: Dictionary) -> int:
    return maxi(0, int(city.get("pending_construction", {}).get("completes_day", state.day)) - int(state.day))

static func days_text(days: int) -> String:
    return "%d day%s" % [days, "" if days == 1 else "s"]

## How many buildings the engine would let the player start right now.
static func startable(state, city: Dictionary) -> int:
    var count := 0
    for building: String in Construction.BUILDINGS:
        if state.construction_restriction(state.player, city.tile, building).is_empty():
            count += 1
    return count

static func reserve_total(city: Dictionary) -> int:
    var total := 0
    for troop: String in city.get("production", {}):
        total += int(city.production[troop].get("reserve", 0))
    return total

## Whether the player can pay for and hire a hero in this city's Tavern right now.
static func can_hire(state, city: Dictionary) -> bool:
    return city.get("buildings", []).has("Tavern") and not state.tavern_status(state.player, city.tile).get("candidates", []).is_empty() \
        and state.hero_recruitment_restriction(state.player, city.tile).is_empty()

static func troop_of(building: String) -> String:
    for troop: String in Production.LINES:
        if Production.LINES[troop].building == building:
            return troop
    return ""

## "1 Archer", "1 Spearman"; plural names stay as they are for other counts.
static func counted(plural: String, count: int) -> String:
    if count != 1:
        return plural
    if plural.ends_with("Cyclopes"):
        return plural.trim_suffix("es") + "s"
    return plural.trim_suffix("men") + "man" if plural.ends_with("men") else plural.trim_suffix("s")

static func label(text: String, size: float, color := RavenTheme.CREAM, bold := false) -> Label:
    var made := Label.new()
    made.text = text
    made.mouse_filter = Control.MOUSE_FILTER_IGNORE
    made.add_theme_font_size_override("font_size", int(size))
    made.add_theme_color_override("font_color", color)
    if bold:
        made.add_theme_font_override("font", RavenTheme.body_font(true))
    return made

static func picture(texture: Texture2D, wide: float, high: float) -> TextureRect:
    var made := TextureRect.new()
    made.texture = texture
    made.custom_minimum_size = Vector2(wide, high)
    made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    made.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return made

static func price(amount: int, size: float, affordable := true) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", int(size * 0.25))
    row.add_child(picture(COIN, size * 1.15, size * 1.15))
    row.add_child(label(str(amount), size, RavenTheme.BRASS_LIGHT if affordable else SHORT, true))
    return row

static func box(fill: Color, border: Color, width: int, radius: int, margin: float) -> StyleBoxFlat:
    var made := StyleBoxFlat.new()
    made.bg_color = fill
    made.border_color = border
    made.set_border_width_all(width)
    made.set_corner_radius_all(radius)
    made.set_content_margin_all(margin)
    return made

static func clear(parent: Node) -> void:
    for child: Node in parent.get_children():
        parent.remove_child(child)
        child.queue_free()

## Calls `action` whenever the window changes size while `node` is alive.
static func on_resize(node: Control, action: Callable) -> void:
    node.get_window().size_changed.connect(action)
    node.tree_exiting.connect(func() -> void:
        if node.get_window() != null and node.get_window().size_changed.is_connected(action):
            node.get_window().size_changed.disconnect(action), CONNECT_ONE_SHOT)
