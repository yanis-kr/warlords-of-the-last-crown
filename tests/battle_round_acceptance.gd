extends RefCounted

## The battle round panel (#650) shows what the frozen report recorded, for every round and both sides.
const Battle = preload("res://scripts/core/battle.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const BattleReport = preload("res://scripts/ui/battle_report.gd")
const RoundPanel = preload("res://scripts/ui/battle_round_panel.gd")

static func example() -> Dictionary:
    var warlord: Dictionary = Heroes.create(1, "Warlord", "Isolde")
    warlord.attack_bonus = 0.05
    var second: Dictionary = Heroes.create(2, "Warden", "Rowan")
    var foe: Dictionary = Heroes.create(3, "Ranger", "Mira")
    var result := Battle.resolve_encounter({"troops": {"spearmen": 24, "archers": 12, "cavalry": 6}, "heroes": [warlord, second]},
        {"troops": {"spearmen": 20, "archers": 10, "giant_eagles": 3}, "heroes": [foe]}, 5, 5, true, true, true)
    result.report_initial_heroes = [[{"id": 1, "name": "Isolde"}, {"id": 2, "name": "Rowan"}], [{"id": 3, "name": "Mira"}]]
    return Battle.finalize_report(result)

static func run(check: Callable, tree: SceneTree) -> void:
    var report := example()
    var total: int = report.rounds.size()
    check.call(total >= 3, "battle rounds: the example battle has several rounds")
    var matches := true
    for number in range(1, total + 1):
        var round: Dictionary = report.rounds[number - 1]
        for side in 2:
            var own: String = RoundPanel.SIDES[side]
            var shown := RoundPanel.facts(report, number, side)
            var attack: Dictionary = round.details[own + "_attack"]
            var count: Dictionary = report.initial[side].troops if number == 1 else report.rounds[number - 2].details[own + "_left"].troops
            var raw: float = attack.hero_attack * round[own + "_multiplier"]
            var sources_now := "\n".join(RoundPanel.source_lines(report, number, side, true))
            for kind in count:
                var row: Dictionary = attack.troop_stats[kind]
                raw += row.with_luck * count[kind]
                matches = matches and sources_now.contains("With luck %.2f" % row.with_luck)
                var targets: Dictionary = round.details[own + "_defense"].targets
                if targets.has(kind):
                    matches = matches and is_equal_approx(targets[kind].durability_factor, 1.0 + row.defense / 20.0)
            matches = matches and count.size() == attack.troop_stats.size() and is_equal_approx(raw, round[own + "_raw"])
            matches = matches and is_equal_approx(shown.luck, round[own + "_multiplier"] - 1.0) \
                and shown.attack == round.details[own + "_attack"].troop_bonus \
                and shown.defense == round.details[own + "_defense"].troop_bonus \
                and shown.damage == round[RoundPanel.SIDES[1 - side] + "_loss"].hp and shown.lost == round[own + "_loss"].troops
    check.call(matches, "battle rounds: every shown value is the recorded one, for each round and both sides")
    check.call(RoundPanel.facts(report, 1, 1).walls == 5 and RoundPanel.facts(report, 1, 0).walls == 0, "battle rounds: walls count for the defender only")
    check.call(RoundPanel.percent(0.123) == "+12%" and RoundPanel.percent(-0.07) == "−7%" and RoundPanel.percent(0.002) == "0%",
        "battle rounds: luck and bonuses are signed percentages")
    check.call(RoundPanel.value("luck", {"luck": 0.1}, {}).color == RoundPanel.GOOD and RoundPanel.value("luck", {"luck": -0.1}, {}).color == RoundPanel.BAD
        and RoundPanel.value("luck", {"luck": 0.0}, {}).color == RoundPanel.EVEN, "battle rounds: good, bad and neutral luck have their own colors")
    var sources := "\n".join(RoundPanel.source_lines(report, 1, 0, true))
    check.call(sources.contains("Attack: Isolde, class +10%, level-ups +5%") and sources.contains("Defense: Rowan, class +10%"),
        "battle rounds: the sources name the hero who leads each bonus")
    check.call("\n".join(RoundPanel.source_lines(report, 1, 1, false)).contains("City Walls: +30% attack and +30% defense for troops, +5 defense"),
        "battle rounds: the sources name what the City Walls give")
    var tower := Battle.resolve(report.initial[0].merged({"heroes": []}, true), report.initial[1].merged({"heroes": []}, true), 5, 5, false, true)
    check.call("\n".join(RoundPanel.source_lines(tower, 1, 1, false)).contains("Fortification: +5"), "battle rounds: the sources name the fortification bonus")
    var foreign := ""
    for number in range(1, total + 1):
        foreign += "\n".join(RoundPanel.source_lines(report, number, 0, false)) + "\n".join(RoundPanel.source_lines(report, number, 1, false))
    check.call(not ["Isolde", "Rowan", "Mira", "level-ups", "class", "own attack"].any(func(word: String) -> bool: return foreign.contains(word)),
        "battle rounds: an opponent's heroes, levels and artifacts stay unknown")
    check.call(RoundPanel.value("defense", {"defense": 0.0, "walls": 5, "has_troops": false}, {}).text == "no troops · fortification +5",
        "battle rounds: fortification is named even when only heroes are left")
    check.call(RoundPanel.value("attack", {"attack": 0.15, "has_troops": false}, {}).text == "no troops",
        "battle rounds: a troop bonus without troops is not shown as working")
    var old := {"rounds": [{"attacker_loss": {}, "defender_loss": {}}]}
    check.call(["attack", "defense", "luck", "damage", "losses"].all(func(kind: String) -> bool:
        return RoundPanel.value(kind, RoundPanel.facts(old, 1, 0), {}).text == "not recorded")
        and RoundPanel.source_lines(old, 1, 0, true)[0] == "Bonus sources not recorded", "battle rounds: an old report's gaps are named, not filled")

    await _powers(check, tree, report)
    var screen = BattleReport.new()
    tree.root.add_child(screen)
    await tree.process_frame
    screen.preference_path = "user://battle_round_test.cfg"
    screen.speed.select(1)
    screen.open(report, "Blue", "Orange")
    check.call(not screen.round_panel.visible and screen.previous_button.disabled, "battle rounds: nothing to show before the first round")
    screen._advance()
    screen._advance()
    var second := [screen.forces.duplicate(true), screen.round_index]
    screen._step(1)
    screen._step(-1)
    check.call(second == [screen.forces, screen.round_index] and screen.timer.is_stopped() and screen.heading.text.begins_with("Round 2"),
        "battle rounds: stepping forward and back returns to the same round and pauses playback")
    check.call(screen.replay_button.text == "Play", "battle rounds: a paused battle offers Play")
    screen.replay_button.pressed.emit()
    check.call(screen.round_index == 2 and not screen.timer.is_stopped() and screen.replay_button.text == "Replay",
        "battle rounds: Play carries on from the shown round")
    screen._step(1)
    screen.double_button.button_pressed = true
    screen._toggle_double()
    check.call(screen.replay_button.text == "Replay" and not screen.timer.is_stopped(), "battle rounds: a new speed resumes and takes Play back")
    screen._skip()
    var ending: Array = screen.forces.duplicate(true)
    check.call(screen.next_button.disabled and screen.skip_button.disabled and screen.outcome_banner.modulate.a == 1.0,
        "battle rounds: the last round ends the way forward")
    screen._step(-1)
    check.call(screen.outcome_banner.modulate.a == 0.0 and not screen.next_button.disabled, "battle rounds: an earlier round does not show the verdict")
    screen._step(1)
    check.call(screen.forces == ending and screen.forces[0].troops == report.attacker.troops and screen.forces[1].troops == report.defender.troops,
        "battle rounds: looking back never changes the result")
    var heard := [0]
    screen.presented.connect(func() -> void: heard[0] += 1)
    screen.round_panel.details_button.pressed.emit()
    check.call(screen.round_panel._sources.visible and heard[0] == 1, "battle rounds: the sources open on request")
    var recovering: Dictionary = report.duplicate(true)
    recovering.saved_troops = {"spearmen": 4}
    screen.round_panel.show_round(recovering, total, screen.forces, screen.names, 0)
    check.call("\n".join(screen.round_panel.spoken).contains("Recovered · +4 · 0"), "battle rounds: troops saved after the battle have their own row")
    var previous_size := tree.root.size
    var fits := true
    for size: Vector2i in [Vector2i(390, 844), Vector2i(390, 664), Vector2i(390, 844)]:
        tree.root.size = size
        for frame in 4:
            await tree.process_frame
        fits = fits and screen.get_viewport_rect().encloses(screen.done.get_global_rect())
    tree.root.size = previous_size
    check.call(fits, "battle rounds: the buttons stay on the screen when the phone's bars come and go")
    var single: Dictionary = report.duplicate(true)
    single.rounds = [report.rounds[-1]]
    screen.open(single, "Blue", "Orange")
    screen._step(1)
    check.call(screen.round_index == 1 and screen.next_button.disabled and screen.previous_button.disabled and screen.replay_button.text == "Replay",
        "battle rounds: a battle of one round has nothing to step through")
    screen.queue_free()
    await tree.process_frame

## Army Power comes from the report only; what is not recorded for the reader is not shown (#650, #675).
static func _powers(check: Callable, tree: SceneTree, example_report: Dictionary) -> void:
    var History = preload("res://scripts/ui/report_history.gd")
    var screen = BattleReport.new()
    tree.root.add_child(screen)
    await tree.process_frame
    screen.preference_path = "user://battle_round_test.cfg"
    for known: Dictionary in [{}, {"attacker_power": 1240}, {"defender_power": 0}, {"attacker_power": 1240, "defender_power": 985}]:
        var report := example_report.duplicate(true)
        report.erase("attacker_power")
        report.erase("defender_power")
        report.merge(known)
        screen.open(report, "Blue", "Orange")
        screen._skip()
        check.call(screen.stage.side_titles[0].text.count("\n") == screen.stage.side_titles[1].text.count("\n"), "battle power: both armies stand level with %s" % known)
        var written: String = History.describe({"kind": "battle", "payload": report.merged({"attacker_faction": 1})}, 1)
        for side in 2:
            var key: String = ["attacker_power", "defender_power"][side]
            var title: String = screen.stage.side_titles[side].text
            var journal: String = ["Attacker", "Defender"][side] + " starting power"
            if known.has(key):
                check.call(title.ends_with("Starting power %d" % known[key]) and written.contains("%s · %d" % [journal, known[key]]), "battle power: %s of %s is shown as recorded" % [key, known])
            else:
                check.call(not title.contains("power") and not written.contains(journal), "battle power: %s missing in %s stays unnamed" % [key, known])
    screen.timer.stop()
    screen.queue_free()
    await tree.process_frame
