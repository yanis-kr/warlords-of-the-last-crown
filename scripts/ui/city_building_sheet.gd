extends "res://scripts/ui/blocking_window.gd"

## Building details as a bottom sheet (TAD 32.1). Its Build button is the only control in the city that starts work.
signal build_requested(building: String)
signal visit_requested(building: String)
signal building_chosen(building: String)
signal closed

const Battle = preload("res://scripts/core/battle.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Production = preload("res://scripts/core/production.gd")
const Economy = preload("res://scripts/core/economy.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const PURPOSES := {
    "Barracks": "Trains infantry, the backbone of an army.", "Archery Range": "Trains archers who strike from range.",
    "Stables": "Trains fast cavalry.", "Aerie": "Trains flying troops.",
    "Siege Workshop": "Builds heavy shooters for sieges.", "Tavern": "Hires heroes and houses more defenders.",
    "Market": "Earns more gold every day.", "Town Hall": "Earns more gold and houses more defenders.",
    "City Hall": "Replaces the Town Hall with a greater one.", "City Walls": "Strengthens the city's defense.",
}
## A second tap of a double tap must not land on Build.
const GUARD_MS := 350

var building := ""
var panel: PanelContainer
var body: VBoxContainer
var scroll: ScrollContainer
var action: Button
var reason: Label
var close: Button
var opened_at := 0
var state
var city: Dictionary

func _ready() -> void:
    name = "BuildingSheet"
    panel = PanelContainer.new()
    frame = panel
    dismissed.connect(func() -> void: closed.emit())
    panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
    add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)
    scroll = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(scroll)
    body = VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(body)
    reason = CityUi.label("", 14, RealmUi.TEXT, true)
    reason.name = "BuildingReason"
    reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(reason)
    action = Button.new()
    action.name = "BuildingAction"
    action.pressed.connect(_act)
    column.add_child(action)
    close = Button.new()
    close.name = "BuildingClose"
    close.icon = UiStyle.glyph("close")
    close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    close.accessibility_name = tr("Close details")
    close.pressed.connect(func() -> void: closed.emit())
    panel.add_child(close)
    first_focus = close

## The second tap of the double tap that opened the sheet does not close it.
func _gui_input(event: InputEvent) -> void:
    if Time.get_ticks_msec() - opened_at < GUARD_MS:
        accept_event()
    else:
        super(event)

func open(game_state, site: Dictionary, chosen: String) -> void:
    state = game_state
    city = site
    building = chosen
    opened_at = Time.get_ticks_msec()
    show()
    refresh()
    scroll.scroll_vertical = 0

func refresh() -> void:
    var points := CityUi.unit(self)
    var plan: Dictionary = Construction.BUILDINGS[building]
    var now := CityUi.building_state(state, city, building)
    var skin := CityUi.box(RealmUi.PAGE.lightened(0.03), RealmUi.GOLD_FILL.darkened(0.25), 2, int(14 * points), 14 * points)
    skin.corner_radius_bottom_left = 0
    skin.corner_radius_bottom_right = 0
    panel.add_theme_stylebox_override("panel", skin)
    body.add_theme_constant_override("separation", int(7 * points))
    panel.get_child(0).add_theme_constant_override("separation", int(8 * points))
    CityUi.clear(body)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", int(10 * points))
    body.add_child(head)
    # A smaller picture on a narrow phone, so that no word of the title breaks (#862).
    var art_width := (92.0 if CityUi.narrow(self) else 116.0) * points
    var art := CityUi.picture(CityUi.building_art(building, city.civilization), art_width, art_width * 0.75)
    if now.id == "locked":
        art.material = CityUi.grey_material()
    head.add_child(art)
    var names := VBoxContainer.new()
    names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    names.alignment = BoxContainer.ALIGNMENT_CENTER
    head.add_child(names)
    var title := _words(building, 21 * points, true)
    title.name = "BuildingTitle"
    names.add_child(title)
    var status_row := HBoxContainer.new()
    status_row.add_child(StatusBadge.make(CityUi.BADGES[now.id], 22 * points))
    var status := _words(now.text, 15 * points, true)
    status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    status_row.add_child(status)
    names.add_child(status_row)
    var room := Control.new()
    room.custom_minimum_size.x = 40 * points  # the close button
    head.add_child(room)
    body.add_child(_words(tr(PURPOSES.get(building, "")), 15 * points))
    for line: String in effects(city, building):
        body.add_child(_fact("•", line, points))
    var troop := CityUi.troop_of(building)
    if not troop.is_empty():
        var made: Dictionary = Production.LINES[troop]
        body.add_child(_fact("•", tr("%d %s every %d days, %d gold each") % [made.batch, SettlementSummary.troop_name(troop, city.civilization), Production.CYCLE_DAYS, made.price], points))
        body.add_child(_fact("•", tr("Holds up to %d in reserve") % made.cap, points))
    var completed: int = state.military_completion_day(city, building)
    if completed > 0:
        body.add_child(_fact("•", tr("Completed on Day %d") % completed, points))
    if now.id not in ["built", "building"]:
        for needed: String in plan.requires:
            var link := Button.new()
            var done: bool = needed not in now.missing
            link.text = (tr("Requires %s · built") if done else tr("Requires %s · not built, view")) % needed
            link.icon = null
            link.disabled = done
            if done:
                RealmUi.style_button(link, false, int(14 * points))
            else:
                RealmUi.style_button(link, false, int(15 * points))
            link.add_theme_color_override("font_disabled_color", CityUi.GOOD)
            link.custom_minimum_size.y = 44 * points
            link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # the longest name is wider than a 320-point phone
            link.pressed.connect(func() -> void: building_chosen.emit(needed))
            body.add_child(link)
        var cost := HBoxContainer.new()
        cost.name = "BuildingCost"
        cost.add_theme_constant_override("separation", int(8 * points))
        cost.add_child(CityUi.picture(CityUi.COIN, 22 * points, 22 * points))
        cost.add_child(_words(tr("%d gold · %s") % [plan.cost, CityUi.days_text(plan.days)], 17 * points, true))
        body.add_child(cost)
    var restriction: String = state.construction_restriction(state.player, city.tile, building)
    reason.add_theme_font_size_override("font_size", int(14 * points))
    reason.add_theme_constant_override("shadow_offset_y", 0)
    reason.text = _why(now, restriction)
    reason.visible = not reason.text.is_empty()
    action.custom_minimum_size.y = 50 * points
    RealmUi.style_button(action, true, int(18 * points))
    action.disabled = false
    action.show()
    if now.id == "built":
        if not troop.is_empty():
            action.text = tr("Recruit %s") % SettlementSummary.troop_name(troop, city.civilization)
        elif building == "Tavern":
            action.text = tr("Enter the Tavern")
        else:
            action.hide()
    elif now.id == "building":
        action.hide()
    else:
        action.disabled = not restriction.is_empty()
        action.text = tr("Cannot build yet") if action.disabled else tr("Build · %d gold") % plan.cost
        # Flat and grey, so it cannot be mistaken for the gold button that spends.
        action.add_theme_stylebox_override("disabled", CityUi.box(RealmUi.PLATE_DOWN, Color(RealmUi.EDGE, 0.5), 1, int(8 * points), 4))
        action.add_theme_color_override("font_disabled_color", RealmUi.QUIET)
    RealmUi.style_button(close)
    close.custom_minimum_size = Vector2(44, 44) * points
    close.size_flags_horizontal = Control.SIZE_SHRINK_END
    close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    _fit.call_deferred()

