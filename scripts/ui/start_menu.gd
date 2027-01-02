extends Control

## The screens around a campaign (issue #609, TAD 37.1): main menu, New Campaign, Settings, How to Play, the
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
const Production = preload("res://scripts/core/production.gd")
const ScoreText = preload("res://scripts/ui/score_text.gd")
const CampaignIntroduction = preload("res://scripts/ui/campaign_introduction.gd")
const DailyTips = preload("res://scripts/ui/daily_tips.gd")
const DailyRumors = preload("res://scripts/ui/daily_rumors.gd")
const KingdomShield = preload("res://scripts/ui/kingdom_shield.gd")
const MapPreview = preload("res://scripts/ui/map_preview.gd")
const AiHelp = preload("res://scripts/ui/ai_help.gd")

const CONTENT_WIDTH := 358.0  # CSS px; a phone's width less its margins
const RIVAL_NOTES: Array[String] = ["Rivals seldom attack.", "Rivals attack when the odds favor them.", "Rivals start stronger and attack sooner."]
const SOUND_LABELS: Array[String] = ["On", "Off"]
const SOUND_NOTES: Array[String] = ["Short sounds for buttons, moves, battles and rewards.", "No sound effects."]
const MUSIC_NOTES: Array[String] = ["Quiet music on the map, drums in battle.", "No music."]
const RUMOR_NOTES: Array[String] = ["News of your rivals in the report that opens each day.", "No rumors."]
const STORY_NOTES: Array[String] = ["The story opens every new campaign.", "New campaigns start at the first turn. The Legend still shows the story."]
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
var _preview: MapPreview
var _ai_help: AiHelp

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _margin = MarginContainer.new()
    _margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_margin)
    _preview = MapPreview.new()
    _ai_help = AiHelp.new()
    for window: Control in [_preview, _ai_help]:
        add_child(window)
        window.visibility_changed.connect(func() -> void: presentation_changed.emit())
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
    _preview.hide()
    _ai_help.hide()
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
    var waiting := {}  # an open window -> the name of the button that gets the focus when it closes
    for window: Control in [_preview, _ai_help]:
        var opener: Control = window.return_focus()
        if opener != null and _column != null and _column.is_ancestor_of(opener):
            waiting[window] = str(opener.name)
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
    for window: Control in waiting:
        window.return_focus_to(_column.find_child(waiting[window], true, false))
    if _preview.visible:
        _open_preview()  # for the new size of the window
    if _ai_help.visible:
        _open_ai_help()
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
            campaign, Production.week_of(entry.day), entry.day, entry.kingdom, date]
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
        choices.map = index
        _build.call_deferred(), true, CampaignChoices.MAPS_SHORT, 3 if narrow else 5)
    _map_facts(sheet)
    _section(sheet, tr("Kingdoms"))
    _player_presets(sheet)
    var rows := GridContainer.new()
    rows.name = "Kingdoms"
    rows.add_theme_constant_override("h_separation", int(_u(6)))
    rows.add_theme_constant_override("v_separation", 0)
    sheet.add_child(rows)
    # Six rows need the height of a tall phone and four that of a middling one; a shorter screen has them in pairs.
    var kingdoms := CampaignChoices.kingdoms_on(choices.map)
    var height := UiStyle.room(self).y / _unit
    rows.columns = 2 if not narrow and (kingdoms > 4 and height < 800.0 or kingdoms > 2 and height < 700.0) else 1
    for seat in range(1, CampaignChoices.kingdoms_on(choices.map) + 1):
        rows.add_child(_kingdom_row(seat, rows.columns > 1))
    var about := HBoxContainer.new()
    about.add_theme_constant_override("separation", int(_u(6)))
    sheet.add_child(about)
    var note := _text("", 14)
    note.name = "PlayersNote"
    note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    about.add_child(note)
    var hard := _text("", 14)
    hard.name = "HardNote"
    hard.add_theme_color_override("font_color", RealmUi.GOLD)
    sheet.add_child(hard)
    about.add_child(_info_button("ExplainAi", tr("What the AI levels mean"), _open_ai_help))
    if not tight:  # room between the groups, so that each choice stands on its own
        for title: Label in sheet.get_children().filter(func(child: Node) -> bool: return child.has_meta("section")).slice(1):
            var gap := Control.new()
            gap.custom_minimum_size.y = _u(6)
            sheet.add_child(gap)
            sheet.move_child(gap, title.get_index())
    var start := _menu_button("StartCampaign", tr("Start Campaign"), _start, true)
    start.custom_minimum_size.y = _touch(50)
    start.add_theme_font_size_override("font_size", _font(18))
    _describe_players()

