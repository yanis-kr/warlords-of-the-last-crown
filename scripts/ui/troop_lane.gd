class_name TroopLane
extends VBoxContainer

## One side of a troop exchange (#888): a hero or a garrison in seven places, the figure and six troops. The line above
## names the leadership in use and the power, the same way for both. Every picture wears the map's movement frame. The
## lane draws and reports; LaneMoves decides what a tap, a hold or a drop does.
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const MovementRing = preload("res://scripts/ui/movement_ring.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Battle = preload("res://scripts/core/battle.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const TROOP_PLACES := 6
const FIGURE := "@"
const EVERYONE := "all"

class Cell extends Button:
    var key := ""  # a troop, "" for a free place, FIGURE for the hero or the castle
    var art: Texture2D
    var count := 0
    var moves := ""
    var arriving := 0
    var ring: Dictionary = {}
    var chosen := false:
        set(value):
            chosen = value
            queue_redraw()
    var target := false:
        set(value):
            target = value
            queue_redraw()
    var points := 1.0

    func _init() -> void:
        focus_mode = Control.FOCUS_ALL
        for look: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
            add_theme_stylebox_override(look, StyleBoxEmpty.new())
        add_theme_stylebox_override("focus", CityUi.box(Color.TRANSPARENT, RealmUi.TEXT, 2, 6, 0))

    func _draw() -> void:
        var frame := Rect2(Vector2.ZERO, size).grow(-1.5 * points)
        var filled := key != "" or arriving > 0
        draw_style_box(CityUi.box(Color("0c1630") if filled else Color(0.05, 0.07, 0.12, 0.5), Color("3b4356"), maxi(1, int(points)), int(4 * points), 0), frame)
        var line := 3.0 * points
        if art != null:
            draw_texture_rect(art, _cover(frame.grow(-line)), false, Color.WHITE if count > 0 or key == FIGURE else Color(1, 1, 1, 0.55))
        if not ring.is_empty():
            MovementRing.draw(self, frame.get_center(), minf(frame.size.x, frame.size.y) / 2.0, ring, line)
        if target or chosen:
            var color := RealmUi.GOLD if chosen else RealmUi.GOOD
            draw_style_box(CityUi.box(Color(color, 0.16), color, int((3.0 if chosen else 2.0) * points), int(4 * points), 0), frame.grow(points))
        if moves != "":
            var face := RavenTheme.body_font(true)
            var scale := maxi(1, int(12 * points))
            var extent := face.get_string_size(moves, HORIZONTAL_ALIGNMENT_LEFT, -1, scale).x
            var corner := frame.position + Vector2.ONE * line
            draw_rect(Rect2(corner, Vector2(extent + 5 * points, 15 * points)), Color(0, 0, 0, 0.85))
            draw_string(face, corner + Vector2(2, 12) * points, moves, HORIZONTAL_ALIGNMENT_LEFT, -1, scale, RealmUi.GOLD)
        var text := ""
        if count > 0:
            text = str(count)
        if arriving > 0:
            text += "+%d" % arriving
        if text.is_empty():
            return
        var font := RavenTheme.body_font(true)
        var font_size := int(14 * points)
        var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
        var badge := Rect2(frame.end - Vector2(width + 9 * points, 20 * points), Vector2(width + 6 * points, 17 * points))
        draw_style_box(CityUi.box(Color(0, 0, 0, 0.82), Color.TRANSPARENT, 0, int(4 * points), 0), badge)
        draw_string(font, badge.position + Vector2(3 * points, 13.5 * points), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
            RealmUi.GOOD if arriving > 0 else Color.WHITE)

    # Square pictures stay whole; the frame is square as well.
    func _cover(rect: Rect2) -> Rect2:
        var side := minf(rect.size.x, rect.size.y)
        return Rect2(rect.get_center() - Vector2(side, side) / 2.0, Vector2(side, side))

## A place was tapped or held: a troop, "" or FIGURE.
signal tapped(key: String)
signal pressed_down(key: String)

var side: Variant = 0  # a hero's ID, the gate of a city, or EVERYONE
var lane: Dictionary = {}
var heading: Label
var leadership: Label
var power: Label
var troops: SlotRow
## [{control, item, art}] for the drag.
var sources: Array = []
var figure: Cell

func _init() -> void:
    var head := HBoxContainer.new()
    head.name = "Head"
    add_child(head)
    heading = CityUi.label("", 14, RealmUi.GOLD, true)
    heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(heading)
    power = CityUi.label("", 14)
    head.add_child(power)
    leadership = CityUi.label("", 14)
    head.add_child(leadership)
    troops = SlotRow.new()
    troops.name = "Places"
    troops.gap = 0.0
    troops.caption_height = 0.0
    troops.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    add_child(troops)
    resized.connect(_fit_heading)

# On a narrow lane the name and both numbers stay whole in smaller letters.
func _fit_heading() -> void:
    var points := CityUi.unit(self)
    var letters := int((12 if size.x < 345.0 * points else 14) * points)
    if heading.get_theme_font_size("font_size") != letters:
        for label: Label in [heading, power, leadership]:
            label.add_theme_font_size_override("font_size", letters)

func is_garrison() -> bool:
    return side is Vector2i

func cell(key: String) -> Cell:
    for place: Cell in troops.get_children():
        if place.key == key:
            return place
    return null

## `arriving` is what an order would add; `everyone` lists the sides that the read-only sum counts.
func show_side(state, shown: Variant, arriving := {}, everyone: Array = []) -> void:
    side = shown
    var points := CityUi.unit(self)
    add_theme_constant_override("separation", int(2 * points))
    get_node("Head").add_theme_constant_override("separation", int(8 * points))
    _fit_heading()
    troops.tile_size = Vector2.ONE * ceilf(64.0 * points)
    CityUi.clear(troops)
    sources.clear()
    var origins := {}
    var picture: Texture2D = null
    var name_of := ""
    if is_same(side, EVERYONE):
        lane = _sum(state, everyone)
        name_of = tr("Everyone here")
    else:
        lane = state.lane(state.player, side)
        if lane.is_empty():
            hide()
            return
        if is_garrison():
            name_of = tr("Garrison")
            picture = ArtAssets.settlement_thumbnail(state, side)
            origins = state.garrison_origins(state.settlement_at(side))
        else:
            name_of = lane.hero.name
            picture = HeroPresentation.portrait(lane.hero, state.factions[state.player].civilization)
            origins = state.army_origins(state.factions[state.player].armies[lane.army])
    show()
    heading.text = name_of
    power.text = tr("Power %d") % lane.power
    var used: int = lane.used + Movement.leadership_used(arriving)
    leadership.text = tr("Leadership %d") % used if is_same(side, EVERYONE) else tr("Leadership %d / %d") % [used, lane.capacity]
    leadership.add_theme_color_override("font_color", RealmUi.BAD if not is_same(side, EVERYONE) and used > lane.capacity else RealmUi.TEXT)
    figure = _place(FIGURE, picture, 0, 0, points)
    figure.disabled = is_same(side, EVERYONE)
    figure.accessibility_name = name_of
    if lane.movement.has("hero"):
        _frame(figure, lane.movement.hero)
        figure.accessibility_name = "%s, %s" % [name_of, tr("%s moves left") % MovementFormat.from_units(lane.movement.hero)]
    var kinds := {}
    for counts: Dictionary in [lane.troops, arriving]:
        for troop: String in counts:
            if counts[troop] > 0:
                kinds[troop] = true
    for troop: String in ArtAssets.ranked(kinds.keys()):
        var count: int = lane.troops.get(troop, 0)
        var cohort: Dictionary = origins.get(troop, {})
        var place := _place(troop if count > 0 else "", SettlementTroopSlots.portrait_for(troop, SettlementTroopSlots.dominant_origin(cohort)),
            count, arriving.get(troop, 0), points)
        place.set_meta("troop", troop)
        var words := "%s: %d %s" % [name_of, count, CityUi.counted(SettlementSummary.troop_name(troop, ""), count)]
        if place.arriving > 0:
            words += ", " + tr("%d joining") % place.arriving
        if lane.movement.has(troop):
            _frame(place, lane.movement[troop])
            place.moves = tr("%s MP") % MovementFormat.from_units(lane.movement[troop])
            words += ", " + tr("%s moves left") % MovementFormat.from_units(lane.movement[troop])
        place.accessibility_name = words
        if count > 0 and not is_same(side, EVERYONE):
            sources.append({"control": place, "item": {"kind": "troop", "side": side, "troop": troop}, "art": place.art})
    while troops.get_child_count() < TROOP_PLACES + 1:
        _place("", null, 0, 0, points).accessibility_name = tr("%s: free place") % name_of

func _frame(place: Cell, units: int) -> void:
    place.ring = MovementRing.describe_fraction(units, Vector2i(0, 1))

func _place(key: String, art: Texture2D, count: int, arriving: int, points: float) -> Cell:
    var place := Cell.new()
    place.key = key
    place.art = art
    place.count = count
    place.arriving = arriving
    place.points = points
    place.button_down.connect(func() -> void: pressed_down.emit(key))
    place.pressed.connect(func() -> void: tapped.emit(key), CONNECT_DEFERRED)
    troops.add_child(place)
    return place

func _sum(state, sides: Array) -> Dictionary:
    var total := {"troops": {}, "heroes": [], "used": 0, "capacity": 0, "army": 0, "movement": {}}
    for each: Variant in sides:
        var part: Dictionary = state.lane(state.player, each)
        if part.is_empty():
            continue
        if not part.hero.is_empty():
            total.heroes.append(part.hero)
        total.used += part.used
        for troop: String in part.troops:
            total.troops[troop] = total.troops.get(troop, 0) + part.troops[troop]
    total.power = Battle.army_power({"troops": total.troops, "heroes": total.heroes}).total
    return total

## Gold for the chosen troops, green for the places of a lane that could take them.
func mark(chosen: Dictionary) -> void:
    var mine: bool = not chosen.is_empty() and is_same(chosen.side, side)
    var takes: bool = not chosen.is_empty() and not mine and not is_same(side, EVERYONE)
    for place: Cell in troops.get_children():
        place.chosen = mine and place.key == chosen.troop
        place.target = takes
