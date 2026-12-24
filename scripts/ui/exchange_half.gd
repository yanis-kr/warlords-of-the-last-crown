extends PanelContainer

## One half of the exchange screen: the heroes of an army, its troops, and the equipment and backpack of the hero shown
## (#660), or a city's garrison (#661). It draws and reports; the panel decides what a tap or a drop does.
const Movement = preload("res://scripts/core/movement.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const StackTile = preload("res://scripts/ui/stack_tile.gd")
const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const TROOP_PLACES := 6
const GREEN := Color("2f8f4e")

## A picture or a free place was tapped: kind is "hero", "troops", "slot" or "backpack", `item` what lies there or {}.
signal tapped(kind: String, key: Variant, item: Dictionary)

## Whose half this is, as the engine names it: an army ID, the gate of a city for its garrison, or 0 for nobody.
var side: Variant = 0
var hero: Dictionary = {}
var heading: Label
var leadership: Label
var movement: Label
var heroes_row: HBoxContainer
var troops: SlotRow
var slots: SlotRow
var backpack: SlotRow
## Zones that can take something, by [kind, key]; each has a "mark" child that is shown while it does.
var zones := {}
## [{control, item, art}] for the drag.
var sources: Array = []
var _troops: Dictionary = {}
var _heroes: Array = []
var _owner := ""
var _movement_text := ""
var _page := 0
var _packed := 0
var _civilization := "Human"

func _init() -> void:
    var frame: StyleBoxTexture = RavenTheme.page_style().duplicate()
    frame.content_margin_left = 16.0
    frame.content_margin_right = 16.0
    frame.content_margin_top = 14.0
    frame.content_margin_bottom = 12.0
    add_theme_stylebox_override("panel", frame)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 3)
    add_child(column)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 12)
    column.add_child(head)
    heroes_row = HBoxContainer.new()
    heroes_row.add_theme_constant_override("separation", 4)
    head.add_child(heroes_row)
    var words := VBoxContainer.new()
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    words.alignment = BoxContainer.ALIGNMENT_CENTER
    words.add_theme_constant_override("separation", -4)
    head.add_child(words)
    heading = HeroSheet._label("", 23, true)
    heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    words.add_child(heading)
    leadership = HeroSheet._label("", 18)
    leadership.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    leadership.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var led := HBoxContainer.new()
    led.add_theme_constant_override("separation", 4)
    words.add_child(led)
    var crown := HeroIcon.make("leadership", 20)
    crown.modulate = Color(0.6, 0.42, 0.25)  # gold is hard to see on parchment
    led.add_child(crown)
    led.add_child(leadership)
    movement = HeroSheet._label("", 18)
    movement.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    words.add_child(movement)
    troops = _row(column, "troops")
    slots = _row(column, "")
    backpack = _row(column, "backpack")

func _row(parent: Container, zone: String) -> SlotRow:
    var area := PanelContainer.new()
    area.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    parent.add_child(area)
    var row := SlotRow.new()
    row.gap = 0.0
    row.caption_height = 0.0
    area.add_child(row)
    if not zone.is_empty():
        zones[[zone, null]] = area
        _add_mark(area)
    return row

func _add_mark(zone: Control) -> void:
    var mark := Panel.new()
    mark.name = "mark"
    mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var box := StyleBoxFlat.new()
    box.bg_color = Color(GREEN, 0.18)
    box.border_color = GREEN
    box.set_border_width_all(5)
    box.set_corner_radius_all(5)
    mark.add_theme_stylebox_override("panel", box)
    mark.hide()
    zone.add_child(mark)

func is_garrison() -> bool:
    return side is Vector2i

func show_side(state, shown: Variant, hero_id := -1) -> void:
    if not is_same(shown, side):
        _page = 0
        _packed = 0
    side = shown
    _civilization = state.factions[state.player].civilization
    # As large as the width allows up to this; a phone held sideways has no height to spare.
    var tile := Vector2.ONE * ceilf(UiStyle.touch_px(self) * (1.7 if get_viewport_rect().size.y > 600.0 else 1.0))
    for row: SlotRow in [troops, slots, backpack]:
        row.tile_size = tile
        for child: Node in row.get_children():
            row.remove_child(child)
            child.queue_free()
    sources.clear()
    for key: Array in zones.keys():
        if key[1] != null:
            zones.erase(key)
    for part: Control in [movement, slots.get_parent(), backpack.get_parent()]:
        part.visible = not is_garrison()
    if is_garrison():
        _show_garrison(state)
    else:
        _show_army(state, hero_id)

