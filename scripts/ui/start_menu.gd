extends Control

## The screens around a campaign (issue #609, TAD v0.13 section 9): main menu, New Campaign, Settings, How to Play, the
## Game Guide and the Legend. It asks for things to happen through signals and never touches a campaign itself.

signal continue_requested
signal restore_requested(path: String)
signal campaign_requested(choices: CampaignChoices)
signal tutorial_requested
signal story_requested
signal closed  # Back on a screen that was opened over a running campaign
signal presentation_changed

const CampaignChoices = preload("res://scripts/ui/campaign_choices.gd")
const GameGuide = preload("res://scripts/ui/game_guide.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Sounds = preload("res://scripts/ui/sounds.gd")
const Music = preload("res://scripts/ui/music.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const SWORD = preload("res://assets/ui/menu-sword.svg")
const MenuTitle = preload("res://scripts/ui/menu_title.gd")
const HallOfFame = preload("res://scripts/core/hall_of_fame.gd")
const ScoreText = preload("res://scripts/ui/score_text.gd")
const DailyTips = preload("res://scripts/ui/daily_tips.gd")
const DailyRumors = preload("res://scripts/ui/daily_rumors.gd")

const CONTENT_WIDTH := 358.0  # CSS px; a phone's width less its margins
const DIFFICULTY_NOTES: Array[String] = [
    "Rivals explore and seldom attack, but take undefended cities. They leave treasure chests alone.",
    "Rivals attack when the odds are in their favor. On maps above Extra Small they come looking for you.",
    "Rivals start richer, earn more and take even fights. On maps above Extra Small they set out within days.",
]
const HOT_SEAT_NOTE := "Two players share this device, one as Blue and one as Orange. The map is hidden between turns."
const SOUND_LABELS: Array[String] = ["On", "Off"]
const SOUND_NOTES: Array[String] = ["Short sounds for buttons, moves, battles and rewards.", "No sound effects."]
const MUSIC_NOTES: Array[String] = ["Quiet music on the map, drums in battle.", "No music."]
const RUMOR_NOTES: Array[String] = ["News of your rivals in the report that opens each day.", "No rumors."]
const TIP_NOTES: Array[String] = ["A short tip in the report that opens each day.", "No tips."]
const MOTION_LABELS: Array[String] = ["System", "On", "Off"]
const MOTION_MODES: Array[int] = [0, 2, 1]  # Animations System / On / Off as reduced-motion modes
const MOTION_NOTES: Array[String] = [
    "Follows this device's Reduce Motion setting.", "Animations always play.", "Animations are kept to a minimum.",
]

var page := ""
var preference_path := CampaignChoices.PREFERENCE_PATH
var choices: CampaignChoices
var hall_path := HallOfFame.PATH
var hall_map := 0  # 0 = all maps, else the index in CampaignChoices.MAPS + 1
var hall_difficulty := 0  # 0 = all
var over_campaign := false  # the page was opened from a campaign, so its Back leads there
var slots: Array[Dictionary] = []
var saved_summary := ""  # "" when there is no save that can be continued
var version_text := ""
var feedback := ""
var slots_feedback := ""  # why a save could not be opened
var _margin: MarginContainer
var _column: VBoxContainer
var css_unit := Callable()  # canvas px per CSS px, from the scene that owns this menu
var _unit := 1.0
var _topic := 0
var _refit_pending := false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _margin = MarginContainer.new()
    _margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_margin)
    resized.connect(_refit)
    hide()

func open_main(summary: String, message := "") -> void:
    over_campaign = false
    saved_summary = summary
    feedback = message
    _show("main")

func open_slots(entries: Array[Dictionary], running: bool, message := "") -> void:
    over_campaign = running
    slots = entries
    slots_feedback = message
    _show("slots")

## Settings and the Game Guide while a campaign is running.
func open_settings() -> void:
    over_campaign = true
    _show("settings")

func open_guide() -> void:
    over_campaign = true
    _show("guide")

## Back from the story.
func open_legend() -> void:
    _show("legend")
    find_child("WatchStory", true, false).grab_focus()

func open_setup(summary: String, running := false) -> void:
    over_campaign = running
    saved_summary = summary
    choices = CampaignChoices.load_saved(preference_path)
    _show("setup")

func open_hall(running := false, map := 0) -> void:
    over_campaign = running
    hall_map = map
    hall_difficulty = 0
    _show("hall")

func _show(next: String) -> void:
    page = next
    show()
    _build()

## Sizes follow the canvas, so a rotated or resized window rebuilds the page once the layout settles.
func _refit() -> void:
    if visible and not _refit_pending:
        _refit_pending = true
        (func() -> void:
            _refit_pending = false
            if visible:
                _build()).call_deferred()

func _u(css: float) -> float:
    return ceilf(css * _unit)

## A height that stays at least 44 CSS px where the text unit is capped (a window narrower than any iPhone).
func _touch(css: float) -> float:
    return maxf(_u(css), ceilf(44.0 / maxf(UiStyle.canvas_scale(self), 0.01)))

func _font(css: int) -> int:
    return int(round(css * _unit))

func _build() -> void:
    _unit = css_unit.call() if css_unit.is_valid() else clampf(1.0 / UiStyle.canvas_scale(self), 0.5, 2.0)
    var side := maxf(_u(16), (UiStyle.room(self).x - _u(CONTENT_WIDTH)) * 0.5)
    for edge: String in ["left", "right"]:
        _margin.add_theme_constant_override("margin_" + edge, int(side))
    for edge: String in ["top", "bottom"]:
        _margin.add_theme_constant_override("margin_" + edge, int(_u(14)))
    # Keyboard focus follows the page: the same control when it is still there, else the first one.
    var focused := get_viewport().gui_get_focus_owner()
    var had_focus := focused != null and _column != null and _column.is_ancestor_of(focused)
    var focused_name := str(focused.name) if had_focus else ""
    var focus_shown := had_focus and focused.has_focus(true)
    if _column != null:
        _margin.remove_child(_column)
        _column.queue_free()
    _column = VBoxContainer.new()
    _column.add_theme_constant_override("separation", int(_u(10)))
    _margin.add_child(_column)
    match page:
        "main": _build_main()
        "setup": _build_setup()
        "slots": _build_slots()
        "hall": _build_hall()
        "settings": _build_settings()
        "how_to": _build_how_to()
        "guide": _build_guide()
        "topic": _build_topic()
        "legend": _build_legend()
    if had_focus:
        var next := _column.find_child(focused_name, true, false) as Button
        if next == null or next.disabled:
            next = _column.find_children("*", "Button", true, false).front()
        next.grab_focus(not focus_shown)
    presentation_changed.emit()

# ---- main menu ------------------------------------------------------------------------------------------------

func _build_main() -> void:
    var screen := UiStyle.room(self) / _unit
    var sideways := screen.y < 480.0 and screen.x > 560.0
    var side := int(maxf(_u(16), (screen.x - (760.0 if sideways else 520.0)) * 0.5 * _unit))
    for edge: String in ["left", "right"]:
        _margin.add_theme_constant_override("margin_" + edge, side)
    var titles: BoxContainer = _column
    var actions: BoxContainer = _column
    if sideways:
        titles = HBoxContainer.new()
        titles.add_theme_constant_override("separation", int(_u(24)))
        titles.size_flags_vertical = Control.SIZE_EXPAND_FILL
        _column.add_child(titles)
    var compact := screen.y < 740.0
    _column.add_theme_constant_override("separation", 0)
    var heading := MenuTitle.new()
    heading.beside = sideways
    heading.custom_minimum_size.y = _u(92.0 if compact else MenuTitle.HEIGHT)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.accessibility_name = tr("Warlords of the Last Crown")
    if sideways:
        heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    else:
        _margin.add_theme_constant_override("margin_top", int(_u(24 if compact else 50)))
        _margin.add_theme_constant_override("margin_bottom", int(_u(9 if compact else 26)))
        heading.custom_minimum_size.x = _u(MenuTitle.WIDTH * 0.8)
    titles.add_child(heading)
    if not sideways:
        var open_view := Control.new()
        open_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
        open_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
        titles.add_child(open_view)
    if sideways:
        actions = VBoxContainer.new()
        actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        actions.alignment = BoxContainer.ALIGNMENT_CENTER
        actions.add_theme_constant_override("separation", 0)
        titles.add_child(actions)
    if not feedback.is_empty():
        actions.add_child(_text(feedback, 15, true, true))
    var can_continue := not saved_summary.is_empty()
    if can_continue:
        _menu_button("ResumeCampaign", tr("Continue Game"), continue_requested.emit, true, saved_summary, actions)
    _menu_button("OpenNewGame", tr("New Campaign"), open_setup_from_menu, not can_continue, "", actions)
    if not _hall_in_settings():
        _menu_button("OpenHallOfFame", tr("Hall of Fame"), open_hall, false, "", actions)
    _menu_button("OpenHowToPlay", tr("How to Play"), _show.bind("how_to"), false, "", actions)
    _menu_button("OpenSettings", tr("Settings"), _show.bind("settings"), false, "", actions)
    var reserved := 28.0 if sideways else (33.0 if compact else 76.0) + heading.custom_minimum_size.y / _unit
    _squeeze(actions, screen.y - reserved)

## The shortest screens have room for four large buttons under the title; there the list opens from Settings.
func _hall_in_settings() -> bool:
    var screen := UiStyle.room(self) / _unit
    return screen.y < (330.0 if screen.x > 560.0 else 600.0)

## On a short screen the buttons share the missing height; none gets lower than a touch target or its two lines.
func _squeeze(actions: BoxContainer, room: float) -> void:
    var gap := float(actions.get_theme_constant("separation"))
    var missing := -gap - room * _unit
    var buttons: Array[Button] = []
    for child: Control in actions.get_children():
        if child is Button:
            buttons.append(child)
            missing += child.custom_minimum_size.y + gap
        elif child is Label:
            var label: Label = child
            missing += gap + label.get_theme_font("font").get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER,
                actions.get_child(-1).custom_minimum_size.x, label.get_theme_font_size("font_size")).y
    for index in buttons.size():
        var button := buttons[index]
        var lowest := _touch(44.0 if button.get_child_count() == 0 else 56.0)
        var share := maxf(missing, 0.0) / (buttons.size() - index)
        var height := maxf(minf(lowest, button.custom_minimum_size.y), floorf(button.custom_minimum_size.y - share))
        missing -= button.custom_minimum_size.y - height
        button.custom_minimum_size.y = height

