extends PanelContainer

## One round of a battle as the engine recorded it (#650): both armies side by side with their applied bonuses, luck,
## damage, losses and survivors, and the sources of the bonuses on request. Every value is read from the frozen
## report. A value an old report lacks is shown as "not recorded"; nothing is worked out again here.

signal details_toggled

const Battle = preload("res://scripts/core/battle.gd")
const CityUi = preload("res://scripts/ui/city_ui.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const BattleIcons = preload("res://scripts/ui/battle_icons.gd")
const Names = preload("res://scripts/ui/settlement_summary.gd")
const SIDES := ["attacker", "defender"]
const GOOD := RealmUi.GOOD
const BAD := RealmUi.BAD
const EVEN := RealmUi.QUIET
const ROWS := [["attack", "Troop attack"], ["defense", "Troop defense"], ["luck", "Luck"], ["damage", "Damage dealt"],
    ["losses", "Troops lost"], ["left", "Troops left"]]

var details_button: Button
var details_open := false
var _box := VBoxContainer.new()
var _table := VBoxContainer.new()
var _sources := HBoxContainer.new()
## The same rows as text, for screen readers and browser tests.
var spoken := PackedStringArray()

func _init() -> void:
    name = "BattleRound"
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 12.0))
    mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(_box)
    _box.add_child(_table)
    details_button = Button.new()
    details_button.name = "RoundDetails"
    details_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    details_button.pressed.connect(func() -> void:
        details_open = not details_open
        _show_details()
        details_toggled.emit())
    RealmUi.style_button(details_button)
    UiStyle.keep_touch_height(details_button, 44)
    _box.add_child(details_button)
    _sources.name = "RoundSources"
    _box.add_child(_sources)

## `number` counts from 1; `forces` are the survivors after that round.
func show_round(report: Dictionary, number: int, forces: Array, names: Array, viewer_side: int) -> void:
    var points := CityUi.unit(self)
    _box.add_theme_constant_override("separation", int(6 * points))
    _table.add_theme_constant_override("separation", int(3 * points))
    CityUi.clear(_table)
    CityUi.clear(_sources)
    spoken = PackedStringArray([tr("Round %d") % number])
    var sides := [facts(report, number, 0), facts(report, number, 1)]
    _table.add_child(_row(CityUi.label(str(names[0]), 13 * points, RealmUi.TEXT, true),
        CityUi.label(tr("Round %d") % number, 15 * points, RealmUi.TEXT, true),
        CityUi.label(str(names[1]), 13 * points, RealmUi.TEXT, true)))
    var rows: Array = ROWS.duplicate()
    if number == report.rounds.size() and not report.get("saved_troops", {}).is_empty():
        rows.append(["recovered", "Recovered"])
    for row: Array in rows:
        var middle := HBoxContainer.new()
        middle.alignment = BoxContainer.ALIGNMENT_CENTER
        middle.add_theme_constant_override("separation", int(5 * points))
        middle.add_child(CityUi.picture(BattleIcons.texture("left" if row[0] == "recovered" else row[0]), 18 * points, 18 * points))
        middle.add_child(CityUi.label(tr(row[1]), 13 * points, RealmUi.TEXT))
        var values := []
        for side in 2:
            var shown := value(row[0], sides[side], forces[side])
            if row[0] == "recovered":
                var saved := _total(report.saved_troops) if side == int(report.outcome) else 0
                shown = {"text": "+%d" % saved if saved > 0 else "0", "color": GOOD if saved > 0 else EVEN}
            values.append(CityUi.label(shown.text, 15 * points, shown.color, true))
        spoken.append("%s · %s · %s" % [tr(row[1]), values[0].text, values[1].text])
        _table.add_child(_row(values[0], middle, values[1]))
    _sources.add_theme_constant_override("separation", int(8 * points))
    for side in 2:
        var text := CityUi.label("\n".join(source_lines(report, number, side, side == viewer_side)), 13 * points, RealmUi.TEXT)
        text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
        _sources.add_child(text)
    _show_details()

func _show_details() -> void:
    _sources.visible = details_open
    details_button.text = tr("Hide sources") if details_open else tr("Show sources")

func _row(left: Label, middle: Control, right: Label) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for part: Control in [left, middle, right]:
        part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        part.size_flags_stretch_ratio = 1.0
        part.mouse_filter = Control.MOUSE_FILTER_IGNORE
        if part is Label:
            part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            part.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        row.add_child(part)
    return row

