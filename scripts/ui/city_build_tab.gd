extends GridContainer

## Build tab (TAD v0.13 7.1): one equal card per building. A card only opens the building's sheet; it never spends gold.
signal building_chosen(building: String)

const Construction = preload("res://scripts/core/construction.gd")

const FILLS := {"built": Color("12302f"), "available": Color("1d3a59"), "queued": Color("14233a"), "building": Color("16305c"),
    "locked": Color("0d1726"), "need_gold": Color("38202c"), "occupied": Color("161f2e")}
const BORDERS := {"built": Color("6f9a5c"), "available": Color("f8d78e"), "queued": Color("6b7f96"), "building": Color("7db8ff"),
    "locked": Color("3c4a5c"), "need_gold": Color("b8624a"), "occupied": Color("5a6677")}

class Card extends Button:
    var status := ""
    var picture: TextureRect
    var badge: StatusBadge
    var title: Label
    var line: Label
    var footer: HBoxContainer
    var row: HBoxContainer

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_PASS
        size_flags_horizontal = Control.SIZE_EXPAND_FILL
        size_flags_vertical = Control.SIZE_EXPAND_FILL
        row = HBoxContainer.new()
        row.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(row)
        picture = CityUi.picture(null, 0, 0)
        row.add_child(picture)
        badge = StatusBadge.make("locked", 10)
        picture.add_child(badge)
        var column := VBoxContainer.new()
        column.mouse_filter = Control.MOUSE_FILTER_IGNORE
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        column.alignment = BoxContainer.ALIGNMENT_CENTER
        column.add_theme_constant_override("separation", 2)
        row.add_child(column)
        title = CityUi.label("", 15, RealmUi.TEXT, true)
        title.autowrap_mode = TextServer.AUTOWRAP_WORD
        title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        title.add_theme_constant_override("line_spacing", -2)
        column.add_child(title)
        line = CityUi.label("", 13)
        column.add_child(line)
        footer = HBoxContainer.new()
        footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
        column.add_child(footer)

var cards: Dictionary = {}

func _ready() -> void:
    name = "BuildGrid"
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    for building: String in Construction.BUILDINGS:
        var card := Card.new()
        card.name = "Card" + building.replace(" ", "")
        card.pressed.connect(func() -> void: building_chosen.emit(building))
        add_child(card)
        cards[building] = card

func show_city(state, city: Dictionary) -> void:
    var points := CityUi.unit(self)
    columns = clampi(int(minf(UiStyle.room(self).x, UiStyle.PANEL_SIZE.x) / (165.0 * points)), 2, 5)
    var tight := columns == 5 or CityUi.narrow(self)
    add_theme_constant_override("h_separation", int(6 * points))
    add_theme_constant_override("v_separation", int(6 * points))
    var groups := {"building": 0, "available": 1, "need_gold": 2, "queued": 2, "locked": 3, "built": 4}
    var ordered := cards.keys()
    ordered.sort_custom(func(a: String, b: String) -> bool:
        return groups.get(CityUi.building_state(state, city, a).id, 3) < groups.get(CityUi.building_state(state, city, b).id, 3))
    var index := 0
    for building: String in ordered:
        move_child(cards[building], index)
        index += 1
        var card: Card = cards[building]
        var plan: Dictionary = Construction.BUILDINGS[building]
        var now := CityUi.building_state(state, city, building)
        card.status = now.id
        card.custom_minimum_size = Vector2(0, 82 * points)
        var skin := CityUi.box(FILLS[now.id], BORDERS[now.id], int((3 if now.id in ["available", "building"] else 2) * points), int(8 * points), 0)
        if now.id == "available":
            skin.shadow_color = Color(1.0, 0.80, 0.35, 0.35)
            skin.shadow_size = int(3 * points)
        var pressed := skin.duplicate()
        pressed.bg_color = skin.bg_color.lightened(0.18)
        for style: String in ["normal", "hover", "disabled"]:
            card.add_theme_stylebox_override(style, skin)
        card.add_theme_stylebox_override("pressed", pressed)
        card.row.add_theme_constant_override("separation", int((3 if tight else 5) * points))
        card.row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(6 * points))
        card.picture.texture = CityUi.building_art(building, city.civilization)
        # Four columns leave less room for the price and the days (#862).
        card.picture.custom_minimum_size = Vector2((44 if tight else 50 if columns == 4 else 62) * points, 0)
        card.picture.material = CityUi.grey_material() if now.id == "locked" else null
        card.picture.self_modulate = {"built": Color.WHITE, "available": Color.WHITE, "building": Color(0.72, 0.84, 1.0)}.get(now.id, Color(0.72, 0.68, 0.62))
        card.badge.status_id = CityUi.BADGES[now.id]
        card.badge.size = Vector2(24, 24) * points
        card.badge.position = Vector2(-2, -2) * points
        card.title.text = building
        card.title.add_theme_font_size_override("font_size", int((14 if tight else 15) * points))
        card.title.add_theme_color_override("font_color", CityUi.MUTED if now.id == "locked" else RealmUi.TEXT)
        card.line.text = now.text
        var troop := CityUi.troop_of(building)
        var small := (12.0 if tight else 13.0) * points
        card.line.add_theme_font_size_override("font_size", int(small))
        card.line.add_theme_color_override("font_color", CityUi.COLORS[now.id])
        CityUi.clear(card.footer)
        card.footer.add_theme_constant_override("separation", int(5 * points))
        if now.id not in ["built", "building"]:
            card.footer.add_child(CityUi.price(plan.cost, small, now.id != "need_gold"))
            card.footer.add_child(CityUi.label(CityUi.days_text(plan.days), small, CityUi.MUTED))
        card.accessibility_name = "%s · %s" % [building, now.text]
        card.accessibility_description = "" if now.id in ["built", "building"] else tr("%d gold, %s") % [plan.cost, CityUi.days_text(plan.days)]
        if now.id == "built" and city.production.has(troop):
            var stock := tr("%d ready") % city.production[troop].reserve
            card.footer.add_child(CityUi.label(stock, small, RealmUi.TEXT))
            card.accessibility_description = stock