## As tall as its content, but never taller than the screen allows.
func _fit() -> void:
    if not is_inside_tree() or not visible:
        return
    var points := CityUi.unit(self)
    var fixed := 40 * points + (58 * points if action.visible else 0.0) + (reason.get_minimum_size().y + 8 * points if reason.visible else 0.0)
    scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, maxf(60 * points, size.y - fixed - 24 * points))
    panel.reset_size()
    panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)

func _why(now: Dictionary, restriction: String) -> String:
    if now.id == "building":
        return tr("Work finishes on Day %d.") % int(city.pending_construction.completes_day)
    if now.id == "built" or restriction.is_empty():
        return ""
    if now.id == "occupied":
        return tr("The city is occupied. Building resumes on Day %d.") % Economy.resume_day(city, state.day)
    var parts := PackedStringArray()
    if now.id == "locked":
        parts.append(tr("Build %s first.") % ", ".join(now.missing))
    elif now.id == "need_gold":
        parts.append(tr("You need %s.") % now.text.replace(" short", " more"))
    if now.begins > 0:
        parts.append((tr("%s is under construction until Day %d; this can start then.") if now.id == "queued" else tr("%s is under construction until Day %d.")) % [city.pending_construction.building, now.begins])
    return " ".join(parts) if not parts.is_empty() else restriction

func _act() -> void:
    if Time.get_ticks_msec() - opened_at < GUARD_MS:
        return
    if CityUi.building_state(state, city, building).id == "built":
        visit_requested.emit(building)
    else:
        build_requested.emit(building)

func _words(text: String, points_size: float, bold := false) -> Label:
    var made := CityUi.label(text, points_size, RealmUi.TEXT, bold)
    made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    made.add_theme_constant_override("shadow_offset_y", 0)
    return made

func _fact(mark: String, text: String, points: float) -> HBoxContainer:
    var row := HBoxContainer.new()
    var bullet := CityUi.label(mark, 15 * points, RealmUi.GOLD, true)
    bullet.add_theme_constant_override("shadow_offset_y", 0)
    bullet.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    row.add_child(bullet)
    row.add_child(_words(text, 15 * points))
    return row

## What the building changes, asked of the existing rules before and after it stands; no formula is repeated here.
static func effects(site: Dictionary, name_of: String) -> PackedStringArray:
    var before: Dictionary = site.duplicate(true)
    before.occupation_turns = 0
    before.occupied_this_turn = false
    before.buildings.erase(name_of)
    if name_of == "City Hall" and not before.buildings.has("Town Hall"):
        before.buildings.append("Town Hall")
    var after: Dictionary = before.duplicate(true)
    if name_of == "City Hall":
        after.buildings.erase("Town Hall")
    if not after.buildings.has(name_of):
        after.buildings.append(name_of)
    var result := PackedStringArray()
    var income := Economy.settlement_income(after) - Economy.settlement_income(before)
    var capacity := Construction._garrison_capacity(after.buildings) - Construction._garrison_capacity(before.buildings)
    if income > 0:
        result.append("+%d gold per day" % income)
    if capacity > 0:
        result.append("+%d garrison room" % capacity)
    if name_of == "City Walls":
        result.append("+%d%% attack and +%d%% defense for the troops inside" % [
            roundi(Battle.CITY_WALLS.attack_bonus * 100), roundi(Battle.CITY_WALLS.defense_bonus * 100)])
        result.append("+%d defense for every defender, heroes too" % Battle.CITY_WALLS.defense)
    if name_of in ["Town Hall", "City Hall"]:
        result.append("+%d XP for each hero who visits, once per city" % Construction.HALL_XP)
    return result
