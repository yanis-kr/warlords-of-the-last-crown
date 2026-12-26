class_name HeroSheet
extends VBoxContainer

## Hero characteristics, equipment and backpack for the Hero and Army panel (#471, #556, #659) on Raven Crown parchment.
## A tap on an item only selects it: the line below says what it does, and the places that take it are marked. A tap on
## a marked place, or dragging the item there, moves it. Presentation only; every change goes through the panel signals.
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const ItemDrag = preload("res://scripts/ui/item_drag.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")

const SLOTS := [["helmet", "Helm"], ["weapon", "Weapon"], ["armor", "Armor"], ["shield", "Shield"],
    ["ring", "Ring"], ["amulet", "Amulet"], ["boots", "Boots"]]
const CAPTION := 18
const BODY := 21
## Backpack places in the row, as many as there are equipment slots, so both rows line up.
const PLACES := 7

## Wear the first fitting backpack item in this slot, or put the worn one back (#471).
signal slot_pressed(slot: String)
## Wear this backpack item.
signal backpack_pressed(artifact_id: String)
## The places for this {id, place} are marked now; {} when nothing is chosen or carried.
signal places_marked(item: Dictionary)
signal presentation_changed
## Hand this item, worn in `from_place` or in the "backpack", to another hero's backpack.
signal give_pressed(artifact_id: String, from_place: String, hero_id: int)

var tiles: Dictionary = {}
var slot_tiles: Dictionary = {}
var backpack_label: Label
var backpack_row: SlotRow
## Shows the next artifacts when the row cannot hold them all.
var backpack_more: Button
## What the selected slot or backpack item is and does.
var detail: VBoxContainer
## Holds the line about the chosen thing, clear of the ornaments in the lower corners.
var detail_area: MarginContainer
var item_name: Label
var item_effect: Label
## The empty place at the end of the backpack: where a worn item goes.
var backpack_place: Button
var drag: ItemDrag
## () -> {hero_id: Control}: where the army's other heroes can be dropped on.
var recipient_controls: Callable
## The four values; the panel shows them with the hero, above the army.
var stats_row: HBoxContainer
var _slots: SlotRow
var _backpack_area: VBoxContainer
var _others: Array = []
var _hero: Dictionary = {}
var _hero_id := -1
var _selected_slot := ""
var _selected_item := ""
var _page := 0
var _packed := 0

func _init() -> void:
    name = "HeroSheet"
    add_theme_constant_override("separation", 6)
    stats_row = HBoxContainer.new()
    stats_row.name = "HeroStatTiles"
    stats_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stats_row.add_theme_constant_override("separation", 6)
    add_child(stats_row)
    for entry: Array in [["attack", "Attack"], ["defense", "Defense"], ["leadership", "Leadership"], ["scouting", "Scouting"], ["movement", "Movement"]]:
        if not tiles.is_empty():
            stats_row.add_child(_divider())
        tiles[entry[0]] = _stat_tile(entry[0], tr(entry[1]))
    var panel := PanelContainer.new()
    panel.name = "HeroArtifactPanel"
    # Seven slots in a row need the full width to stay 44 points wide.
    var frame: StyleBox = RavenTheme.page_style().duplicate()
    frame.content_margin_left = 16.0
    frame.content_margin_right = 16.0
    frame.content_margin_top = 18.0
    frame.content_margin_bottom = 26.0
    panel.add_theme_stylebox_override("panel", frame)
    add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 4)
    panel.add_child(column)
    _slots = SlotRow.new()
    _slots.gap = 0.0  # the tiles touch, so seven of them stay 44 pt wide on the smallest phone; the pictures keep a gap
    _slots.name = "HeroArtifactSlots"
    _slots.tile_size = Vector2(84, 84)
    _slots.caption_height = 24.0
    column.add_child(_slots)
    for slot: Array in SLOTS:
        slot_tiles[slot[0]] = _slot_tile(slot[0], tr(slot[1]))
        slot_tiles[slot[0]].panel.pressed.connect(_slot_tapped.bind(slot[0]))
    _backpack_area = VBoxContainer.new()
    _backpack_area.name = "HeroBackpackArea"
    _backpack_area.add_theme_constant_override("separation", 0)
    column.add_child(_backpack_area)
    backpack_label = _label("", CAPTION, true)
    backpack_label.name = "HeroBackpack"
    _backpack_area.add_child(backpack_label)
    backpack_row = SlotRow.new()
    backpack_row.name = "HeroBackpackRow"
    backpack_row.gap = 0.0
    backpack_row.tile_size = _slots.tile_size
    backpack_row.caption_height = 0.0
    _backpack_area.add_child(backpack_row)
    detail = VBoxContainer.new()
    detail.name = "HeroItemDetail"
    detail.custom_minimum_size.y = 58  # name and one line, so choosing does not move the screen
    detail.add_theme_constant_override("separation", 0)
    detail_area = MarginContainer.new()
    detail_area.add_theme_constant_override("margin_left", 22)
    detail_area.add_theme_constant_override("margin_right", 8)
    column.add_child(detail_area)
    detail_area.add_child(detail)
    item_name = _label("", BODY, true)
    item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.add_child(item_name)
    item_effect = _label("", 20)
    item_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.add_child(item_effect)
    drag = ItemDrag.new()
    drag.name = "ItemDrag"
    drag.sources = _drag_sources
    drag.targets = _drag_targets
    drag.picked_up.connect(func(item: Dictionary) -> void:
        detail_area.custom_minimum_size.y = detail_area.size.y  # a shorter text must not move the places under the finger
        _mark_places(item.id, item.place))
    drag.released.connect(func(item: Dictionary) -> void: _select(item.id, item.place))
    drag.dropped.connect(_dropped)
    add_child(drag)

