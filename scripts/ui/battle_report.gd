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
const Motion = preload("res://scripts/ui/motion.gd")
const BattleForecast = preload("res://scripts/ui/battle_forecast.gd")
const Sounds = preload("res://scripts/ui/sounds.gd")
const RoundPanel = preload("res://scripts/ui/battle_round_panel.gd")
const BattleEvents = preload("res://scripts/core/battle_events.gd")
const PLAYBACK_SECONDS := [1.6, 0.8, 0.25]
var below := 0.0  # room that something under this screen needs, such as the card of the Guided Tutorial
## Kept free for the phone's notch and home bar.
const SAFE_MARGIN := 140.0
## A phone held sideways is lower than this: title and outcome share a row, all buttons another, and the troops are smaller.
const SHORT := 600.0
const DEFAULT_PREFERENCE_PATH := "user://preferences.cfg"

var heading: Label
var outcome_banner: PanelContainer
var outcome_label: Label
## What was left on the battlefield, shared by both sides.
var drops: Label
var recovery_rows := VBoxContainer.new()
## Side by side on a phone held sideways: title and outcome, playback and Done.
var _title_row := BoxContainer.new()
var _bar := BoxContainer.new()
var columns: Array[Label]
var battle_scroll: ScrollContainer
var speed: OptionButton
var preference_path := DEFAULT_PREFERENCE_PATH
var timer: Timer
var done: Button
var stage: BattleStage
var double_button: Button
var skip_button: Button
var previous_button: Button
var next_button: Button
var round_panel: RoundPanel
var replay_button: Button
var double_speed := false
var _last_hit: Array = []
var report: Dictionary
var forces: Array
var names: Array[String]
## The color names of the attacker and the defender, for the troops' cloth; "" for a neutral side. Set before open().
var kingdoms: Array = ["", ""]
var viewer_side := 0
var round_index: int
## The one authoritative playback path: every mode (animated, 2x, skip, replay, instant) applies these events in order.
var events: Array[Dictionary] = []
var _cursor := 0
## Stopped by Previous or Next: Replay then reads Play and carries on from here.
var _paused := false
var _finished_once := false

func _ready() -> void:
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_theme_constant_override("separation", 12)
    add_child(box)
    heading = Label.new()
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    RealmUi.style_title(heading, 38)
    for row: BoxContainer in [_title_row, _bar]:
        row.vertical = true
        row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_theme_constant_override("separation", 12)
    box.add_child(_title_row)
    _title_row.add_child(heading)
    outcome_banner = PanelContainer.new()
    outcome_banner.name = "OutcomeBanner"
    outcome_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    outcome_label = Label.new()
    outcome_label.add_theme_font_override("font", RavenTheme.body_font(true))
    outcome_label.add_theme_font_size_override("font_size", 30)
    outcome_banner.add_child(outcome_label)
    _title_row.add_child(outcome_banner)
    stage = BattleStage.new()
    stage.name = "BattleStage"
    box.add_child(stage)
    battle_scroll = ScrollContainer.new()
    battle_scroll.custom_minimum_size = Vector2(_report_width(UiStyle.room(self).x), clampf(UiStyle.room(self).y * 0.32, 110.0, 440.0))
    battle_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    battle_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(battle_scroll)
    var sides := HBoxContainer.new()
    sides.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sides.add_theme_constant_override("separation", 10)
    var written := VBoxContainer.new()
    written.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    written.add_theme_constant_override("separation", 8)
    battle_scroll.add_child(written)
    var drop_sheet := PanelContainer.new()
    drop_sheet.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 12.0))
    drops = Label.new()
    drops.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    drops.add_theme_font_size_override("font_size", 22)
    drops.add_theme_color_override("font_color", RealmUi.TEXT)
    drop_sheet.add_child(recovery_rows)
    recovery_rows.add_child(drops)
    drop_sheet.hide()
    written.add_child(drop_sheet)
    round_panel = RoundPanel.new()
    round_panel.details_toggled.connect(func() -> void: presented.emit())
    round_panel.hide()
    written.add_child(round_panel)
    written.add_child(sides)
    for side in range(2):
        var label := Label.new()
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
        label.add_theme_font_size_override("font_size", 22)
        label.add_theme_color_override("font_color", RealmUi.TEXT)
        var sheet := PanelContainer.new()
        sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        sheet.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 12.0))
        sheet.add_child(label)
        sides.add_child(sheet)
        columns.append(label)
    var controls := HBoxContainer.new()
    controls.name = "PlaybackControls"
    controls.add_theme_constant_override("separation", 6)
    box.add_child(_bar)
    controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _bar.add_child(controls)
    previous_button = _playback_button(controls, "Previous", _step.bind(-1))
    previous_button.accessibility_name = "Previous round"
    next_button = _playback_button(controls, "Next", _step.bind(1))
    next_button.accessibility_name = "Next round"
    double_button = _playback_button(controls, "2x", _toggle_double)
    double_button.toggle_mode = true
    RealmUi.style_button(double_button)  # again as a toggle: gold while it is on
    skip_button = _playback_button(controls, "Skip", _skip)
    skip_button.accessibility_name = "Skip to result"
    replay_button = _playback_button(controls, "Replay", _replay)
    var actions := HBoxContainer.new()
    actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _bar.add_child(actions)
    speed = OptionButton.new()
    speed.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(speed, 44)
    speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    RealmUi.style_button(speed)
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
    RealmUi.style_button(done, true, 24)
    done.pressed.connect(_finish)
    actions.add_child(done)
    timer = Timer.new()
    timer.timeout.connect(_advance)
    add_child(timer)
    get_viewport().size_changed.connect(_fit_scroll, CONNECT_DEFERRED)