## What the chosen map has, beside the button that shows it.
func _map_facts(sheet: Control) -> void:
    var row := HBoxContainer.new()
    row.name = "AboutMap"
    row.add_theme_constant_override("separation", int(_u(6)))
    sheet.add_child(row)
    var lines := VBoxContainer.new()
    lines.add_theme_constant_override("separation", 0)
    lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(lines)
    for line: Array in [["MapCount", CampaignChoices.map_count(choices.map), 15, RealmUi.GOLD],
            ["MapNote", CampaignChoices.map_note(choices.map), 14, RealmUi.QUIET]]:
        var label := _text(line[1], line[2])
        label.name = line[0]
        label.add_theme_color_override("font_color", line[3])
        lines.add_child(label)
    row.add_child(_info_button("PreviewMap", tr("Preview the map"), _open_preview))

func _info_button(id: String, words: String, action: Callable) -> Button:
    var button := Button.new()
    button.name = id
    button.icon = UiStyle.glyph("info")
    button.expand_icon = true
    button.add_theme_constant_override("icon_max_width", int(_u(22)))
    button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.accessibility_name = words
    button.tooltip_text = words
    button.custom_minimum_size = Vector2.ONE * _touch(44)
    button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    RealmUi.style_button(button, false, _font(15))
    _slim(button)
    for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
        button.add_theme_color_override(state, RealmUi.GOLD)
    button.pressed.connect(action)
    return button

func _open_ai_help() -> void:
    _ai_help.open(_unit, CampaignChoices.MAP_SCENARIOS[choices.map])

func _open_preview() -> void:
    _preview.open(choices, _unit)

## How many people play, who are spread over the map, and one tap for the strength of every computer kingdom.
func _player_presets(sheet: Control) -> void:
    var rows := GridContainer.new()
    rows.columns = 2
    rows.add_theme_constant_override("h_separation", int(_u(8)))
    rows.add_theme_constant_override("v_separation", 0)
    sheet.add_child(rows)
    _preset_title(rows, tr("Humans"))
    var stepper := HBoxContainer.new()
    stepper.name = "Humans"
    stepper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stepper.add_theme_constant_override("separation", int(_u(6)))
    rows.add_child(stepper)
    for step: Array in [["FewerHumans", "–", tr("Fewer humans"), -1], ["HumanCount", "", "", 0], ["MoreHumans", "+", tr("More humans"), 1]]:
        if step[3] == 0:
            var count := RealmUi.label("", _font(17), RealmUi.TEXT, true)
            count.name = step[0]
            count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            stepper.add_child(count)
            continue
        var button := Button.new()
        button.name = step[0]
        button.text = step[1]
        button.accessibility_name = step[2]
        button.custom_minimum_size.y = _touch(44)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        RealmUi.style_button(button, false, _font(18))
        _slim(button)
        button.pressed.connect(func() -> void:
            choices.share(choices.people().size() + int(step[3]))
            _describe_players())
        stepper.add_child(button)
    _preset_title(rows, tr("All AI"))
    _segments(rows, "Rivals", tr("All AI"), CampaignChoices.DIFFICULTIES, -1, [], func(index: int) -> void:
        choices.set_rivals(index)
        _describe_players.call_deferred(), true)
    rows.get_child(-1).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _preset_title(rows: Control, title: String) -> void:
    var words := _text(title, 15)
    words.autowrap_mode = TextServer.AUTOWRAP_OFF
    words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    rows.add_child(words)

