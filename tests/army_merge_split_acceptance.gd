extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Roster = preload("res://scripts/core/troop_roster.gd")
const Movement = preload("res://scripts/core/movement.gd")

static func run(check: Callable) -> void:
	var game := Game.new()
	var source_id: int = game.army_roster(1, 1).front()
	var source: Dictionary = game.factions[1].armies[source_id]
	var target_tile: Vector2i = source.tile + Vector2i(1, 0)
	var target := Game.Scenario.create_warlord_army(3, target_tile, {"spearmen": 2})
	check.call(game.add_scenario_army(1, target), "merge contract fixture adds adjacent army")
	var destination_id: int = game.army_id_at(1, target_tile)
	var before := game.snapshot()
	var merge_preview := game.preview_merge(1, source_id, destination_id)
	check.call(merge_preview.available and merge_preview.step_cost > 0 and game.snapshot() == before,
		"explicit merge preview is side-effect free and charges the normal final step")
	var merged := game.merge(1, source_id, destination_id, merge_preview)
	check.call(merged.success and not game.factions[1].armies.has(source_id)
		and game.factions[1].armies.has(destination_id)
		and game.factions[1].armies[destination_id].heroes.size() == 2
		and game._selected_armies[1] == destination_id,
		"merge preserves destination identity and selects it")
	check.call(game.factions[1].armies[destination_id].troops.spearmen == 10
		and game.factions[1].armies[destination_id].troop_origins.spearmen.Human == 8
		and game.factions[1].armies[destination_id].troop_origins.spearmen.Unknown == 2,
		"merge conserves troop counts and origin cohorts")

	game = Game.new()
	source_id = game.army_roster(1, 1).front()
	source = game.factions[1].armies[source_id]
	source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	source.heroes.append(Heroes.create(4, "Warlord", "Warlord 4"))
	game._next_hero_id = 5
	source.combined_number = 2
	source.troops = {"spearmen": 12}
	source.troop_origins = Roster.from_counts(source.troops, "Human")
	target_tile = source.tile + Vector2i(1, 0)
	var batches := {"spearmen": {"Human": 6}}
	source.movement_spent = Vector2i(1, 2)
	var suggested := game.suggest_split_distribution(1, source_id, [3, 4], target_tile)
	check.call(suggested.available and suggested.departing_troops.get("spearmen", 0) == 8,
		"auto-balance chooses the nearest capacity-proportional legal distribution")
	var filled_left := game.fill_split_side(1, source_id, [3, 4], batches, target_tile, false)
	check.call(filled_left.available and filled_left.departing_troops.is_empty()
		and filled_left.retained_troops.spearmen == 12,
		"Fill Left moves the maximum legal troop quantity while keeping both groups legal")
	var preview := game.preview_split(1, source_id, [3, 4], batches, target_tile)
	check.call(preview.available and preview.departing_hero_ids == [3, 4]
		and preview.retained_hero_ids == [1] and preview.departing_combined_number == 2
		and preview.retained_combined_number == 0,
		"two-hero split preview preserves the combined name on the departing pair")
	var expected_spent: Vector2i = Movement.spend(source,
		Movement.army_step_cost(game.terrain, source.tile, target_tile,
			{"tile": target_tile, "heroes": [source.heroes[1], source.heroes[2]], "troops": {"spearmen": 6}}, game._wall_access))
	check.call(preview.movement_spent == expected_spent,
		"split preview charges the ordinary step cost after inheriting movement fatigue")
	var stale := preview.duplicate(true)
	source.troops.spearmen = 11
	before = game.snapshot()
	var rejected := game.split(1, source_id, [3, 4], batches, target_tile, stale)
	check.call(not rejected.success and rejected.reason == "state_changed" and game.snapshot() == before,
		"split rejects a stale preview atomically")
	source.troops.spearmen = 12
	preview = game.preview_split(1, source_id, [3, 4], batches, target_tile)
	var result := game.split(1, source_id, [3, 4], batches, target_tile, preview)
	check.call(result.success and result.new_army_id > source_id
		and game.factions[1].armies[source_id].heroes.size() == 1
		and game.factions[1].armies[result.new_army_id].heroes.size() == 2
		and game.factions[1].armies[result.new_army_id].combined_number == 2,
		"two selected heroes depart together with their identity and combined number")
	check.call(game.factions[1].armies[source_id].troops.spearmen == 6
		and game.factions[1].armies[result.new_army_id].troops.spearmen == 6
		and game.factions[1].armies[source_id].troop_origins.spearmen.Human == 6
		and game.factions[1].armies[result.new_army_id].troop_origins.spearmen.Human == 6,
		"split conserves troop quantities and origin provenance")
	check.call(game.factions[1].armies[source_id].movement_spent == Vector2i(1, 2)
		and game.factions[1].armies[result.new_army_id].movement_spent == expected_spent
		and game._selected_armies[1] == source_id,
		"split preserves retained fatigue, charges the departing step, and retains source selection")
	var restored := Game.new()
	check.call(restored.restore_snapshot(game.snapshot())
		and restored.factions[1].armies[result.new_army_id].combined_number == 2
		and restored.factions[1].armies[result.new_army_id].troop_origins.spearmen.Human == 6,
		"split identity and origin cohorts survive save snapshot restoration")