func _build_slots() -> void:
    _header(tr("Saved Games"), _leave_setup)
    if not slots_feedback.is_empty():
        _column.add_child(_text(slots_feedback, 16, true, true))
    var body := _scroll_body()
    for index in slots.size():
        var entry: Dictionary = slots[index]
        var kind := tr("Autosave") if entry.automatic else tr("Slot %d") % entry.slot
        if entry.status != "saved":
            var state := tr("Empty") if entry.status == "empty" else tr("Cannot be read by this version")
            var empty := _menu_button("Restore%d" % index, tr("%s · %s") % [kind, state], func() -> void: pass, false, "", body)
            empty.disabled = true
            RealmUi.focus_inside(empty)
            empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            continue
        var campaign := tr("Legacy campaign") if entry.id == 0 else tr("Campaign %d") % entry.id
        var map := tr(str(entry.map).capitalize())
        var date := Time.get_datetime_string_from_unix_time(floori(entry.stamp / 1000000.0), true)
        var title := tr("%s · %s") % [kind, map]
        if entry.recovered:
            title += tr(" · Recovered")
        var detail := tr("%s\nWeek %d · Day %d · %s\n%s UTC") % [
            campaign, ceili(entry.day / 7.0), entry.day, entry.kingdom, date]
        var button := _menu_button("Restore%d" % index, title, restore_requested.emit.bind(entry.path), false, detail, body)
        RealmUi.focus_inside(button)
        button.custom_minimum_size.y = _touch(150 if entry.recovered else 128)  # "Recovered" takes a second line
        button.accessibility_name = "%s · %s" % [title, detail.replace("\n", " · ")]