func _ready() -> void:
    var parent := get_parent()
    while parent != null and not parent is ScrollContainer:
        parent = parent.get_parent()
    drag.scroll = parent

static func _label(text: String, font_size: int, bold := false) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", RavenTheme.INK)
    label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    if bold:
        label.add_theme_font_override("font", RavenTheme.body_font(true))
    return label

func _divider() -> Control:
    var line := ColorRect.new()
    line.color = Color(RavenTheme.BRASS_DARK, 0.45)
    line.custom_minimum_size = Vector2(2, 0)
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return line

## An item to tap. A Button, so a swipe that starts on it scrolls the screen and selects nothing.
static func _item_button() -> Button:
    var button := Button.new()
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_PASS
    for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
        button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    return button

## Crown relics shine in gold, so they are never taken for ordinary finds; `place` marks where the chosen item can go.
static func _tile_style(filled: bool, chosen: bool, crown := false, place := false) -> StyleBox:
    var box := StyleBoxFlat.new()
    box.bg_color = Color("4a3410") if crown else RavenTheme.NAVY_DEEP if filled else Color(RavenTheme.PARCHMENT_DARK, 0.7)
    box.border_color = Color("ffcf4d") if chosen else Color("ffda73") if crown else (RavenTheme.BRASS if filled else Color(RavenTheme.BRASS_DARK, 0.55))
    box.set_border_width_all(5 if chosen or place else 3)
    box.set_corner_radius_all(4)
    if place and not chosen:
        box.border_color = Color("2f8f4e")
    if chosen:
        box.shadow_color = Color(RavenTheme.INK, 0.7)
        box.shadow_size = 3
    return box

func _stat_tile(key: String, caption: String) -> Dictionary:
    var tile := VBoxContainer.new()  # the caption stands under the icon and the value, so that five fit a phone
    tile.add_theme_constant_override("separation", -4)
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tile.size_flags_stretch_ratio = 1.4 if key == "leadership" else 1.0  # "124 / 148" needs the most room
    var figures := HBoxContainer.new()
    figures.alignment = BoxContainer.ALIGNMENT_CENTER
    figures.add_theme_constant_override("separation", 4)
    tile.add_child(figures)
    var icon := HeroIcon.make(key, 32.0)
    icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    figures.add_child(icon)
    var value := _label("", 25, true)
    figures.add_child(value)
    var name_label := _label(caption, 16)
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tile.add_child(name_label)
    stats_row.add_child(tile)
    return {"panel": tile, "value": value, "icon": icon}

func _slot_tile(slot: String, caption: String) -> Dictionary:
    var button := _item_button()
    var tile := VBoxContainer.new()
    tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tile.offset_left = 3.0
    tile.offset_right = -3.0
    tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(tile)
    tile.add_theme_constant_override("separation", 0)
    var frame := PanelContainer.new()
    frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tile.add_child(frame)
    var icon := HeroIcon.make(slot, 0.0)
    frame.add_child(icon)
    var crown := _crown_mark(button)
    # The item name lives on the tile for assistive tools and tests; the detail line below shows it.
    var item := Label.new()
    item.visible = false
    tile.add_child(item)
    var label := _label(caption, 17)
    label.custom_minimum_size.y = 24
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tile.add_child(label)
    _slots.add_child(button)
    return {"panel": button, "frame": frame, "item": item, "caption": caption, "icon": icon, "crown": crown}

