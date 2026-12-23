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
    var sources := "\n".join(RoundPanel.source_lines(report, 1, 0))
    check.call(sources.contains("Attack: Isolde, class +10%, level-ups +5%") and sources.contains("Defense: Rowan, class +10%"),
        "battle rounds: the sources name the hero who leads each bonus")
    check.call("\n".join(RoundPanel.source_lines(report, 1, 1)).contains("City Walls: +5"), "battle rounds: the sources name the walls")
    var old := {"rounds": [{"attacker_loss": {}, "defender_loss": {}}]}
    check.call(["attack", "defense", "luck", "damage", "losses"].all(func(kind: String) -> bool:
        return RoundPanel.value(kind, RoundPanel.facts(old, 1, 0), {}).text == "not recorded")
        and RoundPanel.source_lines(old, 1, 0)[0] == "Bonus sources not recorded", "battle rounds: an old report's gaps are named, not filled")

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
    screen.queue_free()
    await tree.process_frame