func open_setup_from_menu() -> void:
    open_setup(saved_summary)

# ---- new campaign ---------------------------------------------------------------------------------------------

func _build_setup() -> void:
    _header(tr("New Campaign"), _leave_setup)
    var body := _scroll_body()
    var sheet := _sheet(body)
    # A phone with the browser's bars showing has no height to spare: every choice still fits without scrolling.
    var tight := UiStyle.room(self).y / _unit < 740.0
    if tight:
        sheet.add_theme_constant_override("separation", int(_u(3)))
    _section(sheet, tr("Map"))
    var narrow := UiStyle.room(self).x / _unit < 350.0
    _segments(sheet, "Map", tr("Map"), CampaignChoices.MAPS, choices.map, [], func(index: int) -> void:
        var had_rivals := choices.computer_rivals() > 0
        choices.map = index
        _describe_map(sheet)
        if had_rivals != (choices.computer_rivals() > 0):  # Difficulty comes or goes
            _build.call_deferred(), true, CampaignChoices.MAPS_SHORT, 3 if narrow else 5)
    var about := VBoxContainer.new()
    about.name = "AboutMap"
    about.add_theme_constant_override("separation", 0)
    sheet.add_child(about)
    for line: Array in [["MapCount", RealmUi.GOLD], ["MapNote", RealmUi.QUIET]]:
        var label := _text("", 15 if line[0] == "MapCount" else 14, true)
        label.name = line[0]
        label.add_theme_color_override("font_color", line[1])
        about.add_child(label)
    _describe_map(sheet)
    _section(sheet, tr("Players"))
    _segments(sheet, "Players", tr("Players"), CampaignChoices.PLAYERS, choices.players - 1, [], func(index: int) -> void:
        choices.players = index + 1
        _build.call_deferred(), true)
    if choices.hot_seat():
        var shared := _text(tr(HOT_SEAT_NOTE), 14, true)
        shared.name = "HotSeatNote"
        shared.add_theme_color_override("font_color", RealmUi.QUIET)
        sheet.add_child(shared)
    else:
        _kingdom_cards(sheet)
    if choices.computer_rivals() > 0:
        _section(sheet, tr("Difficulty"))
        _segments(sheet, "Difficulty", tr("Difficulty"), CampaignChoices.DIFFICULTIES, choices.difficulty, DIFFICULTY_NOTES,
            func(index: int) -> void: choices.difficulty = index, true)
    _section(sheet, tr("First turn"))
    var openers: Array[String] = ["Player", "Computer", "Random"]
    if choices.hot_seat():
        openers = ["Blue", "Orange", "Random"]
    _segments(sheet, "FirstTurn", tr("First Turn"), openers, choices.first_turn, [],
        func(index: int) -> void: choices.first_turn = index, true)
    if not tight:  # room between the groups, so that each choice stands on its own
        for title: Label in sheet.get_children().filter(func(child: Node) -> bool: return child.has_meta("section")).slice(1):
            var gap := Control.new()
            gap.custom_minimum_size.y = _u(6)
            sheet.add_child(gap)
            sheet.move_child(gap, title.get_index())
    if not saved_summary.is_empty():
        _column.add_child(_text(tr("Latest save: %s") % saved_summary, 14, true, true))
    var start := _menu_button("StartCampaign", tr("Start Campaign"), _start, true)
    start.custom_minimum_size.y = _touch(50)
    start.add_theme_font_size_override("font_size", _font(18))

