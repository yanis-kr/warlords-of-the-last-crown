extends PanelContainer

## One side of the management screen (#888): tabs that choose a hero or the garrison, the lane of troops, a line about
## the whole army, and `pack` with the hero's artifacts, which the screen places below. It draws and reports; the panel
## decides what a tap or a drop does.
const Movement = preload("res://scripts/core/movement.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UnitStats = preload("res://scripts/core/unit_stats.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const TroopLane = preload("res://scripts/ui/troop_lane.gd")
const LaneTabs = preload("res://scripts/ui/lane_tabs.gd")

## An artifact or a place for one was tapped: kind is "slot" or "backpack", `item` what lies there or {}.
signal tapped(kind: String, key: Variant, item: Dictionary)

## A hero's ID, the gate of a city for its garrison, EVERYONE, or 0 for nobody.
var side: Variant = 0
var hero: Dictionary = {}
var army_id := 0
var tabs: LaneTabs
var lane: TroopLane
var facts: Label
var pack: VBoxContainer
var pack_title: Label
var slots: SlotRow
var backpack: SlotRow
## Zones that can take an artifact, by [kind, key]; each has a "mark" child that is shown while it does.
var zones := {}
## [{control, item, art}] of the artifacts, for the drag.
var sources: Array = []
var _page := 0
var _packed := 0

func _init() -> void:
    add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 6.0))
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 4)
    add_child(column)
    tabs = LaneTabs.new()
    column.add_child(tabs)
    lane = TroopLane.new()
    column.add_child(lane)
    facts = CityUi.label("", 13, RealmUi.QUIET)
    facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(facts)
    pack = VBoxContainer.new()
    pack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    pack_title = CityUi.label("", 14, RealmUi.GOLD, true)
    pack.add_child(pack_title)
    slots = _row("")
    backpack = _row("backpack")

func _row(zone: String) -> SlotRow:
    var area := PanelContainer.new()
    area.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    pack.add_child(area)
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
    box.bg_color = Color(RealmUi.GOOD, 0.18)
    box.border_color = RealmUi.GOOD
    box.set_border_width_all(5)
    box.set_corner_radius_all(5)
    mark.add_theme_stylebox_override("panel", box)
    mark.hide()
    zone.add_child(mark)

func is_garrison() -> bool:
    return side is Vector2i

func show_side(state, shown: Variant, choices: Array, everyone: Array = []) -> void:
    if not is_same(shown, side):
        _page = 0
        _packed = 0
    side = shown
    var points := CityUi.unit(self)
    tabs.show_sides(state, choices, side)
    tabs.custom_minimum_size.y = 44 * points
    lane.show_side(state, side, {}, everyone)
    hero = lane.lane.get("hero", {})
    army_id = lane.lane.get("army", 0)
    facts.add_theme_font_size_override("font_size", int(13 * points))
    facts.custom_minimum_size.y = 34 * points if not CityUi.shallow(self) else 0.0  # two lines, so nothing below moves
    facts.text = _facts(state)
    facts.visible = not CityUi.short(self) or CityUi.shallow(self)  # the shortest phones keep the room for the lanes
    pack.visible = not hero.is_empty()
    pack.add_theme_constant_override("separation", int(3 * points))
    pack_title.add_theme_font_size_override("font_size", int(14 * points))
    var tile := Vector2.ONE * ceilf(64.0 * points)
    for row: SlotRow in [slots, backpack]:
        row.tile_size = tile
        CityUi.clear(row)
    sources.clear()
    for key: Array in zones.keys():
        if key[1] != null:
            zones.erase(key)
    if hero.is_empty():
        return
    pack_title.text = tr("Artifacts of %s") % hero.name
    var packed: int = hero.backpack.size()
    if packed > _packed and _packed > 0:
        _page = packed  # what was just packed is at the end
    _packed = packed
    for slot: Array in HeroSheet.SLOTS:
        var button := _place("slot", slot[0], hero.equipment.get(slot[0], ""), slot[0], tr(slot[1]))
        slots.add_child(button)
        zones[["slot", slot[0]]] = button
        _add_mark(button)
    _show_backpack()

## What the troops alone do not tell: who travels together, how far they get and what holds them back.
func _facts(state) -> String:
    if is_garrison():
        return tr("Garrison troops stay until a hero takes them.")
    if hero.is_empty():
        return tr("Everyone's troops together, only to look at.")
    var army: Dictionary = state.factions[state.player].armies[army_id]
    var said := PackedStringArray(["%s %d." % [tr(hero.class), hero.level]])
    var others: Array = army.heroes.filter(func(member: Dictionary) -> bool: return member.id != hero.id)
    if not others.is_empty():
        said.append(tr("Travels with %s.") % tr(" and ").join(PackedStringArray(others.map(func(member: Dictionary) -> String: return member.name))))
    var pace := MovementFormat.remaining_of_max(Movement.army_remaining(army), Movement.army_allowance(army))
    var slow := UnitStats.limiting_stacks(army.troops)
    if not army.has("troop_spent") and army.troops.size() > slow.size():
        said.append(tr("The army can move %s, held back by %s.") % [pace,
            tr(" and ").join(PackedStringArray(slow.map(func(troop: String) -> String: return SettlementSummary.troop_name(troop, ""))))])
    else:
        said.append(tr("The army can move %s.") % pace)
    return " ".join(said)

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
    button.accessibility_name = "%s, %s: %s" % [hero.name, caption, HeroSheet._item_label(artifact_id) if filled else tr("empty")]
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
        icon.tint = Color.WHITE if filled else Color(RealmUi.QUIET, 0.6)
        icon.art = ArtAssets.artifact_icon(artifact_id) if filled else null
        frame.add_child(icon)
    if ultimate:
        HeroSheet._crown_mark(button)
    var item := {}
    if filled:
        item = {"kind": "artifact", "hero": hero.id, "place": key if kind == "slot" else "backpack", "id": artifact_id}
        button.set_meta("item", item)
        sources.append({"control": button, "item": item, "art": ArtAssets.artifact_icon(artifact_id)})
    button.pressed.connect(tapped.emit.bind(kind, key, item), CONNECT_DEFERRED)
    return button

## Gold for the chosen artifact, green for the places that take it.
func mark(chosen: Dictionary, places: Array) -> void:
    for key: Array in zones:
        zones[key].get_node("mark").visible = places.has(key)
    for source: Dictionary in sources:
        var picked: bool = source.item == chosen
        source.control.set_meta("chosen", picked)
        source.control.get_node("frame").add_theme_stylebox_override("panel",
            HeroSheet._tile_style(true, picked, Artifacts.ITEMS[source.item.id].ultimate))