## The recorded values of one side in one round. A key is missing when the report does not hold it.
static func facts(report: Dictionary, number: int, side: int) -> Dictionary:
    var rounds: Array = report.get("rounds", [])
    if number < 1 or number > rounds.size():
        return {}
    var round: Dictionary = rounds[number - 1]
    var own: String = SIDES[side]
    var other: String = SIDES[1 - side]
    var result := {}
    var details: Dictionary = round.get("details", {})
    var attack: Dictionary = details.get(own + "_attack", {})
    var defense: Dictionary = details.get(own + "_defense", {})
    if attack.has("ordinary_base"):
        result.has_troops = int(attack.ordinary_base) > 0
    if attack.has("troop_bonus"):
        result.attack = float(attack.troop_bonus)
    if defense.has("troop_bonus"):
        result.defense = float(defense.troop_bonus)
        result.walls = int(defense.get("wall_defense", 0))
    if round.has(own + "_multiplier"):
        result.luck = float(round[own + "_multiplier"]) - 1.0
    if round.get(other + "_loss", {}).has("hp"):
        result.damage = float(round[other + "_loss"].hp)
    var loss: Dictionary = round.get(own + "_loss", {})
    if loss.has("troops"):
        result.lost = loss.troops
        result.heroes_lost = loss.get("hero_ids", []).size()
    return result

## The flat defense for everyone: City Walls give more than a watchtower does.
static func _flat(bonus: int) -> String:
    return translated("walls +%d" if bonus >= Battle.CITY_WALLS.defense else "tower +%d") % bonus

## What one cell says and in which color: green helps that army, red hurts it, grey is neither.
static func value(kind: String, side: Dictionary, force: Dictionary) -> Dictionary:
    var missing := {"text": translated("not recorded"), "color": EVEN}
    if kind in ["attack", "defense"] and side.has(kind) and not side.get("has_troops", true):
        # The bonus works on troops only; walls protect the heroes too.
        if kind == "defense" and side.get("walls", 0) > 0:
            return {"text": translated("no troops") + " · " + _flat(side.walls), "color": GOOD}
        return {"text": translated("no troops"), "color": EVEN}
    match kind:
        "attack":
            return _signed(side.attack) if side.has("attack") else missing
        "defense":
            if not side.has("defense"):
                return missing
            var shown := _signed(side.defense)
            if side.walls > 0:
                shown.text += " · " + _flat(side.walls)
                shown.color = GOOD
            return shown
        "luck":
            return _signed(side.luck) if side.has("luck") else missing
        "damage":
            return {"text": "%d" % roundi(side.damage), "color": RealmUi.TEXT} if side.has("damage") else missing
        "losses":
            if not side.has("lost"):
                return missing
            var troops := _total(side.lost)
            return {"text": _force_text(troops, side.heroes_lost), "color": BAD if troops + side.heroes_lost > 0 else EVEN}
        "left":
            return {"text": _force_text(_total(force.get("troops", {})), int(force.get("heroes", 0))), "color": RealmUi.TEXT}
    return missing

static func percent(share: float) -> String:
    var whole := roundi(share * 100.0)
    return "%s%d%%" % ["+" if whole > 0 else ("−" if whole < 0 else ""), absi(whole)]

static func _signed(share: float) -> Dictionary:
    var whole := roundi(share * 100.0)
    return {"text": percent(share), "color": GOOD if whole > 0 else (BAD if whole < 0 else EVEN)}

static func _total(troops: Dictionary) -> int:
    var total := 0
    for count: Variant in troops.values():
        total += int(count)
    return total

static func _force_text(troops: int, heroes: int) -> String:
    var text := str(troops)
    if heroes > 0:
        text += " · " + translated("%d hero" if heroes == 1 else "%d heroes") % heroes
    return text

static func translated(text: String) -> String:
    return TranslationServer.translate(text)

## What the leading hero's troop bonus consists of: "class +10%", "artifacts +5%".
static func bonus_parts(commander: Dictionary) -> PackedStringArray:
    var parts := PackedStringArray()
    for source: Array in [["class_bonus", "class"], ["learned_bonus", "level-ups"], ["artifact_bonus", "artifacts"],
            ["milestone_bonus", "rank"], ["siege_bonus", "siege rank"]]:
        if roundi(float(commander.get(source[0], 0.0)) * 100.0) != 0:
            parts.append("%s %s" % [translated(source[1]), percent(commander[source[0]])])
    return parts

