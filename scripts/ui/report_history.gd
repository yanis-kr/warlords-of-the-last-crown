extends MarginContainer

const BattleReport = preload("res://scripts/ui/battle_report.gd")
const RoundPanel = preload("res://scripts/ui/battle_round_panel.gd")
const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

signal finished
signal presentation_changed
signal sighting_selected(tile: Vector2i)

const StatusBadge = preload("res://scripts/ui/status_badge.gd")
const NewDayReport = preload("res://scripts/ui/new_day_report.gd")
const WatchtowerSighting = preload("res://scripts/ui/watchtower_sighting.gd")

var entries: VBoxContainer
var done: Button
var title: Label
var legend: Control

func _ready() -> void:
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_child(box)
    title = Label.new()
    title.text = "Kingdom Journal"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(title)
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    entries = VBoxContainer.new()
    entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    entries.add_theme_constant_override("separation", 8)
    scroll.add_child(entries)
    legend = _marker_legend()
    box.add_child(legend)
    done = Button.new()
    done.text = "Back"
    done.custom_minimum_size.y = 48
    UiStyle.keep_touch_height(done, 48.0)
    done.pressed.connect(func() -> void: hide(); finished.emit())
    box.add_child(done)
    hide()

## What the glyphs on settlements mean (TAD v0.12 3.5); the same procedural badges are drawn on the map.
func _marker_legend() -> Control:
    var row := HBoxContainer.new()
    row.name = "MarkerLegend"
    row.add_theme_constant_override("separation", 6)
    for entry: Array in [["built", "Built"], ["troops", "Troops ready"], ["battle", "Undefended"]]:
        var badge := StatusBadge.make(entry[0], 22.0)
        badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        row.add_child(badge)
        var label := Label.new()
        label.text = entry[1]
        row.add_child(label)
    return row

## Text on its own plate.
static func _plate(label: Label, points: float) -> void:
    label.add_theme_stylebox_override("normal", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 12.0))
    label.add_theme_color_override("font_color", RealmUi.TEXT)
    label.add_theme_font_size_override("font_size", int(15 * points))

func open(records: Array, viewer: int, settlement_names := {}, faction_names := {}) -> void:
    var points := CityUi.unit(self)
    RealmUi.style_title(title, int(27 * points))
    RealmUi.style_button(done, true, int(18 * points))
    CityUi.readable(legend, points)
    for child: Node in entries.get_children():
        entries.remove_child(child)
        child.queue_free()
    if records.is_empty():
        var empty := Label.new()
        empty.text = "No messages yet."
        _plate(empty, points)
        entries.add_child(empty)
    else:
        # The engine supplies oldest first; present newest first without mutating it.
        for index in range(records.size() - 1, -1, -1):
            var record: Dictionary = records[index]
            var label := Label.new()
            label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            label.text = describe(record, viewer, settlement_names)
            _plate(label, points)
            entries.add_child(label)
            var payload: Dictionary = record.get("payload", {})
            if record.get("kind") == "daily":
                for sighting: Dictionary in payload.get("sightings", []):
                    var warning := WatchtowerSighting.new()
                    entries.add_child(warning)
                    warning.location_requested.connect(sighting_selected.emit)
                    warning.present(sighting, str(faction_names.get(sighting.faction, tr("Unknown kingdom"))))
            if record.get("kind") == "battle" and not payload.get("unavailable", false) \
                    and not payload.get("rounds_unavailable", false) and not payload.get("rounds", []).is_empty():
                var details := Label.new()
                details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                details.text = describe_rounds(payload)
                _plate(details, points)
                details.hide()
                var toggle := Button.new()
                toggle.text = "Show battle rounds"
                # Stable, unique name so assistive focus survives the Show/Hide text change.
                toggle.accessibility_name = "Battle rounds · Day %d · %d, %d" % [
                    payload.get("day", 0), payload.get("tile", Vector2i.ZERO).x + 1, payload.get("tile", Vector2i.ZERO).y + 1]
                toggle.custom_minimum_size.y = 48
                UiStyle.keep_touch_height(toggle, 44.0)
                RealmUi.style_button(toggle, false, int(15 * points))
                RealmUi.focus_inside(toggle)
                toggle.pressed.connect(func() -> void:
                    details.visible = not details.visible
                    toggle.text = "Hide battle rounds" if details.visible else "Show battle rounds"
                    presentation_changed.emit())
                entries.add_child(toggle)
                entries.add_child(details)
    show()
    done.grab_focus()

func visible_text() -> String:
    var lines := PackedStringArray()
    for child: Label in entries.find_children("*", "Label", true, false):
        if child.is_visible_in_tree():
            lines.append(child.text)
    return "\n".join(lines)

