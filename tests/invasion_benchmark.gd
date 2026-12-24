extends "res://tests/v15_campaign_benchmark.gd"

# Human scripts know map objectives (like a returning player), never hidden strength.
const POLICIES := ["rush", "abandon", "exposed", "balanced", "build", "relic", "weak",
    "passive", "recruit", "construct", "home", "military", "economy", "expand",
    "artifact", "expert", "no_chest", "no_neutral", "no_income"]

const ACTIVE_OPENINGS := ["expert", "no_chest", "no_neutral", "no_income", "economy", "military", "artifact", "expand"]

class MatchGame extends AuditGame:
    var human := 1
    var paid := 0
    var transfers := 0
    var merges := 0
    var losses := {}
    var metrics := {"first_loss": 0, "threats": 0, "held": 0, "openings": 0, "retakes": 0,
        "rear": 0, "idle": 0, "spare": 0, "stalls": 0, "returns": 0, "samples": 0,
        "power": 0, "recruited": 0, "human_losses": 0, "ai_losses": 0}
    var stops := {}
    var threats := {}
    var trace := false
    var strategy := ""

    func neutral_offer(actor: int, tile: Vector2i) -> Dictionary:
        if actor == human and strategy == "no_neutral":
            return {}
        return super(actor, tile)

    func claim_chest(actor: int, reward: ChestReward, hero_id: int = 0) -> bool:
        if actor == human and strategy == "no_chest":
            return false
        var ok := super(actor, reward, hero_id)
        if ok:
            var key := "player_chests" if actor == human else "ai_chests"
            metrics[key] = metrics.get(key, 0) + 1
        return ok

    func start_construction(actor: int, tile: Vector2i, building: String) -> bool:
        var ok := super(actor, tile, building)
        if ok:
            if actor == human:
                metrics.get_or_add("opening", building)
            var builds: Dictionary = metrics.get_or_add("player_build" if actor == human else "ai_build", {})
            builds[building] = builds.get(building, 0) + 1
        return ok

    func transfer_at_capital(actor: int, troop: String, quantity: int, into_army: bool) -> bool:
        var ok := super(actor, troop, quantity, into_army)
        if actor != human:
            transfers += 1
            record("transfer", ok)
        return ok

    func merge(actor: int, source: int, destination: int, accepted: Dictionary) -> Dictionary:
        var result := super(actor, source, destination, accepted)
        if actor != human:
            merges += 1
            record("merge", result.success)
        return result

    func recruit_troops(actor: int, tile: Vector2i, troop: String, quantity: int, into_army: bool) -> bool:
        var gold: int = factions[actor].gold
        var ok := super(actor, tile, troop, quantity, into_army)
        if ok and actor != human:
            metrics.recruited += quantity
            paid += gold - factions[actor].gold
        return ok

    func attack_settlement(actor: int, tile: Vector2i) -> Dictionary:
        var old: int = settlement_at(tile).owner
        var empty: bool = settlement_at(tile).garrison.is_empty() and army_id_at(old, tile) == 0 if old else false
        var result := super(actor, tile)
        if old == human and not result.is_empty():
            metrics.get_or_add("invasion", day)
        if result.get("captured", false):
            metrics.get_or_add("first_capture", day)
            if old == human and tile == factions[human].capital.tile:
                metrics.get_or_add("capital", day)
        if result.get("captured", false) and old:
            if not metrics.first_loss:
                metrics.first_loss = day
            metrics["human_losses" if old == human else "ai_losses"] += 1
            if actor != human and losses.has([actor, tile]):
                metrics.retakes += 1
            if old == human and empty:
                metrics.rear += 1
            losses[[old, tile]] = true
            threats.erase(tile)
        return result

    func follow_route(actor: int, destination: Vector2i) -> Vector2i:
        var start: Vector2i = selected_army(actor).tile
        var end := super(actor, destination)
        if actor != human and end == start:
            metrics.stalls += 1
        return end

    func end_turn(actor: int) -> bool:
        if actor != human:
            var original := selected_army(actor)
            var selected := army_id_at(actor, original.tile) if not original.is_empty() else 0
            for id: int in factions[actor].armies:
                select_army(actor, id)
                var army := selected_army(actor)
                metrics.samples += 1
                metrics.power += army_power(actor, id).total
                var history: Array = stops.get_or_add(id, [])
                if movement_left(actor) > 0 and not reachable_tiles(actor).is_empty():
                    metrics.spare += 1
                    if army.movement_spent.x == 0:
                        metrics.idle += 1
                if history.size() >= 2 and history[-2] == army.tile and history[-1] != army.tile:
                    metrics.returns += 1
                history.append(army.tile)
            if selected:
                select_army(actor, selected)
            if day in [5, 10, 20, 30]:
                var sample: Array = metrics.get_or_add(str(day), [])
                var strength := 0
                for id: int in factions[actor].armies:
                    strength += army_power(actor, id).total
                sample.append([actor, factions[actor].gold, strength, _explored[actor].size(), owned_settlements(actor).size()])
            if day == 30:
                var stock := 0
                var room := 0
                var free := 0
                for city in owned_settlements(actor):
                    room += city.garrison_capacity - Movement.leadership_used(city.garrison)
                    for troop: String in city.production:
                        stock += city.production[troop].reserve * Movement.TROOPS[troop].leadership
                for army: Dictionary in factions[actor].armies.values():
                    free += leadership(army) - Movement.leadership_used(army.troops)
                metrics.get_or_add("reserves", []).append([actor, active_hero_count(actor), stock, room, free])
        return super(actor)

    func observe_turn() -> void:
        for city in owned_settlements(player):
            if threats.erase(city.tile):
                metrics.held += 1
            if AI._settlement_threatened(self, city.tile):
                metrics.threats += 1
                threats[city.tile] = true
        for key: Array in losses:
            if key[0] == player and tile_visibility(player, key[1]) == Visibility.VISIBLE:
                var city := settlement_at(key[1])
                if city.owner != player and city.garrison.is_empty() and army_id_at(city.owner, city.tile) == 0:
                    metrics.openings += 1
        if trace:
            print("D", day, " seat ", player, " at ", selected_army(player).get("tile"), " reachable ",
                reachable_tiles(player).size(), " goals ", AI._scouted_goals(self), " guard ", factions[player].capital.garrison)

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() < 4 or not Game.SCENARIOS.has(args[0]) or args[0] == Game.TUTORIAL \
            or (args[1] != "all" and args[1] not in POLICIES) or not args[2].is_valid_int() or int(args[3]) <= 0:
        printerr("Expected layout policy seed day-cap [difficulty human] [trace]")
        quit(1)
        return
    for policy: String in POLICIES:
        if args.has("skip-rush") and policy == "rush":
            continue
        if args[1] != "all" and args[1] != policy:
            continue
        for level in [1, 2, 0]:
            for human in [1, 2]:
                if args.size() >= 6 and (level != int(args[4]) or human != int(args[5])):
                    continue
                if not _run(args[0], policy, level, human, int(args[2]), int(args[3]), args.has("trace")):
                    quit(1)
                    return
    quit()