func _show_garrison(state) -> void:
    var city: Dictionary = state.settlement_at(side)
    hero = {}
    _heroes = []
    _troops = city.garrison
    _owner = tr("Garrison")
    for child: Node in heroes_row.get_children():
        heroes_row.remove_child(child)
        child.queue_free()
    var view := TextureRect.new()
    view.texture = ArtAssets.settlement_thumbnail(state, side)
    view.custom_minimum_size = Vector2.ONE * UiStyle.touch_px(self)
    view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    heroes_row.add_child(view)
    heading.text = tr("%s garrison") % state.settlement_name(city)
    leadership.text = tr("Room %d / %d") % [Movement.leadership_used(_troops), city.garrison_capacity]
    _movement_text = ""
    _show_troops(state.garrison_origins(city))

func _show_army(state, hero_id: int) -> void:
    var army: Dictionary = state.factions[state.player].armies[side]
    _heroes = army.heroes
    _troops = army.troops
    _owner = _heroes.front().name
    var before: int = hero.get("id", -1)
    hero = _heroes.front()
    for member: Dictionary in _heroes:
        if member.id == hero_id:
            hero = member
    var packed: int = hero.backpack.size()
    if before != hero.id:
        _page = 0
    elif packed > _packed:
        _page = packed  # what was just packed is at the end
    _packed = packed
    _show_heroes()
    heading.text = hero.name
    leadership.text = tr("Leadership %d / %d") % [Movement.leadership_used(_troops), state.leadership(army)]
    var left: Dictionary = state.army_movement(state.player, side, state.player)
    _movement_text = tr("Movement %s") % MovementFormat.remaining_of_max(int(left.get("spendable_units", 0)), int(left.get("maximum_units", 0)))
    show_movement_left(-1)
    _show_troops(state.army_origins(army))
    for slot: Array in HeroSheet.SLOTS:
        var id_here: String = hero.equipment.get(slot[0], "")
        var button := _place("slot", slot[0], id_here, slot[0], tr(slot[1]))
        slots.add_child(button)
        zones[["slot", slot[0]]] = button
        _add_mark(button)
    _show_backpack()

## While troops are held for this army: the movement it would have left, or -1 to show only what it has.
func show_movement_left(units: int) -> void:
    movement.text = _movement_text if units < 0 else tr("%s, then %s left") % [_movement_text, MovementFormat.from_units(units)]
    movement.add_theme_color_override("font_color", RavenTheme.INK if units < 0 else Color("a3261f"))

func _show_heroes() -> void:
    for child: Node in heroes_row.get_children():
        heroes_row.remove_child(child)
        child.queue_free()
    var side := UiStyle.touch_px(self)
    for member: Dictionary in _heroes:
        var button := HeroSheet._item_button()
        button.custom_minimum_size = Vector2(side, side)
        button.accessibility_name = tr("%s, equipment and backpack") % member.name
        button.set_meta("chosen", member.id == hero.id)
        var frame := PanelContainer.new()
        frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
        frame.add_theme_stylebox_override("panel", HeroSheet._tile_style(true, member.id == hero.id and _heroes.size() > 1))
        button.add_child(frame)
        var art := TextureRect.new()
        art.texture = HeroPresentation.portrait(member, _civilization)
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        frame.add_child(art)
        heroes_row.add_child(button)
        zones[["hero", member.id]] = button
        _add_mark(button)
        button.pressed.connect(tapped.emit.bind("hero", member.id, {}), CONNECT_DEFERRED)

