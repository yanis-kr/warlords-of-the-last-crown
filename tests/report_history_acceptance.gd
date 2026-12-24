extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const GuardianFixture = preload("res://tests/guardian_acceptance.gd")

static func run(check: Callable) -> void:
    var game := Game.new(1, 42)
    var ended := game.end_turn(1)
    var daily := game.daily_report(2, false)
    var resumed := Game.new()
    var restored := resumed.restore_snapshot(game.snapshot(), false)
    if not resumed.has_method("report_history"):
        check.call(false, "daily report history survives snapshot restore")
        return
    var history: Array = resumed.call("report_history", 2, false)
    check.call(ended and not daily.is_empty() and restored and history.size() == 1
        and history[0].get("kind") == "daily" and history[0].get("payload") == daily,
        "daily report history survives snapshot restore")
    check.call(resumed.call("report_history", 1, false).is_empty()
        and resumed.call("report_history", 2, true).is_empty(),
        "report history is private to the active seat and hidden during handoff")
    if not history.is_empty():
        history[0].payload.treasury = -1
        var fresh: Array = resumed.call("report_history", 2, false)
        check.call(fresh[0].payload == daily, "history accessor returns a detached copy")
    var save_path := "user://report-history-acceptance.save"
    var saved := CampaignSave.write(game, false, save_path)
    var loaded := CampaignSave.read(save_path)
    var saved_history: Array = loaded.state.call("report_history", 2, false) if loaded.error == OK else []
    check.call(saved == OK and saved_history == resumed.call("report_history", 2, false),
        "daily report history survives a campaign save and load")
    check.call(CampaignSave.write(game, true, save_path) == OK, "handoff save is written")
    var handoff := CampaignSave.read(save_path)
    check.call(handoff.error == OK and handoff.awaiting_handoff
        and handoff.state.daily_report(2, true).is_empty()
        and handoff.state.daily_report(2, false) == daily,
        "handoff save restores the incoming report only after the privacy curtain")
    check.call(CampaignSave.write(handoff.state, false, save_path) == OK, "post-handoff save is written")
    var after_ack := CampaignSave.read(save_path)
    check.call(after_ack.error == OK and after_ack.state.daily_report(2, false).is_empty(),
        "a later save does not re-present the daily report")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
    var legacy := game.snapshot()
    legacy.erase("report_history")
    legacy.erase("next_report_id")
    var legacy_payload := var_to_bytes({"campaign": legacy, "awaiting_handoff": false,
        "footprint_cells": game.footprint_cells})
    var legacy_file := FileAccess.open(save_path, FileAccess.WRITE)
    legacy_file.store_32(CampaignSave.MAGIC)
    legacy_file.store_32(CampaignSave.CENTERED_GATE_VERSION)
    legacy_file.store_buffer(CampaignSave._digest(legacy_payload))
    legacy_file.store_buffer(legacy_payload)
    legacy_file.close()
    var legacy_loaded := CampaignSave.read(save_path)
    check.call(legacy_loaded.error == OK and legacy_loaded.state.report_history(2, false).is_empty(),
        "version 10 saves migrate to empty report history")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
    # Version 11 saves stored 3x2 plots. A site now under a wall moves the gate to a side that fits.
    var old_plot := game.snapshot()
    var old_gate: Vector2i = old_plot.factions[1].capital.tile
    var old_facing: Vector2i = game.settlement_gate_facing(old_gate)
    var old_tangent := Vector2i(old_facing.y, old_facing.x)
    old_plot.locations[old_gate - old_facing * 2 + old_tangent] = Game.Scenario.chest_site("Small")
    var old_payload := var_to_bytes({"campaign": old_plot, "awaiting_handoff": false, "footprint_cells": {}})
    var old_file := FileAccess.open(save_path, FileAccess.WRITE)
    old_file.store_32(CampaignSave.MAGIC)
    old_file.store_32(CampaignSave.REPORT_HISTORY_VERSION)
    old_file.store_buffer(CampaignSave._digest(old_payload))
    old_file.store_buffer(old_payload)
    old_file.close()
    var migrated := CampaignSave.read(save_path)
    check.call(migrated.error == OK and migrated.state.settlement_gate_facing(old_gate) != old_facing
        and migrated.state.footprint_cells.size() == migrated.state.settlements().size() * 9,
        "version 11 saves rebuild 3x3 castles and move a gate whose side no longer fits")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
    var malformed := game.snapshot()
    malformed.report_history[2][0].payload = {"treasury": "invalid"}
    check.call(not Game.new().restore_snapshot(malformed, false),
        "malformed retained daily report is rejected")
    var injected := game.snapshot()
    injected.report_history[2][0].payload.opponent_secret = "hidden"
    check.call(not Game.new().restore_snapshot(injected, false),
        "retained daily report rejects unknown private fields")

    var battle_game := Game.new(1, 42)
    var opponent := battle_game.selected_army(2)
    opponent.tile = Vector2i(5, 4)
    opponent.heroes.front().hp = 1
    opponent.troops = {}
    var start_attack: int = Game.Battle.army_power(battle_game.selected_army(1)).total
    var start_defense: int = Game.Battle.army_power(opponent).total
    var reference := Game.Battle.resolve_encounter(battle_game.selected_army(1), opponent, 42, 0, false, true, true)
    var result := battle_game.attack_army(1, opponent.tile)
    var attacker_records: Array = battle_game.call("report_history", 1, false)
    check.call(not result.is_empty() and attacker_records.size() == 1
        and attacker_records[0].kind == "battle"
        and attacker_records[0].payload.get("playback_version") == Game.Battle.PLAYBACK_VERSION
        and attacker_records[0].payload.get("rewards") == result.get("rewards")
        and not attacker_records[0].payload.defender.heroes.any(func(h): return h.has("equipment")),
        "attacker history retains its battle outcome and excludes opponent hero inventory")
    battle_game.end_turn(1)
    var defender_records: Array = battle_game.call("report_history", 2, false)
    var enemy_report: Dictionary = defender_records[0].payload if not defender_records.is_empty() else {}
    check.call(not defender_records.is_empty() and defender_records[0].id == attacker_records[0].id
        and not enemy_report.has("rewards") and not enemy_report.has("attacker_movement")
        and not enemy_report.has("reward_experience_by_hero"),
        "defender history excludes attacker rewards and movement")
    check.call(result.get("attacker_power") == start_attack and not result.has("defender_power")
        and attacker_records[0].payload.get("attacker_power") == start_attack
        and not attacker_records[0].payload.has("defender_power")
        and enemy_report.get("defender_power") == start_defense and not enemy_report.has("attacker_power"),
        "each audience retains only its own pre-combat hero power even after a hero dies")
    check.call(result.rounds == reference.rounds and result.outcome == reference.outcome
        and battle_game.battle_count == 1, "power recording preserves seeded damage, luck, outcome and battle count")
    var older := battle_game.snapshot()
    older.report_history[1][0].payload.erase("attacker_power")
    older.report_history[2][0].payload.erase("defender_power")
    var old_game := Game.new()
    check.call(old_game.restore_snapshot(older, false) and not old_game.report_history(2, false)[0].payload.has("defender_power"),
        "legacy reports stay readable without inventing zero power")
    for invalid in [{"attacker_power": start_attack}, {"defender_power": -1}, {"defender_power": "secret"}]:
        var forged := battle_game.snapshot()
        forged.report_history[2][0].payload.merge(invalid, true)
        check.call(not Game.new().restore_snapshot(forged, false), "reject injected power in history %s" % invalid)
    var round_trip := Game.new()
    check.call(round_trip.restore_snapshot(battle_game.snapshot(), false)
        and round_trip.report_history(2, false) == defender_records,
        "both participants' projected battle reports survive snapshot restore")
    var tampered := battle_game.snapshot()
    tampered.report_history[2][0].payload.rewards = {"gold": 999}
    check.call(not Game.new().restore_snapshot(tampered, false),
        "restore rejects a private reward injected into the other participant's history")
    tampered = battle_game.snapshot()
    tampered.report_history[2][0].payload.attacker.heroes.append({"id": 1, "equipment": {"weapon": "secret"}})
    check.call(not Game.new().restore_snapshot(tampered, false),
        "restore rejects an opponent's private hero details in battle history")
    tampered = battle_game.snapshot()
    tampered.report_history[1][0].payload.reward_experience_by_hero = "invalid"
    check.call(not Game.new().restore_snapshot(tampered, false),
        "restore rejects malformed retained XP awards")
    tampered = battle_game.snapshot()
    tampered.report_history[1][0].payload.initial[0].troop_origins = "invalid"
    check.call(not Game.new().restore_snapshot(tampered, false),
        "restore rejects malformed retained troop origins")
    tampered = battle_game.snapshot()
    tampered.report_history[1][0].payload.rounds[0].attacker_loss.troops.invented = 1
    check.call(not Game.new().restore_snapshot(tampered, false),
        "restore rejects casualties absent from the original force")
    var defeat := Game.new(1, 42)
    var attacking := defeat.selected_army(1)
    attacking.heroes.front().hp = 1
    attacking.troops = {}
    var defending := defeat.selected_army(2)
    defending.tile = Vector2i(5, 4)
    defending.troops = {"spearmen": 20}
    var lost := defeat.attack_army(1, defending.tile)
    var losing_view := defeat.report_history(1, false)
    defeat.end_turn(1)
    var winning_view := defeat.report_history(2, false)
    check.call(lost.get("reward_faction") == 2 and not losing_view[0].payload.has("rewards")
        and winning_view[0].payload.get("rewards") == lost.get("rewards")
        and winning_view[0].id == losing_view[0].id
        and losing_view[0].payload.own_participants[0].id == 1
        and losing_view[0].payload.attacker.heroes.is_empty(),
        "defender victory retains private rewards only for the winning participant")
    var too_many := game.snapshot()
    for i in 33:
        too_many.report_history[2].append(too_many.report_history[2][0].duplicate(true))
    check.call(not Game.new().restore_snapshot(too_many, false),
        "restore rejects a history exceeding the retention count")
    var bounded := Game.new(1, 42)
    var huge := {"rounds": ["x".repeat(Game.REPORT_HISTORY_BYTES)]}
    bounded._remember_report(1, 1, "battle", huge)
    var shortened: Array = bounded.report_history(1, false)
    check.call(var_to_bytes(shortened).size() <= Game.REPORT_HISTORY_BYTES
        and shortened[0].payload.rounds_unavailable and shortened[0].payload.rounds.is_empty(),
        "oversized battle playback is explicitly unavailable within the byte limit")
    var long_report: Dictionary = attacker_records[0].payload.duplicate(true)
    long_report.rounds = []
    for i in 300:
        long_report.rounds.append(result.rounds[0].duplicate(true))
    bounded._report_history.clear()
    bounded._next_report_id = 2
    bounded._remember_report(1, 1, "battle", long_report)
    var bounded_restore := Game.new()
    check.call(bounded_restore.restore_snapshot(bounded.snapshot(), false)
        and bounded_restore.report_history(1, false)[0].payload.rounds_unavailable,
        "bounded battle history remains valid after snapshot restore")
    var encounters := GuardianFixture._field()
    var first := GuardianFixture.STEP + Vector2i.UP
    var second := GuardianFixture.STEP + Vector2i.DOWN
    encounters.locations[first] = GuardianFixture._guard()
    encounters.locations[second] = GuardianFixture._guard()
    var guard_power: int = Game.Battle.army_power(encounters._neutral_defense(first)).total
    var moved := encounters.move_direction(1, Vector2i.RIGHT)
    var battle_history := encounters.report_history(1, false)
    check.call(moved and encounters.last_interceptions[0].get("defender_power") == guard_power
        and battle_history[0].payload.get("defender_power") == guard_power,
        "live interception and Journal show exact opening power for a hero-free opponent")
    check.call(moved and battle_history.size() == 2 and battle_history[0].id < battle_history[1].id
        and battle_history[0].payload.tile == first and battle_history[1].payload.tile == second,
        "multiple guardian battles retain their authoritative order and locations")
    var chained := GuardianFixture._field()
    var target := chained.selected_army(2)
    target.tile = GuardianFixture.STEP
    target.heroes.front().hp = 1
    target.troops = {}
    chained.locations[first] = GuardianFixture._guard()
    chained._update_scouting(1)
    var attack := chained.attack_army(1, GuardianFixture.STEP)
    var chained_history := chained.report_history(1, false)
    check.call(not attack.is_empty() and chained_history.size() == 2
        and chained_history[0].payload.tile == GuardianFixture.STEP
        and chained_history[1].payload.tile == first and chained_history[0].id < chained_history[1].id,
        "an attack is recorded before the guardian encounter caused by its arrival")
    _siege_power(check)
    _ledger(check)

