extends RefCounted
## An army of another kingdom fights whoever steps beside it, like a hostile neutral group (#832).

const Fixture = preload("res://tests/guardian_acceptance.gd")
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const STEP := Fixture.STEP
const Outcome = Game.Battle.Outcome

static func run(check: Callable) -> void:
	_every_side(check)
	_defender_wins(check)
	_out_of_sight(check)
	_several(check)
	_routes(check)
	_targeted(check)
	_settlements(check)
	_flight(check)
	_leaving(check)
	_computer(check)
	_only_steps(check)
	_errands(check)
	_forge_search(check)

static func _field(rival: Vector2i, troops := {"spearmen": 1}) -> Game:
	var game := Fixture._field()
	game.selected_army(1).troops = {"spearmen": 40}
	game.selected_army(1).erase("troop_origins")
	_place(game, rival, troops)
	return game

static func _place(game: Game, tile: Vector2i, troops: Dictionary) -> void:
	var army := game.selected_army(2)
	army.tile = tile
	army.troops = troops
	army.erase("troop_origins")
	game._update_scouting(1)
	game._update_scouting(2)

static func _every_side(check: Callable) -> void:
	for offset: Vector2i in Game.Movement.DIRECTIONS:
		var rival := STEP + offset
		var game := _field(rival)
		game.selected_army(1).tile = STEP - offset
		game._update_scouting(1)
		var budget := game.movement_left(1)
		var cost := game.direction_cost(1, offset)
		var hero: Dictionary = game.selected_army(2).heroes.front()
		var gold: int = game.factions[1].gold
		var before: int = game.selected_army(1).heroes.front().experience
		var known := game.known_interceptors(1, STEP) == [rival]
		check.call(known and game.move_direction(1, offset) and game.last_interceptions.size() == 1
			and game.battle_count == 1 and game.selected_army(1).tile == STEP and game.movement_left(1) == budget - cost,
			"a step beside a rival army from %s starts one battle for one step" % str(-offset))
		var report: Dictionary = game.last_interceptions[0]
		var experience := 10 * int(Game.Movement.TROOPS.spearmen.leadership) + 100 + 25 * int(hero.get("level", 1))
		check.call(report.outcome == Outcome.ATTACKER_WINS and report.defender_faction == 2 and game.fallen_heroes.has(hero.id)
			and report.rewards.experience == experience and game.factions[1].gold == gold + report.rewards.gold
			and game.selected_army(1).heroes.front().experience == before + experience,
			"the victor is paid once for the troops and the hero")
		var own := game.report_history(1, false).filter(func(entry: Dictionary) -> bool: return entry.kind == "battle")
		var theirs: Array = game._report_history[2].filter(func(entry: Dictionary) -> bool: return entry.kind == "battle")
		check.call(own.size() == 1 and theirs.size() == 1 and not theirs[0].payload.has("rewards")
			and Game.ReportProjection.valid_battle(theirs[0].payload, 2) and Game.ReportProjection.valid_battle(own[0].payload, 1),
			"both kingdoms keep one valid report")
		var copy := Game.new()
		check.call(copy.restore_snapshot(game.snapshot()) and copy.snapshot() == game.snapshot(), "the result survives a save")

static func _defender_wins(check: Callable) -> void:
	var game := _field(STEP + Vector2i.RIGHT, {"spearmen": 60})
	game.selected_army(1).troops = {"spearmen": 2}
	var fallen: Dictionary = game.selected_army(1).heroes.front()
	var gold: int = game.factions[2].gold
	var before: int = game.selected_army(2).heroes.front().experience
	check.call(game.move_direction(1, Vector2i.RIGHT) and game.last_interceptions[0].outcome == Outcome.DEFENDER_WINS
		and game.fallen_heroes.has(fallen.id) and game.factions[2].gold > gold
		and game.selected_army(2).heroes.front().experience > before and game.selected_army(2).tile == STEP + Vector2i.RIGHT,
		"a passer-by who loses pays the army that stood there")

static func _out_of_sight(check: Callable) -> void:
	var rival := STEP + Vector2i.RIGHT
	var game := _field(rival)
	game._visible[1].erase(rival)
	var route := game.preview_route(1, STEP)
	check.call(game.known_interceptors(1, STEP).is_empty() and route.encounters.is_empty()
		and game.battle_forecasts(1, STEP).is_empty(), "a rival out of sight is given away by no preview")
	check.call(game.move_direction(1, Vector2i.RIGHT) and game.battle_count == 1, "and still starts the battle")

