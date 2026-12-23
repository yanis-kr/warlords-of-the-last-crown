extends VBoxContainer

## Presents the existing settlement transfer command as a source and destination.
signal transfer_requested(troop: String, to_army: bool)
signal recruitment_requested
signal selection_changed

const PORTRAITS = preload("res://assets/troops/troop-portraits.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SlotRow = preload("res://scripts/ui/slot_row.gd")
const StackTile = preload("res://scripts/ui/stack_tile.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const Production = preload("res://scripts/core/production.gd")
const NEUTRAL_CELL := 11
const CELLS := {
    "spearmen": [0, 5], "archers": [1, 6], "cavalry": [2, 7],
    "giant_eagles": [3, 8], "heavy_shooters": [4, 9], "dragons": [10, 10],
}

var selected_troop := ""
var selected_description := ""
var selected_from_army := false
var transfer_available := true
var hint: Label
var army_slots: SlotRow
var garrison_slots: SlotRow
var army_destination: Button
var garrison_destination: Button
var reserves: HFlowContainer
var reserves_heading: Label
var open_recruitment: Button
var compact_switching := false
var selected_side := 0
var side_switch: HBoxContainer
var army_side_button: Button
var garrison_side_button: Button
var army_column: VBoxContainer
var garrison_column: VBoxContainer
var rosters: BoxContainer
## The City Details Move troops sheet (#473) shows card headings and square tiles, picks the destination from the
## selected stack's side and leaves reserves to the recruitment sheet. The army screen keeps the classic layout.
var sheet_mode := false
var army_title: Label
var army_meta: Label
var garrison_title: Label
var garrison_meta: Label

func _ready() -> void:
    hint = Label.new()
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(hint)
    side_switch = HBoxContainer.new()
    add_child(side_switch)
    army_side_button = Button.new()
    army_side_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    army_side_button.pressed.connect(_select_side.bind(0))
    side_switch.add_child(army_side_button)
    garrison_side_button = Button.new()
    garrison_side_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    garrison_side_button.pressed.connect(_select_side.bind(1))
    side_switch.add_child(garrison_side_button)
    rosters = BoxContainer.new()
    add_child(rosters)
    army_column = VBoxContainer.new()
    army_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rosters.add_child(army_column)
    garrison_column = VBoxContainer.new()
    garrison_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rosters.add_child(garrison_column)
    army_destination = _destination(army_column, "Visiting army", true)
    var army_header := _card_header(army_column)
    army_title = army_header[0]
    army_meta = army_header[1]
    army_slots = SlotRow.new()
    army_column.add_child(army_slots)
    garrison_destination = _destination(garrison_column, "Garrison", false)
    var garrison_header := _card_header(garrison_column)
    garrison_title = garrison_header[0]
    garrison_meta = garrison_header[1]
    garrison_slots = SlotRow.new()
    garrison_column.add_child(garrison_slots)
    reserves_heading = Label.new()
    reserves_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    reserves_heading.text = tr("Unpurchased reserves")
    add_child(reserves_heading)
    reserves = HFlowContainer.new()
    add_child(reserves)
    open_recruitment = Button.new()
    open_recruitment.text = tr("Open recruitment")
    open_recruitment.pressed.connect(func() -> void: recruitment_requested.emit())
    add_child(open_recruitment)
    get_window().size_changed.connect(_resize_targets)
    _resize_targets()
    _update_hint()

## Card heading as in the Move troops mockup: owner on the left, capacity or leadership on the right.
func _card_header(parent: Container) -> Array:
    var row := HBoxContainer.new()
    row.visible = false  # only the Move troops sheet shows card headings
    parent.add_child(row)
    var title := Label.new()
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.clip_text = true
    title.add_theme_font_size_override("font_size", 20)
    row.add_child(title)
    var meta := Label.new()
    meta.add_theme_font_size_override("font_size", 14)
    meta.add_theme_color_override("font_color", Color("9fb0c4"))
    row.add_child(meta)
    return [title, meta]

func set_sheet_mode(enabled: bool) -> void:
    sheet_mode = enabled
    for control: Control in [army_destination, garrison_destination, hint]:
        control.visible = not enabled
    if enabled:
        for control: Control in [reserves, reserves_heading, open_recruitment]:
            control.hide()
    for header: Label in [army_title, army_meta, garrison_title, garrison_meta]:
        header.get_parent().visible = enabled
    _resize_targets()

func set_card_headings(army_text: String, army_note: String, garrison_text: String, garrison_note: String) -> void:
    army_title.text = army_text
    army_meta.text = army_note
    garrison_title.text = garrison_text
    garrison_meta.text = garrison_note

## Select a stack as a tap would (used when the hub opens the sheet from a garrison stack).
func select_stack(troop: String, from_army: bool) -> void:
    for tile: StackTile in (army_slots if from_army else garrison_slots).get_children():
        if tile.has_meta("troop") and tile.get_meta("troop") == troop and not tile.disabled:
            _choose_source(troop, from_army, tile.description)
            return
    # A stack the caller can see but whose tile is not yet built or is disabled must still become the selection,
    # otherwise the sheet highlights nothing while the picker says SELECT A STACK (#530).
    for tile: StackTile in (army_slots if from_army else garrison_slots).get_children():
        if tile.has_meta("troop") and tile.get_meta("troop") == troop:
            _choose_source(troop, from_army, tile.description)
            return

func _destination(parent: Container, label: String, to_army: bool) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 44
    # Without a troop to receive this is only the row's heading, so it must not look like a button that fails.
    button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
    button.add_theme_color_override("font_disabled_color", RavenTheme.BRASS_LIGHT)
    button.add_theme_font_size_override("font_size", 21)
    button.pressed.connect(_choose_destination.bind(to_army))
    button.set_drag_forwarding(Callable(), _can_drop.bind(to_army), _drop.bind(to_army))
    parent.add_child(button)
    return button

func show_rosters(army: Dictionary, garrison: Dictionary, army_origins: Dictionary, garrison_origins: Dictionary) -> void:
    var army_count := 0
    var garrison_count := 0
    for count: int in army.values():
        army_count += count
    for count: int in garrison.values():
        garrison_count += count
    army_side_button.text = tr("Army · %d") % army_count
    garrison_side_button.text = tr("Garrison · %d") % garrison_count
    _show_slots(army_slots, army, army_origins, true)
    _show_slots(garrison_slots, garrison, garrison_origins, false)
    _update_hint()

func set_compact_switching(enabled: bool) -> void:
    compact_switching = enabled
    _update_side_layout()

func _select_side(side: int) -> void:
    selected_side = side
    _update_side_layout()

func _update_side_layout() -> void:
    if side_switch == null:
        return
    var view := get_viewport_rect().size
    var compact := compact_switching and view.x < view.y
    # Portrait stacks the visiting army above the garrison so both rows stay in view (#473);
    # the side switch only remains as a fallback in the other orientations.
    side_switch.visible = false
    rosters.vertical = compact
    army_column.visible = true
    garrison_column.visible = true
    army_side_button.disabled = selected_side == 0
    garrison_side_button.disabled = selected_side == 1

## A remote garrison remains visible but cannot transfer without a local visitor.
func set_transfer_available(available: bool) -> void:
    transfer_available = available
    if not available:
        clear_selection()
    army_destination.disabled = not available
    garrison_destination.disabled = not available
    for row: SlotRow in [army_slots, garrison_slots]:
        for button: StackTile in row.get_children():
            button.disabled = button.empty_slot or not available
    _update_hint()

func show_reserves(stock: Dictionary, civilization: String, occupied: bool) -> void:
    for child: Node in reserves.get_children():
        reserves.remove_child(child)
        child.queue_free()
    reserves_heading.visible = not stock.is_empty() and not sheet_mode
    reserves_heading.text = tr("Unpurchased reserves · recruitment paused during occupation") if occupied else tr("Unpurchased reserves")
    open_recruitment.visible = not stock.is_empty() and not sheet_mode
    open_recruitment.disabled = occupied
    var keys := ArtAssets.ranked(stock.keys())
    for troop: String in keys:
        if not Production.LINES.has(troop):
            continue
        var slot := HBoxContainer.new()
        slot.custom_minimum_size = Vector2(230, 56)
        slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var portrait := TextureRect.new()
        portrait.texture = _portrait(troop, civilization)
        portrait.custom_minimum_size = Vector2(54, 54)
        portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        slot.add_child(portrait)
        var description := Label.new()
        description.custom_minimum_size.x = 160
        description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        description.text = tr("%s · %d in reserve\n%d gold each") % [
            SettlementSummary.troop_name(troop, civilization), stock[troop].reserve, Production.LINES[troop].price,
        ]
        slot.add_child(description)
        reserves.add_child(slot)

func _show_slots(container: SlotRow, troops: Dictionary, origins: Dictionary, from_army: bool) -> void:
    for child: Node in container.get_children():
        container.remove_child(child)
        child.queue_free()
    # The ribbon's tier order; a type that only an old save holds comes last.
    var keys: Array = ArtAssets.TROOP_ORDER.filter(func(troop: String) -> bool: return troops.has(troop))
    keys.append_array(troops.keys().filter(func(troop: String) -> bool: return not keys.has(troop)))
    for troop: String in keys:
        var button := StackTile.new()
        button.disabled = not transfer_available
        var cohort: Dictionary = origins.get(troop, {})
        var description := PackedStringArray()
        for origin: String in TroopRoster.ORIGINS:
            if cohort.get(origin, 0) > 0:
                description.append("%s %d" % [origin, cohort[origin]])
        var single_origin: String = cohort.keys().front() if cohort.size() == 1 else ""
        var display_name := SettlementSummary.cohort_name(troop, single_origin) if not single_origin.is_empty() else SettlementSummary.troop_name(troop, "")
        var detail := "%s · %d (%s)" % [display_name, troops[troop], ", ".join(description)]
        button.show_caption = not sheet_mode
        button.caption_color = RavenTheme.CREAM
        button.caption_size = 16
        button.caption_lines = 2
        button.setup(display_name.replace("Orc ", "").replace("Human ", ""), troops[troop], _portrait(troop, single_origin), detail)
        button.selected = selected_troop == troop and selected_from_army == from_army
        button.set_meta("troop", troop)
        button.pressed.connect(_choose_source.bind(troop, from_army, detail))
        button.set_drag_forwarding(_start_drag.bind(button, troop, from_army), Callable(), Callable())
        container.add_child(button)
    for _empty in range(keys.size(), ArtAssets.TROOP_ORDER.size()):
        var empty := StackTile.placeholder()
        empty.show_caption = not sheet_mode
        container.add_child(empty)
    _resize_targets()

func _mark_selection() -> void:
    for row: SlotRow in [army_slots, garrison_slots]:
        if row == null:
            continue
        for tile: StackTile in row.get_children():
            if not tile.has_meta("troop"):
                continue
            tile.selected = not selected_troop.is_empty() and tile.get_meta("troop") == selected_troop                 and (row == army_slots) == selected_from_army

func _resize_targets() -> void:
    if army_destination == null or garrison_destination == null:
        return
    var height := float(get_window().size.y)
    if OS.has_feature("web"):
        height = float(JavaScriptBridge.eval("window.innerHeight"))
    var target := maxf(44.0, ceilf(44.0 * get_viewport_rect().size.y / maxf(height, 1.0)))
    army_side_button.custom_minimum_size.y = target
    garrison_side_button.custom_minimum_size.y = target
    _update_side_layout()
    army_destination.custom_minimum_size.y = target
    garrison_destination.custom_minimum_size.y = target
    if open_recruitment != null:
        open_recruitment.custom_minimum_size.y = target
    # Stack tiles keep a 44 px physical touch size when the canvas is scaled down on small windows.
    var tile_scale := maxf(1.0, target / 44.0)
    for row: SlotRow in [army_slots, garrison_slots]:
        if row == null:
            continue
        # One row on every screen: at most this large, smaller when the stacks need the width (#604).
        row.tile_size.x = StackTile.SIZE.x * tile_scale
        row.caption_height = 0.0 if sheet_mode else StackTile.CAPTION_HEIGHT

func _portrait(troop: String, origin: String) -> Texture2D:
    return portrait_for(troop, origin)

## The origin that decides the art of a mixed stack: the largest cohort, ties broken Human then Orc.
static func dominant_origin(cohort: Dictionary) -> String:
    var best := ""
    var best_count := 0
    for origin: String in ["Human", "Orc"]:
        if int(cohort.get(origin, 0)) > best_count:
            best = origin
            best_count = int(cohort[origin])
    return best

## Never null (#530): neutral, unknown and mixed stacks fall back to the Human art of that troop, and an
## unrecognised troop id shows the neutral-guard cell instead of an empty tile.
static func portrait_for(troop: String, origin: String) -> Texture2D:
    if CELLS.has(troop):
        var art := ArtAssets.troop_portrait(troop, origin)
        if art != null:
            return art
    var index: int = NEUTRAL_CELL if not CELLS.has(troop) else CELLS[troop][1 if origin == "Orc" else 0]
    var cell := PORTRAITS.get_size() / Vector2(4, 3)
    @warning_ignore("integer_division")
    var position := Vector2(index % 4, index / 4)
    var portrait := AtlasTexture.new()
    portrait.atlas = PORTRAITS
    portrait.region = Rect2(position * cell, cell)
    portrait.filter_clip = true
    return portrait

func _choose_source(troop: String, from_army: bool, description: String) -> void:
    if not transfer_available:
        return
    selected_troop = troop
    selected_from_army = from_army
    selected_description = description
    _mark_selection()
    _update_hint()
    selection_changed.emit()

func _start_drag(_position: Vector2, button: StackTile, troop: String, from_army: bool) -> Dictionary:
    _choose_source(troop, from_army, button.text)
    var preview := Label.new()
    preview.text = button.description
    button.set_drag_preview(preview)
    return {"kind": "settlement_troop", "troop": troop, "from_army": from_army}

func _can_drop(_position: Vector2, data: Variant, to_army: bool) -> bool:
    return transfer_available and data is Dictionary and data.get("kind", "") == "settlement_troop" \
        and data.get("troop", "") == selected_troop \
        and data.get("from_army", to_army) == selected_from_army and to_army != selected_from_army

func _drop(position: Vector2, data: Variant, to_army: bool) -> void:
    if _can_drop(position, data, to_army):
        transfer_requested.emit(selected_troop, to_army)

func _choose_destination(to_army: bool) -> void:
    if not transfer_available or selected_troop.is_empty() or to_army == selected_from_army:
        return
    transfer_requested.emit(selected_troop, to_army)

func clear_selection() -> void:
    selected_troop = ""
    selected_description = ""
    _mark_selection()
    _update_hint()
    selection_changed.emit()

func _update_hint() -> void:
    if hint == null:
        return
    if not transfer_available:
        hint.text = tr("No visiting army. Garrison transfers are unavailable.")
        return
    hint.text = tr("Tap a troop to move it between the army and the garrison.") if selected_troop.is_empty() else \
        tr("Selected %s from %s. Choose how many above, then where to.") % [selected_description, tr("army") if selected_from_army else tr("garrison")]
    army_destination.disabled = selected_troop.is_empty() or selected_from_army
    garrison_destination.disabled = selected_troop.is_empty() or not selected_from_army
    army_destination.text = tr("Visiting army") if army_destination.disabled else tr("Move to the army")
    garrison_destination.text = tr("Garrison") if garrison_destination.disabled else tr("Move to the garrison")
