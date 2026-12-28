extends VBoxContainer

## A dated observation, not a live link to a possibly hidden army.
signal location_requested(tile: Vector2i)
const Names = preload("res://scripts/ui/settlement_summary.gd")

func present(sighting: Dictionary, kingdom: String) -> void:
    CityUi.clear(self)
    hide()
    if sighting.is_empty():
        return
    var points := CityUi.unit(self)
    var force := tr("Large force") if sighting.size == "large" else tr("Small force")
    if sighting.troop != "":
        force = tr("%s · %s") % [force, Names.troop_name(sighting.troop, "")]
    var heading := tr("Watchtower · Day %d") % sighting.day
    var line := tr("%s · %s") % [kingdom, force]
    var direction: Vector2i = sighting.direction
    if direction != Vector2i.ZERO:
        var compass := [tr("east"), tr("southeast"), tr("south"), tr("southwest"),
            tr("west"), tr("northwest"), tr("north"), tr("northeast")]
        line += "\n" + tr("Last seen moving %s") % compass[posmod(roundi(Vector2(direction).angle() / (PI / 4)), 8)]
    var title := CityUi.label(heading, 17 * points, RealmUi.GOLD, true)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(title)
    var details := CityUi.label(line, 15 * points)
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(details)
    var locate := Button.new()
    locate.text = tr("Show last sighting")
    locate.accessibility_description = heading + " · " + line
    locate.accessibility_name = tr("Show last sighting · %s · %s · %d, %d") % [heading, line, sighting.tile.x + 1, sighting.tile.y + 1]
    locate.custom_minimum_size.y = 46 * points
    RealmUi.style_button(locate, false, int(16 * points))
    RealmUi.focus_inside(locate)
    locate.pressed.connect(location_requested.emit.bind(sighting.tile))
    add_child(locate)
    show()
