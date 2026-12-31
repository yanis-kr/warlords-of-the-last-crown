extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Battle = Game.Battle
const Movement = preload("res://scripts/core/movement.gd")
const BattleReport = preload("res://scripts/ui/battle_report.gd")

static func run(check: Callable) -> void:
    var attacker := Game.Scenario.create_warlord_army(1, Vector2i.ZERO, {"spearmen": 8, "archers": 8})
    var defender := Game.Scenario.create_warlord_army(2, Vector2i.ONE, {"spearmen": 10})
    Game.Artifacts.receive(attacker.heroes.front(), Game.Artifacts.SWORD)
    Game.Artifacts.receive(attacker.heroes.front(), Game.Artifacts.IRON_HELM)
    Game.Artifacts.receive(defender.heroes.front(), Game.Artifacts.SHIELD)
    var equivalent := true
    for seed_value in range(1, 33):
        var plain := Battle.resolve_encounter(attacker, defender, seed_value, 5, true, true)
        var detailed := Battle.resolve_encounter(attacker, defender, seed_value, 5, true, true, true)
        var stripped := detailed.duplicate(true)
        for round: Dictionary in stripped.rounds:
            round.erase("details")
        equivalent = equivalent and plain == stripped
    check.call(equivalent, "recording event details preserves every original combat result across 32 seeds")

    var resolved := Battle.resolve_encounter(attacker, defender, 42, 5, true, true, true)
    var first: Dictionary = resolved.rounds.front()
    var offense: Dictionary = first.details.attacker_attack
    var defense: Dictionary = first.details.defender_defense
    var target: Dictionary = defense.targets.spearmen
    var panel = preload("res://scripts/ui/battle_round_panel.gd")
    var neutral := Battle.resolve(attacker, {"troops": {"archers": 2}, "heroes": []}, 42, 0, false, true)
    var neutral_lines := "\n".join(panel.source_lines(neutral, 1, 1, false))
    check.call(neutral_lines.contains("Attack 4 to 4.00") and neutral_lines.contains("Defense 1 to 1.00")
        and neutral_lines.contains("With luck %.2f" % (neutral.rounds[0].defender_raw / 2.0)),
        "neutral Archers show unbuffed stats and their actual rolled attack")
    neutral.rounds[0].details.defender_attack.erase("troop_stats")
    check.call(panel.source_lines(neutral, 1, 1, false).has("Unit stats not recorded"),
        "older detailed rounds do not invent unit statistics")
    var lines := "\n".join(panel.source_lines(resolved, 1, 0, true))
    var guarded := "\n".join(panel.source_lines(resolved, 1, 1, false))
    check.call(lines.contains("Attack 4 to 5.20") and lines.contains("With luck %.2f" % (5.2 * first.attacker_multiplier))
        and guarded.contains("Defense 8 to %.2f" % ((target.durability_factor - 1.0) * 20.0)),
        "per-type display matches artifact attack, rolled luck and actual wall-protected durability")
    check.call(is_equal_approx(offense.troop_bonus, 0.3)
        and is_equal_approx(offense.commander.artifact_bonus, 0.2)
        and offense.commander.hero_id == 1
        and is_equal_approx((offense.ordinary_base * 1.3 + offense.hero_attack) * first.attacker_multiplier,
            first.attacker_raw), "round attack breakdown records the contributing hero, artifact, and real luck")
    check.call(defense.wall_defense == 5 and is_equal_approx(defense.troop_bonus, 0.45) and is_equal_approx(defense.wall_bonus, 0.3)
        and is_equal_approx(target.durability_factor, 1.83)
        and is_equal_approx(target.raw_consumed / target.durability_factor, first.defender_loss.hp),
        "round damage accounts for the applied walls and troop defense, including partial HP")
    var slow := {"troops": {}, "heroes": [{"id": 3, "class": "Ranger", "hp": 4000}]}
    var long_report := Battle.finalize_report(Battle.resolve(slow, slow, 42, 0, false, true))
    check.call(long_report.detailed_rounds == long_report.rounds.size() and long_report.detailed_rounds > 128
        and long_report.rounds.back().details.is_read_only(), "live playback retains every round")
    for row: Dictionary in resolved.rounds:
        for side: String in ["attacker", "defender"]:
            var attack: Dictionary = row.details[side + "_attack"]
            check.call(attack.effective_attack * row[side + "_multiplier"] == row[side + "_raw"],
                "effective attack and actual roll reproduce raw damage exactly")
    var final: Dictionary = resolved.rounds.back().details
    check.call(final.attacker_left.troops == resolved.attacker.troops and final.defender_left.troops == resolved.defender.troops
        and final.attacker_left.hero_ids == [1] and final.defender_left.hero_ids.is_empty(),
        "both last-round rosters reflect simultaneous damage")

    var game := Game.new(1, 42)
    var attacking_army := game.selected_army(1)
    attacking_army.troops.cavalry = 1
    attacking_army.movement_spent = Vector2i(1, 8)
    var enemy := game.selected_army(2)
    enemy.tile = Vector2i(5, 4)
    enemy.heroes.front().hp = 1
    enemy.troops = {}
    var report := game.attack_army(1, enemy.tile)
    if report.is_empty():
        check.call(false, "field battle event fixture resolves through GameState")
        return
    var before := report.duplicate(true)
    var remaining := game.movement_left(1)
    check.call(remaining > 0 and remaining < Game.Movement.army_allowance(attacking_army)
        and Battle.attacker_movement_units(report, 1) == remaining
        and Battle.attacker_movement_units(report, 2) == null
        and Battle.attacker_movement_units({}, 1) == null,
        "post-battle movement uses surviving mixed-army allowance and is private to the attacker")
    var restored_report: Dictionary = bytes_to_var(var_to_bytes(report))
    check.call(Battle.attacker_movement_units(restored_report, 1) == remaining,
        "retained receipt serialization preserves exact movement independently of live armies")
    check.call(report.playback_version == Battle.PLAYBACK_VERSION and report.is_read_only()
        and report.rounds.is_read_only() and report.rounds.front().details.is_read_only()
        and report.rounds.front().details.attacker_attack.hero_attacks.is_read_only()
        and report.rounds.front().defender_loss.hero_ids.is_read_only(),
        "committed event records are read-only at every nested container")
    check.call(report.reward_faction == 1 and report.rewards.experience == report.reward_experience_by_hero[1]
        and game.selected_army(1).heroes.front().experience == report.reward_experience_by_hero[1],
        "the finalized report records XP awarded to the actual surviving hero")
    check.call(game.disband_troops(1, "archers", 1) and game.end_turn(1) and report == before,
        "retained reports remain unchanged after later campaign mutations")

    var progression_fixture := {
        "attacker": {"heroes": [{"id": 1, "name": "Alda", "level_options": ["attack"]},
            {"id": 2, "name": "Beren", "level_options": []}]},
        "defender": {"heroes": [{"id": 3, "name": "Cyra"}]},
        "attacker_faction": 1,
        "defender_faction": 2,
        "attacker_movement": {"faction": 1, "units": Movement.UNITS_PER_POINT + 1},
        "reward_experience_by_hero": {1: 101, 2: 100},
        "capture_experience_by_hero": {1: 100, 2: 100},
        "artifact_recovery": {"hero_id": 2, "items": [Game.Artifacts.SWORD],
            "experience_by_relic": {Game.Artifacts.SWORD: 50}},
        "artifact_drop": {"items": [Game.Artifacts.IRON_HELM]},
    }
    var xp_lines := BattleReport._xp_recipient_lines(progression_fixture, "reward_experience_by_hero")
    var capture_lines := BattleReport._xp_recipient_lines(progression_fixture, "capture_experience_by_hero")
    var artifact_lines := BattleReport._artifact_report_lines(progression_fixture)
    check.call(xp_lines == PackedStringArray(["Alda · +101 XP", "Beren · +100 XP"])
        and capture_lines.size() == 2 and capture_lines[0].contains("+100 XP")
        and artifact_lines[0].contains("Beren") and artifact_lines[0].contains("Sword")
        and artifact_lines[1].contains("Sword") and artifact_lines[1].contains("+50 XP")
        and BattleReport._ground_drop_lines(progression_fixture).size() == 1
        and BattleReport._ground_drop_lines(progression_fixture)[0].contains("Iron Helm"),
        "battle presentation formats hero XP, capture XP, artifact recovery and drops from event receipts")
    check.call(BattleReport._xp_recipient_lines({}, "reward_experience_by_hero").is_empty()
        and BattleReport._artifact_report_lines({}).is_empty(),
        "legacy battle reports safely omit unavailable progression and artifact details")
    var losing_view := BattleReport.new()
    var scene_tree := Engine.get_main_loop() as SceneTree
    scene_tree.root.add_child(losing_view)
    progression_fixture.outcome = Battle.Outcome.DEFENDER_WINS
    progression_fixture.reward_experience_by_hero = {3: 201}
    progression_fixture.artifact_recovery = {"hero_id": 3, "items": [Game.Artifacts.SWORD],
        "experience_by_relic": {Game.Artifacts.SWORD: 50}}
    progression_fixture.rounds = []
    progression_fixture.initial = [
        {"troops": {}, "heroes": 2, "damage": 0.0},
        {"troops": {}, "heroes": 1, "damage": 0.0},
    ]
    progression_fixture.attacker.troops = {}
    progression_fixture.attacker.heroes = [{"id": 1, "name": "Alda", "level_options": ["attack"]},
        {"id": 2, "name": "Beren", "level_options": []}]
    progression_fixture.defender.troops = {}
    progression_fixture.reward_faction = 2
    losing_view.report = progression_fixture
    losing_view.viewer_side = 0
    var fixture_names: Array[String] = ["Attacker", "Defender"]
    losing_view.names = fixture_names
    losing_view.forces = progression_fixture.initial.duplicate(true)
    var losing_attacker_lines := losing_view._describe_force(0)
    var enemy_winner_lines := losing_view._describe_force(1)
    losing_view.free()
    check.call(not losing_attacker_lines.contains("Alda · +101 XP")
        and not enemy_winner_lines.contains("Cyra · +"),
        "a losing participant sees no named personal XP for the opposing victorious faction")
    check.call(BattleReport._artifact_report_lines(progression_fixture, 0).is_empty()
        and BattleReport._ground_drop_lines({"artifact_drop": {"items": [Game.Artifacts.IRON_HELM]}})
            == PackedStringArray(["Artifacts dropped in battle · Iron Helm"]),
        "enemy recovery stays private while hero-less winner drops are reported as battlefield outcomes")
    var report_view = BattleReport.new()
    scene_tree.root.add_child(report_view)
    report_view.report = progression_fixture.merged({
        "artifact_recovery": {}, "artifact_drop": {"items": [Game.Artifacts.IRON_HELM]},
        "rounds": [], "outcome": Battle.Outcome.DEFENDER_WINS, "captured": false,
    }, true)
    report_view.names = fixture_names
    report_view.forces = report_view.report.initial.duplicate(true)
    report_view.round_index = 0
    report_view._render()
    var ground_drop_is_shared_outcome: bool = report_view.drops.is_visible_in_tree() and report_view.drops.text.contains(
        "Artifacts dropped in battle · Iron Helm")
    var compact_layout: bool = BattleReport._report_width(390.0) == 370.0 \
        and BattleReport._report_width(844.0) == 620.0 \
        and report_view.battle_scroll.custom_minimum_size.x == BattleReport._report_width(
            report_view.get_viewport_rect().size.x) \
        and report_view.columns.size() == 2 and report_view.columns.all(
            func(column: Label) -> bool: return column.size_flags_horizontal == Control.SIZE_EXPAND_FILL)
    report_view.free()
    check.call(compact_layout, "battle report columns flex to narrow mobile viewports without a fixed wide minimum")
    check.call(ground_drop_is_shared_outcome,
        "the final battle render places hero-less artifact drops in the shared battlefield outcome")

    var attacker_view := BattleReport.new()
    scene_tree.root.add_child(attacker_view)
    attacker_view.report = progression_fixture
    attacker_view.viewer_side = 0
    attacker_view.names = fixture_names
    attacker_view.forces = progression_fixture.initial.duplicate(true)
    attacker_view.round_index = progression_fixture.rounds.size()
    var attacker_summary := attacker_view._describe_force(0)
    var enemy_summary_for_attacker := attacker_view._describe_force(1)
    attacker_view.free()
    check.call(attacker_summary.contains("Alda · level-up available")
        and attacker_summary.contains("Attacker movement remaining · 1.25")
        and not enemy_summary_for_attacker.contains("Cyra · level-up available")
        and not enemy_summary_for_attacker.contains("Attacker movement remaining"),
        "battle results show receipt-backed pending upgrades and attacker movement only to the report viewer")

    var defender_view := BattleReport.new()
    scene_tree.root.add_child(defender_view)
    defender_view.report = progression_fixture
    defender_view.viewer_side = 1
    defender_view.names = fixture_names
    defender_view.forces = progression_fixture.initial.duplicate(true)
    defender_view.round_index = progression_fixture.rounds.size()
    var defender_summary := defender_view._describe_force(1)
    defender_view.free()
    check.call(not defender_summary.contains("Attacker movement remaining"),
        "the opposing report viewer receives no attacker movement detail")

    var acknowledgment := BattleReport.new()
    scene_tree.root.add_child(acknowledgment)
    var acknowledgment_count := [0]
    acknowledgment.finished.connect(func() -> void: acknowledgment_count[0] += 1)
    acknowledgment.open(progression_fixture, "Attacker", "Defender")
    acknowledgment._finish()
    acknowledgment._finish()
    check.call(not acknowledgment.visible and acknowledgment_count[0] == 1,
        "each battle report emits one acknowledgment despite repeated activation")
    acknowledgment.free()

    game = Game.new(1, 42)
    var capital: Dictionary = game.factions[2].capital
    capital.tile = Vector2i(5, 4)
    capital.garrison.clear()
    var siege := game.attack_settlement(1, capital.tile)
    check.call(siege.get("captured", false) and siege.playback_version == Battle.PLAYBACK_VERSION
        and siege.detailed_rounds == 0 and siege.capture_experience_by_hero[1] == Game.FIRST_CAPTURE_XP,
        "the undefended siege records capture and its reward with no fabricated round")

    game = Game.new(1, 42)
    var losing_army := game.selected_army(1)
    losing_army.heroes.front().hp = 1
    losing_army.troops = {}
    enemy = game.selected_army(2)
    enemy.tile = Vector2i(5, 4)
    var loss := game.attack_army(1, enemy.tile)
    check.call(not loss.is_empty() and game.selected_army(1).is_empty()
        and Battle.attacker_movement_units(loss, 1) == null
        and Battle.attacker_movement_units(loss, 2) == null,
        "destroyed attackers have no movement receipt for either side")