func _describe_map(sheet: Control) -> void:
    (sheet.get_node("AboutMap/MapCount") as Label).text = CampaignChoices.map_count(choices.map)
    (sheet.get_node("AboutMap/MapNote") as Label).text = CampaignChoices.map_note(choices.map, choices.players)

func _kingdom_cards(sheet: Control) -> void:
    var kingdoms := HBoxContainer.new()
    kingdoms.add_theme_constant_override("separation", int(_u(6)))
    sheet.add_child(kingdoms)
    var group := ButtonGroup.new()
    for seat: int in [1, 2]:
        kingdoms.add_child(_kingdom_card(seat, group))

func _start() -> void:
    choices.save(preference_path)
    campaign_requested.emit(choices)

func _leave_setup() -> void:
    if over_campaign:
        closed.emit()
    else:
        _show("main")

func _kingdom_card(seat: int, group: ButtonGroup) -> Button:
    var color: String = CampaignChoices.KINGDOMS[seat - 1]
    var card := Button.new()
    card.name = "Kingdom" + color
    card.toggle_mode = true
    card.button_group = group
    card.button_pressed = choices.kingdom == seat
    card.accessibility_name = tr("%s Kingdom") % color
    card.custom_minimum_size.y = _touch(44)
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    RealmUi.style_button(card, false, _font(15))
    _slim(card)
    var line := HBoxContainer.new()
    line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    line.alignment = BoxContainer.ALIGNMENT_CENTER
    line.add_theme_constant_override("separation", int(_u(8)))
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(line)
    var art := Control.new()
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    art.custom_minimum_size = Vector2(_u(20), _u(24))
    art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    art.draw.connect(func() -> void: _draw_shield(art, FactionSetup.COLORS[color], RealmUi.ON_GOLD if card.button_pressed else RealmUi.GOLD))
    line.add_child(art)
    var label := RealmUi.label(tr(color), _font(15), RealmUi.GOLD, true)
    label.name = "Name"
    label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)  # it blurs dark words on gold
    line.add_child(label)
    card.pressed.connect(func() -> void: card.button_pressed = true)
    var tint := func(chosen: bool) -> void:
        label.add_theme_color_override("font_color", RealmUi.ON_GOLD if chosen else RealmUi.GOLD)
    tint.call(card.button_pressed)
    card.toggled.connect(func(chosen: bool) -> void:
        tint.call(chosen)
        art.queue_redraw()
        if chosen:
            choices.kingdom = seat
        presentation_changed.emit())
    return card