func _playback_button(parent: Container, label: String, handler: Callable) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(button, 44)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    RealmUi.style_button(button)
    button.pressed.connect(handler)
    parent.add_child(button)
    return button

func _toggle_double() -> void:
    double_speed = double_button.button_pressed
    _set_speed(speed.selected)

## Jump to the final state by folding the remaining rounds, exactly what normal playback would reach.
func _skip() -> void:
    timer.stop()
    _paused = false
    _last_hit = []
    _play_until(report.rounds.size())
    _last_hit = []
    _render()

## One round back or forward, by hand: playback stops there. Going back folds the same recorded events again.
func _step(by: int) -> void:
    var target := clampi(round_index + by, 1, report.get("rounds", []).size())
    if events.is_empty() or target == round_index:
        return
    timer.stop()
    _paused = target < report.rounds.size()
    if target < round_index:
        _rewind()
        _play_until(target)
        _last_hit = []
    else:
        _play_until(target)
    battle_scroll.scroll_vertical = 0
    _render()

## Presentation only: restarts from the stored report. No combat is re-run and no reward is granted again.
func _replay() -> void:
    if report.is_empty():
        return
    if _paused:
        _set_speed(speed.selected)
        _render()
        return
    open(report, names[0], names[1], viewer_side)

func open(result: Dictionary, attacker_name: String, defender_name: String, reporting_side := 0) -> void:
    report = result
    _finished_once = false
    names = [attacker_name, defender_name]
    viewer_side = clampi(reporting_side, 0, 1)
    _last_hit = []
    events = BattleEvents.from_report(result)
    _rewind()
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