## A small crown on the tile's corner, so a relic is known by more than its color.
static func _crown_mark(button: Button) -> HeroIcon:
    var mark := HeroIcon.make("leadership", 26.0)
    mark.name = "CrownMark"
    mark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    mark.position = Vector2(-34, 5)
    button.add_child(mark)
    return mark

static func _item_label(artifact_id: String) -> String:
    var item: Dictionary = Artifacts.ITEMS[artifact_id]
    var words := HeroPresentation.tr_static(item.name)
    return "%s, %s" % [words, HeroPresentation.tr_static("Crown relic")] if item.ultimate else words

## Values shown for one hero; shared with tests so the tiles cannot drift from the engine.
static func stats(hero: Dictionary, leadership_used: int) -> Dictionary:
    var capacity: int = hero.get("leadership", 0) + int(Artifacts.bonus(hero, "leadership"))
    capacity = capacity * (100 + int(Heroes.milestone_bonus(hero, "leadership_percent"))) / 100
    return {
        "attack": Battle.HERO_ATTACK + int(Artifacts.bonus(hero, "attack")),
        "defense": Battle.HERO_DEFENSE + int(Artifacts.bonus(hero, "defense")),
        "leadership": "%d / %d" % [leadership_used, capacity],
        "scouting": Heroes.highest([hero], "scouting"),
        "movement": "+%d" % Heroes.highest([hero], "movement_bonus"),
    }

## `leadership_limit` is the whole army's limit when several heroes lead it; the hero's own otherwise. `others` are the
## army's other heroes, who can be given items.
func show_hero(hero: Dictionary, leadership_used: int, leadership_limit := -1, others: Array = []) -> void:
    _others = others
    var values := stats(hero, leadership_used)
    if leadership_limit >= 0:
        values.leadership = "%d / %d" % [leadership_used, leadership_limit]
    for key: String in tiles:
        tiles[key].value.text = str(values[key])
    var backpack: Array = hero.get("backpack", [])
    if _hero_id != int(hero.get("id", -1)):
        _selected_slot = ""
        _selected_item = ""
        _hero_id = int(hero.get("id", -1))
        _page = 0
    elif backpack.size() > _packed:
        _page = backpack.size()  # what was just packed is at the end; _refresh_items stops at the last page
    _packed = backpack.size()
    _hero = hero
    if not _selected_item.is_empty() and not backpack.has(_selected_item):
        _selected_item = ""
    backpack_label.text = tr("Backpack") if not backpack.is_empty() else tr("Backpack is empty")
    _refresh_items()

## Show one equipment slot in the detail line.
func select_artifact(slot: String) -> void:
    _selected_slot = slot
    _selected_item = ""
    _refresh_items()
    _reveal_detail()

## With a backpack item chosen, a tap on its slot puts it there; a second tap on a worn item lets go of it.
func _slot_tapped(slot: String) -> void:
    if not _selected_item.is_empty() and Artifacts.ITEMS[_selected_item].slot == slot:
        backpack_pressed.emit(_selected_item)
    else:
        select_artifact("" if _selected_slot == slot else slot)

func _item_tapped(artifact_id: String) -> void:
    if _selected_item == artifact_id:
        select_artifact("")
    else:
        _select_backpack(artifact_id)

func _place_tapped() -> void:
    if not _hero.get("equipment", {}).get(_selected_slot, "").is_empty():
        slot_pressed.emit(_selected_slot)

func _select(artifact_id: String, place: String) -> void:
    if place == "backpack":
        _select_backpack(artifact_id)
    else:
        select_artifact(place)

## The item being read, as {id, place}; {} when the selection is an empty slot or nothing.
func chosen() -> Dictionary:
    if not _selected_item.is_empty():
        return {"id": _selected_item, "place": "backpack"}
    var worn: String = _hero.get("equipment", {}).get(_selected_slot, "")
    return {} if worn.is_empty() else {"id": worn, "place": _selected_slot}