## The kingdom's shield, in its color.
func _draw_shield(art: Control, color: Color, edge: Color) -> void:
    var deep := Color.from_hsv(color.h, minf(color.s * 1.9, 0.85), 0.72)
    var outline := PackedVector2Array()
    for point: Vector2 in [Vector2(0, 0.06), Vector2(0.5, 0), Vector2(1, 0.06), Vector2(1, 0.5), Vector2(0.86, 0.76),
            Vector2(0.5, 1), Vector2(0.14, 0.76), Vector2(0, 0.5)]:
        outline.append(point * art.size)
    art.draw_colored_polygon(outline, deep)
    art.draw_colored_polygon(PackedVector2Array([outline[1], outline[2], outline[3], outline[4], outline[5]]), deep.darkened(0.22))
    outline.append(outline[0])
    art.draw_polyline(outline, edge, maxf(_u(1.5), 1.5), true)
    # A plain three-point crown as the charge.
    var c := Vector2(0.5, 0.44) * art.size
    var r := art.size.x * 0.28
    art.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(-r, -r * 0.5), c + Vector2(-r * 0.45, r * 0.1),
        c + Vector2(0, -r * 0.8), c + Vector2(r * 0.45, r * 0.1), c + Vector2(r, -r * 0.5), c + Vector2(r, r * 0.7)]), RealmUi.GOLD)

## The plate is drawn lower than the button, which keeps the height of a finger.
func _slim(button: Button) -> void:
    for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
        var plate := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
        for side: Side in [SIDE_TOP, SIDE_BOTTOM]:
            plate.set_expand_margin(side, -_u(3))
        button.add_theme_stylebox_override(state, plate)

# ---- settings -------------------------------------------------------------------------------------------------

func _build_settings() -> void:
    _header(tr("Settings"), _leave_setup)
    var body := _scroll_body()
    var sheet := _sheet(body)
    _section(sheet, tr("Animations"))
    var mode := ReducedMotion.saved_mode(preference_path)
    _segments(sheet, "Animations", tr("Animations"), MOTION_LABELS, MOTION_MODES.find(mode), MOTION_NOTES,
        func(index: int) -> void: ReducedMotion.save_mode(MOTION_MODES[index], preference_path))
    _section(sheet, tr("Sound"))
    _segments(sheet, "Sound", tr("Sound"), SOUND_LABELS, 0 if Sounds.saved(preference_path) else 1, SOUND_NOTES,
        func(index: int) -> void: Sounds.save(index == 0, preference_path))
    _section(sheet, tr("Music"))
    _segments(sheet, "Music", tr("Music"), SOUND_LABELS, 0 if Music.saved(preference_path) else 1, MUSIC_NOTES,
        func(index: int) -> void: Music.save(index == 0, preference_path))
    _section(sheet, tr("Tips"))
    _segments(sheet, "Tips", tr("Tips"), SOUND_LABELS, 0 if DailyTips.saved(preference_path) else 1, TIP_NOTES,
        func(index: int) -> void: DailyTips.save(index == 0, preference_path))
    _section(sheet, tr("Rumors"))
    _segments(sheet, "Rumors", tr("Rumors"), SOUND_LABELS, 0 if DailyRumors.saved(preference_path) else 1, RUMOR_NOTES,
        func(index: int) -> void: DailyRumors.save(index == 0, preference_path))
    if _hall_in_settings() and not over_campaign:
        var hall := _menu_button("OpenHallOfFame", tr("Hall of Fame"), open_hall, false, "", body)
        RealmUi.focus_inside(hall)
    var about := _sheet(body, true)
    about.name = "About"
    _section(about, tr("About"))
    about.add_child(_text(tr("Warlords of the Last Crown"), 18))
    var version := _text(version_text, 15)
    version.name = "VersionText"
    about.add_child(version)

# ---- hall of fame ---------------------------------------------------------------------------------------------

func _build_hall() -> void:
    _header(tr("Hall of Fame"), _leave_setup)
    var body := _scroll_body()
    body.add_theme_constant_override("separation", int(_u(8)))
    var filters := _sheet(body)
    var maps: Array[String] = ["All"]
    maps.append_array(CampaignChoices.MAPS)
    _segments(filters, "HallMap", tr("Map"), maps, hall_map, [], func(index: int) -> void:
        hall_map = index
        _build.call_deferred())
    var levels: Array[String] = ["All"]
    levels.append_array(CampaignChoices.DIFFICULTIES)
    _segments(filters, "HallDifficulty", tr("Difficulty"), levels, hall_difficulty, [], func(index: int) -> void:
        hall_difficulty = index
        _build.call_deferred())
    var scenarios: Array = [] if hall_map == 0 else ["small", "seeded_small"] if hall_map == 2 else [CampaignChoices.MAP_SCENARIOS[hall_map - 1]]
    var hall: HallOfFame = HallOfFame.open(hall_path)
    var best: Array[Dictionary] = hall.best(scenarios, hall_difficulty - 1)
    if best.is_empty():
        body.add_child(_text(tr("No victories here yet. Win a campaign to enter your name.") if hall.entries.is_empty()
            else tr("No victories with this choice yet."), 17, true, true))
    for index in best.size():
        body.add_child(_hall_row(index + 1, best[index]))
    var about := _sheet(body, true)
    about.name = "ScoreRules"
    _section(about, tr("How the score works"))
    for rule: String in ScoreText.rules():
        about.add_child(_text(rule, 15))
    about.add_child(_text(tr("The list is kept on this device: the ten best victories on each map."), 15))

