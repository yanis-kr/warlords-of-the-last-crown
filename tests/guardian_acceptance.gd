extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const Footprint = preload("res://tests/footprint_acceptance.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Movement = Game.Movement
const STEP := Vector2i(10, 8)

static func run(check: Callable) -> void:
    _radius(check)
    _links(check)
    _known_rewards(check)
    _known_reward_kinds(check)
    _flight(check)
    _overlap(check)
    _terrain(check)
    _terminal(check)
    _ai(check)
    for scenario in Game.SCENARIOS:
        var g := Game.new(1, 42, scenario)
        check.call(_safe_opening(g), "%s provides safe starting routes outside hostile zones" % scenario)

static func _guard(troops := {"spearmen": 1}) -> Dictionary:
    return {"name": "Band", "guarded": true, "neutral_encounter": true, "guardians": troops}

static func _field() -> Game:
    var g := Game.new()
    g.locations.clear()
    for x in range(7, 14):
        for y in range(5, 11):
            g.terrain[Vector2i(x, y)] = Movement.Terrain.GRASSLAND
    g.selected_army(1).tile = STEP + Vector2i.LEFT
    g._update_scouting(1)
    return g

static func _radius(check: Callable) -> void:
    for offset in Movement.DIRECTIONS:
        var g := _field()
        var guard: Vector2i = STEP + offset
        g.locations[guard] = _guard()
        g.selected_army(1).tile = STEP - offset
        g._update_scouting(1)
        var cost := g.direction_cost(1, offset)
        var budget := g.movement_left(1)
        check.call(g.known_interceptors(1, STEP) == [guard] and g.move_direction(1, offset)
            and g.last_interceptions.size() == 1 and g.battle_count == 1 and not g.locations.has(guard)
            and g.selected_army(1).tile == STEP and g.movement_left(1) == budget - cost,
            "stationary guardian detects entry from %s and charges one step" % str(-offset))
    var game := _field()
    var band := _guard()
    band.join_offer = "free"
    game.locations[STEP + Vector2i.RIGHT] = band
    check.call(game.move_direction(1, Vector2i.RIGHT) and game.battle_count == 0
        and game.accept_neutral_offer(1, STEP + Vector2i.RIGHT), "voluntary recruits never intercept")

static func _links(check: Callable) -> void:
    var g := _field()
    var first := STEP + Vector2i.UP
    var second := STEP + Vector2i.DOWN
    var chest := STEP + Vector2i.RIGHT * 2
    g.locations[second] = _guard()
    g.locations[first] = _guard()
    g.locations[STEP] = {"name": "Obelisk", "fragment": true, "guarded": false, "protected_by": [first, second]}
    g.locations[chest] = {"name": "Chest", "chest": {"gold": 10, "experience": 5},
        "guarded": false, "protected_by": [second]}
    g.selected_army(1).tile = chest
    check.call(not g.claim_chest(1, Game.ChestReward.GOLD) and g.actions.status(g, 1).blocked == "",
        "linked chest stays locked beyond the detection radius without blocking decisions")
    g.selected_army(1).tile = STEP + Vector2i.LEFT
    var copy := Game.new()
    check.call(copy.restore_snapshot(g.snapshot()) and copy.move_direction(1, Vector2i.RIGHT)
        and g.move_direction(1, Vector2i.RIGHT) and g.last_interceptions.size() == 2
        and g.last_interceptions[0].guardian_tile == first and g.last_interceptions[1].guardian_tile == second
        and g.last_interceptions == copy.last_interceptions and g.battle_count == 2 and g.has_fragment(1, STEP),
        "overlap resolves in coordinate order with identical restored RNG before the fragment")
    check.call(g.last_interceptions.is_read_only() and g.last_interceptions.size() == 2 and g.last_interceptions.all(
        func(report: Dictionary) -> bool:
            return report.is_read_only() and report.playback_version == Game.Battle.PLAYBACK_VERSION \
                and report.reward_experience_by_hero[1] == 10),
        "every interception report freezes after its deferred XP award")
    g.selected_army(1).tile = chest
    var gold: int = g.factions[1].gold
    check.call(g.claim_chest(1, Game.ChestReward.GOLD) and g.factions[1].gold == gold + 10
        and copy.restore_snapshot(g.snapshot()) and not copy.claim_chest(1, Game.ChestReward.GOLD)
        and copy.battle_count == 2 and copy.last_interceptions.is_empty(), "one band unlocks two sites without duplicate claims")

static func _known_rewards(check: Callable) -> void:
    var game := _field()
    var first := STEP + Vector2i.UP
    var second := STEP + Vector2i.DOWN
    var chest := STEP + Vector2i.RIGHT
    var hidden := STEP + Vector2i.RIGHT * 4
    game.locations[first] = _guard()
    game.locations[second] = _guard()
    game.locations[STEP] = {"name": "Obelisk", "fragment": true, "guarded": false,
        "protected_by": [second, first]}
    game.locations[chest] = {"name": "Chest", "guarded": false,
        "chest": {"gold": 10, "experience": 5}, "protected_by": [first]}
    game.locations[hidden] = {"name": "Hidden Cache", "guarded": false,
        "chest": {"gold": 90, "experience": 5}, "protected_by": [first]}
    game._visible[1] = {first: true, STEP: true, chest: true}
    var before := game.snapshot()
    var visible := game.known_protected_rewards(1, first)
    check.call(visible == [{"tile": STEP, "kind": Game.Landmark.FRAGMENT, "ultimate": false, "remembered": false},
        {"tile": chest, "kind": Game.Landmark.CHEST, "ultimate": false, "remembered": false}]
        and game.known_protected_rewards(1, second).is_empty() and game.snapshot() == before,
        "visible guard confirmation lists only observed reward categories in coordinate order")
    game.locations[hidden].protected_by.clear()
    game.locations[STEP].protected_by.erase(second)
    game.locations[chest].chest.gold = 900
    check.call(game.known_protected_rewards(1, first) == visible,
        "hidden objects and links and unobserved chest contents cannot affect the visible listing")
    game.locations[STEP].protected_by.append(second)
    game._visible[1][second] = true
    game._observe_landmarks(game.factions[1].scouted_landmarks, game._visible[1])
    check.call(game.known_protected_rewards(1, second) == [visible[0]],
        "both observed guardians can describe the same protected object independently")
    game._visible[1] = {first: true}
    var remembered := visible.duplicate(true)
    for item in remembered:
        item.remembered = true
    game.locations.erase(chest)
    game.locations.erase(second)
    before = game.snapshot()
    check.call(game.known_protected_rewards(1, first) == remembered
        and game.known_protected_rewards(1, second).size() == 1 and game.snapshot() == before,
        "offscreen site removal and guard defeat do not rewrite remembered observations")
    const PATH := "user://known-protected-rewards.save"
    var written := Save.write(game, false, PATH)
    var restored := Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(written == OK and restored.error == OK
        and restored.state.known_protected_rewards(1, first) == remembered and restored.state.snapshot() == before,
        "closing the preview and saving preserves knowledge and combat RNG without claiming rewards")
    game._visible[1][chest] = true
    game._visible[1][second] = true
    check.call(game.known_protected_rewards(1, first) == [remembered[0]]
        and game.known_protected_rewards(1, second).is_empty(),
        "a visible disappearance or defeated guardian removes the stale listing")

static func _known_reward_kinds(check: Callable) -> void:
    var game := _field()
    var guard := STEP + Vector2i.UP
    var recruitment := STEP + Vector2i.DOWN
    game.locations[guard] = _guard()
    game.locations[STEP] = {"name": "Relic", "artifact": Game.Artifacts.SHIELD, "guarded": true,
        "guardians": {"spearmen": 1}, "protected_by": [guard]}
    game.locations[recruitment] = Game.Scenario.neutral_recruitment_site("Eagle Nest",
        {"giant_eagles": 2}, {"giant_eagles": 2})
    game._visible[1] = {STEP: true, guard: true, recruitment: true}
    game._observe_landmarks(game.factions[1].scouted_landmarks, game._visible[1])
    check.call(game.known_protected_rewards(1, STEP) == [
        {"tile": STEP, "kind": Game.Landmark.ARTIFACT, "ultimate": true, "remembered": false}]
        and game.known_protected_rewards(1, recruitment) == [
            {"tile": recruitment, "kind": Game.Landmark.RECRUITMENT, "ultimate": false, "remembered": false}],
        "self-guarded relics and recruitment sites disclose categories without revealing contents")
    game._visible[1].erase(guard)
    game.locations[STEP].artifact = Game.Artifacts.IRON_HELM
    check.call(game.known_protected_rewards(1, guard).is_empty(),
        "a visibly changed reward cannot inherit a concealed guardian link")
    game.locations[STEP].artifact = Game.Artifacts.SHIELD
    var legacy: Dictionary = game.factions[1].scouted_landmarks[STEP]
    legacy.erase("known_guardians")
    legacy.erase("reward_kind")
    check.call(game.known_protected_rewards(1, guard).is_empty(),
        "legacy landmark memory cannot infer an unobserved guardian relationship")

static func _flight(check: Callable) -> void:
    const PATH := "user://guardian-flight.save"
    const LAND := Vector2i(5, 3)
    const ID := Vector2i(2, 2)
    for count in [1, 2, 4]:
        var g := Footprint._flyer()
        var army := g.selected_army(1)
        var fallback: Vector2i = army.tile
        var wall := fallback + Vector2i.RIGHT
        g.locations[ID] = _guard({"giant_eagles": count})
        g.locations[Vector2i(1, 2)] = _guard({"spearmen": 50})
        g._update_scouting(1)
        if count == 2:
            g._visible[1].erase(ID)
            g._explored[1].erase(ID)
            g.factions[1].scouted_landmarks.erase(ID)
        _restrict_crossing(g)
        var known := g.known_interceptors(1, wall)
        check.call(known == ([] if count == 2 else [ID]), "only observed flying interceptors are disclosed")
        Game.Artifacts.receive(army.heroes[0], Game.Artifacts.SWORD)
        g.artifact_bags[fallback] = [Game.Artifacts.HELM]
        var gold: int = g.factions[1].gold
        check.call(g.follow_route(1, LAND) == fallback and g.last_interceptions.size() == 1
            and g.last_interceptions.front().trigger_tile == wall and Movement.army_remaining(army) == 76
            and g.artifact_bags.has(fallback) and g.locations.has(Vector2i(1, 2)),
            "charged wall interception ignores ground band and never repeats fallback entry")
        if count == 1:
            check.call(g.selected_army(1).tile == fallback and not g.locations.has(ID),
                "surviving flyer returns to the reserved fallback")
        else:
            check.call(g.selected_army(1).is_empty() and g.fallen_heroes[1].tile == fallback
                and g.artifact_bags[fallback].has(Game.Artifacts.SWORD) and g.factions[1].gold == gold,
                "defeat drops artifacts and marker on the legal fallback without a victory reward")
            if count == 2:
                check.call(not g.locations.has(ID) and g.last_interceptions[0].attacker.stranded_hero_ids == [1]
                    and g.last_interceptions[0].outcome == Game.Battle.Outcome.MUTUAL_ELIMINATION,
                    "last flyer loss strands the hero and removes the defeated guardian")
            else:
                check.call(g.locations[ID].guardians == {"giant_eagles": 3}, "victorious guardian keeps surviving troops")
        var saved := Save.write(g, false, PATH)
        var loaded := Save.read(PATH)
        DirAccess.remove_absolute(PATH)
        check.call(saved == OK and loaded.error == OK and loaded.state.snapshot() == g.snapshot()
            and loaded.state.last_interceptions.is_empty(), "wall encounter reloads resolved state without retriggering")

static func _ai(check: Callable) -> void:
    var g := _field()
    g.ai_difficulties[1] = Game.AiDifficulty.NORMAL
    g.locations[STEP + Vector2i.RIGHT] = _guard()
    g.locations[STEP] = {"name": "Obelisk", "fragment": true, "guarded": false}
    g._update_scouting(1)
    check.call(AI.play_turn(g) and g.battle_count > 0 and not g.locations.has(STEP + Vector2i.RIGHT)
        and g.has_fragment(1, STEP), "computer movement uses the same encounter and reward commands")

static func _safe_opening(g: Game) -> bool:
    var access := {}
    for cell in g.footprint_cells:
        access[cell] = Movement.TileAccess.WALL if g.is_wall(cell) else Movement.TileAccess.GATE
    for id in g.locations:
        if g.locations[id].get("guarded", false):
            access[id] = Movement.TileAccess.BLOCKED
        if Game.Guardians.hostile(g.locations[id]):
            for direction in Movement.DIRECTIONS:
                if not g.is_wall(id + direction):
                    access[id + direction] = Movement.TileAccess.BLOCKED
    for faction in g.factions.values():
        var gate: Vector2i = faction.capital.tile
        if access.get(gate) != Movement.TileAccess.GATE:
            return false
        var nearby := Movement.reachable(g.terrain, gate, Movement.allowance({"spearmen": 1}), access)
        if nearby.size() < 2:
            return false
        if g.scenario_id in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
            if not g.hamlets.keys().any(func(tile): return nearby.get(tile, 999) <= 2 * Movement.UNITS_PER_POINT):
                return false
    return true

static func _overlap(check: Callable) -> void:
    var g := Footprint._flyer()
    var army := g.selected_army(1)
    army.troops = {"giant_eagles": 8}
    var fallback: Vector2i = army.tile
    var first := Vector2i(1, 2)
    var second := Vector2i(2, 2)
    g.locations[second] = _guard({"giant_eagles": 1})
    g.locations[first] = _guard({"giant_eagles": 1})
    g._update_scouting(1)
    g._visible[1].erase(second)
    g._explored[1].erase(second)
    g.factions[1].scouted_landmarks.erase(second)
    _restrict_crossing(g)
    check.call(g.known_interceptors(1, fallback + Vector2i.RIGHT) == [first]
        and g.follow_route(1, Vector2i(5, 3)) == fallback and g.last_interceptions.size() == 2
        and g.last_interceptions[0].guardian_tile == first and g.last_interceptions[1].guardian_tile == second
        and g.battle_count == 2 and g.movement_left(1) == 76 and army.tile == fallback,
        "known and hidden airborne groups intercept the same wall step in order for one movement charge")
    var restored := Game.new()
    check.call(restored.restore_snapshot(g.snapshot()) and restored.last_interceptions.is_empty()
        and restored.selected_army(1).tile == fallback and restored.movement_left(1) == 76
        and not restored.locations.has(first) and not restored.locations.has(second),
        "wall overlap reloads at the fallback with both defeated groups absent")
    var invalid := g.snapshot()
    invalid.locations[first] = _guard({"wyverns": 1})
    check.call(not restored.restore_snapshot(invalid) and restored.snapshot() == g.snapshot(),
        "a movement-only troop cannot enter the combat resolver through a saved guardian")

static func _terrain(check: Callable) -> void:
    for terrain in [Movement.Terrain.GRASSLAND, Movement.Terrain.MOUNTAINS, Movement.Terrain.WATER]:
        var g := _field()
        g.terrain[STEP] = terrain
        var ground := STEP + Vector2i.UP
        var air := STEP + Vector2i.DOWN
        g.locations[ground] = _guard()
        g.locations[air] = _guard({"giant_eagles": 1})
        g.locations[STEP] = {"name": "Chest", "guarded": false, "protected_by": [air, ground],
            "chest": {"gold": 10, "experience": 5}}
        g.selected_army(1).troops = {"giant_eagles": 8}
        var land: bool = terrain == Movement.Terrain.GRASSLAND
        check.call(g.move_direction(1, Vector2i.RIGHT) and not g.locations.has(air)
            and g.locations.has(ground) == (not land) and g.last_interceptions.size() == (2 if land else 1)
            and g.claim_chest(1, Game.ChestReward.GOLD) == land,
            "flying approach on terrain %d respects engagement and all guardian links" % terrain)

static func _terminal(check: Callable) -> void:
    var g := _field()
    var enemy := g.selected_army(2)
    enemy.tile = STEP
    enemy.troops.clear()
    enemy.heroes[0].hp = 1
    g.factions[2].capital.owner = 1
    g.locations[STEP + Vector2i.RIGHT] = _guard({"dragons": 30})
    var result := g.attack_army(1, STEP)
    check.call(result.get("outcome") == Game.Battle.Outcome.ATTACKER_WINS and g.winner == 1
        and g.battle_count == 1 and g.last_interceptions.is_empty() and not g.selected_army(1).is_empty(),
        "defeating the last rival ends Steel before neighbouring guardians can attack")
    g = Game.new()
    var gate: Vector2i = g.factions[2].capital.tile
    var visitor := g.selected_army(2)
    visitor.troops.clear()
    visitor.heroes[0].hp = 1
    g.factions[2].capital.garrison.clear()
    g.selected_army(1).tile = gate + Vector2i.LEFT
    g.locations[gate + Vector2i.UP] = _guard({"dragons": 30})
    g._update_scouting(1)
    check.call(g.attack_settlement(1, gate).get("captured", false) and g.winner == 1 and g.battle_count == 1
        and not g.selected_army(1).is_empty(), "terminal capital capture also stops before interception")

# Restrict known terrain to the crossing so the safety planner cannot detour.
static func _restrict_crossing(g: Game) -> void:
    for tile in g._explored[1].keys():
        if tile.y != 3 and not g.locations.has(tile):
            g._explored[1].erase(tile)
            g._visible[1].erase(tile)