static func _several(check: Callable) -> void:
	var rival := STEP + Vector2i.DOWN
	var band := STEP + Vector2i.UP
	var game := _field(rival)
	game.locations[band] = Fixture._guard()
	game._update_scouting(1)
	var copy := Game.new()
	check.call(game.known_interceptors(1, STEP) == [band, rival] and copy.restore_snapshot(game.snapshot()),
		"a rival and a neutral group are both known beside one square")
	check.call(game.move_direction(1, Vector2i.RIGHT) and copy.move_direction(1, Vector2i.RIGHT)
		and game.last_interceptions.size() == 2 and game.last_interceptions[0].guardian_tile == band
		and game.last_interceptions[1].guardian_tile == rival and game.last_interceptions == copy.last_interceptions
		and game.last_interceptions[0].rewards.experience < game.last_interceptions[1].rewards.experience,
		"they fight in a fixed order, each paid separately")
	var open := _field(rival)
	open.locations[rival + Vector2i.DOWN] = Fixture._guard()
	open.selected_army(1).tile = rival + Vector2i(1, 2)
	open._update_scouting(1)
	check.call(open.can_attack_neutral(1, rival + Vector2i.DOWN), "a rival beside a neutral group does not shield it from attack")

static func _routes(check: Callable) -> void:
	var rival := STEP + Vector2i.UP
	var game := _field(rival)
	game.selected_army(1).tile = STEP + Vector2i.LEFT * 2
	game._update_scouting(1)
	var goal := STEP + Vector2i.RIGHT * 2
	var route := game.preview_route(1, goal)
	check.call(route.encounters.is_empty() and route.path.back() == goal and route.path.all(
		func(tile: Vector2i) -> bool: return maxi(absi(tile.x - rival.x), absi(tile.y - rival.y)) > 1),
		"a route goes around a rival in sight")
	var inside := game.preview_route(1, STEP)
	check.call(inside.encounters == [rival] and game.commit_route(1, STEP).status == "encounter" and game.battle_count == 0,
		"a square beside a rival needs consent first")
	check.call(game.commit_route(1, STEP, inside).status == "intercepted" and game.battle_count == 1, "consent starts the battle")

static func _targeted(check: Callable) -> void:
	var rival := STEP + Vector2i.RIGHT
	var game := _field(rival)
	game.selected_army(1).tile = STEP + Vector2i.LEFT * 2
	game._update_scouting(1)
	var order := game.preview_targeted_attack(1, rival)
	check.call(order.status == "ready" and order.enters_zone, "a distant rival can still be named as the target")
	var result := game.commit_targeted_attack(1, rival, order)
	check.call(result.status == "attacked" and result.battle.guardian_tile == rival and game.battle_count == 1
		and game.selected_army(2).is_empty(), "the ordered attack is one battle beside the rival")

static func _settlements(check: Callable) -> void:
	var game := _field(STEP)
	var gate: Vector2i = game.factions[2].capital.tile
	_place(game, gate, {"spearmen": 1})
	var step := gate + game.settlement_gate_facing(gate)
	game.selected_army(1).tile = step + game.settlement_gate_facing(gate)
	game._update_scouting(1)
	check.call(not game.known_interceptors(1, step).has(gate) and game.move_hero(1, step) and game.battle_count == 0
		and game.can_attack_settlement(1, gate), "a rival inside a settlement waits for an assault on the settlement")

static func _flight(check: Callable) -> void:
	for flying: bool in [false, true]:
		var rival := STEP + Vector2i.RIGHT
		var game := _field(rival, {"dragons": 1} if flying else {"spearmen": 1})
		game.selected_army(1).troops = {"dragons": 1}
		game.terrain[STEP] = Game.Movement.Terrain.WATER
		game._update_scouting(1)
		check.call(game.known_interceptors(1, STEP) == ([rival] if flying else [])
			and game.move_direction(1, Vector2i.RIGHT) and game.battle_count == int(flying),
			"over water %s rival %s a flying army" % ["a flying" if flying else "a ground", "stops" if flying else "cannot stop"])

static func _leaving(check: Callable) -> void:
	var game := _field(STEP + Vector2i.LEFT + Vector2i.UP)
	check.call(game.move_direction(1, Vector2i.DOWN) and game.battle_count == 0, "stepping out of the zone is free")
	var beside := _field(STEP + Vector2i.LEFT + Vector2i.UP)
	check.call(beside.move_direction(1, Vector2i.RIGHT) and beside.battle_count == 1, "moving on inside the zone is not")