func _rewind() -> void:
    forces = report.initial.duplicate(true)
    for force: Dictionary in forces:
        force.damage = 0.0
    round_index = 0
    _cursor = 1 if not events.is_empty() else 0  # event 0 is battle_start, already shown as the initial forces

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
    _paused = false
    replay_button.text = "Replay"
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
    var dropped := _ground_drop_lines(report)
    drops.text = "\n".join(dropped)
    for child in recovery_rows.get_children():
        if child != drops:
            recovery_rows.remove_child(child)
            child.queue_free()
    drops.visible = not dropped.is_empty()
    var recovery: Dictionary = report.get("artifact_recovery", {})
    if _hero_side(report, recovery.get("hero_id", -1)) != viewer_side:
        recovery = {}
    for id: String in recovery.get("items", []):
        var item: Dictionary = Artifacts.ITEMS[id]
        var row := Button.new()
        for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
            row.add_theme_stylebox_override(state, StyleBoxEmpty.new())
        row.mouse_filter = Control.MOUSE_FILTER_IGNORE
        row.icon = preload("res://scripts/ui/art_assets.gd").artifact_icon(id)
        row.expand_icon = true
        row.custom_minimum_size.y = 48
        row.add_theme_constant_override("icon_max_width", 42)
        row.text = (tr("Crown · ") if item.ultimate else tr("Recovered · ")) + tr(item.name)
        row.add_theme_color_override("font_color", RealmUi.GOLD if item.ultimate else RealmUi.TEXT)
        recovery_rows.add_child(row)
    recovery_rows.get_parent().visible = round_index == report.rounds.size() and (drops.visible or recovery_rows.get_child_count() > 1)
    _show_outcome()
    for side in range(2):
        columns[side].text = _describe_force(side)
    _show_round()
    _show_stage()
    if not _last_hit.is_empty() and round_index < report.rounds.size():  # the last round is heard as the verdict
        Sounds.play("hit")
    _last_hit = []
    _fit_scroll.call_deferred()
    presented.emit()

func _sideways() -> bool:
    var room := UiStyle.room(self)
    return room.y <= SHORT and room.x > room.y

## The room between the margins that every screen keeps. Not the report's own size: that still changes while it opens or turns.
func _wide() -> float:
    var room := UiStyle.room(self)
    return room.x - 2.0 * UiStyle.panel_margin(room, 8.0).x - 16.0

func _show_stage() -> void:
    stage.compact = _sideways()
    stage.show_state(names, forces, report.initial, _last_hit, starting_powers(report), kingdoms)

## The pages take the height the armies and the buttons leave, so a round is readable without scrolling where possible.
func _fit_scroll() -> void:
    if not is_inside_tree() or not visible:
        return
    var room := UiStyle.room(self).y - below
    var sideways := _sideways()
    for row: BoxContainer in [_title_row, _bar]:
        row.vertical = not sideways
    if stage.compact != sideways and not report.is_empty():
        _show_stage()  # the phone was turned
    battle_scroll.custom_minimum_size.x = _wide() if sideways else _report_width(UiStyle.room(self).x)
    stage.visible = not sideways or below <= 0.0  # the lesson card needs the room; the pages list the same troops
    var others: float = _title_row.get_parent().get_combined_minimum_size().y - battle_scroll.custom_minimum_size.y
    battle_scroll.custom_minimum_size.y = clampf(room - others - (32.0 if sideways else SAFE_MARGIN), 110.0 if sideways or below > 0.0 else clampf(room * 0.32, 110.0, 440.0), 860.0)

## The round just fought comes first while the battle runs; afterwards the result does, with the last round below it.
func _show_round() -> void:
    var total: int = report.rounds.size()
    round_panel.visible = round_index > 0 and not events.is_empty()
    if round_panel.visible:
        round_panel.show_round(report, round_index, forces, names, viewer_side)
    # Above the two force sheets during the battle, below them once the result is in; the artifacts sheet stays first.
    round_panel.get_parent().move_child(round_panel, 2 if round_index == total else 1)
    previous_button.disabled = events.is_empty() or round_index <= 1
    next_button.disabled = events.is_empty() or round_index >= total
    skip_button.disabled = round_index >= total
    replay_button.text = "Play" if _paused else "Replay"

