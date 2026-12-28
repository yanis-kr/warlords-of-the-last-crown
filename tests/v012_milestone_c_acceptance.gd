extends RefCounted

## TAD v0.12 Milestone C regression (#534 battle events, #535 campaign journal).

const Game = preload("res://scripts/core/game_state.gd")
const Battle = preload("res://scripts/core/battle.gd")
const BattleEvents = preload("res://scripts/core/battle_events.gd")
const Heroes = preload("res://scripts/core/heroes.gd")

static func run(check: Callable, tree: SceneTree = null) -> void:
    _events(check)
    _stats(check)
    _live_stats(check)
    _timeline(check)
    if tree != null:
        await _presenter(check, tree)
        await _legacy_report(check, tree)

static func _army(troops: Dictionary, hero_id := 0) -> Dictionary:
    var heroes := []
    if hero_id > 0:
        heroes.append(Heroes.create(hero_id, "Warlord", "Test %d" % hero_id))
    return {"troops": troops, "heroes": heroes}

static func _events(check: Callable) -> void:
    var all_equal := true
    var deterministic := true
    var untouched := true
    var checked := 0
    for seed_value in range(1, 25):
        var attacker := _army({"spearmen": 12 + seed_value % 5, "archers": 6, "cavalry": 3}, 1)
        var defender := _army({"spearmen": 14, "archers": 5}, 2 if seed_value % 3 == 0 else 0)
        var before := [attacker.duplicate(true), defender.duplicate(true)]
        var result := Battle.resolve_encounter(attacker, defender, seed_value, 0, false, true, true)
        var report := Battle.finalize_report(result)
        var events := BattleEvents.from_report(report)
        if events != BattleEvents.from_report(report):
            deterministic = false
        var folded := BattleEvents.fold(events)
        var survivors := [result.attacker, result.defender]
        for index in 2:
            var side: Dictionary = folded["attacker" if index == 0 else "defender"]
            var nonzero := {}
            for troop: String in side.troops:
                if int(side.troops[troop]) > 0:
                    nonzero[troop] = int(side.troops[troop])
            if nonzero != survivors[index].troops or int(side.heroes) != survivors[index].heroes.size():
                all_equal = false
        if folded.get("outcome") != result.outcome:
            all_equal = false
        if before[0] != attacker or before[1] != defender:
            untouched = false
        checked += 1
    check.call(checked == 24 and all_equal, "v0.12 battle events: folding the stream reproduces the engine survivors and outcome (24 seeds)")
    check.call(deterministic, "v0.12 battle events: building the stream twice yields identical events")
    check.call(untouched, "v0.12 battle events: deriving events never changes the armies")
    var report := Battle.finalize_report(Battle.resolve_encounter(_army({"spearmen": 10}, 1), _army({"archers": 8}), 5, 0, false, true, true))
    var kinds := {}
    for event: Dictionary in BattleEvents.from_report(report):
        kinds[event.type] = true
    check.call(kinds.has("battle_start") and kinds.has("round_start") and kinds.has("hit") and kinds.has("collapse")
        and kinds.has("round_end") and kinds.has("battle_end"), "v0.12 battle events: the stream carries every documented event type")
    check.call(BattleEvents.from_report({"rounds_unavailable": true, "rounds": [], "initial": [{}, {}]}).is_empty(),
        "v0.12 battle events: reports without round data keep the existing view")

const BattleReportScript = preload("res://scripts/ui/battle_report.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")