func _hall_row(rank: int, entry: Dictionary) -> Control:
    var card := PanelContainer.new()
    card.name = "HallEntry%d" % rank
    var frame := CityUi.box(RealmUi.PLATE, FactionSetup.COLORS.get(entry.color, RealmUi.EDGE), 2, 8, _u(8))
    frame.border_width_left = int(_u(7))
    frame.content_margin_left = _u(15)
    card.add_theme_stylebox_override("panel", frame)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", int(_u(8)))
    card.add_child(row)
    var place := CityUi.label(str(rank), _font(22), RealmUi.GOLD, true)
    place.custom_minimum_size.x = _u(26)
    row.add_child(place)
    var words := VBoxContainer.new()
    words.add_theme_constant_override("separation", 0)
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(words)
    var date := Time.get_date_dict_from_unix_time(entry.finished_at + int(Time.get_time_zone_from_system().bias) * 60)  # the player's own day
    for line: Array in [[entry.player, 18, true],
            ["%s · %s" % [ScoreText.map_name(entry.scenario_id), tr(CampaignChoices.DIFFICULTIES[entry.difficulty])], 15, false],
            [tr("%s on day %d") % [ScoreText.ending(entry.outcome), entry.day], 15, false],
            ["%04d-%02d-%02d" % [date.year, date.month, date.day], 14, false]]:
        var label := CityUi.label(line[0], _font(line[1]), RealmUi.TEXT, line[2])
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        words.add_child(label)
    var total := VBoxContainer.new()
    total.add_theme_constant_override("separation", 0)
    row.add_child(total)
    for line: Array in [[ScoreText.number(entry.score), 20], [tr(ScoreText.Score.title(entry.score)), 14]]:
        var label := CityUi.label(line[0], _font(line[1]), RealmUi.GOLD, true)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        total.add_child(label)
    return card

# ---- how to play ----------------------------------------------------------------------------------------------

func _build_how_to() -> void:
    _header(tr("How to Play"), _show.bind("main"))
    var body := _scroll_body()
    var sheet := _sheet(body)
    sheet.add_child(_text(tr("New here? The tutorial walks you through a short campaign, one step at a time."), 16))
    _menu_button("StartGuidedTutorial", tr("Guided Tutorial"), tutorial_requested.emit, true, tr("Recommended for new players"), sheet)
    sheet.add_child(_text(tr("Look up how the game works, one topic at a time."), 16))
    _menu_button("OpenGameGuide", tr("Game Guide"), _show.bind("guide"), false, "", sheet)
    _menu_button("OpenLegend", tr("The Legend"), _show.bind("legend"), false, "", sheet)

func _build_guide() -> void:
    _header(tr("Game Guide"), closed.emit if over_campaign else _show.bind("how_to"))
    var body := _scroll_body()
    body.add_theme_constant_override("separation", int(_u(8)))
    var topics := GameGuide.topics()
    for index in topics.size():
        var button := Button.new()
        button.name = "Topic%d" % index
        button.text = tr(topics[index].title)
        button.icon = ArtAssets.texture(topics[index].art)
        button.expand_icon = true
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.add_theme_constant_override("icon_max_width", int(_u(44)))
        button.add_theme_constant_override("h_separation", int(_u(14)))
        button.custom_minimum_size.y = _u(56)
        RealmUi.style_button(button, false, _font(18))
        RealmUi.focus_inside(button)
        button.pressed.connect(_open_topic.bind(index))
        body.add_child(button)

func _open_topic(index: int) -> void:
    _topic = index
    _show("topic")

func _build_topic() -> void:
    var topics := GameGuide.topics()
    var topic := topics[_topic]
    _header(tr(topic.title), _show.bind("guide"))
    var body := _scroll_body()
    var sheet := _sheet(body, true)
    var art := TextureRect.new()
    art.texture = ArtAssets.texture(topic.art)
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.custom_minimum_size.y = _u(96)
    sheet.add_child(art)
    for section: Array in topic.sections:
        _section(sheet, tr(section[0]))
        sheet.add_child(_text(tr(section[1]), 16))
    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", int(_u(10)))
    _column.add_child(footer)
    for step: Array in [["PreviousTopic", tr("Previous"), -1], ["NextTopic", tr("Next"), 1]]:
        var button := Button.new()
        button.name = step[0]
        button.text = step[1]
        button.disabled = _topic + int(step[2]) < 0 or _topic + int(step[2]) >= topics.size()
        button.custom_minimum_size.y = _touch(52)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        RealmUi.style_button(button, false, _font(18))
        button.pressed.connect(_open_topic.bind(_topic + int(step[2])))
        footer.add_child(button)

