extends PanelContainer

## The single place that reports the construction slot (TAD v0.13 7.1), above the tabs and never inside a scroll area.
signal choose_pressed

const Economy = preload("res://scripts/core/economy.gd")
const Construction = preload("res://scripts/core/construction.gd")

var picture: TextureRect
var badge: StatusBadge
var title: Label
var detail: Label
var bar: ProgressBar
var choose: Button
var extra: HBoxContainer
var row: HBoxContainer

func _ready() -> void:
    name = "ConstructionStatus"
    row = HBoxContainer.new()
    add_child(row)
    picture = CityUi.picture(null, 0, 0)
    row.add_child(picture)
    badge = StatusBadge.make("plus", 10)
    picture.add_child(badge)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 2)
    row.add_child(column)
    title = CityUi.label("", 15, RavenTheme.CREAM, true)
    title.name = "ConstructionStatusTitle"
    title.clip_text = true
    title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    title.resized.connect(_fit_title)
    column.add_child(title)
    bar = ProgressBar.new()
    bar.show_percentage = false
    bar.max_value = 1.0
    bar.add_theme_stylebox_override("background", CityUi.box(Color("0a1226"), RavenTheme.BRASS_DARK, 2, 6, 0))
    bar.add_theme_stylebox_override("fill", CityUi.box(Color("4f8fdc"), Color("a9d0ff"), 2, 6, 0))
    column.add_child(bar)
    detail = CityUi.label("", 13)
    detail.name = "ConstructionStatusDetail"
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(detail)
    extra = HBoxContainer.new()
    row.add_child(extra)
    choose = Button.new()
    choose.name = "ChooseBuilding"
    choose.text = tr("Choose")
    choose.accessibility_name = tr("Choose a building")
    choose.pressed.connect(func() -> void: choose_pressed.emit())
    row.add_child(choose)

func show_status(state, city: Dictionary, offer_choice: bool) -> void:
    _describe(state, city, offer_choice)
    _fit_title()

## A long building name takes a slightly smaller size; when even that is too wide, the picture makes room for it (#712).
func _fit_title() -> void:
    var points := CityUi.unit(self)
    var font := title.get_theme_font("font")
    if picture.texture != null:
        var beside := title.size.x - (0.0 if picture.visible else picture.custom_minimum_size.x + row.get_theme_constant("separation"))
        var needed := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * points)).x
        picture.visible = bar.visible or needed <= beside
    var chosen := int(16 * points)
    while chosen > int(12 * points) and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, chosen).x > title.size.x:
        chosen -= 1
    if title.get_theme_font_size("font_size") != chosen:
        title.add_theme_font_size_override("font_size", chosen)

func _describe(state, city: Dictionary, offer_choice: bool) -> void:
    var points := CityUi.unit(self)
    var pending: Dictionary = city.get("pending_construction", {})
    var occupied := Economy.is_occupied(city)
    row.add_theme_constant_override("separation", int(8 * points))
    extra.add_theme_constant_override("separation", 0)
    picture.custom_minimum_size = Vector2(58, 44) * points
    badge.size = Vector2(20, 20) * points
    badge.position = Vector2(40, 26) * points
    detail.add_theme_font_size_override("font_size", int(13 * points))
    bar.custom_minimum_size.y = 9 * points
    var active := not pending.is_empty()
    add_theme_stylebox_override("panel", CityUi.box(RavenTheme.NAVY if active else RavenTheme.WOOD_DARK, Color("6fa8e8") if active else RavenTheme.BRASS_DARK, 2, 8, 5 * points))
    custom_minimum_size.y = 62 * points
    bar.visible = active
    badge.visible = active
    choose.hide()
    if active:
        var left := CityUi.days_left(state, city)
        var total := maxi(1, int(Construction.BUILDINGS[pending.building].days))
        picture.show()
        picture.texture = CityUi.building_art(pending.building, city.civilization)
        badge.status_id = "occupied" if occupied else "building"
        title.text = tr("Building %s") % pending.building
        # Never empty: a project started today has to look started.
        bar.value = clampf(1.0 - float(left) / total, 0.06, 1.0)
        detail.text = tr("%s left · ready on Day %d") % [CityUi.days_text(left), int(pending.completes_day)]
        if occupied:
            detail.text = tr("Paused by occupation · resumes Day %d") % Economy.resume_day(city, state.day)
        return
    var ready := CityUi.startable(state, city)
    var finished: String = str(city.get("turn_updates", {}).get("building", ""))
    picture.texture = CityUi.building_art(finished, city.civilization) if not finished.is_empty() else null
    picture.visible = not finished.is_empty()
    title.text = tr("%s completed") % finished if not finished.is_empty() else tr("No construction in progress")
    if occupied:
        detail.text = tr("City occupied · building resumes Day %d") % Economy.resume_day(city, state.day)
    elif ready > 0:
        detail.text = tr("1 building can be started") if ready == 1 else tr("%d buildings can be started") % ready
    else:
        detail.text = _nothing_to_start(state, city)
    choose.visible = offer_choice and ready > 0
    RavenTheme.apply_brass_button(choose, int(15 * points))
    choose.custom_minimum_size = Vector2(74, 44) * points

func _nothing_to_start(state, city: Dictionary) -> String:
    var short := false
    var unbuilt := false
    for building: String in Construction.BUILDINGS:
        var id: String = CityUi.building_state(state, city, building).id
        short = short or id == "need_gold"
        unbuilt = unbuilt or id != "built"
    if short:
        return tr("Not enough gold for the next building")
    return tr("Nothing can be started now") if unbuilt else tr("Every building is complete")
