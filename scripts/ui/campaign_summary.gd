class_name CampaignSummary
extends VBoxContainer

## Graphical Victory/Defeat summary (TAD v0.12 section 7, #535): campaign totals as badge tiles and an
## expandable day-grouped timeline built from the viewer's Kingdom Journal. It reads only the viewer's own
## projected history and totals; detailed reports stay in the Journal.

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const StatusBadge = preload("res://scripts/ui/status_badge.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Score = preload("res://scripts/core/campaign_score.gd")
const ScoreText = preload("res://scripts/ui/score_text.gd")
const TILES := [
    ["captured", "Cities captured", "city:castle"], ["lost_settlements", "Cities lost", "city:village"], ["battles_won", "Battles won", "built"],
    ["battles_lost", "Battles lost", "battle"], ["heroes_defeated", "Heroes beaten", "troops"],
    ["artifacts_found", "Artifacts found", "artifact:iron_helm"],
]

var timeline_box: VBoxContainer
var timeline_button: Button
var tiles: GridContainer

func _init() -> void:
    name = "CampaignSummary"
    add_theme_constant_override("separation", 8)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL

## The score, its parts and its title (#802); it stands above the totals.
func show_score(facts: Dictionary, place: String) -> void:
    var points := CityUi.unit(self) if is_inside_tree() else 1.0
    var parts := Score.calculate(facts)
    var panel := PanelContainer.new()
    panel.name = "VictoryScore"
    panel.add_theme_stylebox_override("panel", CityUi.box(RavenTheme.NAVY_DEEP, RavenTheme.BRASS, 2, 10, 9 * points))
    add_child(panel)
    move_child(panel, 0)
    var rows := VBoxContainer.new()
    rows.add_theme_constant_override("separation", int(2 * points))
    panel.add_child(rows)
    # The total first: a phone on its side shows only the top of the box without scrolling.
    _score_row(rows, tr("Score · %s") % tr(Score.title(parts.score)), ScoreText.number(parts.score), 21 * points, true)
    rows.set_meta("score", true)
    var placed := CityUi.label(place, 15 * points)
    placed.name = "ScorePlace"
    placed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # sixteen wide letters are wider than a phone
    rows.add_child(placed)
    rows.add_child(HSeparator.new())
    for line: Array in ScoreText.lines(facts):
        _score_row(rows, line[0], "+" + ScoreText.number(line[1]), 15 * points)

func _score_row(rows: VBoxContainer, words: String, value: String, font_size: float, total := false) -> void:
    var color := RavenTheme.BRASS_LIGHT if total else RavenTheme.CREAM
    var row := HBoxContainer.new()
    row.set_meta("score", true)  # read out with the ending
    rows.add_child(row)
    var left := CityUi.label(words, font_size, color, total)
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(left)
    row.add_child(CityUi.label(value, font_size, color, true))

func show_summary(stats: Dictionary, records: Array, viewer: int) -> void:
    for child in get_children():
        remove_child(child)
        child.queue_free()
    tiles = GridContainer.new()
    tiles.columns = 3
    tiles.add_theme_constant_override("h_separation", 6)
    tiles.add_theme_constant_override("v_separation", 6)
    tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    add_child(tiles)
    if not stats.get("tracked", false):
        var note := Label.new()
        note.text = "Totals were not tracked for this campaign (saved before v0.12). The timeline below still lists what was recorded."
        note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        add_child(note)
        move_child(note, 0)
    else:
        for tile: Array in TILES:
            tiles.add_child(_tile(int(stats.get(tile[0], 0)), tile[1], tile[2]))
    timeline_button = Button.new()
    timeline_button.name = "TimelineToggle"
    timeline_button.text = "Campaign timeline"
    UiStyle.keep_touch_height(timeline_button, 44)
    var points := CityUi.unit(self) if is_inside_tree() else 1.0
    RavenTheme.apply_wood_button(timeline_button, int(16 * points))
    timeline_button.toggle_mode = true
    add_child(timeline_button)
    timeline_box = VBoxContainer.new()
    timeline_box.name = "Timeline"
    timeline_box.visible = false
    timeline_box.add_theme_constant_override("separation", 4)
    add_child(timeline_box)
    for day: Dictionary in timeline(records, viewer):
        var heading := Label.new()
        heading.text = "Day %d" % int(day.day)
        heading.add_theme_font_override("font", RavenTheme.body_font(true))
        heading.add_theme_font_size_override("font_size", int(16 * points))
        heading.add_theme_color_override("font_color", RavenTheme.BRASS_LIGHT)
        timeline_box.add_child(heading)
        for line: String in day.lines:
            var label := Label.new()
            label.text = line
            label.add_theme_font_size_override("font_size", int(15 * points))
            label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            timeline_box.add_child(label)
    if timeline_box.get_child_count() == 0:
        var empty := Label.new()
        empty.text = "No events were recorded."
        timeline_box.add_child(empty)
    timeline_button.toggled.connect(func(open: bool) -> void: timeline_box.visible = open)

## `picture` is a badge ID, or "city:<kind>" and "artifact:<id>" for the game's own artwork.
func _tile(value: int, caption: String, picture: String) -> Control:
    var points := CityUi.unit(self) if is_inside_tree() else 1.0
    var panel := PanelContainer.new()
    var page: StyleBox = RavenTheme.panel_style("parchment").duplicate()
    page.content_margin_left = 15.0 * points  # captions wrap clear of the painted corners
    page.content_margin_right = 15.0 * points
    panel.add_theme_stylebox_override("panel", page)
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    panel.add_child(column)
    var badge: Control
    if picture.begins_with("city:"):
        badge = CityUi.picture(ArtAssets.city_thumbnail_kind(picture.trim_prefix("city:")), 28.0 * points, 24.0 * points)
    elif picture.begins_with("artifact:"):
        badge = CityUi.picture(ArtAssets.artifact_icon(picture.trim_prefix("artifact:")), 28.0 * points, 24.0 * points)
    else:
        badge = StatusBadge.make(picture, 24.0 * points)
    badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    column.add_child(badge)
    var number := Label.new()
    number.text = str(value)
    number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    number.add_theme_font_override("font", RavenTheme.body_font(true))
    number.add_theme_font_size_override("font_size", int(22 * points))
    number.add_theme_color_override("font_color", RavenTheme.INK)
    column.add_child(number)
    var label := Label.new()
    label.text = caption
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", int(13 * points))
    label.add_theme_color_override("font_color", RavenTheme.INK)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(label)
    return panel

## Day-grouped, newest day last. Battle entries become one line each; a daily receipt contributes its
## completed buildings and income so the story reads in order.
static func timeline(records: Array, viewer: int) -> Array[Dictionary]:
    var by_day := {}
    for record: Dictionary in records:
        var payload: Dictionary = record.get("payload", {})
        if record.get("kind") == "battle":
            var day := int(payload.get("day", 0))
            var line := ""
            var tile: Vector2i = payload.get("tile", Vector2i.ZERO)
            var won: bool = (payload.get("outcome", 1) == 0 and payload.get("attacker_faction") == viewer) \
                or (payload.get("outcome", 0) == 1 and payload.get("defender_faction") == viewer)
            if payload.get("captured", false):
                line = "%s %s at %d, %d" % ["Captured" if payload.get("attacker_faction") == viewer else "Lost", str(payload.get("capture_target", "a settlement")), tile.x + 1, tile.y + 1]
            else:
                line = "%s battle at %d, %d" % ["Won" if won else "Lost", tile.x + 1, tile.y + 1]
            by_day.get_or_add(day, []).append(line)
        elif record.get("kind") == "daily":
            var turn: Vector2i = payload.get("turn", Vector2i.ZERO)
            var lines: Array = by_day.get_or_add(turn.y, [])
            for gate: Vector2i in payload.get("settlements", {}):
                var update: Dictionary = payload.settlements[gate]
                if update.has("building"):
                    lines.append("%s completed at %d, %d" % [str(update.building).replace("_", " ").capitalize(), gate.x + 1, gate.y + 1])
    var days: Array = by_day.keys()
    days.sort()
    var result: Array[Dictionary] = []
    for day: int in days:
        if not by_day[day].is_empty():
            result.append({"day": day, "lines": by_day[day]})
    return result
