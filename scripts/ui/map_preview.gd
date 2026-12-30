extends "res://scripts/ui/info_window.gd"

## Where each kingdom of the next campaign starts (#920). A map drawn by hand shows its land. A generated one keeps it
## for the campaign to discover and shows only what its map names from the first day: the kingdoms and the cities.

const CampaignChoices = preload("res://scripts/ui/campaign_choices.gd")
const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const KingdomShield = preload("res://scripts/ui/kingdom_shield.gd")
## index = GameState.Terrain
const LAND: Array[Color] = [Color("5d7a3c"), Color("b8996b"), Color("35562f"), Color("87794a"), Color("4d5c45"),
    Color("d5dbe0"), Color("77736f"), Color("2a5674")]
const UNKNOWN := Color("39424d")
const CITY := Color("e6e0d0")

func _init() -> void:
    super()
    name = "MapPreview"

func open(choices: CampaignChoices, css_unit: float) -> void:
    var column := begin(tr("%s map") % tr(CampaignChoices.MAPS[choices.map]), css_unit)
    var game = choices.land()
    var drawn := CampaignChoices.is_drawn(choices.map)
    if game != null:
        column.add_child(_picture(game, choices, drawn, Vector2(width, Styles.room(self).y - 190.0 * unit)))
    var note := paragraph(tr("There are no neutral cities.") if choices.map == 0
        else tr("Light squares are neutral cities.") if drawn
        else tr("Light squares are neutral cities. The land is yours to discover."), 14, RealmUi.QUIET)
    note.name = "PreviewNote"
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(note)
    present(column)

func _picture(game, choices: CampaignChoices, drawn: bool, room: Vector2) -> Control:
    var cells: Vector2i = game.map_size
    var scale_by := minf(room.x / cells.x, room.y / cells.y)
    var land := Image.create(cells.x, cells.y, false, Image.FORMAT_RGB8)
    land.fill(LAND[0] if drawn else UNKNOWN)
    if drawn:
        for tile: Vector2i in game.terrain:
            land.set_pixelv(tile, LAND[game.terrain[tile]])
    var picture := TextureRect.new()
    picture.name = "Picture"
    picture.texture = ImageTexture.create_from_image(land)
    picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    picture.custom_minimum_size = Vector2(cells) * scale_by
    picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    var dot := Vector2.ONE * maxf(5.0 * unit, scale_by)
    var cities: Array = game.hamlets.keys()
    picture.draw.connect(func() -> void:
        for tile: Vector2i in cities:
            var box := Rect2((Vector2(tile) + Vector2(0.5, 0.5)) * scale_by - dot / 2.0, dot)
            picture.draw_rect(box.grow(unit), Color("20262c"))
            picture.draw_rect(box, CITY)
        picture.draw_rect(Rect2(Vector2.ZERO, picture.size), RealmUi.EDGE, false, 2.0))
    var people := choices.people()
    for seat: int in game.factions:
        _add_kingdom(picture, seat, seat in people, (Vector2(game.factions[seat].capital.tile) + Vector2(0.5, 0.5)) * scale_by)
    return picture

## The shield stands on the capital, with the name below it; people's kingdoms have a gold name.
func _add_kingdom(picture: Control, seat: int, human: bool, at: Vector2) -> void:
    var color: String = FactionSetup.COLORS.keys()[seat - 1]
    var shield := KingdomShield.new()
    shield.name = "Capital" + color
    shield.color = FactionSetup.COLORS[color]
    shield.edge = Color.WHITE if human else Color("20262c")
    shield.line = 2.0 * unit
    shield.size = Vector2(22, 26) * unit
    var words := RealmUi.label(tr(color), int(14 * unit), RealmUi.GOLD if human else RealmUi.TEXT, true)
    words.name = "Name" + color
    words.add_theme_color_override("font_outline_color", Color("10161c"))
    words.add_theme_constant_override("outline_size", int(5 * unit))
    picture.add_child(shield)
    picture.add_child(words)
    var text := words.get_combined_minimum_size()
    var both := Vector2(maxf(text.x, shield.size.x), shield.size.y + text.y)
    var corner := (at - Vector2(both.x, shield.size.y) / 2.0).clamp(Vector2.ONE * 2.0, picture.custom_minimum_size - both - Vector2.ONE * 2.0)
    shield.position = corner + Vector2((both.x - shield.size.x) / 2.0, 0.0)
    words.position = corner + Vector2((both.x - text.x) / 2.0, shield.size.y)
    words.size = text