func _show_troops(origins: Dictionary) -> void:
    for troop: String in ArtAssets.ranked(_troops.keys()):
        var cohort: Dictionary = origins.get(troop, {})
        var parts := PackedStringArray()
        for origin: String in TroopRoster.ORIGINS:
            if cohort.get(origin, 0) > 0:
                parts.append("%s %d" % [origin, cohort[origin]])
        var item := {"kind": "troop", "side": side, "troop": troop}
        var tile := StackTile.new().setup("", _troops[troop],
            SettlementTroopSlots.portrait_for(troop, SettlementTroopSlots.dominant_origin(cohort)),
            "%s: %s · %d (%s)" % [_owner, SettlementSummary.troop_name(troop, ""), _troops[troop], ", ".join(parts)])
        tile.show_caption = false
        tile.caption_color = RavenTheme.INK
        tile.set_meta("item", item)
        tile.pressed.connect(tapped.emit.bind("troops", null, item), CONNECT_DEFERRED)
        troops.add_child(tile)
        sources.append({"control": tile, "item": item, "art": tile.portrait})
    while troops.get_child_count() < TROOP_PLACES:
        var free := _place("troops", null, "", "", tr("troops"))
        troops.add_child(free)

## One row; more artifacts than fit are shown in pages, with an arrow as the last place.
func _show_backpack() -> void:
    var per_page := HeroSheet.PLACES - 1
    var pages := 1
    if hero.backpack.size() > per_page:
        per_page = HeroSheet.PLACES - 2
        pages = ceili(float(hero.backpack.size()) / per_page)
    _page = clampi(_page, 0, pages - 1)
    for artifact_id: String in hero.backpack.slice(_page * per_page, (_page + 1) * per_page):
        backpack.add_child(_place("backpack", null, artifact_id, Artifacts.ITEMS[artifact_id].slot, tr("backpack")))
    while backpack.get_child_count() < (HeroSheet.PLACES if pages == 1 else HeroSheet.PLACES - 1):
        backpack.add_child(_place("backpack", null, "", "", tr("backpack")))
    if pages > 1:
        var more := HeroSheet._more_button(_page, pages)
        more.accessibility_name = "%s: %s" % [hero.name, more.accessibility_name]
        more.pressed.connect(func() -> void:
            _page = (_page + 1) % pages
            tapped.emit("page", null, {}), CONNECT_DEFERRED)
        backpack.add_child(more)

func _place(kind: String, key: Variant, artifact_id: String, picture: String, caption: String) -> Button:
    var button := HeroSheet._item_button()
    var filled := not artifact_id.is_empty()
    var ultimate: bool = filled and Artifacts.ITEMS[artifact_id].ultimate
    button.accessibility_name = "%s, %s: %s" % [hero.get("name", _owner), caption, HeroSheet._item_label(artifact_id) if filled else tr("empty")]
    var frame := PanelContainer.new()
    frame.name = "frame"
    frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    frame.offset_left = 3.0
    frame.offset_right = -3.0
    frame.offset_top = 2.0
    frame.offset_bottom = -2.0
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.add_theme_stylebox_override("panel", HeroSheet._tile_style(filled, false, ultimate))
    button.add_child(frame)
    if not picture.is_empty():
        var icon := HeroIcon.make(picture, 0.0)
        icon.tint = Color.WHITE if filled else Color(RavenTheme.INK, 0.45)
        icon.art = ArtAssets.artifact_icon(artifact_id) if filled else null
        frame.add_child(icon)
    if ultimate:
        HeroSheet._crown_mark(button)
    var item := {}
    if filled:
        item = {"kind": "artifact", "side": side, "hero": hero.id, "place": key if kind == "slot" else "backpack", "id": artifact_id}
        button.set_meta("item", item)
        sources.append({"control": button, "item": item, "art": ArtAssets.artifact_icon(artifact_id)})
    button.pressed.connect(tapped.emit.bind(kind, key, item), CONNECT_DEFERRED)
    return button

## Gold for the chosen picture, green for the places that take it.
func mark(chosen: Dictionary, places: Array) -> void:
    for key: Array in zones:
        zones[key].get_node("mark").visible = places.has(key)
    for source: Dictionary in sources:
        var picked: bool = source.item == chosen
        source.control.set_meta("chosen", picked)
        if source.control is StackTile:
            source.control.selected = picked
        else:
            source.control.get_node("frame").add_theme_stylebox_override("panel",
                HeroSheet._tile_style(true, picked, Artifacts.ITEMS[source.item.id].ultimate))