func _run(layout: String, policy: String, level: int, human: int, initial: int, cap: int, trace: bool) -> bool:
    var g := MatchGame.new(1, initial, layout)
    g.human = human
    g.trace = trace
    g.strategy = policy
    var seats := []
    for i in g.factions.size():
        var seat := {"color": COLORS[i], "civilization": "Human"}
        if i + 1 != human:
            seat.ai_difficulty = level
        seats.append(seat)
    if not g.reset(1, layout, seats):
        return false
    var turns := 0
    while g.day <= cap and g.campaign_outcome == Game.CampaignOutcome.ONGOING:
        turns += 1
        if turns > cap * seats.size():
            return false
        if g.player == human:
            _script(g, policy)
            if not g.campaign_outcome and not g.end_turn(human):
                return false
        else:
            g.observe_turn()
            if not AI.play_turn(g, func(kind, data):
                if trace: print(kind, data)):
                return false
    var row := {"map": layout, "policy": policy, "level": level, "human": human, "seed": initial,
        "day": mini(g.day, cap), "winner": g.winner, "outcome": Game.CampaignOutcome.keys()[g.campaign_outcome],
        "battles": g.battle_count, "rejected": g.rejected}
    row.merge(g.metrics)
    row.merge({"paid": g.paid, "transfers": g.transfers, "merges": g.merges})
    print(JSON.stringify(row))
    return g.rejected.is_empty()

func _script(g: MatchGame, policy: String) -> void:
    var p := g.player
    if policy == "passive":
        return
    if policy in ["recruit", "construct", "home"]:
        if policy != "recruit":
            _script_economy(g)
        if policy != "construct":
            for owned in g.owned_settlements(p):
                for unit: String in Game.Production.RECRUIT_ALL_ORDER:
                    var available := g.recruitment_limit(p, owned.tile, unit, false)
                    if available > 0:
                        g.recruit_troops(p, owned.tile, unit, available, false)
        return
    if policy == "relic":
        AI._pursue_crown(g)
    for id: int in g.factions[p].armies.keys():
        if g.campaign_outcome or not g.select_army(p, id):
            return
        AI._level_up(g)
        var city := g.managed_settlement(p)
        if not city.is_empty() and policy != "balanced":
            for troop: String in city.garrison.keys():
                var spare := g.leadership(g.selected_army(p)) - Game.Movement.leadership_used(g.selected_army(p).troops)
                var count := mini(city.garrison[troop], floori(float(spare) / Game.Movement.TROOPS[troop].leadership))
                if count > 0 and not g.transfer_at_capital(p, troop, count, true):
                    g.rejected.transfer = true
        if policy != "no_neutral" or not city.is_empty():
            AI._recruit_local(g)
        if policy == "balanced" and not city.is_empty():
            var limit := g.recruitment_limit(p, city.tile, "spearmen", false)
            if limit:
                g.recruit_troops(p, city.tile, "spearmen", limit, false)
        if policy == "build" and g.day <= 5:
            continue
        var visited := {}
        for step in 24:
            if g.campaign_outcome or not g.factions[p].armies.has(id):
                break
            var army := g.selected_army(p)
            var here: Vector2i = army.tile
            g.collect_loot(p)
            AI._claim_here(g, army)
            if g.campaign_outcome or not g.movement_left(p) or visited.has(here):
                break
            visited[here] = true
            if g.trace:
                print("human ", here, " ", army.troops)
            if policy in ACTIVE_OPENINGS:
                if policy != "no_neutral" or not g.managed_settlement(p).is_empty():
                    AI._recruit_local(g)
                if AI._engage_neighbor(g, here):
                    visited.clear()
                    continue
            var goal := _goal(g, here, policy)
            if g.can_attack_settlement(p, goal):
                g.attack_settlement(p, goal)
                visited.clear()
                continue
            if g.can_attack_army(p, goal):
                g.attack_army(p, goal)
                visited.clear()
                continue
            if g.can_attack_neutral(p, goal):
                g.attack_neutral(p, goal)
                visited.clear()
                continue
            var next := Game.NO_TILE
            var best := INF
            for tile: Vector2i in g.reachable_tiles(p):
                if visited.has(tile):
                    continue
                var score := tile.distance_to(goal) + 4 * g.known_interceptors(p, tile).size()
                if score < best and g.preview_route(p, tile).get("today", 0) > 0:
                    best = score
                    next = tile
            if next == Game.NO_TILE or g.follow_route(p, next) == here:
                break
    if not g.campaign_outcome:
        _script_economy(g)

