extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Roster = preload("res://scripts/core/troop_roster.gd")
const Movement = preload("res://scripts/core/movement.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func run(check: Callable) -> void:
	var game := Game.new()
	var source_id: int = game.army_roster(1, 1).front()
	var source: Dictionary = game.factions[1].armies[source_id]
	var target_tile: Vector2i = source.tile + Vector2i(1, 0)
	var target := Game.Scenario.create_warlord_army(3, target_tile, {"spearmen": 2})
	source.heroes[0].level = 6
	source.heroes[0].experience = 2100
	source.heroes[0].equipment = {"weapon": Artifacts.SWORD}
	source.heroes[0].backpack = [Artifacts.RING]
	var merged_hero_before: Dictionary = source.heroes[0].duplicate(true)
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
	check.call(game.factions[1].armies[destination_id].heroes.has(merged_hero_before),
		"merge preserves hero identity, progression, equipped artifacts and backpack contents")
	var blocked_merge := Game.new()
	var blocked_source: Dictionary = blocked_merge.selected_army(1)
	blocked_merge.locations[blocked_source.tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
	var blocked_target := Game.Scenario.create_warlord_army(3, blocked_source.tile + Vector2i(1, 0), {})
	blocked_merge.add_scenario_army(1, blocked_target)
	var blocked_target_id: int = blocked_merge.army_id_at(1, blocked_target.tile)
	var blocked_preview := blocked_merge.preview_merge(1, 1, blocked_target_id)
	var blocked_before := blocked_merge.snapshot()
	var blocked_result := blocked_merge.merge(1, 1, blocked_target_id, blocked_preview)
	check.call(not blocked_result.success and blocked_result.reason == "mandatory_decision"
		and blocked_merge.snapshot() == blocked_before,
		"merge rejects a pending mandatory decision atomically")
	var invalid_merge := Game.new()
	var invalid_source: Dictionary = invalid_merge.selected_army(1)
	invalid_source.troops = {"spearmen": -1}
	invalid_source.troop_origins = {}
	var invalid_target := Game.Scenario.create_warlord_army(3, invalid_source.tile + Vector2i(1, 0), {})
	invalid_merge.add_scenario_army(1, invalid_target)
	check.call(invalid_merge.preview_merge(1, 1, invalid_merge.army_id_at(1, invalid_target.tile)).reason
		== "invalid_quantity", "merge preview rejects the invalid leadership-use sentinel")
	invalid_source.troops = {"spearmen": 8}
	invalid_source.troop_origins = Roster.from_counts(invalid_source.troops, "Human")
	invalid_source.movement_spent = Vector2i(1, 1)
	check.call(invalid_merge.preview_merge(1, 1, invalid_merge.army_id_at(1, invalid_target.tile)).reason
		== "insufficient_movement", "merge preview rejects an unaffordable normal final step")
	var invalid_split := Game.new()
	var invalid_split_source: Dictionary = invalid_split.selected_army(1)
	invalid_split_source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	invalid_split_source.troops = {"spearmen": -1}
	invalid_split_source.troop_origins = {}
	invalid_split._next_hero_id = 4
	check.call(invalid_split.preview_split(1, 1, [3], {}, invalid_split_source.tile + Vector2i(1, 0)).reason
		== "invalid_quantity", "split preview rejects invalid leadership use in either resulting group")
	var over_limit := Game.new()
	var over_limit_source: Dictionary = over_limit.selected_army(1)
	over_limit_source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	var over_limit_target := Game.Scenario.create_warlord_army(4,
		over_limit_source.tile + Vector2i(1, 0), {})
	over_limit.add_scenario_army(1, over_limit_target)
	var over_limit_id: int = over_limit.army_id_at(1, over_limit_target.tile)
	over_limit.factions[1].armies[over_limit_id].heroes.append(Heroes.create(5, "Warlord", "Warlord 5"))
	over_limit._next_hero_id = 6
	check.call(over_limit.preview_merge(1, 1, over_limit_id).reason == "hero_limit",
		"merge preview enforces the three-hero combined-army limit")
	var over_capacity := Game.new()
	var capacity_source: Dictionary = over_capacity.selected_army(1)
	capacity_source.troops = {"spearmen": 100}
	capacity_source.troop_origins = Roster.from_counts(capacity_source.troops, "Human")
	var capacity_target := Game.Scenario.create_warlord_army(3, capacity_source.tile + Vector2i(1, 0), {})
	over_capacity.add_scenario_army(1, capacity_target)
	capacity_target = over_capacity.factions[1].armies[3]
	capacity_target.troops = {"spearmen": 100}
	capacity_target.troop_origins = Roster.from_counts(capacity_target.troops, "Human")
	check.call(over_capacity.preview_merge(1, 1, 3).reason == "capacity",
		"merge preview rejects combined troops beyond all participating heroes' leadership")
	var relay := Game.new()
	var relay_source: Dictionary = relay.selected_army(1)
	relay_source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	relay._next_hero_id = 4
	var relay_destination: Vector2i = relay_source.tile + Vector2i(1, 0)
	var relay_budget: int = Movement.army_allowance(relay_source)
	relay_source.movement_spent = Vector2i(relay_budget - 1, relay_budget)
	check.call(relay.preview_split(1, 1, [3], {}, relay_destination).reason == "insufficient_movement",
		"an adjacent split cannot relay a group with less than one normal step remaining")
	var split_capacity := Game.new()
	var split_capacity_source: Dictionary = split_capacity.selected_army(1)
	split_capacity_source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	split_capacity._next_hero_id = 4
	split_capacity_source.troops = {"spearmen": 100}
	split_capacity_source.troop_origins = Roster.from_counts(split_capacity_source.troops, "Human")
	check.call(split_capacity.preview_split(1, 1, [3], {"spearmen": {"Human": 70}},
			split_capacity_source.tile + Vector2i(1, 0)).reason == "capacity",
		"split preview rejects a troop allocation beyond either resulting hero's leadership")
	var gate_split := Game.new()
	var gate_source: Dictionary = gate_split.selected_army(1)
	gate_source.tile = gate_split.factions[1].capital.tile
	gate_source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	gate_split._next_hero_id = 4
	var gate_destination := Vector2i.ZERO
	for direction: Vector2i in Movement.DIRECTIONS:
		var candidate: Vector2i = gate_source.tile + direction
		if gate_split._is_free_army_tile(1, candidate, gate_source.troops) \
				and Movement.army_step_cost(gate_split.terrain, gate_source.tile, candidate, gate_source,
					gate_split._wall_access) > 0:
			gate_destination = candidate
			break
	var gate_preview := gate_split.preview_split(1, 1, [3], {}, gate_destination)
	check.call(gate_destination != Vector2i.ZERO and gate_preview.available,
		"a legal split can depart through the owned settlement gate")

	game = Game.new()
	source_id = game.army_roster(1, 1).front()
	source = game.factions[1].armies[source_id]
	source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	source.heroes.append(Heroes.create(4, "Warlord", "Warlord 4"))
	game._next_hero_id = 5
	source.combined_number = 2
	source.troops = {"spearmen": 12}
	source.troop_origins = Roster.from_counts(source.troops, "Human")
	source.heroes[1].level = 4
	source.heroes[1].experience = 1200
	source.heroes[1].equipment = {"weapon": Artifacts.SWORD}
	source.heroes[1].backpack = [Artifacts.RING]
	var departing_hero_before: Dictionary = source.heroes[1].duplicate(true)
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
	var filled_right := game.fill_split_side(1, source_id, [3, 4], batches, target_tile, true)
	check.call(filled_right.available and filled_right.departing_troops.spearmen == 12
		and filled_right.retained_troops.is_empty(),
		"Fill Right moves the maximum legal troop quantity while keeping both groups legal")
	var preview := game.preview_split(1, source_id, [3, 4], batches, target_tile)
	check.call(game.preview_split(1, source_id, [3, 3], batches, target_tile).reason == "hero_selection"
		and game.preview_split(1, source_id, [99], batches, target_tile).reason == "hero_selection"
		and game.preview_split(1, source_id, [1, 3, 4], batches, target_tile).reason == "hero_selection",
		"split rejects duplicate, unknown and all-departing hero selections")
	check.call(game.preview_split(1, source_id, [3], {}, source.tile + Vector2i(2, 0)).reason == "terrain",
		"split rejects a destination that is neither its own square nor beside it")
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
	game._targeted_attacks[1] = {"target": {"kind": "field", "faction": 1, "army": source_id}}
	var result := game.split(1, source_id, [3, 4], batches, target_tile, preview)
	check.call(result.success and result.new_army_id > source_id
		and game.factions[1].armies[source_id].heroes.size() == 1
		and game.factions[1].armies[result.new_army_id].heroes.size() == 2
		and game.factions[1].armies[result.new_army_id].combined_number == 2
		and game.factions[1].armies[result.new_army_id].heroes.has(departing_hero_before),
		"two selected heroes depart with identity, progression, artifacts and combined number")
	check.call(not game._targeted_attacks.has(1), "split invalidates a pending order that targets the changed army")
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
	var save_path := "user://agent1-1-split-roundtrip.save"
	check.call(CampaignSave.write(game, false, save_path) == OK,
		"split campaign writes through the versioned save format")
	var disk_save: Dictionary = CampaignSave.read(save_path)
	check.call(disk_save.error == OK
		and disk_save.state.factions[1].armies[result.new_army_id].combined_number == 2
		and disk_save.state.factions[1].armies[result.new_army_id].troop_origins.spearmen.Human == 6
		and disk_save.state.factions[1].armies[result.new_army_id].heroes.has(departing_hero_before),
		"split identity, progression, artifacts and origins survive binary save and reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var flight_game := Game.new()
	var flight_id: int = flight_game.army_roster(1, 1).front()
	var flight_source: Dictionary = flight_game.factions[1].armies[flight_id]
	flight_source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	flight_game._next_hero_id = 4
	flight_source.troops = {"spearmen": 12, "giant_eagles": 2}
	flight_source.troop_origins = Roster.from_counts(flight_source.troops, "Human")
	var water_tile: Vector2i = flight_source.tile + Vector2i(1, 0)
	flight_game.terrain[water_tile] = Movement.Terrain.WATER
	var flight_suggestion := flight_game.suggest_split_distribution(1, flight_id, [3], water_tile)
	check.call(flight_suggestion.available and flight_suggestion.departing_troops == {"giant_eagles": 2}
		and flight_suggestion.retained_troops == {"spearmen": 12},
		"auto-balance retains a flight-legal composition when an equal-capacity ground allocation is illegal")
	check.call(flight_game.preview_split(1, flight_id, [3], {"spearmen": {"Human": 12}}, water_tile).reason
		== "terrain", "split rejects a ground-only departing group on water")

	var successive := Game.new()
	var successive_id: int = successive.army_roster(1, 1).front()
	var successive_source: Dictionary = successive.factions[1].armies[successive_id]
	successive_source.heroes.append(Heroes.create(3, "Warlord", "Warlord 3"))
	successive_source.heroes.append(Heroes.create(4, "Warlord", "Warlord 4"))
	successive_source.combined_number = 2
	successive._next_hero_id = 5
	var split_tiles: Array[Vector2i] = []
	for direction: Vector2i in Movement.DIRECTIONS:
		var candidate: Vector2i = successive_source.tile + direction
		if successive._is_free_army_tile(1, candidate, {}) and Movement.army_step_cost(successive.terrain,
			successive_source.tile, candidate, {"heroes": [successive_source.heroes[1]], "troops": {}},
			successive._wall_access) > 0:
			split_tiles.append(candidate)
			if split_tiles.size() == 2:
				break
	var first_preview := successive.preview_split(1, successive_id, [3], {}, split_tiles[0])
	var first_split := successive.split(1, successive_id, [3], {}, split_tiles[0], first_preview)
	var second_preview := successive.preview_split(1, successive_id, [4], {}, split_tiles[1])
	var second_split := successive.split(1, successive_id, [4], {}, split_tiles[1], second_preview)
	check.call(first_split.success and second_split.success
		and successive.factions[1].armies[successive_id].heroes.size() == 1
		and successive.factions[1].armies[first_split.new_army_id].heroes.size() == 1
		and successive.factions[1].armies[second_split.new_army_id].heroes.size() == 1,
		"two successive explicit-ID splits can separate a combined army into three legal groups")
	check.call(not successive.factions[1].armies[successive_id].has("combined_number"),
		"the final split releases the combined-army number when only one hero remains")
