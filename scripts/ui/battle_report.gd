extends CenterContainer

signal finished

const Battle = preload("res://scripts/core/battle.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const PLAYBACK_SECONDS := [1.6, 0.8, 0.25]

var heading: Label
var columns: Array[Label]
var battle_scroll: ScrollContainer
var speed: OptionButton
var timer: Timer
var done: Button
var report: Dictionary
var forces: Array
var names: Array[String]
var round_index: int

func _ready() -> void:
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    add_child(box)
    heading = Label.new()
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 24)
    box.add_child(heading)
    battle_scroll = ScrollContainer.new()
    battle_scroll.custom_minimum_size = Vector2(420, 200)
    battle_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(battle_scroll)
    var sides := HBoxContainer.new()
    sides.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sides.add_theme_constant_override("separation", 24)
    battle_scroll.add_child(sides)
    for side in range(2):
        var label := Label.new()
        label.custom_minimum_size.x = 185
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        sides.add_child(label)
        columns.append(label)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    speed = OptionButton.new()
    speed.custom_minimum_size.y = 44
    speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for option in ["Cinematic", "Normal", "Fast", "Instant"]:
        speed.add_item(option)
    speed.select(1)
    speed.item_selected.connect(_set_speed)
    actions.add_child(speed)
    done = Button.new()
    done.text = "Done"
    done.custom_minimum_size.y = 44
    done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    done.pressed.connect(_finish)
    actions.add_child(done)
    timer = Timer.new()
    timer.timeout.connect(_advance)
    add_child(timer)

func open(result: Dictionary, attacker_name: String, defender_name: String) -> void:
    report = result
    names = [attacker_name, defender_name]
    forces = result.initial.duplicate(true)
    for force: Dictionary in forces:
        force.damage = 0.0
    round_index = 0
    battle_scroll.scroll_vertical = 0
    show()
    _render()
    _set_speed(speed.selected)

func _set_speed(index: int) -> void:
    timer.stop()
    if index == PLAYBACK_SECONDS.size():
        while round_index < report.rounds.size():
            _record_round()
        _render()
    elif round_index < report.rounds.size():
        timer.start(PLAYBACK_SECONDS[index])

func _advance() -> void:
    if round_index >= report.rounds.size():
        timer.stop()
        return
    _record_round()
    if round_index == report.rounds.size():
        timer.stop()
    _render()

func _record_round() -> void:
    var round: Dictionary = report.rounds[round_index]
    _record_losses(forces[0], round.attacker_loss)
    _record_losses(forces[1], round.defender_loss)
    forces[0].damage += round.defender_loss.hp
    forces[1].damage += round.attacker_loss.hp
    round_index += 1
    if round_index == report.rounds.size():
        forces[0].troops = report.attacker.troops
        forces[1].troops = report.defender.troops
        forces[0].heroes = report.attacker.heroes.size()
        forces[1].heroes = report.defender.heroes.size()

func _record_losses(force: Dictionary, loss: Dictionary) -> void:
    force.heroes -= loss.hero_ids.size()
    for troop: String in loss.troops:
        force.troops[troop] -= loss.troops[troop]

func _render() -> void:
    heading.text = "Battle begins" if round_index == 0 else "Round %d / %d" % [round_index, report.rounds.size()]
    if round_index == report.rounds.size():
        heading.text = _result_text()
    for side in range(2):
        columns[side].text = _describe_force(side)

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
            exposed = troop.capitalize()
        var cohorts: Dictionary = initial.get("troop_origins", {}).get(troop, {})
        if round_index == report.rounds.size() and not cohorts.is_empty():
            var final_side: Dictionary = report.attacker if side == 0 else report.defender
            var survivors: Dictionary = final_side.troop_origins.get(troop, {})
            for origin: String in TroopRoster.ORIGINS:
                if cohorts.has(origin):
                    lines.append("%s · %d of %d" % [SettlementSummary.cohort_name(troop, origin),
                        survivors.get(origin, 0), cohorts[origin]])
        else:
            lines.append("%s · %d of %d" % [troop.capitalize(), left, started])
    lines.append("Heroes · %d of %d" % [remaining.heroes, initial.heroes])
    lines.append("Troops lost · %d" % (initial_total - left_total))
    lines.append("Damage inflicted · %.1f" % remaining.damage)
    lines.append("Exposed · %s" % exposed)
    var winning_side := 0 if report.outcome == Battle.Outcome.ATTACKER_WINS else 1
    if side == winning_side and round_index == report.rounds.size() and report.has("rewards"):
        if report.rewards.gold > 0:
            lines.append("Battle reward · %d gold" % report.rewards.gold)
        if report.rewards.experience > 0:
            lines.append("Hero XP shared · %d" % report.rewards.experience)
    if side == winning_side and round_index == report.rounds.size() and report.has("saved_troops"):
        var saved := 0
        for quantity: int in report.saved_troops.values():
            saved += quantity
        lines.append("Grand Guardian · %d troops saved" % saved)
    if side == 0 and round_index == report.rounds.size() and report.has("capture_experience"):
        lines.append("First capture · %d XP" % report.capture_experience)
    return "\n".join(lines)

func _finish() -> void:
    timer.stop()
    hide()
    finished.emit()