func _goal(g: MatchGame, here: Vector2i, policy: String) -> Vector2i:
    var p := g.player
    var target: Vector2i = g.factions[3 - p].capital.tile
    var best := INF
    if policy in ACTIVE_OPENINGS and policy != "expand":
        var markers := g.scouted_landmarks(p)
        for tile: Vector2i in markers:
            var marker: Dictionary = markers[tile]
            if marker.kind == Game.Landmark.ARTIFACT or (marker.kind == Game.Landmark.CHEST and policy not in ["artifact", "no_chest"]):
                if here != tile and not marker.hostile and here.distance_to(tile) <= (9 if policy == "artifact" else 5):
                    return tile
    if policy == "relic" or (policy == "exposed" and g.day <= 6):
        for goal in AI._scouted_goals(g):
            if goal.priority in [10, 14, 16] and here != goal.tile:
                return goal.tile
        return g.map_size / 2
    for city in g.settlements():
        var owner := g.scouted_settlement_owner(p, city)
        if owner == p or (owner <= 0 and city.tile != g.factions[3 - p].capital.tile and policy not in ["balanced", "expand"]):
            continue
        var score := here.distance_to(city.tile)
        if policy == "weak":
            score += g.known_army_power(p, city.tile).get("high", 500)
        if policy == "rush" and city.tile == g.factions[3 - p].capital.tile:
            score -= 100
        if score < best:
            best = score
            target = city.tile
    if best == INF:
        for rival: int in g.factions:
            if rival != p:
                for enemy: Dictionary in g.factions[rival].armies.values():
                    if g.tile_visibility(p, enemy.tile) == Game.Visibility.VISIBLE:
                        return enemy.tile
        return g.factions[p].capital.tile if policy == "rush" else g.map_size / 2
    if g.scenario_id == Game.EXTRA_SMALL and ((p == 1 and here.y < 12) or (p == 2 and here.y > 11)):
        return Vector2i(6, 12) if p == 1 else Vector2i(17, 11)
    return target

# Keep the scripted side independent of changes to computer spending.
func _script_economy(g: MatchGame) -> void:
    var p := g.player
    for city in g.owned_settlements(p):
        var gate: Vector2i = city.tile
        if not g.active_hero_count(p):
            var tavern := g.tavern_status(p, gate)
            if not tavern.is_empty() and not tavern.candidates.is_empty() and g.hero_recruitment_restriction(p, gate).is_empty():
                g.recruit_hero(p, gate, tavern.candidates.front().id)
        var order := ["Tavern", "Archery Range", "Barracks", "Market", "Town Hall", "Stables"]
        if g.strategy in ACTIVE_OPENINGS or g.strategy in ["home", "construct"]:
            order = ["Barracks", "Archery Range", "Stables", "Aerie", "Siege Workshop", "Tavern"]
            if g.strategy != "no_income":
                var offset := 0 if g.strategy == "economy" else (3 if g.strategy == "military" else 2)
                order.insert(offset, "Market")
                order.insert(offset + 1, "Town Hall")
                order.append("City Hall")
        if g.strategy == "economy" and not city.buildings.has("Market"):
            if g.construction_restriction(p, gate, "Market").is_empty():
                g.start_construction(p, gate, "Market")
            continue
        if g.strategy in ACTIVE_OPENINGS:
            for troop: String in Game.Production.RECRUIT_ALL_ORDER:
                var limit := g.recruitment_limit(p, gate, troop, false)
                if limit:
                    g.recruit_troops(p, gate, troop, limit, false)
        for building in order:
            if g.construction_restriction(p, gate, building).is_empty():
                g.start_construction(p, gate, building)
                break
