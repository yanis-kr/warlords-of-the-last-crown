class_name LaneTabs
extends ScrollContainer

## Who a lane shows: every hero in reach, the garrison, or everyone together (#888). One row that scrolls sideways.
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const TroopLane = preload("res://scripts/ui/troop_lane.gd")

const EVERYONE := TroopLane.EVERYONE

signal chosen(side: Variant)

var row: HBoxContainer
var current: Variant = null

func _init() -> void:
    vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    row = HBoxContainer.new()
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    add_child(row)

func show_sides(state, sides: Array, shown: Variant) -> void:
    current = shown
    var points := CityUi.unit(self)
    row.add_theme_constant_override("separation", int(4 * points))
    CityUi.clear(row)
    visible = not sides.is_empty()
    var picked: Button = null
    for side: Variant in sides:
        var button := Button.new()
        button.text = tr("All")
        button.accessibility_name = tr("Everyone here, only to look at")
        if side is Vector2i:
            button.text = tr("Garrison")
            button.accessibility_name = button.text
            button.icon = ArtAssets.settlement_thumbnail(state, side)
        elif side is int:
            var hero: Dictionary = state.lane(state.player, side).hero
            button.text = hero.name
            button.accessibility_name = hero.name
            button.icon = HeroPresentation.portrait(hero, state.factions[state.player].civilization)
        RealmUi.style_button(button, false, int(14 * points))
        if is_same(side, shown):  # a frame, not a gold plate: gold is for the one thing to do next
            var plate := RealmUi.box(RealmUi.PLATE.lerp(RealmUi.GOLD, 0.2), RealmUi.GOLD, 2)
            for look: String in ["normal", "hover", "pressed"]:
                button.add_theme_stylebox_override(look, plate.duplicate())
            button.add_theme_color_override("font_color", RealmUi.TEXT)
        for look: String in ["normal", "hover", "pressed", "disabled", "focus"]:
            var box: StyleBox = button.get_theme_stylebox(look)
            box.content_margin_left = 4 * points
            box.content_margin_right = 6 * points
            box.content_margin_top = 2 * points
            box.content_margin_bottom = 2 * points
        button.add_theme_constant_override("icon_max_width", int(30 * points))
        button.custom_minimum_size = Vector2(44, 44) * points
        button.set_meta("side", side)
        button.set_meta("chosen", is_same(side, shown))
        if not is_same(side, EVERYONE):  # the picture in the lane has the bare name
            button.accessibility_name = tr("Show %s") % button.accessibility_name
        button.pressed.connect(func() -> void: chosen.emit(side), CONNECT_DEFERRED)
        row.add_child(button)
        if is_same(side, shown):
            picked = button
    _slim.call_deferred(picked)

## When the names do not fit beside each other, the heroes who are not shown keep only their picture.
func _slim(button: Button) -> void:
    if not is_inside_tree():
        return
    if row.get_combined_minimum_size().x > size.x:
        for tab: Button in row.get_children():
            if tab.get_meta("side") is int and not tab.get_meta("chosen"):
                tab.text = ""
    if is_instance_valid(button) and button.is_inside_tree():
        ensure_control_visible(button)

func button_for(side: Variant) -> Button:
    for button: Button in row.get_children():
        if is_same(button.get_meta("side"), side):
            return button
    return null
