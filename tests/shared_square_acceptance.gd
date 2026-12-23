extends RefCounted
## #599: one faction's armies may stand on one square. Merge and Split happen there; an attacker beats them one at a time.

const Game = preload("res://scripts/core/game_state.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Roster = preload("res://scripts/core/troop_roster.gd")

const FIELD := Vector2i(12, 9)

static func run(check: Callable) -> void:
	_walking(check)
	_merging(check)
	_splitting(check)
	_digging(check)
	_meeting(check)
	_saving(check)
	_field_battle(check)
	_fallen_artifacts(check)
	_held_loot(check)
	_siege(check)
	_gate(check)
	_computer(check)

## Blue's Warlord on FIELD and a Ranger two squares to the right, on open explored ground without sites.
static func _open_field(friend_tile := FIELD + Vector2i(2, 0)) -> Game:
	var game := Game.new()
	game.locations.clear()
	game.artifact_bags.clear()
	for x in range(-4, 6):
		for y in range(-3, 4):
			game.terrain[FIELD + Vector2i(x, y)] = Movement.Terrain.GRASSLAND
	game.selected_army(1).tile = FIELD
	game.selected_army(1).troops = {"spearmen": 8}
	game.selected_army(1).troop_origins = Roster.from_counts({"spearmen": 8}, "Human")
	game.factions[1].armies[_add(game, 1, 3, friend_tile, {"spearmen": 2})].heroes[0].name = "Ranger"
	for tile: Vector2i in game.terrain:
		game._explored[1][tile] = true
	game._update_scouting(1)
	return game

## Places an army directly, because the fixture command keeps to one army per square.
static func _add(game: Game, faction: int, hero: int, tile: Vector2i, troops: Dictionary) -> int:
	var id: int = game._next_army_id
	game._store_army(faction, Game.Scenario.create_warlord_army(hero, tile, troops))
	game._next_hero_id = maxi(game._next_hero_id, hero + 1)
	return id

static func _friend(game: Game) -> int:
	return game.factions[1].armies.keys().filter(func(id: int) -> bool: return id != 1).front()

static func _walking(check: Callable) -> void:
	var game := _open_field()
	var friend := _friend(game)
	var square := FIELD + Vector2i(2, 0)
	check.call(game.reachable_tiles(1).has(square) and game.move_hero(1, square)
		and game.selected_army(1).tile == square and game.army_ids_at(1, square) == ([1, friend] as Array[int]),
		"an army can walk onto a friend's square")
	check.call(game.army_id_at(1, square) == 1 and game.companion_army_ids(1) == ([friend] as Array[int]),
		"the selected army speaks for a shared square")
	game.select_army(1, friend)
	check.call(game.army_id_at(1, square) == friend and game.move_direction(1, Vector2i.RIGHT)
		and game.army_ids_at(1, square) == ([1] as Array[int]), "either army can walk away again")
	var corridor := _open_field(FIELD + Vector2i(1, 0))
	for x in range(-4, 6):
		for y in range(-3, 4):
			if y != 0 or x == -1:
				corridor.terrain[FIELD + Vector2i(x, y)] = Movement.Terrain.MOUNTAINS
	check.call(corridor.preview_route(1, FIELD + Vector2i(1, 0)).get("today", 0) == 1
		and corridor.preview_route(1, FIELD + Vector2i(2, 0)).is_empty(), "a move ends on a friend's square, never passes through it")
	check.call(corridor.move_direction(1, Vector2i.RIGHT), "the movement pad can step onto a friend")
	var hostile := _open_field()
	hostile.selected_army(2).tile = FIELD + Vector2i(1, 0)
	hostile._update_scouting(1)
	check.call(hostile.direction_cost(1, Vector2i.RIGHT) == 0 and not hostile.move_direction(1, Vector2i.RIGHT),
		"enemies never share a square")

static func _merging(check: Callable) -> void:
	var game := _open_field(FIELD)
	var friend := _friend(game)
	game.selected_army(1).movement_spent = Vector2i(3, 4)
	var preview := game.preview_merge(1, 1, friend)
	check.call(preview.available and preview.step_cost == 0 and preview.movement_spent == Vector2i(3, 4),
		"merging on one square costs nothing and keeps the more tired army's movement")
	check.call(game.merge(1, 1, friend, preview).success and game.factions[1].armies.keys() == [friend]
		and game.selected_army(1).heroes.size() == 2 and game.selected_army(1).troops == {"spearmen": 10}
		and game.selected_army(1).tile == FIELD, "two armies on one square merge into one")
	check.call(game.army_power(1, 1).is_empty() and game.army_power(1, friend).heroes.size() == 2,
		"only the combined army has power after merging")
	var tired := _open_field(FIELD)
	tired.selected_army(1).movement_spent = Vector2i(1, 1)
	check.call(tired.preview_merge(1, 1, _friend(tired)).available, "an army without movement can still merge where it stands")
	var full := _open_field(FIELD)
	for hero in [4, 5]:
		full.selected_army(1).heroes.append(Heroes.create(hero, "Warlord", "Second %d" % hero))
	check.call(full.preview_merge(1, 1, _friend(full)).reason == "hero_limit", "three heroes stay the limit on a shared square")

static func _splitting(check: Callable) -> void:
	var game := _open_field(FIELD)
	var friend := _friend(game)
	game.merge(1, 1, friend, game.preview_merge(1, 1, friend))
	game.selected_army(1).movement_spent = Vector2i(1, 1)
	var batches := Roster.select_counts(game.army_origins(game.selected_army(1)), {"spearmen": 4})
	var preview := game.preview_split(1, friend, [1], batches, FIELD)
	check.call(preview.available and preview.movement_spent == Vector2i(1, 1), "a tired army can split where it stands")
	var result := game.split(1, friend, [1], batches, FIELD, preview)
	check.call(result.success and game.army_ids_at(1, FIELD) == ([friend, result.new_army_id] as Array[int])
		and game.factions[1].armies[result.new_army_id].heroes[0].id == 1
		and game.factions[1].armies[result.new_army_id].troops == {"spearmen": 4}
		and game.factions[1].armies[result.new_army_id].movement_spent == Vector2i(1, 1)
		and game.selected_army(1).troops == {"spearmen": 6},
		"the departing hero and troops form a second army on the same square, equally tired")
	check.call(game.army_power(1, friend).by_troop.spearmen.count == 6
		and game.army_power(1, result.new_army_id).by_troop.spearmen.count == 4, "split scores use separate rosters")
	check.call(game.preview_split(1, friend, [3], {}, FIELD).reason == "hero_selection", "a lone hero cannot split")
	var mixed := _open_field(FIELD)
	mixed.merge(1, 1, _friend(mixed), mixed.preview_merge(1, 1, _friend(mixed)))
	var army := mixed.selected_army(1)
	army.troops = {"spearmen": 10, "archers": 4, "dragons": 2}
	army.troop_origins = {}
	for hero in army.heroes:
		hero.leadership = 60
	var share := mixed.proportional_split(1, mixed.army_id_at(1, FIELD), [1], FIELD)
	check.call(share.available and share.departing_troops == {"spearmen": 5, "archers": 2, "dragons": 1},
		"the suggested split shares every kind of troop")
	var room := mixed.leadership(army)
	army.troops = {"spearmen": room / Movement.TROOPS.spearmen.leadership}
	check.call(mixed.proportional_split(1, mixed.army_id_at(1, FIELD), [1], FIELD).available, "a full army gets a legal suggestion")

static func _digging(check: Callable) -> void:
	var game := _open_field(FIELD)
	var friend := _friend(game)
	check.call(game.start_excavation(1, 1), "the Warlord starts to dig")
	game.merge(1, 1, friend, game.preview_merge(1, 1, friend))
	check.call(game.factions[1].excavations.keys() == [friend], "a dig follows its hero through a merge on the square")
	var result := game.split(1, friend, [1], {}, FIELD, game.preview_split(1, friend, [1], {}, FIELD))
	check.call(result.success and game.factions[1].excavations.keys() == [result.new_army_id],
		"and through a split")
	game._resolve_excavations()
	check.call(game.excavation_result != Game.ExcavationResult.INTERRUPTED, "so the dig is not interrupted")

static func _meeting(check: Callable) -> void:
	var game := _open_field(FIELD)
	var friend := _friend(game)
	var meet := game.preview_meet(1, 1, friend)
	check.call(meet.available and meet.approaches.size() == 1 and meet.approaches[0].cost == 0 and meet.merge_reason == "",
		"armies on one square already meet")
	check.call(game.adjacent_transfer_armies(1) == ([friend] as Array[int]) and game.transfer_to_army(1, friend, "spearmen", 3)
		and game.factions[1].armies[friend].troops == {"spearmen": 5}, "armies on one square can exchange troops")

static func _saving(check: Callable) -> void:
	var game := _open_field(FIELD)
	var restored := Game.new()
	check.call(restored.restore_snapshot(game.snapshot()) and restored.army_ids_at(1, FIELD).size() == 2,
		"a campaign with a shared square loads again")
	var clash := game.snapshot().duplicate(true)
	clash.factions[2].armies.values().front().tile = FIELD
	check.call(not Game.new().restore_snapshot(clash), "a save with enemies on one square is still refused")

static func _field_battle(check: Callable) -> void:
	var game := _open_field(FIELD + Vector2i(-3, 0))
	var target := FIELD + Vector2i.RIGHT
	var weak: int = game._selected_armies[2]
	game.selected_army(2).tile = target
	game.selected_army(2).troops = {"spearmen": 1}
	var strong := _add(game, 2, 4, target, {"spearmen": 6})
	game.selected_army(1).troops = {"dragons": 6}
	game.selected_army(1).troop_origins = {}
	game._update_scouting(1)
	check.call(game.defending_army_id(2, target) == strong and game.army_id_at(2, target) == weak,
		"the strongest army on a shared square defends it")
	var left := game.movement_left(1)
	var first := game.attack_army(1, target)
	check.call(first.get("held", false) and not game.factions[2].armies.has(strong) and game.factions[2].armies.has(weak)
		and game.selected_army(1).tile == FIELD and game.movement_left(1) < left,
		"beating one of two armies spends the step and leaves the attacker outside")
	var second := game.attack_army(1, target)
	check.call(not second.is_empty() and not second.get("held", true) and game.army_id_at(2, target) == 0
		and game.selected_army(1).tile == target, "beating the last army takes the square")

static func _fallen_artifacts(check: Callable) -> void:
	var game := _open_field(FIELD + Vector2i(-3, 0))
	var target := FIELD + Vector2i.RIGHT
	var friend: int = game._selected_armies[2]
	game.selected_army(2).tile = target
	var fallen := {"tile": target, "items": [Game.Artifacts.HELM]}
	game.artifact_bags[target] = fallen.items.duplicate()
	game._after_combat(target, {"artifact_drop": fallen, "attacker": {"heroes": []}, "defender": {"heroes": []}})
	check.call(not game.artifact_bags.has(target)
		and game.factions[2].armies[friend].heroes[0].backpack.has(Game.Artifacts.HELM),
		"an army still on the square picks up what the fallen leave")
	game.artifact_bags[FIELD + Vector2i.DOWN] = [Game.Artifacts.IRON_HELM]
	game._after_combat(FIELD + Vector2i.DOWN, {"artifact_drop": {"tile": FIELD + Vector2i.DOWN, "items": [Game.Artifacts.IRON_HELM]},
		"attacker": {"heroes": []}, "defender": {"heroes": []}})
	check.call(game.artifact_bags.has(FIELD + Vector2i.DOWN), "artifacts stay on an empty square")

static func _siege(check: Callable) -> void:
	var game := Game.new(1, 42, Game.SMALL)
	game.locations.clear()
	var gate: Vector2i = game.hamlets.keys().front()
	var from := gate + Vector2i.LEFT
	for tile: Vector2i in [from, gate]:
		game.terrain[tile] = Movement.Terrain.GRASSLAND
	game.selected_army(1).tile = from
	game.selected_army(1).troops = {"dragons": 8}
	game.selected_army(1).troop_origins = {}
	game.hamlets[gate].owner = 2
	game.hamlets[gate].garrison = {"spearmen": 1}
	game.hamlets[gate].garrison_origins = {}
	game.selected_army(2).tile = gate
	game.selected_army(2).troops = {"spearmen": 2}
	game.selected_army(2).troop_origins = {}
	_add(game, 2, 4, gate, {"spearmen": 1})
	game._update_scouting(1)
	var first := game.attack_settlement(1, gate)
	check.call(not first.is_empty() and not first.captured and game.hamlets[gate].owner == 2
		and game.hamlets[gate].garrison.is_empty() and game.army_ids_at(2, gate).size() == 1 and game.selected_army(1).tile == from,
		"a settlement stands while a second army is at its gate")
	var second := game.attack_settlement(1, gate)
	check.call(second.get("captured", false) and game.hamlets[gate].owner == 1 and game.selected_army(1).tile == gate,
		"it falls when the last army at the gate is beaten")

static func _gate(check: Callable) -> void:
	var game := Game.new()
	var home: Vector2i = game.factions[1].capital.tile
	game.selected_army(1).tile = home
	var second := _add(game, 1, 3, home, {"spearmen": 2})
	check.call(game.preview_garrison_transfer(1, second, home, false, Roster.select_counts(
		game.army_origins(game.factions[1].armies[second]), {"spearmen": 1})).available,
		"every army at the gate can exchange troops with the garrison")
	check.call(game.preview_recruit_all(1, home, second).reason != "invalid_destination", "every army at the gate can recruit")
	for hero in [4, 5]:
		game.selected_army(1).heroes.append(Heroes.create(hero, "Warlord", "Second %d" % hero))
	check.call(game._can_host_recruit(home) and game._place_recruited_hero(Heroes.create(6, "Ranger", "Recruit"), home).heroes.size() == 2
		and game.factions[1].armies[second].heroes.size() == 2, "a new hero joins the army at the gate that has room")
	var events := Game.new()
	home = events.factions[1].capital.tile
	events.selected_army(1).tile = home
	second = _add(events, 1, 3, home, {})
	var city: Dictionary = events.settlement_at(home)
	events.actions.dismiss_city(events, 1, city)
	var reopened := func() -> bool:
		return not events.actions.city_opportunities(events, 1, city).is_empty()
	events.select_army(1, second)
	events.actions.observe_cities(events, 1)
	check.call(not reopened.call(), "selecting the other army at a gate does not bring back a dismissed city")
	_add(events, 1, 4, home, {})
	events.actions.observe_cities(events, 1)
	check.call(reopened.call(), "an army that arrives there does")
	check.call(preload("res://scripts/ui/city_alert.gd").describe(events, 1, city, []).visitors == 3,
		"the city card counts the heroes of every army at its gate")

static func _computer(check: Callable) -> void:
	var game := _open_field(FIELD + Vector2i.RIGHT)
	game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
	check.call(not game.reachable_tiles(1).has(FIELD + Vector2i.RIGHT) and game.direction_cost(1, Vector2i.RIGHT) == 0
		and not game.move_direction(1, Vector2i.RIGHT), "the computer opponent never walks onto its own army")
	check.call(game.preview_merge(1, 1, _friend(game)).available, "it still merges with an army beside it")

static func _held_loot(check: Callable) -> void:
	for scenario: String in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
		var game := Game.new(1, 42, scenario)
		game.locations.clear()
		var start := Vector2i(1, 1)
		var target := start + Vector2i.RIGHT
		var beyond := target + Vector2i.RIGHT
		for tile in [start, target, beyond]:
			game.terrain[tile] = Movement.Terrain.GRASSLAND
		game.selected_army(1).tile = start
		game.burial_tile = target
		for index in game.fragment_total():
			game.factions[1].fragments[Vector2i(index, 0)] = true
		game._update_scouting(1)
		var route := game.preview_route(1, beyond)
		check.call(route.get("path", []).has(beyond) and game._walk_route(route) == target
			and game._paused_at_dig(route, target), "%s pauses on the revealed dig site" % scenario)
		game.selected_army(1).tile = start
		_overflow(check, game, start, target)

static func _overflow(check: Callable, game: Game, start: Vector2i, target: Vector2i) -> void:
	game.selected_army(2).tile = target
	game.selected_army(2).troops = {"spearmen": 1}
	var strong := _add(game, 2, game._next_hero_id, target, {"spearmen": 6})
	var holder: Dictionary = game.factions[2].armies[strong].heroes[0]
	game.buried_relic_recovered = true
	holder.backpack.append(Game.Artifacts.HELM)
	var victor := game.selected_army(1)
	victor.troops = {"dragons": 6}
	victor.troop_origins = {}
	for i in Game.AUTO_LOOT_LIMIT:
		victor.heroes[0].backpack.append(Game.Artifacts.IRON_HELM)
	game._update_scouting(1)
	var result := game.attack_army(1, target)
	check.call(result.get("held", false) and game.victory_progress(2).relics == 0
		and result.get("artifact_drop", {}).get("tile") == start
		and game.artifact_bags.get(start) == [Game.Artifacts.HELM],
		"the second defender cannot reclaim the victorious army's overflow")
	check.call(game.collect_loot(1) and game.victory_progress(1).relics == 1
		and not game.collect_loot(1), "the winning army can collect once without attacking again")