static func _siege_power(check: Callable) -> void:
    for visiting in [false, true]:
        var game := Game.new(2, 711)
        game.ai_difficulties[2] = Game.AiDifficulty.HARD
        var city: Dictionary = game.factions[1].capital
        city.buildings.append("City Walls")
        game.selected_army(2).tile = city.tile + Vector2i.RIGHT
        if visiting:
            game.selected_army(1).heroes[0].equipment.weapon = Game.Artifacts.SWORD
        else:
            game.selected_army(1).tile = Vector2i(8, 4)
            city.garrison.clear()
            city.garrison_origins.clear()
        game._update_scouting(2)
        var force := game._settlement_defense(city, game.defending_army_id(1, city.tile))
        var expected: int = Game.Battle.army_power(force.force).total
        var attack := game.attack_settlement(2, city.tile)
        check.call(not attack.is_empty() and (not attack.has("defender_power") if visiting else attack.get("defender_power") == 0),
            "a computer siege hides a visiting hero's power and distinguishes an empty gate, visitor=%s" % visiting)
        game.end_turn(2)
        var records := game.report_history(1, false)
        check.call(not records.is_empty() and records[0].payload.get("defender_power") == expected
            and not records[0].payload.has("attacker_power"),
            "the defending Journal includes garrison and visitor before walls, visitor=%s" % visiting)

