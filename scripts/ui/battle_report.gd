extends CenterContainer

signal finished
## Emitted after every redraw so the web accessibility mirror can republish the battle text and controls.
signal presented

const Battle = preload("res://scripts/core/battle.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const BattleStage = preload("res://scripts/ui/battle_stage.gd")
const BattleEvents = preload("res://scripts/core/battle_events.gd")
const PLAYBACK_SECONDS := [1.6, 0.8, 0.25]
const DEFAULT_PREFERENCE_PATH := "user://preferences.cfg"

var heading: Label
var columns: Array[Label]
var battle_scroll: ScrollContainer
var speed: OptionButton
var preference_path := DEFAULT_PREFERENCE_PATH
var timer: Timer
var done: Button
var stage: BattleStage
var double_button: Button
var skip_button: Button
var replay_button: Button
var double_speed := false
var _last_hit: Array = []
var report: Dictionary
var forces: Array
var names: Array[String]
var viewer_side := 0
var round_index: int
## The one authoritative playback path: every mode (animated, 2x, skip, replay, instant) applies these events in order.
var events: Array[Dictionary] = []
var _cursor := 0
var _finished_once := false

func _ready() -> void:
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_theme_constant_override("separation", 12)
    add_child(box)
    heading = Label.new()
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 24)
    box.add_child(heading)
    stage = BattleStage.new()
    stage.name = "BattleStage"
    box.add_child(stage)
    battle_scroll = ScrollContainer.new()
    battle_scroll.custom_minimum_size = Vector2(_report_width(get_viewport_rect().size.x), clampf(get_viewport_rect().size.y * 0.27, 110.0, 300.0))
    battle_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    battle_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(battle_scroll)
    var sides := HBoxContainer.new()
    sides.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sides.add_theme_constant_override("separation", 24)
    battle_scroll.add_child(sides)
    for side in range(2):
        var label := Label.new()
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.size_flags_stretch_ratio = 1.0
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        sides.add_child(label)
        columns.append(label)
    var controls := HBoxContainer.new()
    controls.name = "PlaybackControls"
    controls.add_theme_constant_override("separation", 6)
    box.add_child(controls)
    double_button = _playback_button(controls, "2x", _toggle_double)
    double_button.toggle_mode = true
    skip_button = _playback_button(controls, "Skip", _skip)
    replay_button = _playback_button(controls, "Replay", _replay)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    speed = OptionButton.new()
    speed.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(speed, 44)
    speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for option in ["Cinematic", "Normal", "Fast", "Instant"]:
        speed.add_item(option)
    speed.select(load_playback_preference(preference_path))
    speed.item_selected.connect(_choose_speed)
    actions.add_child(speed)
    done = Button.new()
    done.text = "Done"
    done.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(done, 44)
    done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    done.pressed.connect(_finish)
    actions.add_child(done)
    timer = Timer.new()
    timer.timeout.connect(_advance)
    add_child(timer)

func _playback_button(parent: Container, label: String, handler: Callable) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(button, 44)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(handler)
    parent.add_child(button)
    return button

func _toggle_double() -> void:
    double_speed = double_button.button_pressed
    _set_speed(speed.selected)

## Jump to the final state by folding the remaining rounds, exactly what normal playback would reach.
func _skip() -> void:
    timer.stop()
    _last_hit = []
    _play_until(report.rounds.size())
    _last_hit = []
    _render()

## Presentation only: restarts from the stored report. No combat is re-run and no reward is granted again.
func _replay() -> void:
    if report.is_empty():
        return
    open(report, names[0], names[1], viewer_side)

func open(result: Dictionary, attacker_name: String, defender_name: String, reporting_side := 0) -> void:
    report = result
    _finished_once = false
    names = [attacker_name, defender_name]
    viewer_side = clampi(reporting_side, 0, 1)
    _last_hit = []
    forces = result.initial.duplicate(true)
    for force: Dictionary in forces:
        force.damage = 0.0
    round_index = 0
    events = BattleEvents.from_report(result)
    _cursor = 1 if not events.is_empty() else 0  # event 0 is battle_start, already shown as the initial forces
    if events.is_empty():
        round_index = result.get("rounds", []).size()  # a stored report without usable round data: nothing to play back
        for side in 2:
            var survivors: Dictionary = result.get("attacker" if side == 0 else "defender", {})
            forces[side].troops = survivors.get("troops", {}).duplicate()
            forces[side].heroes = survivors.get("heroes", []).size()
    battle_scroll.scroll_vertical = 0
    show()
    _render()
    _set_speed(speed.selected)

## Saved playback mode (#296); falls back to Normal when missing or invalid.
static func load_playback_preference(path: String) -> int:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return 1
    var saved = config.get_value("battle_report", "playback", 1)
    var index: int = saved if typeof(saved) == TYPE_INT else 1
    return index if index >= 0 and index <= PLAYBACK_SECONDS.size() else 1