## The result from the reader's own side, shown only once the last round has been played.
func _show_outcome() -> void:
    var finished: bool = round_index == report.rounds.size()
    # The space stays reserved, so nothing jumps when the last round ends.
    var just_finished := finished and is_zero_approx(outcome_banner.modulate.a)
    outcome_banner.modulate.a = 1.0 if finished else 0.0
    var winner := -1
    match report.outcome:
        Battle.Outcome.ATTACKER_WINS:
            winner = 0
        Battle.Outcome.DEFENDER_WINS:
            winner = 1
    var category := "crushing_defeat"
    outcome_label.text = tr("Both Armies Lost")
    if winner == viewer_side:
        category = "decisive_victory"
        outcome_label.text = tr("Victory")
    elif winner >= 0:
        outcome_label.text = tr("Defeat")
    var ribbon := StyleBoxFlat.new()
    ribbon.bg_color = BattleForecast.color(category)
    ribbon.border_color = RealmUi.GOLD
    ribbon.set_border_width_all(3)
    ribbon.set_corner_radius_all(8)
    ribbon.content_margin_left = 36
    ribbon.content_margin_right = 36
    ribbon.content_margin_top = 4
    ribbon.content_margin_bottom = 4
    outcome_banner.add_theme_stylebox_override("panel", ribbon)
    outcome_label.add_theme_color_override("font_color", BattleForecast.text_color(category))
    if just_finished:
        Motion.settle(outcome_banner)
        Sounds.play("victory" if winner == viewer_side else "defeat")

## Side -> the Army Power the engine recorded before the first round (docs/battle-events.md). A value the reader may not
## know, or that an old report does not have, is absent and stays so.
static func starting_powers(recorded: Dictionary) -> Dictionary:
    var powers := {}
    for side in 2:
        var value: Variant = recorded.get("attacker_power" if side == 0 else "defender_power")
        if value is int:
            powers[side] = value
    return powers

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
    var lines := PackedStringArray([names[side]])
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
    if initial.heroes > 0:
        lines.append("Heroes · %d left of %d" % [remaining.heroes, initial.heroes])
    lines.append("Troops lost in total · %d" % (initial_total - left_total))
    lines.append("Damage inflicted · %.1f" % remaining.damage)
    if round_index < report.rounds.size():  # who is hit next means nothing once the battle is over
        lines.append("Exposed · %s" % exposed)
    var winning_side := 0 if report.outcome == Battle.Outcome.ATTACKER_WINS else 1
    var viewer_is_reward_recipient := side == viewer_side and side == winning_side
    if side == winning_side and viewer_is_reward_recipient \
            and round_index == report.rounds.size() and report.has("rewards"):
        if report.rewards.gold > 0:
            lines.append("Battle reward · %d gold" % report.rewards.gold)
        if report.rewards.experience > 0:
            lines.append("Combat XP shared · %d" % report.rewards.experience)
        lines.append_array(_xp_recipient_lines(report, "reward_experience_by_hero"))
    if side == winning_side and round_index == report.rounds.size() and report.has("saved_troops"):
        var saved := 0
        for quantity: int in report.saved_troops.values():
            saved += quantity
        lines.append("Warden's care · %d troops return" % saved)
    if side == viewer_side and round_index == report.rounds.size() and report.has("capture_experience"):
        lines.append("Conquest · %d XP" % report.capture_experience)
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
    return minf(620.0, maxf(0.0, viewport_width - 20.0))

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
            # Live reports store one award per hero. Older playback fixtures store the total.
            var award: Variant = relic_awards[artifact_id]
            var total := 0
            if award is Dictionary:
                for points: int in award.values():
                    total += points
            else:
                total = int(award)
            lines.append("%s · +%d XP" % [artifact_name, total])
    return lines

static func _ground_drop_lines(result: Dictionary) -> PackedStringArray:
    var dropped: Dictionary = result.get("artifact_drop", {})
    var dropped_names: Array[String] = []
    for artifact_id: String in dropped.get("items", []):
        dropped_names.append(Artifacts.ITEMS.get(artifact_id, {}).get("name", artifact_id))
    if dropped_names.is_empty():
        return PackedStringArray()
    if dropped.get("overflow", false) and dropped.get("tile") is Vector2i:
        var tile: Vector2i = dropped.tile
        return PackedStringArray([TranslationServer.translate("Uncollected at %d, %d · %s") % [tile.x + 1, tile.y + 1, ", ".join(dropped_names)],
            TranslationServer.translate("Automatic pickup limit reached. Use Collect Loot on this tile.")])
    return PackedStringArray(["Artifacts dropped in battle · %s" % ", ".join(dropped_names)])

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