## A kingdom and who plays it. Each tap names the next player.
func _kingdom_row(seat: int, paired: bool) -> Button:
    var color: String = FactionSetup.COLORS.keys()[seat - 1]
    var button := Button.new()
    button.name = "Kingdom" + color
    button.custom_minimum_size.y = _touch(44)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.set_meta("seat", seat)
    var line := HBoxContainer.new()
    line.name = "Line"
    line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
    line.offset_left = _u(8 if paired else 12)
    line.offset_right = -_u(8 if paired else 12)
    line.add_theme_constant_override("separation", int(_u(6 if paired else 10)))
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(line)
    var shield := KingdomShield.new()
    shield.name = "Shield"
    shield.color = FactionSetup.COLORS[color]
    shield.line = maxf(_u(1.5), 1.5)
    shield.custom_minimum_size = Vector2(_u(20), _u(24))
    shield.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    line.add_child(shield)
    for id: String in ["Color", "Player"]:
        var label := RealmUi.label(tr(color) if id == "Color" else "", _font(15), RealmUi.GOLD, id == "Color")
        label.name = id
        label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)  # it blurs dark words on gold
        line.add_child(label)
    line.get_node("Color").size_flags_horizontal = Control.SIZE_EXPAND_FILL
    if not paired:
        var arrows := TextureRect.new()
        arrows.name = "Arrows"
        arrows.texture = UiStyle.glyph("change")
        arrows.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        arrows.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        arrows.custom_minimum_size.x = _u(16)
        arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
        line.add_child(arrows)
    button.pressed.connect(func() -> void:
        choices.change(seat)
        _describe_players())
    return button

## Shows who plays what on the rows, the presets and the line below them. Someone has to play before a campaign starts.
func _describe_players() -> void:
    if page != "setup":
        return
    for button: Button in _column.find_child("Kingdoms", true, false).get_children():
        var who: int = choices.played_by[button.get_meta("seat") - 1]
        var human := who == CampaignChoices.HUMAN
        RealmUi.style_button(button, human, _font(15))
        _slim(button)
        var ink := RealmUi.ON_GOLD if human else RealmUi.GOLD
        var line := button.get_node("Line")
        line.get_node("Shield").edge = ink
        line.get_node("Color").add_theme_color_override("font_color", ink)
        var played_by := tr(CampaignChoices.PLAYED_BY[who])
        # Half a row has room for one word.
        line.get_node("Player").text = played_by if human or line.has_node("Arrows") else tr(CampaignChoices.DIFFICULTIES[who])
        line.get_node("Player").add_theme_color_override("font_color", ink if human else RealmUi.TEXT)
        if line.has_node("Arrows"):
            line.get_node("Arrows").modulate = ink
        button.accessibility_name = "%s: %s" % [tr("%s Kingdom") % line.get_node("Color").text, played_by]
    var levels := choices.rival_levels()
    for index in CampaignChoices.DIFFICULTIES.size():
        var preset: Button = _column.find_child("Rivals" + CampaignChoices.DIFFICULTIES[index], true, false)
        preset.set_pressed_no_signal(not levels.is_empty() and levels.all(func(level: int) -> bool: return level == index))
        preset.disabled = levels.is_empty()
    var people := choices.people().size()
    (_column.find_child("HumanCount", true, false) as Label).text = str(people)
    (_column.find_child("FewerHumans", true, false) as Button).disabled = people <= 1
    (_column.find_child("MoreHumans", true, false) as Button).disabled = people >= CampaignChoices.kingdoms_on(choices.map)
    var note: Label = _column.find_child("PlayersNote", true, false)
    var average := 0 if levels.is_empty() else ScoreText.Score.average(levels)
    note.text = tr("Tap a kingdom until it says Human. Someone has to play.") if people == 0 \
        else tr("%d players share this device. The map is hidden between turns. No score.") % people if people > 1 \
        else "%s %s" % [tr(RIVAL_NOTES[average] if levels.min() == levels.max() else "Rivals of different strength."),
            tr("Score ×%s.") % ScoreText.factor(average)]
    note.add_theme_color_override("font_color", RealmUi.GOLD if people == 0 else RealmUi.QUIET)
    var hard: Label = _column.find_child("HardNote", true, false)
    hard.visible = levels.has(CampaignChoices.FactionSetup.AiDifficulty.HARD)
    hard.text = AiHelp.hard_advantage(CampaignChoices.MAP_SCENARIOS[choices.map])
    (_column.find_child("StartCampaign", true, false) as Button).disabled = people == 0
    presentation_changed.emit()

func _start() -> void:
    choices.save(preference_path)
    campaign_requested.emit(choices)

func _leave_setup() -> void:
    if over_campaign:
        closed.emit()
    else:
        _show("main")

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
    _section(sheet, tr("Story"))
    _segments(sheet, "Story", tr("Story"), SOUND_LABELS, 0 if CampaignIntroduction.enabled(preference_path) else 1, STORY_NOTES,
        func(index: int) -> void: CampaignIntroduction.save(index == 0, preference_path))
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