static func _ledger(check: Callable) -> void:
    var game := Game.new(1, 711)
    game.end_turn(1)
    check.call(game.daily_report(2, false).income_rows.is_empty(), "no day one credits")
    var hero: Dictionary = game.factions[1].armies.values()[0].heroes[0]
    hero.equipment.ring = Game.Artifacts.RING
    var original: String = hero.name
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    game.end_turn(2)
    var receipt := game.daily_report(1, false)
    var total := 0
    var kinds := []
    for row: Dictionary in receipt.income_rows:
        total += row.amount
        kinds.append(row.kind)
    check.call(total == receipt.gold_received and total + receipt.previous_treasury == receipt.treasury
        and kinds == ["stipend", "settlement", "artifact", "adjustment"], "Hard day credit reconciles")
    hero.name = "Later"
    hero.equipment.clear()
    var restored := Game.new()
    check.call(restored.restore_snapshot(game.snapshot()) and restored.report_history(1, false).back().payload.income_rows[2].bearer == original,
        "Journal preserves paid artifact bearer")
    var siege := Game.new(2, 711)
    var city: Dictionary = siege.factions[1].capital
    siege.factions[1].armies.clear()
    siege._evaluate_victory()
    check.call(siege.eliminations(2, false).is_empty() and siege.kingdom_status(2, false)[0].cities == 1,
        "a city sustains a kingdom without heroes")
    city.garrison.clear()
    city.garrison_origins.clear()
    siege.selected_army(2).tile = city.tile + Vector2i.RIGHT
    siege._update_scouting(2)
    siege.attack_settlement(2, city.tile)
    siege._evaluate_victory()
    check.call(siege.eliminations(1, false) == [{"faction": 1, "day": 1, "victor": 2}]
        and siege.kingdom_status(2, false)[0].eliminated and siege.kingdom_status(2, true).is_empty(),
        "final siege yields one public fall")
    siege.acknowledge_elimination(1, 1)
    var saved := siege.snapshot()
    check.call(restored.restore_snapshot(saved) and restored.eliminations(1, false, true).is_empty()
        and restored.eliminations(2, false, true).size() == 1, "per-seat acknowledgment persists")
    saved.erase("falls")
    check.call(restored.restore_snapshot(saved) and restored.eliminations(2, false).is_empty()
        and restored.kingdom_status(2, false)[0].fallen_day == 0, "no retroactive proclamation")
    var draw := Game.new()
    for faction: Dictionary in draw.factions.values():
        faction.armies.clear()
        faction.capital.owner = 0
    draw._evaluate_victory(2)
    var falls := draw.eliminations(1, false)
    check.call(falls.size() == 2 and falls[0].victor == 0 and falls[1].victor == 0, "mutual loss has no victor")