static func describe(record: Dictionary, viewer: int, settlement_names := {}) -> String:
    if record.get("kind") == "fall":
        return record.text
    var payload: Dictionary = record.get("payload", {})
    if payload.get("unavailable", false):
        return "Report unavailable"
    if record.get("kind") == "daily":
        var turn: Vector2i = payload.get("turn", Vector2i.ZERO)
        return "Day %d\n%s" % [turn.y, "\n".join(NewDayReport.receipt_lines(payload, settlement_names, false))]
    if record.get("kind") != "battle":
        return "Report unavailable"
    var tile: Vector2i = payload.get("tile", Vector2i.ZERO)
    var outcome: int = payload.get("outcome", 2)
    var own_attacker: bool = payload.get("attacker_faction", -1) == viewer
    var result := "Mutual elimination" if outcome == 2 else ("Victory" if (outcome == 0) == own_attacker else "Defeat")
    var lines := PackedStringArray(["Day %d · Battle %s · %s" % [payload.get("day", 0),
        NewDayReport.place_words(tile, settlement_names), result]])
    for side in ["attacker", "defender"]:
        var force: Dictionary = payload.get(side, {})
        var troops: Dictionary = force.get("troops", {})
        var troop_names: Array = troops.keys()
        troop_names.sort()
        var survivors := PackedStringArray()
        for troop: Variant in troop_names:
            if int(troops[troop]) > 0:
                survivors.append("%s %d" % [RosterNames.troop_name(troop, ""), troops[troop]])
        lines.append("%s survivors · %s · Heroes %d" % [side.capitalize(), ", ".join(survivors) if not survivors.is_empty() else "none", force.get("heroes", []).size()])
    var powers := BattleReport.starting_powers(payload)
    for side: int in powers:
        lines.append("%s starting power · %d" % ["Attacker" if side == 0 else "Defender", powers[side]])
    if payload.has("rewards"):
        lines.append("Combat · %d gold · %d XP" % [payload.rewards.get("gold", 0), payload.rewards.get("experience", 0)])
    if payload.has("capture_experience"):
        lines.append("Conquest · %d XP" % payload.capture_experience)
    if payload.get("rounds_unavailable", false):
        lines.append("Detailed rounds unavailable")
    else:
        lines.append("Recorded rounds · %d" % payload.get("rounds", []).size())
    return "\n".join(lines)

static func describe_rounds(payload: Dictionary) -> String:
    var lines := PackedStringArray()
    var rounds: Array = payload.get("rounds", [])
    for index in rounds.size():
        var round: Dictionary = rounds[index]
        lines.append("Round %d" % (index + 1))
        for side in ["attacker", "defender"]:
            var loss: Dictionary = round.get(side + "_loss", {})
            if round.has(side + "_raw") and round.has(side + "_multiplier") and loss.has("hp"):
                lines.append("%s · attack %.1f · luck %s · damage received %.1f" % [
                    side.capitalize(), round[side + "_raw"], RoundPanel.percent(round[side + "_multiplier"] - 1.0), loss.hp])
            else:
                lines.append("%s · damage or luck unavailable" % side.capitalize())
            var counts: Dictionary = loss.get("troops", {})
            var names: Array = counts.keys()
            names.sort()
            for troop: Variant in names:
                if int(counts[troop]) > 0:
                    lines.append("%s lost · %s %d" % [side.capitalize(), RosterNames.troop_name(troop, ""), counts[troop]])
            var fallen: Array = loss.get("hero_ids", [])
            if not fallen.is_empty():
                lines.append("%s heroes lost · %d" % [side.capitalize(), fallen.size()])
        if not round.has("details"):
            lines.append("Detailed modifiers unavailable")
        else:
            var details: Dictionary = round.details
            for side in ["attacker", "defender"]:
                var attack: Dictionary = details.get(side + "_attack", {})
                var defense: Dictionary = details.get(side + "_defense", {})
                if attack.has("ordinary_base") and attack.has("troop_bonus") and attack.has("hero_attack") \
                        and defense.has("troop_bonus") and defense.has("wall_defense"):
                    lines.append("%s modifiers · troop attack %s · troop defense %s · fortification %s · hero attack %.1f" % [
                        side.capitalize(), RoundPanel.percent(attack.troop_bonus), RoundPanel.percent(defense.troop_bonus), str(defense.wall_defense), attack.hero_attack])
                    if defense.has("wall_bonus"):
                        lines.append("of these, City Walls · troop attack %s · troop defense %s" % [
                            RoundPanel.percent(attack.get("wall_bonus", 0.0)), RoundPanel.percent(defense.wall_bonus)])
                else:
                    lines.append("%s modifiers unavailable" % side.capitalize())
    return "\n".join(lines)