static func _presenter(check: Callable, tree: SceneTree) -> void:
    var result := Battle.finalize_report(Battle.resolve_encounter(_army({"spearmen": 14, "archers": 6}, 1),
        _army({"spearmen": 10, "cavalry": 3}), 11, 0, false, true, true))
    var final_states := []
    for mode in ["animated", "double", "skip", "replay", "reduced"]:
        ReducedMotion.override = 1 if mode == "reduced" else 0
        var panel = BattleReportScript.new()
        tree.root.add_child(panel)
        await tree.process_frame
        panel.preference_path = "user://v012_test_%s.cfg" % mode
        panel.speed.select(1)
        panel.open(result, "A", "D")
        if mode == "double":
            panel.double_button.button_pressed = true
            panel._toggle_double()
        if mode == "animated" or mode == "double" or mode == "reduced":
            while panel.round_index < result.rounds.size():
                panel._advance()
                panel.stage.advance(0.1)
        elif mode == "skip":
            panel._skip()
        else:
            panel._advance()
            panel._replay()
            panel._skip()
        final_states.append([panel.forces[0].troops.duplicate(), panel.forces[1].troops.duplicate(),
            panel.forces[0].heroes, panel.forces[1].heroes, panel.round_index])
        if mode == "animated":
            await _lunge(check, panel, tree)
        if mode == "reduced":
            check.call(is_zero_approx(panel.stage.lunge_offset(0)) and is_zero_approx(panel.stage.lunge_offset(1)),
                "v0.12 presenter: reduced motion never offsets the tiles")
            check.call(panel.stage.reduced_motion and panel.stage.flash_remaining(0) == 0.0 and panel.stage.flash_remaining(1) == 0.0,
                "v0.12 presenter: reduced motion plays without flashes")
        panel.queue_free()
    ReducedMotion.override = -1
    var identical := true
    for state: Array in final_states:
        if state != final_states[0]:
            identical = false
    check.call(identical, "v0.12 presenter: animated, 2x, skipped, replayed and reduced-motion playback end in the identical state")
    check.call(final_states[0][0] == result.attacker.troops and final_states[0][1] == result.defender.troops,
        "v0.12 presenter: the final state equals the committed report survivors")

## The lunge must really move the tiles (the flow container used to reset it) and reduced motion must not move them.
static func _lunge(check: Callable, panel: Node, tree: SceneTree) -> void:
    panel._replay()
    panel._advance()
    await tree.process_frame
    panel.stage.advance(0.0)
    var samples := []
    for step in 6:
        panel.stage.advance(0.06)
        await tree.process_frame
        samples.append([panel.stage.lunge_offset(0), panel.stage.lunge_offset(1)])
    var moved := false
    var toward := true
    for pair: Array in samples:
        if absf(pair[0]) > 1.0:
            moved = true
        if pair[0] < -0.01 or pair[1] > 0.01:
            toward = false
    check.call(moved and toward, "v0.12 presenter: tiles visibly lunge toward the enemy mid-animation (%s)" % [samples])
    for step in 10:
        panel.stage.advance(0.1)
    check.call(is_zero_approx(panel.stage.lunge_offset(0)) and is_zero_approx(panel.stage.lunge_offset(1)),
        "v0.12 presenter: tiles return to their resting place when the strike ends")

static func _stats(check: Callable) -> void:
    var g := Game.new()
    var fresh: Dictionary = g.campaign_stats(g.player)
    check.call(fresh.tracked and fresh.battles_won == 0 and fresh.captured == 0, "v0.12 journal: a new campaign tracks totals from zero")
    var winner := {"attacker_faction": 1, "defender_faction": 2, "outcome": Battle.Outcome.ATTACKER_WINS, "captured": true,
        "rounds": [{"attacker_loss": {"hero_ids": []}, "defender_loss": {"hero_ids": [5, 6]}}]}
    g._record_battle_stats(winner)
    var mine: Dictionary = g.campaign_stats(1)
    var theirs: Dictionary = g.campaign_stats(2)
    check.call(mine.battles_won == 1 and mine.captured == 1 and mine.heroes_defeated == 2 and theirs.battles_lost == 1
        and theirs.lost_settlements == 1 and theirs.battles_won == 0, "v0.12 journal: a won capture updates both factions exactly once")
    var restored := Game.new()
    check.call(restored.restore_snapshot(g.snapshot(), false) and restored.campaign_stats(1) == mine,
        "v0.12 journal: totals survive save and resume")
    var legacy := g.snapshot()
    legacy.erase("campaign_stats")
    var old := Game.new()
    check.call(old.restore_snapshot(legacy, false) and not old.campaign_stats(1).tracked and not old.campaign_stats(1).has("battles_won"),
        "v0.12 journal: a save from before v0.12 loads and reports untracked, never invented zeros")