## Where the numbers of one side come from, one short line each. The opponent's heroes, levels and artifacts stay unknown
## (ReportProjection blanks them for the same reason), so for that side only its walls and losses are named.
static func source_lines(report: Dictionary, number: int, side: int, own_side: bool) -> PackedStringArray:
    var lines := PackedStringArray()
    var rounds: Array = report.get("rounds", [])
    var own: String = SIDES[side]
    var round: Dictionary = rounds[number - 1] if number >= 1 and number <= rounds.size() else {}
    var details: Dictionary = round.get("details", {})
    var hero_names := {}
    for hero: Dictionary in report.get("report_initial_heroes", [[], []])[side] + report.get(own, {}).get("heroes", []):
        hero_names[hero.id] = str(hero.get("name", ""))
    if round.has("first_strike"):
        lines.append(translated("First strike: took no damage this round" if round.first_strike == own else "Struck too late: dealt no damage this round"))
    if details.is_empty():
        lines.append(translated("Bonus sources not recorded"))
    else:
        if not own_side and int(report.get("initial", [{}, {}])[side].get("heroes", 0)) > 0:
            lines.append(translated("Their heroes' skills and artifacts are unknown"))
        for entry: Array in [["_attack", "Attack"], ["_defense", "Defense"]] if own_side else []:
            var commander: Dictionary = details.get(own + entry[0], {}).get("commander", {})
            if commander.is_empty():
                if not details.get(own + entry[0], {}).has("wall_bonus"):
                    lines.append(translated(entry[1] + ": no troop bonus"))
                continue
            var leader: String = hero_names.get(commander.get("hero_id"), "")
            lines.append("%s: %s%s" % [translated(entry[1]), leader + ", " if not leader.is_empty() else "", ", ".join(bonus_parts(commander))])
        var walls := int(details.get(own + "_defense", {}).get("wall_defense", 0))
        # Reports from before #926 hold no percentages for the walls.
        if details.get(own + "_defense", {}).has("wall_bonus"):
            lines.append(translated("City Walls: %s attack and %s defense for troops, +%d defense for everyone") % [
                percent(details.get(own + "_attack", {}).get("wall_bonus", 0.0)), percent(details[own + "_defense"].wall_bonus), walls])
        elif walls > 0:
            lines.append(translated("Fortification: +%d defense for everyone") % walls)
        var stats: Variant = details.get(own + "_attack", {}).get("troop_stats")
        if stats == null:
            lines.append(translated("Unit stats not recorded"))
        elif not stats.is_empty():
            lines.append(translated("Per troop · luck ×%.4f") % round[own + "_multiplier"])
            for troop: String in Battle.TROOPS:
                if not stats.has(troop):
                    continue
                var row: Dictionary = stats[troop]
                lines.append(Names.troop_name(troop, ""))
                lines.append(translated("Attack %d to %.2f") % [row.base_attack, row.attack])
                lines.append(translated("With luck %.2f") % row.with_luck)
                lines.append(translated("Defense %d to %.2f") % [row.base_defense, row.defense])
        var strikes: Dictionary = details.get(own + "_attack", {}).get("hero_attacks", {}) if own_side else {}
        for id: Variant in strikes:
            var from_items := int(strikes[id].get("artifact_attack", 0))
            var line: String = translated("%s: own attack %d") % [hero_names.get(id, translated("Hero")), int(strikes[id].get("base_attack", 0)) + from_items]
            if from_items > 0:
                line += translated(" (%d from artifacts)") % from_items
            lines.append(line)
    var lost: Dictionary = round.get(own + "_loss", {}).get("troops", {})
    for troop: String in Battle.TROOPS:
        if int(lost.get(troop, 0)) > 0:
            lines.append(translated("Lost %d %s") % [int(lost[troop]), CityUi.counted(Names.troop_name(troop, ""), int(lost[troop]))])
    for id: Variant in round.get(own + "_loss", {}).get("hero_ids", []):
        lines.append(translated("%s fell") % (hero_names.get(id, translated("A hero")) if own_side else translated("A hero")))
    return lines