func _choose_speed(index: int) -> void:
    var config := ConfigFile.new()
    config.load(preference_path)
    config.set_value("battle_report", "playback", index)
    config.save(preference_path)
    _set_speed(index)

func _set_speed(index: int) -> void:
    timer.stop()
    if report.is_empty():
        return
    if index == PLAYBACK_SECONDS.size():
        _play_until(report.rounds.size())
        _render()
    elif round_index < report.rounds.size():
        timer.start(PLAYBACK_SECONDS[index] * (0.5 if double_speed else 1.0))

func _advance() -> void:
    if round_index >= report.rounds.size():
        timer.stop()
        return
    _play_until(round_index + 1)
    if round_index == report.rounds.size():
        timer.stop()
    _render()

## Apply events until `target` rounds have been shown; after the last round the closing events (casualty recovery,
## battle_end) are applied too. Nothing here runs combat: counts come from the frozen event snapshots.
func _play_until(target: int) -> void:
    while round_index < target and _cursor < events.size():
        _apply(events[_cursor])
        _cursor += 1
    if round_index >= report.rounds.size():
        while _cursor < events.size():
            _apply(events[_cursor])
            _cursor += 1

func _apply(event: Dictionary) -> void:
    match event.type:
        "collapse":
            var side := 0 if event.side == "attacker" else 1
            if not _last_hit.has(side):
                _last_hit.append(side)
        "round_end":
            _take_counts(event)
            forces[0].damage += float(event.hp_lost.defender)
            forces[1].damage += float(event.hp_lost.attacker)
            round_index += 1
        "adjust", "battle_end":
            _take_counts(event)

func _take_counts(event: Dictionary) -> void:
    for side in 2:
        var counts: Dictionary = event["attacker" if side == 0 else "defender"]
        var troops := {}
        for troop: String in counts.troops:
            if int(counts.troops[troop]) > 0:
                troops[troop] = int(counts.troops[troop])  # survivors only, exactly like the committed report
        forces[side].troops = troops
        forces[side].heroes = int(counts.heroes)

func _render() -> void:
    heading.text = "Battle begins" if round_index == 0 else "Round %d / %d" % [round_index, report.rounds.size()]
    if round_index == report.rounds.size():
        heading.text = _result_text()
        var drops := _ground_drop_lines(report)
        if not drops.is_empty():
            heading.text += "\n" + "\n".join(drops)
    for side in range(2):
        columns[side].text = _describe_force(side)
    stage.show_state(names, forces, report.initial, _last_hit)
    _last_hit = []
    presented.emit()

func _result_text() -> String:
    if report.get("captured", false):
        return "%s captured" % report.get("capture_target", "Capital")
    match report.outcome:
        Battle.Outcome.ATTACKER_WINS:
            return "%s wins" % names[0]
        Battle.Outcome.DEFENDER_WINS:
            return "%s holds" % names[1]
        _:
            return "Both forces defeated"

func _describe_force(side: int) -> String:
    var initial: Dictionary = report.initial[side]
    var remaining: Dictionary = forces[side]
    var lines := PackedStringArray([names[side], ""])
    var exposed := "Heroes" if remaining.heroes > 0 else "None"
    var initial_total := 0
    var left_total := 0
    for troop: String in Battle.TROOPS:
        var started: int = initial.troops.get(troop, 0)
        if started == 0:
            continue
        var left: int = remaining.troops.get(troop, 0)
        initial_total += started
        left_total += left
        if left > 0 and exposed in ["Heroes", "None"]:
            exposed = SettlementSummary.troop_name(troop, "")
        var cohorts: Dictionary = initial.get("troop_origins", {}).get(troop, {})
        if round_index == report.rounds.size() and not cohorts.is_empty():
            var final_side: Dictionary = report.attacker if side == 0 else report.defender
            var survivors: Dictionary = final_side.troop_origins.get(troop, {})
            for origin: String in TroopRoster.ORIGINS:
                if cohorts.has(origin):
                    lines.append("%s · %d left of %d" % [SettlementSummary.cohort_name(troop, origin),
                        survivors.get(origin, 0), cohorts[origin]])
        else:
            lines.append("%s · %d left of %d" % [SettlementSummary.troop_name(troop, ""), left, started])
    lines.append("Heroes · %d left of %d" % [remaining.heroes, initial.heroes])
    lines.append("Troops lost in total · %d" % (initial_total - left_total))
    lines.append("Damage inflicted · %.1f" % remaining.damage)
    lines.append("Exposed · %s" % exposed)
    var winning_side := 0 if report.outcome == Battle.Outcome.ATTACKER_WINS else 1
    var viewer_is_reward_recipient := side == viewer_side and side == winning_side
    if side == winning_side and viewer_is_reward_recipient \
            and round_index == report.rounds.size() and report.has("rewards"):
        if report.rewards.gold > 0:
            lines.append("Battle reward · %d gold" % report.rewards.gold)
        if report.rewards.experience > 0:
            lines.append("Hero XP shared · %d" % report.rewards.experience)
        lines.append_array(_xp_recipient_lines(report, "reward_experience_by_hero"))
    if side == winning_side and round_index == report.rounds.size() and report.has("saved_troops"):
        var saved := 0
        for quantity: int in report.saved_troops.values():
            saved += quantity
        lines.append("Grand Guardian · %d troops saved" % saved)
    if side == viewer_side and round_index == report.rounds.size() and report.has("capture_experience"):
        lines.append("First capture · %d XP" % report.capture_experience)
        lines.append_array(_xp_recipient_lines(report, "capture_experience_by_hero"))
    if side == viewer_side and round_index == report.rounds.size():
        lines.append_array(_level_up_lines(report, side))
        var viewer_faction := int(report.get("attacker_faction", -1)) if side == 0 \
            else int(report.get("defender_faction", -1))
        var movement_units: Variant = Battle.attacker_movement_units(report, viewer_faction)
        if movement_units is int:
            lines.append("Attacker movement remaining · %s" % _format_movement(movement_units))
        lines.append_array(_artifact_report_lines(report, viewer_side))
    return "\n".join(lines)