func _build_legend() -> void:
    _header(tr("The Legend"), _show.bind("how_to"))
    var sheet := _sheet(_scroll_body(), true)
    var story := _text("\n\n".join(GameGuide.LEGEND.map(func(paragraph: String) -> String: return tr(paragraph))), 18)
    story.name = "LegendStory"
    sheet.add_child(story)
    _menu_button("WatchStory", tr("Watch the Story"), story_requested.emit, false, "", sheet)

# ---- shared pieces --------------------------------------------------------------------------------------------

func _header(title: String, back: Callable) -> void:
    var row := HBoxContainer.new()
    _column.add_child(row)
    var button := Button.new()
    button.name = "Back"
    button.text = tr("Back")
    button.icon = UiStyle.glyph("back")
    button.expand_icon = true
    button.add_theme_constant_override("icon_max_width", int(_u(20)))
    button.custom_minimum_size = Vector2(_u(88), _touch(48))
    RealmUi.style_button(button, false, _font(16))
    button.pressed.connect(back)
    row.add_child(button)
    var heading := Label.new()
    heading.name = "Heading"
    heading.text = title
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    RealmUi.style_title(heading, _font(30))
    heading.add_theme_color_override("font_outline_color", RealmUi.PAGE)
    heading.add_theme_constant_override("outline_size", int(_u(6)))
    row.add_child(heading)
    # As wide as Back, so the title sits in the middle of the screen; a narrow phone gives the room to the title.
    var balance := Control.new()
    var spare := size.x - _u(32) - button.get_combined_minimum_size().x - heading.get_combined_minimum_size().x \
        - 2 * row.get_theme_constant("separation")
    balance.custom_minimum_size.x = clampf(spare, 0.0, button.get_combined_minimum_size().x)
    row.add_child(balance)

func _scroll_body() -> VBoxContainer:
    var scroll := ScrollContainer.new()
    scroll.name = "Body"
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _column.add_child(scroll)
    var body := VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", int(_u(12)))
    scroll.add_child(body)
    return body

## A night-blue plate over the painting; `reading` gives long texts wider margins.
func _sheet(parent: Control, reading := false) -> VBoxContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", RealmUi.box(Color(RealmUi.PAGE, 0.94), RealmUi.EDGE, 2, _u(18 if reading else 14)))
    parent.add_child(panel)
    var sheet := VBoxContainer.new()
    sheet.add_theme_constant_override("separation", int(_u(8)))
    panel.add_child(sheet)
    return sheet

func _section(parent: Control, title: String) -> void:
    var label := RealmUi.label(title, _font(16 if page == "setup" else 18), RealmUi.GOLD, true)
    label.set_meta("section", true)
    parent.add_child(label)

func _text(text: String, css: int, centered := false, outlined := false) -> Label:
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size", _font(css))
    label.add_theme_color_override("font_color", RealmUi.TEXT)
    if centered:
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    if outlined:
        label.add_theme_color_override("font_outline_color", RealmUi.PAGE)
        label.add_theme_constant_override("outline_size", int(_u(5)))
    return label

## An action of the main menu: words on the painting without a plate. The main one has the sword and `detail`, the save.
func _style_main_action(button: Button, text: String, detail: String, primary: bool) -> void:
    var compact := UiStyle.room(self).y / _unit < 740.0
    button.custom_minimum_size.y = _touch(45 if compact else 51)
    button.add_theme_font_override("font", RavenTheme.body_font(primary))
    button.add_theme_font_size_override("font_size", _font(18 if compact else 20))
    button.add_theme_color_override("font_color", Color("fff1d8"))
    button.add_theme_color_override("font_hover_color", Color("ffdc89"))
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    for state: String in ["normal", "hover", "pressed", "disabled"]:
        button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    var focus := StyleBoxFlat.new()
    focus.draw_center = false
    focus.border_color = Color("ffdc89")
    focus.set_border_width_all(int(_u(2)))
    button.add_theme_stylebox_override("focus", focus)
    if not primary:
        button.text = text
        return
    button.accessibility_name = text
    button.accessibility_description = detail
    button.custom_minimum_size.y = _touch((56 if compact else 76) + (0 if detail.is_empty() else 19))
    var lines := VBoxContainer.new()
    lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    lines.alignment = BoxContainer.ALIGNMENT_CENTER
    lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lines.add_theme_constant_override("separation", 0)
    button.add_child(lines)
    var title := _text(text, 23 if compact else 27, true)
    title.autowrap_mode = TextServer.AUTOWRAP_OFF
    title.add_theme_font_override("font", RavenTheme.body_font(true))
    title.add_theme_color_override("font_color", Color("ffdb88"))
    lines.add_child(title)
    if not detail.is_empty():
        var summary := _text(detail, 13 if compact else 14, true)
        summary.add_theme_font_override("font", RavenTheme.body_font(false))
        summary.add_theme_color_override("font_color", Color("f3dbb2"))
        summary.autowrap_mode = TextServer.AUTOWRAP_OFF
        summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        lines.add_child(summary)
    var sword := TextureRect.new()
    sword.name = "Sword"
    sword.mouse_filter = Control.MOUSE_FILTER_IGNORE
    sword.texture = SWORD
    sword.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    sword.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    sword.custom_minimum_size.y = _u(20 if compact else 24)
    lines.add_child(sword)
    button.mouse_entered.connect(func() -> void: lines.modulate = Color(1.2, 1.2, 1.2))
    button.mouse_exited.connect(func() -> void: lines.modulate = Color.WHITE)
    button.button_down.connect(func() -> void: lines.modulate = Color(0.8, 0.8, 0.8))
    button.button_up.connect(func() -> void: lines.modulate = Color.WHITE)