const CampaignSummaryScript = preload("res://scripts/ui/campaign_summary.gd")

static func _timeline(check: Callable) -> void:
    var records := [
        {"kind": "battle", "payload": {"day": 3, "tile": Vector2i(4, 5), "outcome": 0, "attacker_faction": 1, "defender_faction": 2, "captured": true, "capture_target": "Rival Capital"}},
        {"kind": "battle", "payload": {"day": 2, "tile": Vector2i(1, 1), "outcome": 1, "attacker_faction": 1, "defender_faction": 0}},
        {"kind": "daily", "payload": {"turn": Vector2i(1, 2), "settlements": {Vector2i(2, 2): {"building": "barracks"}}}},
    ]
    var days: Array[Dictionary] = CampaignSummaryScript.timeline(records, 1)
    check.call(days.size() == 2 and days[0].day == 2 and days[1].day == 3, "v0.12 journal: the timeline is grouped by day in order")
    check.call(str(days[1].lines[0]).begins_with("Captured Rival Capital") and str(days[0].lines).contains("Lost battle")
        and str(days[0].lines).contains("Barracks completed"), "v0.12 journal: timeline lines name captures, lost battles and completed buildings")
    var other: Array[Dictionary] = CampaignSummaryScript.timeline(records, 2)
    check.call(str(other[1].lines[0]).begins_with("Lost Rival Capital"), "v0.12 journal: the same history reads as a loss from the other seat")

## Regression for a real attack through the engine (not a hand-built report): the journal totals must move.
static func _live_stats(check: Callable) -> void:
    var g := Game.new(1, 42)
    var army: Dictionary = g.selected_army(1)
    var rival: Dictionary = g.selected_army(2)
    var target: Vector2i = army.tile + Vector2i(2, 0)
    rival.tile = target
    rival.troops = {"spearmen": 4}
    army.tile = target + Vector2i.LEFT
    g._update_scouting(1)
    var consent: Dictionary = g.preview_targeted_attack(1, target)
    var committed: Dictionary = g.commit_targeted_attack(1, target, consent)
    var mine: Dictionary = g.campaign_stats(1)
    var theirs: Dictionary = g.campaign_stats(2)
    check.call(committed.get("status") == "attacked" and mine.battles_won + mine.battles_lost == 1
        and theirs.battles_won + theirs.battles_lost == 1, "v0.12 journal: a live attack through the engine updates both factions' totals")

## A stored report with no round data still shows its survivors, not the starting forces.
static func _legacy_report(check: Callable, tree: SceneTree) -> void:
    var report := {"rounds_unavailable": true, "rounds": [], "outcome": Battle.Outcome.ATTACKER_WINS, "captured": false,
        "initial": [{"troops": {"spearmen": 8}, "heroes": 1}, {"troops": {"archers": 5}, "heroes": 0}],
        "attacker": {"troops": {"spearmen": 6}, "heroes": [{"id": 1, "name": "A"}]}, "defender": {"troops": {}, "heroes": []}}
    var panel = BattleReportScript.new()
    tree.root.add_child(panel)
    await tree.process_frame
    panel.open(report, "A", "D")
    check.call(panel.forces[0].troops == {"spearmen": 6} and panel.forces[1].troops.is_empty() and panel.forces[0].heroes == 1,
        "v0.12 presenter: a report without round data shows its committed survivors")
    panel.queue_free()