static func _level_up_lines(result: Dictionary, side: int) -> PackedStringArray:
    var side_name := "attacker" if side == 0 else "defender"
    var heroes: Array = result.get(side_name, {}).get("heroes", [])
    var lines := PackedStringArray()
    for hero: Dictionary in heroes:
        if not hero.get("level_options", []).is_empty():
            lines.append("%s · level-up available" % hero.get("name", "Hero %d" % int(hero.get("id", 0))))
    return lines

static func _format_movement(units: int) -> String:
    if units % Movement.UNITS_PER_POINT == 0:
        return str(units / Movement.UNITS_PER_POINT)
    return "%.2f" % (float(units) / Movement.UNITS_PER_POINT)

static func _xp_recipient_lines(result: Dictionary, field: String) -> PackedStringArray:
    var lines := PackedStringArray()
    var awards: Dictionary = result.get(field, {})
    if awards.is_empty():
        return lines
    var hero_names := _reported_hero_names(result)
    var hero_ids: Array = awards.keys()
    hero_ids.sort()
    for hero_id: Variant in hero_ids:
        var label: String = hero_names.get(hero_id, "Hero %d" % int(hero_id))
        lines.append("%s · +%d XP" % [label, int(awards[hero_id])])
    return lines

static func _report_width(viewport_width: float) -> float:
    return min(420.0, max(0.0, viewport_width - 32.0))

static func _artifact_report_lines(result: Dictionary, reporting_side := 0) -> PackedStringArray:
    var lines := PackedStringArray()
    var recovery: Dictionary = result.get("artifact_recovery", {})
    if not recovery.is_empty() and _hero_side(result, int(recovery.get("hero_id", -1))) == reporting_side:
        var names := _reported_hero_names(result)
        var recipient_id: int = int(recovery.get("hero_id", -1))
        var recipient: String = names.get(recipient_id, "Hero %d" % recipient_id)
        var recovered: Array[String] = []
        for artifact_id: String in recovery.get("items", []):
            recovered.append(Artifacts.ITEMS.get(artifact_id, {}).get("name", artifact_id))
        if not recovered.is_empty():
            lines.append("Recovered by %s · %s" % [recipient, ", ".join(recovered)])
        var relic_awards: Dictionary = recovery.get("experience_by_relic", {})
        var relic_ids: Array = relic_awards.keys()
        relic_ids.sort()
        for artifact_id: String in relic_ids:
            var artifact_name: String = Artifacts.ITEMS.get(artifact_id, {}).get("name", artifact_id)
            lines.append("%s · +%d XP" % [artifact_name, int(relic_awards[artifact_id])])
    return lines

static func _ground_drop_lines(result: Dictionary) -> PackedStringArray:
    var dropped: Dictionary = result.get("artifact_drop", {})
    var dropped_names: Array[String] = []
    for artifact_id: String in dropped.get("items", []):
        dropped_names.append(Artifacts.ITEMS.get(artifact_id, {}).get("name", artifact_id))
    if dropped_names.is_empty():
        return PackedStringArray()
    return PackedStringArray(["Artifacts left on battlefield · %s" % ", ".join(dropped_names)])

static func _hero_side(result: Dictionary, hero_id: int) -> int:
    for side in 2:
        var side_name := "attacker" if side == 0 else "defender"
        for hero: Dictionary in result.get(side_name, {}).get("heroes", []):
            if int(hero.get("id", -1)) == hero_id:
                return side
    return -1

static func _reported_hero_names(result: Dictionary) -> Dictionary:
    var names_by_id := {}
    for side: String in ["attacker", "defender"]:
        for hero: Dictionary in result.get(side, {}).get("heroes", []):
            names_by_id[hero.id] = hero.name
    return names_by_id

func _finish() -> void:
    if _finished_once:
        return
    _finished_once = true
    timer.stop()
    hide()
    finished.emit()