func _drag_sources() -> Array:
    var result := []
    var equipment: Dictionary = _hero.get("equipment", {})
    for slot: String in equipment:
        if not str(equipment[slot]).is_empty():
            result.append({"control": slot_tiles[slot].panel, "item": {"id": equipment[slot], "place": slot},
                "art": ArtAssets.artifact_icon(equipment[slot])})
    for tile: Control in backpack_row.get_children():
        if tile.has_meta("artifact"):
            var id: String = tile.get_meta("artifact")
            result.append({"control": tile, "item": {"id": id, "place": "backpack"}, "art": ArtAssets.artifact_icon(id)})
    return result

func _drag_targets(item: Dictionary) -> Array:
    var result := []
    if item.place == "backpack":
        result.append({"control": slot_tiles[Artifacts.ITEMS[item.id].slot].panel, "kind": "wear"})
    else:
        result.append({"control": _backpack_area, "kind": "take_off"})
    if recipient_controls.is_valid():
        var controls: Dictionary = recipient_controls.call()
        for other: Dictionary in _others:
            if controls.has(other.id):
                result.append({"control": controls[other.id], "kind": "give", "hero_id": other.id})
    return result

func _dropped(item: Dictionary, target: Dictionary) -> void:
    match target.kind:
        "wear": backpack_pressed.emit(item.id)
        "take_off": slot_pressed.emit(item.place)
        "give": give_pressed.emit(item.id, item.place, target.hero_id)

## Mark where this item can go: its slot when it is in the backpack, the backpack when it is worn.
func _mark_places(artifact_id: String, place: String) -> void:
    var equipment: Dictionary = _hero.get("equipment", {})
    for slot: Array in SLOTS:
        var worn: String = equipment.get(slot[0], "")
        var fits: bool = place == "backpack" and not artifact_id.is_empty() and Artifacts.ITEMS[artifact_id].slot == slot[0]
        slot_tiles[slot[0]].frame.add_theme_stylebox_override("panel", _tile_style(not worn.is_empty(),
            _selected_slot == slot[0], not worn.is_empty() and Artifacts.ITEMS[worn].ultimate, fits))
    if backpack_place != null:
        (backpack_place.get_child(0) as PanelContainer).add_theme_stylebox_override("panel",
            _tile_style(false, false, false, not artifact_id.is_empty() and place != "backpack"))
    places_marked.emit({} if artifact_id.is_empty() else {"id": artifact_id, "place": place})

func _select_backpack(artifact_id: String) -> void:
    _selected_item = artifact_id
    _selected_slot = ""
    _refresh_items()
    _reveal_detail()

## Where the item's text lies below the screen, a selection brings it up.
func _reveal_detail() -> void:
    if drag.scroll == null or chosen().is_empty():
        return
    await get_tree().process_frame  # the row has its new height only after the next layout
    await get_tree().process_frame
    if is_visible_in_tree() and not drag.is_carrying():
        drag.scroll.ensure_control_visible(detail)

func _refresh_items() -> void:
    if not drag.is_carrying():
        detail_area.custom_minimum_size.y = 0
    var equipment: Dictionary = _hero.get("equipment", {})
    for slot: Array in SLOTS:
        var tile: Dictionary = slot_tiles[slot[0]]
        var artifact_id: String = equipment.get(slot[0], "")
        var filled := not artifact_id.is_empty()
        tile.crown.visible = filled and Artifacts.ITEMS[artifact_id].ultimate
        tile.panel.set_meta("chosen", _selected_slot == slot[0])
        tile.item.text = Artifacts.ITEMS[artifact_id].name if filled else "—"
        tile.panel.accessibility_name = "%s: %s" % [tile.caption, _item_label(artifact_id) if filled else tr("empty")]
        tile.icon.tint = Color.WHITE if filled else Color(RavenTheme.INK, 0.45)
        tile.icon.art = ArtAssets.artifact_icon(artifact_id) if filled else null
    for child: Node in backpack_row.get_children():
        backpack_row.remove_child(child)
        child.queue_free()
    _fill_backpack(_hero.get("backpack", []))
    var item := chosen()
    _mark_places(item.get("id", ""), item.get("place", ""))
    _show_detail(equipment)
    presentation_changed.emit()

