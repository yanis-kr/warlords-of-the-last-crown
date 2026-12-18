extends RefCounted

const History = preload("res://scripts/ui/report_history.gd")

static func run(check: Callable) -> void:
    var daily := {"id": 1, "kind": "daily", "payload": {
        "turn": Vector2i(1, 2), "gold_received": 50, "treasury": 150,
        "settlements": {}, "movement_restored": {}}}
    var battle := {"id": 2, "kind": "battle", "payload": {
        "day": 2, "tile": Vector2i(3, 4), "attacker_faction": 1, "outcome": 0,
        "attacker": {"troops": {"spearmen": 3}, "heroes": [{"id": 1}]},
        "defender": {"troops": {}, "heroes": []}, "rounds_unavailable": true,
        "rewards": {"gold": 20, "experience": 7}}}
    var view := History.describe(battle, 1)
    check.call(view.contains("Victory") and view.contains("Spearmen 3")
        and view.contains("20 gold") and view.contains("Detailed rounds unavailable"),
        "retained battle shows audience projection, final forces and unavailable rounds")
    check.call(History.describe({"kind": "battle", "payload": {"unavailable": true}}, 1) == "Report unavailable",
        "oversized report does not fabricate a battle result")
    var rounds := History.describe_rounds({"rounds": [{
        "attacker_raw": 14.0, "attacker_multiplier": 1.0, "attacker_loss": {"hp": 2.0, "troops": {"spearmen": 1}, "hero_ids": []},
        "defender_raw": 5.0, "defender_multiplier": 0.9, "defender_loss": {"hp": 7.0, "troops": {}, "hero_ids": []}}]})
    check.call(rounds.contains("attack 14.0") and rounds.contains("Spearmen 1")
        and rounds.contains("Detailed modifiers unavailable"),
        "round detail uses recorded damage and losses and labels missing modifiers")
    var tree := Engine.get_main_loop() as SceneTree
    var panel := History.new()
    tree.root.add_child(panel)
    panel.open([daily, battle], 1)
    check.call(panel.entries.get_child_count() == 2
        and panel.entries.get_child(0).text.contains("Battle")
        and panel.entries.get_child(1).text.contains("Treasury · 150"),
        "history presents newest projected records first")
    panel.done.pressed.emit()
    check.call(not panel.visible, "history returns from its back control")
    panel.open([], 1)
    check.call(panel.entries.get_child_count() == 1 and panel.entries.get_child(0).text == "No messages yet.",
        "reopening immediately replaces previous records")
    var replayable: Dictionary = battle.duplicate(true)
    replayable.payload.erase("rounds_unavailable")
    replayable.payload.rounds = [{"attacker_loss": {}, "defender_loss": {}}]
    panel.open([replayable], 1)
    var toggle: Button = panel.entries.get_child(1)
    var details: Label = panel.entries.get_child(2)
    toggle.pressed.emit()
    check.call(details.visible and details.text.contains("Round 1") and toggle.text == "Hide battle rounds",
        "retained rounds expand without replaying combat")
    check.call(toggle.accessibility_name == "Battle rounds · Day 2 · 4, 5"
        and panel.visible_text().contains("Round 1") and panel.visible_text().contains("Day 2"),
        "round toggle keeps a stable accessible name and report text is exposed")
    panel.free()

static func run_playback_preference(check: Callable) -> void:
    var BattleReport = preload("res://scripts/ui/battle_report.gd")
    var path := "user://test_preferences.cfg"
    DirAccess.remove_absolute(path)
    check.call(BattleReport.load_playback_preference(path) == 1, "playback defaults to Normal without a saved preference")
    var panel := BattleReport.new()
    panel.preference_path = path
    (Engine.get_main_loop() as SceneTree).root.add_child(panel)
    panel.speed.select(0)
    panel._choose_speed(3)
    check.call(BattleReport.load_playback_preference(path) == 3, "choosing a playback mode persists it")
    var config := ConfigFile.new()
    config.set_value("battle_report", "playback", 99)
    config.save(path)
    check.call(BattleReport.load_playback_preference(path) == 1, "an invalid saved playback mode falls back to Normal")
    panel.free()
    DirAccess.remove_absolute(path)