func _menu_button(id: String, text: String, action: Callable, primary := false, detail := "", parent: Control = null) -> Button:
    var button := Button.new()
    button.name = id
    button.custom_minimum_size.y = _u(60 if detail.is_empty() else 74)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    if page == "main":
        _style_main_action(button, text, detail, primary)
    else:
        RealmUi.style_button(button, primary, _font(20))
        _add_button_content(button, text, detail, primary)
    button.pressed.connect(action)
    (_column if parent == null else parent).add_child(button)
    return button

func _add_button_content(button: Button, text: String, detail: String, primary: bool) -> void:
    if detail.is_empty():
        button.text = text
    else:
        button.accessibility_name = text
        button.accessibility_description = detail
        var lines := VBoxContainer.new()
        lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        lines.alignment = BoxContainer.ALIGNMENT_CENTER
        lines.add_theme_constant_override("separation", 0)
        lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.add_child(lines)
        for line: Array in [[text, 22, true], [detail, 15, false]]:
            var label := _text(line[0], line[1], true)
            var font := RavenTheme.body_font(line[2])
            label.add_theme_font_override("font", font)
            label.add_theme_color_override("font_color", RealmUi.ON_GOLD if primary else RealmUi.GOLD if line[2] else RealmUi.TEXT)
            if primary:
                label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
            lines.add_child(label)

## One row of choices (`slim` for a page with many, `shown` for shorter words on the buttons), with a line below that explains the chosen one where the names do not say enough.
func _segments(parent: Control, id: String, title: String, labels: Array[String], selected: int, notes: Array[String], choose: Callable,
        slim := false, shown: Array[String] = labels, columns := 0) -> void:
    var row := GridContainer.new()
    row.name = id
    row.columns = columns if columns > 0 else labels.size() if labels.size() < 5 else 3  # five long names do not fit one row on a phone
    for gap: String in ["h_separation", "v_separation"]:
        row.add_theme_constant_override(gap, int(_u(6)))
    parent.add_child(row)
    var note: Label = null
    if not notes.is_empty():
        note = _text(tr(notes[selected]), 14, true)
        note.name = id + "Note"
        note.add_theme_color_override("font_color", RealmUi.QUIET)
        parent.add_child(note)
    var group := ButtonGroup.new()
    for index in labels.size():
        var button := Button.new()
        button.name = id + labels[index]
        button.text = tr(shown[index])
        button.accessibility_name = "%s: %s" % [title, tr(labels[index])]
        button.toggle_mode = true
        button.button_group = group
        button.button_pressed = index == selected
        button.pressed.connect(func() -> void: button.button_pressed = true)  # also when activated by assistive technology
        button.custom_minimum_size.y = _touch(48)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        RealmUi.style_button(button, false, _font(17))
        if labels.size() >= 4:  # the names share little room: longer ones take two lines where four stand in a row
            if labels.size() == 4 and " " in button.text:
                button.autowrap_mode = TextServer.AUTOWRAP_WORD
            button.add_theme_font_size_override("font_size", _font(15))
        if slim:
            button.custom_minimum_size.y = _touch(44)
            button.add_theme_font_size_override("font_size", _font(14 if labels.size() > 4 else 15))
            _slim(button)
        row.add_child(button)
        button.toggled.connect(func(chosen: bool) -> void:
            if chosen:
                if note != null:
                    note.text = tr(notes[index])
                choose.call(index)
            presentation_changed.emit())