## One row: the artifacts, then the free place. More than fit are shown in pages, with an arrow as the last place.
func _fill_backpack(items: Array) -> void:
    backpack_more = null
    var per_page := PLACES - 1
    var pages := 1
    if items.size() > per_page:
        per_page = PLACES - 2
        pages = ceili(float(items.size()) / per_page)
    _page = clampi(_page, 0, pages - 1)
    for artifact_id: String in items.slice(_page * per_page, (_page + 1) * per_page):
        backpack_row.add_child(_backpack_tile(artifact_id))
    backpack_place = _backpack_tile("")
    backpack_row.add_child(backpack_place)
    while backpack_row.get_child_count() < (PLACES if pages == 1 else PLACES - 1):
        var space := Control.new()
        space.mouse_filter = Control.MOUSE_FILTER_IGNORE
        backpack_row.add_child(space)
    if pages > 1:
        backpack_more = _more_button(_page, pages)
        backpack_more.pressed.connect(func() -> void:
            _page = (_page + 1) % pages
            _refresh_items(), CONNECT_DEFERRED)
        backpack_row.add_child(backpack_more)

static func _more_button(page: int, pages: int) -> Button:
    var button := _item_button()
    button.name = "HeroBackpackMore"
    button.accessibility_name = HeroPresentation.tr_static("More artifacts, %d of %d") % [page + 1, pages]
    var words := VBoxContainer.new()
    words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    words.alignment = BoxContainer.ALIGNMENT_CENTER
    words.add_theme_constant_override("separation", -6)
    words.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(words)
    var arrow := TextureRect.new()
    arrow.texture = UiStyle.glyph("back")
    arrow.flip_h = true
    arrow.modulate = RavenTheme.INK
    arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
    arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    words.add_child(arrow)
    var place := _label("%d / %d" % [page + 1, pages], CAPTION, true)
    place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    place.mouse_filter = Control.MOUSE_FILTER_IGNORE
    words.add_child(place)
    return button

func _effect(artifact_id: String) -> String:
    var item: Dictionary = Artifacts.ITEMS[artifact_id]
    return tr("Crown relic") + " · " + tr(item.description) if item.ultimate else tr(item.description)

func _show_detail(equipment: Dictionary) -> void:
    var item := chosen()
    item_name.visible = true
    if not item.is_empty():
        item_name.text = tr(Artifacts.ITEMS[item.id].name)
        item_effect.text = _effect(item.id)
        var worn: String = equipment.get(Artifacts.ITEMS[item.id].slot, "")
        if item.place == "backpack" and not worn.is_empty():
            item_effect.text += "\n" + tr("Replaces %s (%s)") % [tr(Artifacts.ITEMS[worn].name), tr(Artifacts.ITEMS[worn].description)]
    elif _selected_slot.is_empty():
        item_name.visible = false
        item_effect.text = tr("Tap an item, then a green place, or drag it.")
    else:
        item_name.text = tr("Empty slot")
        item_effect.text = tr("Nothing in the backpack fits here.")
        for artifact_id: String in _hero.get("backpack", []):
            if Artifacts.ITEMS[artifact_id].slot == _selected_slot:
                item_effect.text = tr("%s in the backpack fits here.") % tr(Artifacts.ITEMS[artifact_id].name)
                break

## What came of the last move, or why it is not possible, where the player is looking.
func show_answer(answer: String) -> void:
    item_name.text = answer
    item_name.show()

## One backpack item, or the empty place behind the last one when `artifact_id` is "".
func _backpack_tile(artifact_id: String) -> Button:
    var free := artifact_id.is_empty()
    var ultimate: bool = not free and Artifacts.ITEMS[artifact_id].ultimate
    var button := _item_button()
    button.accessibility_name = tr("Free backpack place") if free else _item_label(artifact_id)
    var panel := PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.offset_left = 3.0
    panel.offset_right = -3.0
    panel.offset_top = 2.0
    panel.offset_bottom = -2.0
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_theme_stylebox_override("panel", _tile_style(not free, not free and _selected_item == artifact_id, ultimate))
    button.add_child(panel)
    if free:
        button.pressed.connect(_place_tapped, CONNECT_DEFERRED)
        return button
    button.set_meta("artifact", artifact_id)
    button.set_meta("chosen", _selected_item == artifact_id)
    var icon := HeroIcon.make(Artifacts.ITEMS[artifact_id].slot, 0.0)
    icon.art = ArtAssets.artifact_icon(artifact_id)
    panel.add_child(icon)
    if ultimate:
        _crown_mark(button)
    button.pressed.connect(_item_tapped.bind(artifact_id), CONNECT_DEFERRED)
    return button