static func _computer(check: Callable) -> void:
	for strong: bool in [false, true]:
		var rival := STEP + Vector2i.RIGHT * 2
		var game := _field(rival, {"spearmen": 1 if strong else 60})
		game.selected_army(1).troops = {"spearmen": 30 if strong else 3}
		game.ai_difficulties[1] = Game.AiDifficulty.HARD
		game._update_scouting(1)
		check.call(AI._declines(game, rival) != strong, "a computer hero %s battle beside a rival" % ("accepts a winning" if strong else "declines a losing"))
		var plan := game._movement_plan(1)
		var order := AI._approach(game, plan, rival, false, {})
		check.call(order.is_empty() != strong and (not strong or (AI._walk(game, order.move) != NO_TILE and game.battle_count == 1)),
			"and %s" % ("hunts it down" if strong else "does not walk up to it"))

## Advancing, merging, splitting and recruiting leave a rival beside the square alone.
static func _only_steps(check: Callable) -> void:
	var strong := {"spearmen": 60}
	var game := _field(STEP)
	var beside := STEP + Vector2i.RIGHT
	game.add_scenario_army(2, Game.Scenario.create_warlord_army(92, beside, {}))
	var reserve: Dictionary = game.factions[2].armies[game.army_id_at(2, beside)]
	reserve.troops = strong
	reserve.erase("troop_origins")
	game._update_scouting(1)
	check.call(game.attack_army(1, STEP).outcome == Outcome.ATTACKER_WINS and game.battle_count == 1
		and game.selected_army(1).tile == STEP, "a winner who advances beside another rival does not fight again")
	var recruit := _field(beside, strong)
	recruit.locations[STEP] = {"name": "Volunteers", "guarded": true, "guardians": {"spearmen": 1}, "neutral_encounter": true,
		"join_offer": "free"}
	recruit._update_scouting(1)
	var offer := recruit.neutral_offer(1, STEP)
	check.call(not offer.is_empty() and recruit.accept_neutral_offer(1, STEP) and recruit.battle_count == 0
		and recruit.selected_army(1).tile == STEP, "recruiting beside a rival starts no battle (%s)" % [offer])
	var split := _field(beside, strong)
	split.selected_army(1).heroes.append(Game.Scenario.create_warlord_army(93, STEP, {}).heroes[0])
	var detached: int = split.selected_army(1).heroes.back().id
	check.call(split.split_army(1, detached, {}, STEP) and split.battle_count == 0 and split.army_id_at(1, STEP) != 0,
		"splitting beside a rival starts no battle")
	var merged := _field(beside, strong)
	merged.add_scenario_army(1, Game.Scenario.create_warlord_army(94, STEP, {}))
	var target := merged.army_id_at(1, STEP)
	var source: int = merged._selected_armies[1]
	var proposal := merged.preview_merge(1, source, target)
	check.call(proposal.available and merged.merge(1, source, target, proposal).success and merged.battle_count == 0,
		"merging beside a rival starts no battle (%s)" % [proposal.get("reason", "")])

static func _errands(check: Callable) -> void:
	var game := _field(STEP + Vector2i.RIGHT, {"spearmen": 60})
	game.selected_army(1).troops = {"spearmen": 2}
	game.ai_difficulties[1] = Game.AiDifficulty.HARD
	game._update_scouting(1)
	var goals: Array[Vector2i] = [STEP]
	AI._advance_to(game, game._selected_armies[1], goals)
	check.call(game.battle_count == 0 and not game.selected_army(1).is_empty(), "a relic errand does not walk up to a stronger rival")

## Every relic is in hand and the Forge is unknown: the only way on leads past a much stronger rival.
static func _forge_search(check: Callable) -> void:
	for strong: bool in [true, false]:
		var rival := STEP + Vector2i(2, 1)
		var game := _field(rival, {"spearmen": 60 if strong else 1})
		game.selected_army(1).troops = {"spearmen": 2 if strong else 40}
		game.ai_difficulties[1] = Game.AiDifficulty.HARD
		for tile: Vector2i in game.terrain:
			if tile.y != STEP.y and tile != rival:
				game.terrain[tile] = Game.Movement.Terrain.WATER
		game.selected_army(1).tile = STEP
		game._update_scouting(1)
		var behind := {}
		for x in STEP.x + 1:
			behind[Vector2i(x, STEP.y)] = true
		var goal := AI._movement_destination(game, game.selected_army(1), behind, true)
		check.call((goal == NO_TILE) == strong, "the search for the Forge %s (%s)"
			% ["does not pass a stronger rival" if strong else "goes on past a weak one", goal])

const NO_TILE := Vector2i(-1, -1)
