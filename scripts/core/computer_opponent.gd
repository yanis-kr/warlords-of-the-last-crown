extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Movement = GameState.Movement
const Visibility = GameState.Visibility
const AiDifficulty = GameState.AiDifficulty
const BUILD_ORDER := ["Barracks", "Archery Range", "Market", "Town Hall", "Stables", "City Hall",
    "Aerie", "Siege Workshop"]
## Against a single kingdom troops decide, and a Hard rival has more gold than it can spend on them (#961).
const WAR_BUILD_ORDER := ["Barracks", "Archery Range", "Stables", "City Walls", "Aerie", "Market", "Town Hall",
    "Siege Workshop", "City Hall"]
const ARMY_RECRUITS := ["archers", "spearmen", "cavalry", "heavy_shooters", "giant_eagles", "dragons"]
const CAPITAL_RESERVE := 24
const FIELD_MINIMUM := 16
## On Extra Small a Hard rival wants troops worth this much leadership at its capital, from this day on (#957). The
## first strike of a rival can arrive a day later.
const HOME_GUARD := 40
const HOME_GUARD_DAY := 4
## An army that leaves troops as a guard keeps at least this much leadership for the field.
const GUARD_FIELD_FORCE := 45
## From this day on a field force at a guarded capital goes out too, instead of leading the defense.
const HOME_RELEASE_DAY := 11
## An army weaker than this goes home for troops on Extra Small.
const HOME_FIELD_MINIMUM := 24
const LEVEL_CHOICES := ["leadership", "attack_bonus", "movement_bonus", "defense_bonus", "scouting"]
## For a hero with room for many more troops than there are.
const FIGHTING_CHOICES := ["attack_bonus", "defense_bonus", "leadership", "movement_bonus", "scouting"]
const NO_TARGET := Vector2i(-1, -1)
const DEFENSE_RANGE := 3
const SETTLEMENT_TARGET_PRIORITY := {
    AiDifficulty.EASY: 4, AiDifficulty.NORMAL: 12, AiDifficulty.HARD: 17,
}

## Optional presentation hook: `observer.call(kind, data)` is invoked synchronously for each "move"
## ({army_id, from, to}) and "attack" ({from, tile, target}). It only watches; the AI never reads it back, so the
## turn is identical with or without one.
static var observer := Callable()

static func _emit(kind: String, data: Dictionary) -> void:
    if observer.is_valid():
        observer.call(kind, data)

static func _walk(game: GameState, destination: Vector2i) -> Vector2i:
    var army := game.selected_army(game.player)
    var from: Vector2i = army.get("tile", NO_TARGET)
    var army_id := game.army_id_at(game.player, from) if from != NO_TARGET else 0
    var arrived := game.follow_route(game.player, destination)
    if arrived != from and arrived != NO_TARGET:
        _emit("move", {"army_id": army_id, "from": from, "to": arrived})
    for battle: Dictionary in game.last_interceptions:
        if battle.get("defender_faction", 0) != 0:
            _emit("attack", {"from": battle.trigger_tile, "tile": battle.guardian_tile, "target": "army"})
    return arrived

static func _attacked(from: Vector2i, tile: Vector2i, target: String, result: Dictionary) -> bool:
    var succeeded := not result.is_empty()
    if succeeded:
        _emit("attack", {"from": from, "tile": tile, "target": target})
    return succeeded

static func play_turn(game: GameState, watcher := Callable()) -> bool:
    if not game.is_computer_turn():
        return false
    observer = watcher
    var finished := _play_turn(game)
    observer = Callable()
    return finished

static func _play_turn(game: GameState) -> bool:
    var faction_id := game.player
    _reinforce(game)
    var committed := _pursue_crown(game)
    if game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        return true
    for army_id: int in game.factions[faction_id].armies.keys():
        if not committed.has(army_id) and game.select_army(faction_id, army_id):
            _play_army(game, army_id)
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
            return true
    _develop_kingdom(game)
    return game.end_turn(faction_id)

static func _pursue_crown(game: GameState) -> Array[int]:
    var faction_id := game.player
    var searched := {}
    var progress := game.victory_progress(faction_id)
    var committed: Array[int] = []
    if progress.relics != progress.total_relics or game.scenario_id == GameState.EXTRA_SMALL:  # no forge to walk to there
        return committed
    for _action in range(24):
        # An interception can kill the carrier or a donor during the previous action.
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING or game.victory_progress(faction_id).relics != progress.total_relics:
            return committed
        var carrier := _crown_carrier(game)
        game.select_army(faction_id, carrier.army_id)
        if carrier.relics.size() == progress.total_relics:
            var forge := game.known_forge_tile(faction_id)
            if forge == NO_TARGET:
                var scout := game.selected_army(faction_id)
                var start: Vector2i = scout.tile
                searched[start] = true
                var next := _movement_destination(game, scout, searched, true)
                if next == NO_TARGET or _walk(game, next) == start:
                    break
                committed = [carrier.army_id]
                continue
            if game.can_forge_crown(faction_id, carrier.hero_id, carrier.relics.front()) \
                    and game.forge_crown(faction_id, carrier.hero_id, carrier.relics.front()):
                return committed
            var occupant := game.army_id_at(faction_id, forge)
            if occupant != 0 and occupant != carrier.army_id:
                if not _clear_forge(game, occupant):
                    return committed
            if _advance_to(game, carrier.army_id, [forge]):
                committed = [carrier.army_id]
                continue
            break

        var army := game.selected_army(faction_id)
        if _gather_local_relics(game, carrier, army):
            continue
        var donors := _crown_donors(game, carrier, army.tile)
        var advanced := false
        for donor: Dictionary in donors:
            if _bring_together(game, carrier, donor):
                committed = [carrier.army_id, donor.army_id]
                advanced = true
                break
        if not advanced:
            break
    return committed

static func _crown_carrier(game: GameState) -> Dictionary:
    var carrier := {}
    for army_id: int in game.factions[game.player].armies:
        for hero: Dictionary in game.factions[game.player].armies[army_id].heroes:
            var relics := game.carried_crown_relics(hero)
            var candidate := {"army_id": army_id, "hero_id": hero.id, "relics": relics}
            # Keep the Helm's leadership on its current hero so consolidation works in full armies.
            if relics.has(GameState.Artifacts.HELM):
                return candidate
            if carrier.is_empty() or relics.size() > carrier.relics.size() \
                    or (relics.size() == carrier.relics.size() and hero.id < carrier.hero_id):
                carrier = candidate
    return carrier

static func _gather_local_relics(game: GameState, carrier: Dictionary, army: Dictionary) -> bool:
    var changed := false
    for hero: Dictionary in army.heroes:
        if hero.id == carrier.hero_id:
            continue
        for relic: String in game.carried_crown_relics(hero):
            if not carrier.relics.has(relic) \
                    and game.exchange_artifact(game.player, hero.id, carrier.hero_id, relic):
                carrier.relics.append(relic)
                changed = true
    return changed

static func _crown_donors(game: GameState, carrier: Dictionary, anchor: Vector2i) -> Array[Dictionary]:
    var donors: Array[Dictionary] = []
    var armies: Dictionary = game.factions[game.player].armies
    for army_id: int in armies:
        if army_id == carrier.army_id:
            continue
        var army: Dictionary = armies[army_id]
        for hero: Dictionary in army.heroes:
            if game.carried_crown_relics(hero).any(func(relic: String) -> bool: return not carrier.relics.has(relic)):
                donors.append({"army_id": army_id, "hero_id": hero.id, "distance": _range(army.tile, anchor)})
    donors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return a.hero_id < b.hero_id if a.distance == b.distance else a.distance < b.distance)
    return donors

static func _bring_together(game: GameState, carrier: Dictionary, donor: Dictionary) -> bool:
    var armies: Dictionary = game.factions[game.player].armies
    var target: Dictionary = armies[carrier.army_id]
    var source: Dictionary = armies[donor.army_id]
    if _range(target.tile, source.tile) == 1:
        # An unclaimed chest anywhere in the faction blocks transfers and merges.
        if game.actions.status(game, game.player).blocked != "":
            return false
        for hero: Dictionary in source.heroes:
            if hero.id != donor.hero_id:
                continue
            for relic: String in game.carried_crown_relics(hero):
                if carrier.relics.has(relic):
                    continue
                var slot: String = GameState.Artifacts.ITEMS[relic].slot
                var place := slot if hero.equipment.get(slot) == relic else "backpack"
                var proposal := game.preview_artifact(game.player, hero.id, place,
                    carrier.hero_id, "backpack", relic)
                if proposal.available and game.change_artifact(game.player, hero.id, place,
                        carrier.hero_id, "backpack", relic, proposal).success:
                    return true
        if target.heroes.size() + source.heroes.size() <= GameState.ARMY_HERO_LIMIT:
            game.select_army(game.player, donor.army_id)
            if game.merge_with_army(game.player, carrier.army_id):
                return true
            game.select_army(game.player, carrier.army_id)
            return game.merge_with_army(game.player, donor.army_id)
        if target.heroes.size() == GameState.ARMY_HERO_LIMIT:
            game.select_army(game.player, carrier.army_id)
            for hero: Dictionary in target.heroes:
                if hero.id != carrier.hero_id and game.carried_crown_relics(hero).is_empty() \
                        and _detach_hero(game, target, hero):
                    return true
        if source.heroes.size() > 1:
            game.select_army(game.player, donor.army_id)
            for hero: Dictionary in source.heroes:
                if hero.id == donor.hero_id:
                    return _detach_hero(game, source, hero)
        return false
    return _approach_army(game, donor.army_id, target.tile) \
        or _approach_army(game, carrier.army_id, source.tile)

static func _approach_army(game: GameState, army_id: int, destination: Vector2i) -> bool:
    var neighbors: Array[Vector2i] = []
    for direction: Vector2i in Movement.DIRECTIONS:
        neighbors.append(destination + direction)
    return _advance_to(game, army_id, neighbors)

static func _advance_to(game: GameState, army_id: int, destinations: Array[Vector2i]) -> bool:
    game.select_army(game.player, army_id)
    if game.movement_left(game.player) == 0:
        return false
    var start: Vector2i = game.selected_army(game.player).tile
    var best: Dictionary = {}
    for destination: Vector2i in destinations:
        var route := game.preview_route(game.player, destination)
        if route.is_empty() or route.stops.front().tile == start or _meets_stronger_rival(game, route):
            continue
        if best.is_empty() or route.stops.size() < best.stops.size() \
                or (route.stops.size() == best.stops.size() and route.path.size() < best.path.size()):
            best = route
    if not best.is_empty():
        return _walk(game, best.destination) != start
    # An unexplored stretch can separate the two known regions. Scout toward the destination.
    var nearest := _distance_to_any(start, destinations)
    var waypoint := NO_TARGET
    for tile: Vector2i in game.reachable_tiles(game.player):
        var distance := _distance_to_any(tile, destinations)
        if distance < nearest or (waypoint != NO_TARGET and distance == nearest and tile < waypoint):
            var scouting := game.preview_route(game.player, tile)
            if scouting.get("today", 0) == 0 or _meets_stronger_rival(game, scouting):
                continue
            nearest = distance
            waypoint = tile
    return waypoint != NO_TARGET and _walk(game, waypoint) != start

static func _distance_to_any(tile: Vector2i, destinations: Array[Vector2i]) -> int:
    var nearest := _range(tile, destinations.front())
    for destination: Vector2i in destinations:
        nearest = mini(nearest, _range(tile, destination))
    return nearest

static func _clear_forge(game: GameState, army_id: int) -> bool:
    game.select_army(game.player, army_id)
    for direction: Vector2i in Movement.DIRECTIONS:
        var aside: Vector2i = game.selected_army(game.player).tile + direction
        if game.direction_cost(game.player, direction) > 0 \
                and not _meets_stronger_rival(game, {"encounters": game.known_interceptors(game.player, aside)}) \
                and game.move_direction(game.player, direction):
            return true
    return false

static func _detach_hero(game: GameState, army: Dictionary, departing: Dictionary) -> bool:
    var source_id: int = game.army_id_at(game.player, army.tile)
    for direction: Vector2i in Movement.DIRECTIONS:
        var tile: Vector2i = army.tile + direction
        if game.tile_visibility(game.player, tile) == Visibility.UNEXPLORED:
            continue
        var proposal := game.suggest_split_distribution(game.player, source_id, [departing.id], tile)
        if proposal.available and game.split(game.player, source_id, [departing.id],
                proposal.departing_origins, tile, proposal).success:
            return true
    return false

# A road march can cross the old three-tile warning radius in one day.
# This is a warning envelope, not knowledge of an enemy's remaining movement.
static func _warning_range(game: GameState) -> int:
    return [3, 7, 10][game.ai_difficulty(game.player)]

static func _visible_rivals(game: GameState) -> Array[Vector2i]:
    var rivals: Array[Vector2i] = []
    for rival: int in game.factions:
        if rival != game.player:
            for enemy: Dictionary in game.factions[rival].armies.values():
                if game.tile_visibility(game.player, enemy.tile) == Visibility.VISIBLE:
                    rivals.append(enemy.tile)
    return rivals

static func _muster(game: GameState, gate: Vector2i) -> void:
    for troop: String in ARMY_RECRUITS:
        var limit := game.recruitment_limit(game.player, gate, troop, false)
        if limit > 0:
            game.recruit_troops(game.player, gate, troop, limit, false)

static func _reinforce(game: GameState) -> void:
    var rivals := _visible_rivals(game)
    for city in game.owned_settlements(game.player):
        if not rivals.is_empty() and _distance_to_any(city.tile, rivals) <= _warning_range(game):
            _muster(game, city.tile)

# Compare interventions with the value of continuing normal play. A complete
# Crown has its own planner. Never read a remembered city's current defenders.
static func _response(game: GameState, army: Dictionary, visited: Dictionary) -> Dictionary:
    var p := game.player
    var difficulty := game.ai_difficulty(p)
    var hard := difficulty == AiDifficulty.HARD
    var home: Vector2i = game.factions[p].capital.tile
    var cities := game.owned_settlements(p)
    var candidates := []
    # A newly recovered last city cannot recruit during occupation. Avoid
    # repeatedly trading its empty gate for a pickup in the same turn.
    if cities.size() == 1 and cities[0].tile == army.tile and cities[0].occupation_turns > 0 \
            and cities[0].garrison.is_empty():
        candidates.append({"tile": army.tile, "score": 31, "guard": true})
    for enemy in _visible_rivals(game):
        for city in cities:
            var distance := _range(city.tile, enemy)
            if distance > _warning_range(game):
                continue
            var critical: bool = city.tile == home or cities.size() == 1
            var urgency := (30 if critical else 21) - distance
            if _can_win(game, enemy) and game.settlement_at(enemy).is_empty():
                candidates.append({"tile": enemy, "score": urgency + 10})
            if critical or distance <= DEFENSE_RANGE:
                candidates.append({"tile": city.tile, "score": urgency, "guard": true})
    for city in game.settlements():
        var owner := game.scouted_settlement_owner(p, city)
        if owner <= 0 or owner == p:
            continue
        var gate: Vector2i = city.tile
        var lost: bool = gate == home or game.factions[p].captured_settlements.has(gate)
        var visible := game.tile_visibility(p, gate) == Visibility.VISIBLE
        if difficulty == AiDifficulty.EASY and not lost:
            continue
        if not visible and not lost:
            continue
        var score := 22 if lost else 16
        if visible:
            var estimate := game.observed_estimate(p, gate)
            if estimate == "Undefended":
                score += 10 if hard else 6
            elif difficulty == AiDifficulty.EASY or not _can_win(game, gate):
                continue
        if cities.is_empty():
            score += 12
        candidates.append({"tile": gate, "score": score})
    if candidates.is_empty():
        return {}
    var progress := game.victory_progress(p)
    var threshold := 17 if progress.relics + 1 == progress.total_relics else 12
    var best := {}
    var plan := game._movement_plan(p)
    for candidate: Dictionary in candidates:
        var target: Vector2i = candidate.tile
        var guarding: bool = candidate.get("guard", false)
        var distance := _range(army.tile, target) >> 1
        var score: int = candidate.score - (mini(distance, 12) if cities.is_empty() else distance)
        if score <= threshold:
            continue
        var order := _approach(game, plan, target, guarding, visited)
        if not order.is_empty():
            threshold = score
            best = order
    return best

static func _rival_forges(game: GameState) -> bool:
    return game.factions.keys().any(func(id: int) -> bool: return id != game.player and game.is_forging(id))

## Hard takes even fights. On Extra Small an army that carries a Crown Relic does not: the winner of an even fight has
## hardly any troops left and loses the relic to the next army (#957). Once a rival forges the Crown, everything is at stake.
static func _dares(game: GameState) -> bool:
    if game.ai_difficulty(game.player) != AiDifficulty.HARD:
        return false
    return game.scenario_id != GameState.EXTRA_SMALL \
        or _rival_forges(game) \
        or not game.selected_army(game.player).get("heroes", []).any(func(hero: Dictionary) -> bool:
            return not game.carried_crown_relics(hero).is_empty())

static func _can_win(game: GameState, target: Vector2i) -> bool:
    var estimate := game.observed_estimate(game.player, target)
    return estimate in ["Favorable", "Undefended"] or (estimate == "Even" and _dares(game))

# End on the gate when defending. For an attack, price the last step as
# well as the approach so we don't walk around to the wrong side of a wall.
static func _approach(game: GameState, plan: GameState.MovementPlan, target: Vector2i, guard: bool, visited: Dictionary) -> Dictionary:
    var best := {}
    var cost := 2147483647
    for offset: Vector2i in ([Vector2i.ZERO] if guard else Movement.DIRECTIONS):
        var tile := target + offset
        var strike := 0 if guard else Movement.step_cost(plan.terrain, tile, target, plan.flies, plan.relief, plan.access)
        if not guard and strike <= 0:
            continue
        if tile == plan.source:
            return {"hold": guard or strike > plan.remaining, "attack": target}
        if visited.has(tile) or plan.closed_to(tile):
            continue
        var route := plan.route(tile)
        if route.is_empty():
            plan.survey()
        # A rival on the way is worth the walk only when beating it is; a neutral group never is.
        if route.is_empty() or route.today == 0 or visited.has(route.stops.front().tile) \
                or route.encounters.any(func(foe: Vector2i) -> bool: return not _is_rival_army(game, foe) or not _can_win(game, foe)):
            continue
        if route.cost + strike < cost:
            cost = route.cost + strike
            best = {"move": tile, "guard": guard}
    return best

# A lone replacement can take a detachment instead of walking out unarmed.
# Keep the gate guard intact under pressure; combine adjacent reserves there.
static func _form_column(game: GameState, army_id: int) -> void:
    var p := game.player
    var army := game.selected_army(p)
    var city := game.managed_settlement(p)
    if city.is_empty():
        return
    var rivals := _visible_rivals(game)
    if not rivals.is_empty() and _distance_to_any(city.tile, rivals) <= _warning_range(game):
        for other in game.adjacent_transfer_armies(p):
            var reserve: Dictionary = game.factions[p].armies[other]
            var proposal := game.preview_merge(p, other, army_id)
            if reserve.movement_spent.x == 0 and proposal.available and game.actions.status(game, p).blocked == "":
                game.merge(p, other, army_id, proposal)
        return
    if not army.troops.is_empty() and game.ai_difficulty(p) != AiDifficulty.HARD:
        return
    var limit := mini(game.leadership(army), Movement.leadership_used(army.troops) + _deployable(game, city))
    for troop: String in city.garrison.keys():
        var count := mini(_garrison_share(army.troops, city.garrison, troop, limit), game.room_for(army, troop))
        if count > 0:
            game.transfer_at_capital(p, troop, count, true)

# Preserve a core guard after the opening expedition, even before a rival is visible.
static func _deployable(game: GameState, city: Dictionary) -> int:
    var used := Movement.leadership_used(city.garrison)
    if _holds_capital(game) and game.day > 1 and city.tile == game.factions[game.player].capital.tile:
        return maxi(0, used - HOME_GUARD)
    if _presses(game) and game.day > 1 and city.tile == game.factions[game.player].capital.tile:
        return maxi(0, used - CAPITAL_RESERVE)
    return used

## How many of a garrison's troops join an army with these troops: at most half, and an army that has troops leaves
## small groups and slower troops where they are.
static func _garrison_share(troops: Dictionary, garrison: Dictionary, troop: String, capacity: int) -> int:
    if not troops.is_empty() and (garrison[troop] < 8 \
            or Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT < Movement.allowance(troops)):
        return 0
    var spare := capacity - Movement.leadership_used(troops)
    return maxi(0, mini(garrison[troop] >> 1, floori(float(spare) / Movement.TROOPS[troop].leadership)))

## An army with fewer troops than this goes to a city for more; 0 where the rival never does.
static func _field_minimum(game: GameState) -> int:
    if game.scenario_id == GameState.EXTRA_SMALL:
        return HOME_FIELD_MINIMUM if _holds_capital(game) and game.day >= HOME_GUARD_DAY else 0
    return 0 if game.ai_difficulty(game.player) == AiDifficulty.EASY else FIELD_MINIMUM

static func _regrouping(game: GameState, army: Dictionary) -> bool:
    if Movement.leadership_used(army.troops) >= _field_minimum(game):
        return false
    var city := game.managed_settlement(game.player)
    if city.is_empty() or not city.production.has("spearmen") or GameState.Economy.is_occupied(city):
        return false
    # Under siege, the guard stays behind the walls. Keep its commander there too.
    return army.troops.is_empty() or not _settlement_threatened(game, city.tile)

# After immediate threats, route depleted forces back to a recruiting gate.
# Use known routes only and leave Crown commitments to the dedicated planner.
static func _return_for_troops(game: GameState, army: Dictionary, visited: Dictionary) -> Dictionary:
    if Movement.leadership_used(army.troops) >= _field_minimum(game):
        return {}
    var nearest := NO_TARGET
    var distance := 2147483647
    for city in game.owned_settlements(game.player):
        if GameState.Economy.is_occupied(city) or not city.production.has("spearmen"):
            continue
        var steps := _range(army.tile, city.tile)
        if steps < distance:
            nearest = city.tile
            distance = steps
    if nearest == NO_TARGET or nearest == army.tile:
        return {}
    return _approach(game, game._movement_plan(game.player), nearest, true, visited)

static func _play_army(game: GameState, army_id: int) -> void:
    _level_up(game)
    if _mobilize(game):
        return
    _form_column(game, army_id)
    _post_guard(game, army_id)
    if _commands_home(game, army_id):
        _hold_home(game)
        return
    var visited := {}
    for _action in range(24):
        var army := game.selected_army(game.player)
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING or army.is_empty() \
                or game.army_id_at(game.player, army.tile) != army_id:
            return
        if not visited.has(army.tile):
            _recruit_local(game)
            if not visited.is_empty() and _presses(game):
                _form_column(game, army_id)
                army = game.selected_army(game.player)
            # A depleted army at a recruiting gate can wait for production.
            if _regrouping(game, army):
                return
        if game.collect_loot(game.player) and game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
            return
        _claim_here(game, army)
        _staff_watch(game, army)
        # Digging requires a fresh turn. Hold the site after arrival.
        if army.tile == game.revealed_burial_tile(game.player):
            return
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING or game.movement_left(game.player) == 0:
            return
        visited[army.tile] = true
        var order := _response(game, army, visited)
        if order.is_empty():
            order = _return_for_troops(game, army, visited)
        if order.is_empty() and _missing_guard(game, army_id) > 0:
            var gate: Vector2i = game.factions[game.player].capital.tile
            if army.tile == gate:
                return
            order = _approach(game, game._movement_plan(game.player), gate, true, visited)
        if order.get("hold", false):
            return
        if order.has("move"):
            var before: Vector2i = army.tile
            var arrived := _walk(game, order.move)
            if arrived == before or (order.guard and arrived == order.move):
                return
            continue
        if order.has("attack"):
            var target: Vector2i = order.attack
            var p := game.player
            if game.can_attack_settlement(p, target) \
                    and _attacked(army.tile, target, "settlement", game.attack_settlement(p, target)):
                continue
            if game.can_attack_army(p, target) and _attacked(army.tile, target, "army", game.attack_army(p, target)):
                continue
        if _engage_neighbor(game, army.tile):
            continue
        var start: Vector2i = army.tile
        if game.ai_difficulty(game.player) == AiDifficulty.HARD and _clear_watch(game, army):
            continue
        if _presses(game):
            var campaign := _campaign_order(game, army_id, visited)
            if campaign.get("hold", false):
                return
            if campaign.has("join"):
                if not _join(game, army_id, campaign.join):
                    return
                continue
            if campaign.has("move"):
                if _walk(game, campaign.move) == start and game.last_interceptions.is_empty():
                    return
                continue
        var next := _movement_destination(game, army, visited)
        if next == NO_TARGET or _walk(game, next) == start:
            return

## A Hard rival on Extra Small holds its capital before it goes out (#957). The other maps have a guard of their own.
## While a rival forges the Crown there is one day to stop it, and every army goes.
static func _holds_capital(game: GameState) -> bool:
    return game.scenario_id == GameState.EXTRA_SMALL and game.ai_difficulty(game.player) == AiDifficulty.HARD \
        and game.factions[game.player].capital.owner == game.player and not _rival_forges(game)

## No rival army in sight that could reach the capital soon.
static func _capital_quiet(game: GameState) -> bool:
    var rivals := _visible_rivals(game)
    return rivals.is_empty() or _distance_to_any(game.factions[game.player].capital.tile, rivals) > _warning_range(game)

## The leadership of troops the capital lacks while this army is away. Other armies at the gate count.
static func _missing_guard(game: GameState, army_id: int) -> int:
    if not _holds_capital(game) or game.day < HOME_GUARD_DAY:
        return 0
    var home: Dictionary = game.factions[game.player].capital
    var guard := Movement.leadership_used(home.garrison)
    for id: int in game.army_ids_at(game.player, home.tile):
        if id != army_id:
            guard += Movement.leadership_used(game.factions[game.player].armies[id].troops)
    return maxi(0, HOME_GUARD - guard)

## A large army at a quiet capital leaves the missing guard behind instead of staying there as a whole.
static func _post_guard(game: GameState, army_id: int) -> void:
    var missing := _missing_guard(game, army_id)
    var p := game.player
    var army := game.selected_army(p)
    if missing == 0 or army.tile != game.factions[p].capital.tile or not _capital_quiet(game) \
            or Movement.leadership_used(army.troops) - missing < GUARD_FIELD_FORCE:
        return
    # Archers for half of it: Spearmen alone hold for a while, but do not win.
    for troop: String in ["archers", "spearmen", "cavalry"]:
        var size: int = Movement.TROOPS[troop].leadership
        var wanted := ceili(missing / 2.0) if troop == "archers" else missing
        var count := mini(army.troops.get(troop, 0) >> 1, ceili(float(wanted) / size))
        if count > 0 and game.transfer_at_capital(p, troop, count, false):
            missing -= count * size
        if missing <= 0:
            return

## Of several armies at the capital the one with the lowest leadership limit, then the fewest troops, leads its defense (#901); the others go.
## Later it goes too when it is a field force and the guard is complete without it, or the best army would sit there for good.
static func _commands_home(game: GameState, army_id: int) -> bool:
    if not _holds_capital(game):
        return false
    var armies: Dictionary = game.factions[game.player].armies
    var gate: Vector2i = game.factions[game.player].capital.tile
    if armies.size() < 2 or armies[army_id].tile != gate:
        return false
    if game.day >= HOME_RELEASE_DAY and _missing_guard(game, army_id) == 0 and _capital_quiet(game) \
            and Movement.leadership_used(armies[army_id].troops) >= GUARD_FIELD_FORCE:
        return false
    var rank := func(id: int) -> Array:
        return [game.leadership(armies[id]), Movement.leadership_used(armies[id].troops), id]
    var own: Array = rank.call(army_id)
    return not game.army_ids_at(game.player, gate).any(func(id: int) -> bool: return rank.call(id) < own)

## The commander recruits, uses what is at the gate and beats a clearly weaker army beside it. The winner of
## a battle takes the loser's square, so it strikes only when it can also step back to the gate today without meeting another enemy.
static func _hold_home(game: GameState) -> void:
    var p := game.player
    _recruit_local(game)
    if game.collect_loot(p) and game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        return
    var army := game.selected_army(p)
    _claim_here(game, army)
    var gate: Vector2i = army.tile
    var plan := game._movement_plan(p)
    for direction: Vector2i in Movement.DIRECTIONS:
        var tile := gate + direction
        if not game.can_attack_army(p, tile) or not game.attack_estimate(p, tile) in ["Favorable", "Undefended"] \
                or not game.known_interceptors(p, tile).is_empty() \
                or game.known_interceptors(p, gate).any(func(foe: Vector2i) -> bool: return foe != tile):
            continue
        var back := Movement.step_cost(plan.terrain, tile, gate, plan.flies, plan.relief, plan.access)
        var out := Movement.step_cost(plan.terrain, gate, tile, plan.flies, plan.relief, plan.access)
        if back <= 0 or out + back > plan.remaining:
            continue
        if _attacked(gate, tile, "army", game.attack_army(p, tile)) \
                and game.campaign_outcome == GameState.CampaignOutcome.ONGOING and game.selected_army(p).get("tile", gate) == tile:
            _walk(game, gate)
        return

# Trade one scouting turn for a full ranged batch only at a quiet home
# gate. An immediate objective or an army too full to benefit goes first.
static func _mobilize(game: GameState) -> bool:
    var p := game.player
    var hard := _presses(game)
    if game.day != 1 or (not hard and game.ai_difficulty(p) != AiDifficulty.NORMAL) or not _visible_rivals(game).is_empty():
        return false
    var army := game.selected_army(p)
    var home: Vector2i = game.factions[p].capital.tile
    var line: Dictionary = GameState.Production.LINES.archers
    var spare := game.leadership(army) - Movement.leadership_used(army.troops)
    var batch_space: int = line.batch * Movement.TROOPS.archers.leadership
    var budget: int = game.factions[p].gold + game.daily_income(p)
    var cost: int = GameState.Construction.BUILDINGS[line.building].cost + line.price * line.batch
    if army.tile != home or not game.construction_restriction(p, home, line.building).is_empty() \
            or spare < batch_space or budget < cost:
        return false
    # Normal explores when there is no known opposition.
    if not hard and not game.scouted_landmarks(p).values().any(func(marker: Dictionary) -> bool: return marker.hostile):
        return false
    # Extra Small was balanced with the hero's own sight: there, what only the walls see (#922) can wait a day.
    var sight: int = GameState.Heroes.highest(army.heroes, "scouting") if game.scenario_id == GameState.EXTRA_SMALL else game.map_size.x + game.map_size.y
    for goal: Dictionary in _scouted_goals(game):
        if goal.priority > 7 and _range(home, goal.tile) <= sight:
            return false
    if not game.start_construction(p, home, line.building):
        return false
    # Hard can spare half its guard even when moving second.
    if hard or game.first_player() == p:
        var guard: int = game.factions[p].capital.garrison.get("spearmen", 0)
        var quantity := mini(guard >> 1, floori(float(spare - batch_space) / Movement.TROOPS.spearmen.leadership))
        if quantity > 0:
            game.transfer_at_capital(p, "spearmen", quantity, true)
    return true

static func _recruit_local(game: GameState) -> void:
    var tile: Vector2i = game.selected_army(game.player).tile
    for troop: String in ARMY_RECRUITS:
        var limit := game.recruitment_limit(game.player, tile, troop, true)
        if limit > 0:
            game.recruit_troops(game.player, tile, troop, limit, true)

## On Extra Small troops are scarce: a Hard hero who leads far fewer than the limit allows learns to fight (#957).
## On larger maps that left heroes unable to lead the troops of a long campaign (#961).
static func _level_choices(game: GameState, hero_id: int) -> Array:
    if game.scenario_id == GameState.EXTRA_SMALL and game.ai_difficulty(game.player) == AiDifficulty.HARD:
        for army: Dictionary in game.factions[game.player].armies.values():
            if army.heroes.any(func(hero: Dictionary) -> bool: return hero.id == hero_id) \
                    and Movement.leadership_used(army.troops) * 10 < game.leadership(army) * 7:
                return FIGHTING_CHOICES
    return LEVEL_CHOICES

static func _level_up(game: GameState) -> void:
    for hero: Dictionary in game.level_up_heroes(game.player):
        for _level in range(GameState.Heroes.MAX_LEVEL - 1):
            var offered: Array = hero.get("level_options", [])
            if offered.is_empty():
                break
            var advanced := false
            for attribute: String in _level_choices(game, hero.id):
                if offered.has(attribute) and game.level_up_hero(game.player, hero.id, hero.level + 1, attribute):
                    advanced = true
                    break
            if not advanced:
                break

static func _claim_here(game: GameState, army: Dictionary) -> void:
    var faction_id := game.player
    for option: Dictionary in game.resurrection_options(faction_id):
        if option.restriction.is_empty():
            game.resurrect_hero(faction_id, option.id)
    if game.ai_difficulty(faction_id) != AiDifficulty.EASY and not game.chest_rewards(faction_id).is_empty():
        if not (_presses(game) and _trains(game, army) \
                and game.claim_chest(faction_id, GameState.ChestReward.EXPERIENCE, army.heroes.front().id)):
            game.claim_chest(faction_id, GameState.ChestReward.GOLD)
    var hero: Dictionary = army.heroes.front()
    if not game.available_artifact(faction_id).is_empty():
        game.collect_artifact(faction_id, hero.id)
    if army.tile == game.known_forge_tile(faction_id):
        for carrier: Dictionary in army.heroes:
            for relic: String in carrier.equipment.values() + carrier.backpack:
                if game.can_forge_crown(faction_id, carrier.id, relic) and game.forge_crown(faction_id, carrier.id, relic):
                    return
    game.visit_with_all(faction_id)
    if army.tile == game.revealed_burial_tile(faction_id) and game.can_excavate(faction_id):
        game.start_excavation(faction_id, hero.id)

static func _engage_neighbor(game: GameState, from: Vector2i) -> bool:
    var faction_id := game.player
    var difficulty := game.ai_difficulty(faction_id)
    var defensive := difficulty == AiDifficulty.EASY
    var directions: Array = Movement.DIRECTIONS
    if difficulty == AiDifficulty.HARD:
        directions = _rival_first_directions(game, from)
    for direction: Vector2i in directions:
        var tile := from + direction
        var estimate := game.attack_estimate(faction_id, tile)
        var acceptable := estimate == "Favorable" or (estimate == "Even" and _dares(game))
        if game.can_attack_settlement(faction_id, tile):
            if estimate == "Undefended" or (acceptable and (not defensive or game.settlement_at(tile).owner == 0)):
                return _attacked(from, tile, "settlement", game.attack_settlement(faction_id, tile))
        if acceptable and game.can_attack_army(faction_id, tile) \
                and (not defensive or _threatens_settlement(game, tile)):
            return _attacked(from, tile, "army", game.attack_army(faction_id, tile))
        if not game.can_attack_neutral(faction_id, tile):
            continue
        var offer := game.neutral_offer(faction_id, tile)
        if not offer.is_empty() and offer.restriction.is_empty() and (offer.price == 0 \
                or (not defensive and game.is_computer_turn() and game.factions[faction_id].gold >= offer.price + 200)):
            return game.accept_neutral_offer(faction_id, tile)
        if estimate == "Favorable":
            return _attacked(from, tile, "neutral", game.attack_neutral(faction_id, tile))
    return false

static func _rival_first_directions(game: GameState, from: Vector2i) -> Array[Vector2i]:
    var rivals: Array[Vector2i] = []
    var others: Array[Vector2i] = []
    for direction: Vector2i in Movement.DIRECTIONS:
        var tile := from + direction
        if game.can_attack_army(game.player, tile) or (game.can_attack_settlement(game.player, tile)
                and game.settlement_at(tile).owner != 0):
            rivals.append(direction)
        else:
            others.append(direction)
    rivals.append_array(others)
    return rivals

static func _threatens_settlement(game: GameState, tile: Vector2i) -> bool:
    for settlement: Dictionary in game.owned_settlements(game.player):
        if _range(settlement.tile, tile) <= DEFENSE_RANGE:
            return true
    return false

static func _is_rival_army(game: GameState, tile: Vector2i) -> bool:
    return game.army_faction_seen(game.player, tile) != 0

static func _meets_stronger_rival(game: GameState, route: Dictionary) -> bool:
    return route.encounters.any(func(foe: Vector2i) -> bool: return _is_rival_army(game, foe) and not _can_win(game, foe))

# Stepping beside a rival is an attack, so it takes the same odds as one.
static func _declines(game: GameState, tile: Vector2i) -> bool:
    if not _is_rival_army(game, tile):
        return game.observed_estimate(game.player, tile) == "Risky"
    return not _can_win(game, tile) \
        or (game.ai_difficulty(game.player) == AiDifficulty.EASY and not _threatens_settlement(game, tile))

static func _movement_destination(game: GameState, army: Dictionary, visited: Dictionary,
        seek_forge := false) -> Vector2i:
    var plan := game._movement_plan(game.player)
    if plan == null:
        return NO_TARGET
    var area := plan.costs()
    # Don't send a depleted replacement through a known losing ambush.
    # Exclude the whole zone, not just one attempted destination.
    # The search for the Forge braves neutral groups, but never carries the relics to a stronger rival.
    var refuses := func(foe: Vector2i) -> bool:
        return _declines(game, foe) if not seek_forge else _is_rival_army(game, foe) and not _can_win(game, foe)
    var unsafe := {}
    for tile: Vector2i in area.zones:
        for guardian: Vector2i in area.zones[tile]:
            if not unsafe.has(guardian):
                unsafe[guardian] = refuses.call(guardian)
            if unsafe[guardian]:
                area.danger.erase(tile)
    # Range permits a shortcut through danger. Route execution can prefer a
    # safer detour whose first step costs more than today's remaining budget.
    # Only preview a chosen candidate, excluding each rejected tile once.
    var excluded := visited.duplicate()
    for _candidate in plan.terrain.size():
        var target := _choose_target(game, army, excluded, seek_forge, plan, area)
        if target == NO_TARGET or area.safe.has(target):
            return target
        var route := plan.route(target)
        if route.get("today", 0) > 0 and not route.encounters.any(refuses):
            return target
        excluded[target] = true
    return NO_TARGET

static func _choose_target(game: GameState, army: Dictionary, visited: Dictionary,
        seek_forge: bool, plan: GameState.MovementPlan, area: Dictionary) -> Vector2i:
    if seek_forge and (not area.safe.is_empty() or not area.danger.is_empty()):
        var frontier := _frontier_target(game, army, visited, plan, area)
        if frontier != NO_TARGET:
            return frontier
    var destinations: Dictionary = area.safe.duplicate()
    destinations.merge(area.danger)
    var goals: Array[Dictionary] = []
    # The map exposes a bag marker, never its contents. Use only legal stops in sight.
    if not seek_forge:
        var bag := NO_TARGET
        for tile: Vector2i in game.artifact_bags:
            if not destinations.has(tile) or visited.has(tile) \
                    or game.tile_visibility(game.player, tile) != Visibility.VISIBLE:
                continue
            if bag == NO_TARGET or destinations[tile] < destinations[bag] \
                    or (destinations[tile] == destinations[bag] and tile < bag):
                bag = tile
        if bag != NO_TARGET:
            return bag
        # Complete carriers instead use scouting value alone until the Forge comes into view.
        goals = _scouted_goals(game)
        # A visible losing fight is not a useful waypoint. Scouting may
        # still reveal a better approach or a weaker target later.
        goals = goals.filter(func(goal: Dictionary) -> bool:
            return game.observed_estimate(game.player, goal.tile) != "Risky")
        # Land on a free artifact before merely approaching a rival.
        var opening_hamlet := game.day <= 3 and goals.any(func(goal: Dictionary) -> bool:
            return game.tile_visibility(game.player, goal.tile) == Visibility.VISIBLE and game.hamlets.get(goal.tile, {}).get("owner", -1) == 0)
        var claim_artifact := game.ai_difficulty(game.player) == AiDifficulty.HARD or (game.day == 1 \
                and game.scenario_id != GameState.EXTRA_SMALL and game.ai_difficulty(game.player) == AiDifficulty.NORMAL)
        if claim_artifact and not opening_hamlet:
            var pickup := NO_TARGET
            for goal: Dictionary in goals:
                var site: Vector2i = goal.tile
                if not goal.get("pickup", false) or visited.has(site) or not area.safe.has(site):
                    continue
                if pickup == NO_TARGET or area.safe[site] < area.safe[pickup] or (area.safe[site] == area.safe[pickup] and site < pickup):
                    pickup = site
            if pickup != NO_TARGET:
                return pickup
        if not opening_hamlet:
            var tower := _nearby_watch(game, army, visited, area.safe)
            if tower != NO_TARGET:
                return tower
            var gold := _gold_in_passing(army.tile, goals, visited, area.safe)
            if gold != NO_TARGET:
                # A nearby permanent upgrade costing fewer steps beats a loose pile.
                for goal in goals:
                    if goal.get("upgrade", false) and not visited.has(goal.tile) and area.safe.get(goal.tile, 9999) < area.safe[gold]:
                        return goal.tile
                return gold
    var from: Vector2i = army.tile
    var sector := NO_TARGET if seek_forge else _expedition(game, army)
    var scout_radius := GameState.Heroes.highest(army.heroes, "scouting")
    var best := NO_TARGET
    var best_score := 0
    for tile: Vector2i in destinations:
        if tile == from or visited.has(tile):
            continue
        var score := _scouting_value(game, tile, scout_radius)
        if sector != NO_TARGET:
            var advance := _range(from, sector) - _range(tile, sector)
            if advance > 0:
                var offset := (tile - sector).abs()
                var drift := mini(offset.x, offset.y)
                score = maxi(score, 160 + advance * 3 - mini(8, drift))
        for goal: Dictionary in goals:
            var destination: Vector2i = goal.tile
            var delta := _range(from, destination) - _range(tile, destination)
            if delta > 0:
                score = maxi(score, 10 * goal.priority + delta)
        if score > best_score or (score == best_score and score > 0 and tile < best):
            best_score = score
            best = tile
    return best

## A gold pile this near is picked up on the way to anything else (#745).
const GOLD_DETOUR := 3

static func _gold_in_passing(from: Vector2i, goals: Array[Dictionary], visited: Dictionary, safe: Dictionary) -> Vector2i:
    var nearest := NO_TARGET
    for goal: Dictionary in goals:
        var tile: Vector2i = goal.tile
        if not goal.get("gold", false) or visited.has(tile) or not safe.has(tile) or _range(from, tile) > GOLD_DETOUR:
            continue
        if nearest == NO_TARGET or safe[tile] < safe[nearest] or (safe[tile] == safe[nearest] and tile < nearest):
            nearest = tile
    return nearest

# Re-observing explored ground can outscore genuine exploration indefinitely.
# Apply the existing scouting score only to tiles that reveal new ground.
# Otherwise advance on a least-cost known
# route to the nearest tile that reveals new ground, even several days away.
static func _frontier_target(game: GameState, army: Dictionary, visited: Dictionary,
        plan: GameState.MovementPlan, today: Dictionary) -> Vector2i:
    var radius := GameState.Heroes.highest(army.heroes, "scouting")
    var immediate := _new_sight_target(game, visited, radius, today.safe)
    if immediate != NO_TARGET:
        return immediate
    var known := plan.terrain
    if known.size() == game.map_size.x * game.map_size.y:
        return NO_TARGET
    var budget := known.size() * Movement.MAX_STEP_COST
    var routes := plan.costs(budget)
    var distant := _nearest_frontier(game.map_size, known, radius, visited, routes.safe)
    if distant != NO_TARGET and not today.safe.is_empty():
        var preview := plan.route(distant)
        if not preview.is_empty() and preview.today > 0:
            return distant
    immediate = _new_sight_target(game, visited, radius, today.danger)
    if immediate != NO_TARGET:
        return immediate
    distant = _nearest_frontier(game.map_size, known, radius, visited, routes.danger)
    return distant if plan.route(distant).get("today", 0) > 0 else NO_TARGET

static func _new_sight_target(game: GameState, visited: Dictionary, radius: int, today: Dictionary) -> Vector2i:
    var best := NO_TARGET
    var gain := 0
    for tile: Vector2i in today:
        if visited.has(tile):
            continue
        var score := _scouting_value(game, tile, radius, true)
        if score > gain or (score == gain and score > 0 and tile < best):
            gain = score
            best = tile
    return best

static func _nearest_frontier(size: Vector2i, known: Dictionary, radius: int,
        visited: Dictionary, costs: Dictionary) -> Vector2i:
    if costs.is_empty():
        return NO_TARGET
    var best := NO_TARGET
    # A summed-area table keeps a distant search linear in the map area
    # instead of rechecking the entire scouting square at every candidate.
    var stride := size.x + 1
    var unknown := PackedInt32Array()
    unknown.resize(stride * (size.y + 1))
    for y in size.y:
        var row := 0
        for x in size.x:
            row += int(not known.has(Vector2i(x, y)))
            unknown[(y + 1) * stride + x + 1] = unknown[y * stride + x + 1] + row
    var cheapest := 2147483647
    for tile: Vector2i in costs:
        if visited.has(tile) or costs[tile] > cheapest or (costs[tile] == cheapest and tile >= best):
            continue
        var left := maxi(0, tile.x - radius)
        var right := mini(size.x, tile.x + radius + 1)
        var top := maxi(0, tile.y - radius) * stride
        var bottom := mini(size.y, tile.y + radius + 1) * stride
        if unknown[bottom + right] - unknown[top + right] > unknown[bottom + left] - unknown[top + left]:
            best = tile
            cheapest = costs[tile]
    return best

# Scout distant sectors from our own starting corner. Never query enemy
# starts or unseen terrain. Once surveyed, resume ordinary scouting.
static func _expedition(game: GameState, army: Dictionary) -> Vector2i:
    var p := game.player
    var difficulty := game.ai_difficulty(p)
    if difficulty == AiDifficulty.EASY or game.scenario_id == GameState.EXTRA_SMALL:
        return NO_TARGET
    var hard := difficulty == AiDifficulty.HARD
    if game.day < (3 if hard else 9) or Movement.leadership_used(army.troops) < (20 if hard else 16):
        return NO_TARGET
    var home: Vector2i = game.factions[p].capital.tile
    # A reinforced column can revisit a previously sighted rival gate.
    # Its current defenses are evaluated only when back in sight.
    if Movement.leadership_used(army.troops) >= 40:
        var nearest := NO_TARGET
        var owners: Dictionary = game.factions[p].get("scouted_owners", {})
        for gate: Vector2i in owners:
            var last_seen: int = owners[gate]
            if last_seen <= 0 or last_seen == p or game.tile_visibility(p, gate) != Visibility.EXPLORED:
                continue
            if nearest == NO_TARGET or _range(army.tile, gate) < _range(army.tile, nearest):
                nearest = gate
        if nearest != NO_TARGET:
            return nearest
    var far := game.map_size - Vector2i.ONE - home
    var sectors := [Vector2i(far.x, home.y), Vector2i(home.x, far.y), far]
    if game.factions.size() == 2:
        sectors = [far, sectors[0], sectors[1]]
    elif game.factions[p].armies.keys().find(game.army_id_at(p, army.tile)) % 2 == 1:
        sectors = [sectors[1], sectors[0], far]
    for sector: Vector2i in sectors:
        if game.tile_visibility(p, sector) == Visibility.UNEXPLORED:
            return sector
    return NO_TARGET

static func _scouted_goals(game: GameState) -> Array[Dictionary]:
    var goals: Array[Dictionary] = []
    var faction_id := game.player
    var rival_priority: int = SETTLEMENT_TARGET_PRIORITY[game.ai_difficulty(faction_id)]
    var field_priority := rival_priority - 1
    var defensive := game.ai_difficulty(faction_id) == AiDifficulty.EASY
    var watches := game.known_towers(faction_id)
    for tower: Vector2i in watches:
        var info: Dictionary = watches[tower]
        if not info.surveyed and info.owner == 0 and not info.staffed:
            goals.append({"tile": tower, "priority": 5})
    # Scout visible gates for undefended openings once relics are in play.
    # A visible incursion takes precedence, without relaxing attack rules.
    if defensive and game.victory_progress(faction_id).relics > 0:
        rival_priority = 13
    var burial := game.revealed_burial_tile(faction_id)
    if burial != NO_TARGET:
        goals.append({"tile": burial, "priority": 16})
    for settlement in game.settlements():
        if settlement.owner != faction_id and game.tile_visibility(faction_id, settlement.tile) == Visibility.VISIBLE:
            var neutral_priority := 9
            if game.day <= 3 and game.ai_difficulty(faction_id) == AiDifficulty.NORMAL:
                neutral_priority = 11
            goals.append({"tile": settlement.tile, "priority": neutral_priority if settlement.owner == 0 else rival_priority})
    for rival_id: int in game.factions:
        if rival_id == faction_id:
            continue
        for enemy: Dictionary in game.factions[rival_id].armies.values():
            if game.tile_visibility(faction_id, enemy.tile) == Visibility.VISIBLE:
                var urgent: bool = (defensive and _threatens_settlement(game, enemy.tile)) \
                    or (game.is_forging(rival_id) and enemy.heroes.any(func(hero: Dictionary) -> bool: return not game.carried_crown_relics(hero).is_empty()))
                goals.append({"tile": enemy.tile, "priority": 18 if urgent else field_priority})
    if _presses(game):
        goals.append_array(_refill_goals(game))
    var landmarks := game.scouted_landmarks(faction_id)
    for tile: Vector2i in landmarks:
        var marker: Dictionary = landmarks[tile]
        # Consider visible recruitment markers without inspecting stock.
        if marker.get("reward_kind") == GameState.Landmark.RECRUITMENT \
                and game.tile_visibility(faction_id, tile) == Visibility.VISIBLE and _can_shop(game, tile):
            goals.append({"tile": tile, "priority": 6})
        match marker.kind:
            GameState.Landmark.ARTIFACT:
                goals.append({"tile": tile, "priority": 14 if marker.ultimate else 7,
                    "pickup": game.tile_visibility(faction_id, tile) == Visibility.VISIBLE
                        and not marker.hostile and not marker.guarded and not marker.has("known_guardians")})
            GameState.Landmark.FRAGMENT:
                if not game.has_fragment(faction_id, tile):
                    goals.append({"tile": tile, "priority": 10})
            GameState.Landmark.CHEST, GameState.Landmark.TOME:
                if not defensive:
                    goals.append({"tile": tile, "priority": 8})
            GameState.Landmark.GOLD:
                # Small change (#745): worth a detour, never a campaign. Guards only when the fight is clearly won.
                if not defensive and (not marker.hostile or game.observed_estimate(faction_id, tile) == "Favorable"):
                    var close := _range(game.selected_army(faction_id).tile, tile) <= DETOUR
                    goals.append({"tile": tile, "priority": 6 if close else 3, "gold": not marker.guarded})
            GameState.Landmark.IMPROVEMENT:
                # Extra Small keeps the behaviour its balance was measured with (#720).
                if game.scenario_id != GameState.EXTRA_SMALL and not marker.hostile and _improves(game, tile):
                    var near := _range(game.selected_army(faction_id).tile, tile) <= DETOUR
                    goals.append({"tile": tile, "priority": 8 if near else 5, "upgrade": near})
    return goals

## On Hard a rival keeps its armies full (#730). Extra Small keeps the behaviour its balance was measured with.
static func _presses(game: GameState) -> bool:
    return game.ai_difficulty(game.player) == AiDifficulty.HARD and game.scenario_id != GameState.EXTRA_SMALL

## One kingdom against one. With more rivals about, income counts for more.
static func _duels(game: GameState) -> bool:
    return _presses(game) and game.factions.size() == 2

## Own cities where the selected army would fill at least a fifth of its leadership.
static func _refill_goals(game: GameState) -> Array[Dictionary]:
    var goals: Array[Dictionary] = []
    var army := game.selected_army(game.player)
    if army.is_empty():
        return goals
    var capacity := game.leadership(army)
    if (capacity - Movement.leadership_used(army.troops)) * 5 < capacity:
        return goals
    var rivals := _visible_rivals(game)
    for city: Dictionary in game.owned_settlements(game.player):
        if city.tile != army.tile and not GameState.Economy.is_occupied(city) \
                and _refill_gain(game, army, city, rivals) * 5 >= capacity:
            goals.append({"tile": city.tile, "priority": 15 if _range(army.tile, city.tile) <= DETOUR else 9})
    return goals

## The leadership of the troops the army would leave the city with, by the rules of _recruit_local and _form_column.
static func _refill_gain(game: GameState, army: Dictionary, city: Dictionary, rivals: Array[Vector2i]) -> int:
    var capacity := game.leadership(army)
    var troops: Dictionary = army.troops.duplicate()
    var before := Movement.leadership_used(troops)
    var gold: int = game.factions[game.player].gold
    for troop: String in ARMY_RECRUITS:
        if not city.production.has(troop):
            continue
        var price: int = GameState.Production.LINES[troop].price
        var room := capacity - Movement.leadership_used(troops)
        var count := mini(city.production[troop].reserve,
            mini(floori(float(gold) / price), floori(float(room) / Movement.TROOPS[troop].leadership)))
        if count > 0:
            gold -= count * price
            troops[troop] = troops.get(troop, 0) + count
    if rivals.is_empty() or _distance_to_any(city.tile, rivals) > _warning_range(game):
        capacity = mini(capacity, Movement.leadership_used(troops) + _deployable(game, city))
        for troop: String in city.garrison:
            var count := _garrison_share(troops, city.garrison, troop, capacity)
            if count > 0:
                troops[troop] = troops.get(troop, 0) + count
    return Movement.leadership_used(troops) - before

## A place that improves the hero is worth a detour of this many squares, like a chest.
const DETOUR := 8

static func _improves(game: GameState, tile: Vector2i) -> bool:
    var heroes: Array = game.selected_army(game.player).get("heroes", [])
    return heroes.any(func(hero: Dictionary) -> bool: return not hero.get("visited_improvements", {}).has(tile))

static func _scouting_value(game: GameState, tile: Vector2i, radius: int, require_unknown := false) -> int:
    var gain := 0
    var finds_unknown := false
    for y in range(maxi(0, tile.y - radius), mini(game.map_size.y, tile.y + radius + 1)):
        for x in range(maxi(0, tile.x - radius), mini(game.map_size.x, tile.x + radius + 1)):
            var visibility := game.tile_visibility(game.player, Vector2i(x, y))
            if visibility == Visibility.UNEXPLORED:
                finds_unknown = true
                gain += 2
            elif visibility == Visibility.EXPLORED:
                gain += 1
    return gain if finds_unknown or not require_unknown else 0

static func _range(a: Vector2i, b: Vector2i) -> int:
    var delta := (a - b).abs()
    return maxi(delta.x, delta.y)

static func _develop_kingdom(game: GameState) -> void:
    var faction_id := game.player
    var cities := game.owned_settlements(faction_id)
    var hiring := cities.any(func(city: Dictionary) -> bool:
        return city.buildings.has("Tavern") or city.get("pending_construction", {}).get("building") == "Tavern")
    for settlement in cities:
        var tile: Vector2i = settlement.tile
        var standing_heroes := game.active_hero_count(faction_id)
        var home: bool = tile == game.factions[faction_id].capital.tile
        var unattended := home and game.day > 1 and standing_heroes > 0 and game.army_id_at(faction_id, tile) == 0
        if unattended and _presses(game):
            _muster(game, tile)
            # A fresh cavalry batch can defend the gate before the next spear cycle.
            for building in ["Stables", "City Walls"]:
                if game.construction_restriction(faction_id, tile, building).is_empty():
                    game.start_construction(faction_id, tile, building)
                    break
        var treasury: int = game.factions[faction_id].gold
        # Fund the ranged line before adding an unarmed second hero.
        var ready: bool = settlement.buildings.has("Archery Range") or game.ai_difficulty(faction_id) != AiDifficulty.HARD
        if unattended and _presses(game) and not _settlement_threatened(game, tile):
            ready = ready and _deployable(game, settlement) >= FIELD_MINIMUM
        if home and standing_heroes > 0 and settlement.buildings.has("Archery Range") and _holds_capital(game):
            # Archers behind City Walls come before a second hero.
            _muster(game, tile)
            if game.construction_restriction(faction_id, tile, "City Walls").is_empty():
                game.start_construction(faction_id, tile, "City Walls")
            treasury = game.factions[faction_id].gold
            ready = settlement.buildings.has("City Walls") or settlement.get("pending_construction", {}).get("building") == "City Walls"
        if standing_heroes == 0 or (treasury >= 750 and ready):
            var tavern := game.tavern_status(faction_id, tile)
            if not tavern.is_empty() and not tavern.candidates.is_empty() \
                    and game.hero_recruitment_restriction(faction_id, tile).is_empty():
                var new_army := game.army_id_at(faction_id, tile) == 0
                if game.recruit_hero(faction_id, tile, tavern.candidates.front().id) and new_army \
                        and game.scenario_id != GameState.EXTRA_SMALL and game.ai_difficulty(faction_id) != AiDifficulty.EASY:
                    var id := game.army_id_at(faction_id, tile)
                    if game.select_army(faction_id, id):
                        _form_column(game, id)
                        _recruit_local(game)
        if standing_heroes == 0 and not settlement.buildings.has("Tavern"):
            if game.construction_restriction(faction_id, tile, "Tavern").is_empty():
                game.start_construction(faction_id, tile, "Tavern")
            continue
        if not (unattended and _presses(game)) and (_settlement_threatened(game, tile) \
                or (unattended and game.ai_difficulty(faction_id) != AiDifficulty.EASY and game.army_id_at(faction_id, tile) == 0)):
            _muster(game, tile)
        # After losing the capital, rebuild a hiring point before the last
        # hero dies. Keep enough for a range and its first batch.
        if not hiring and standing_heroes < game.faction_hero_limit() and game.factions[faction_id].gold >= 800 \
                and game.construction_restriction(faction_id, tile, "Tavern").is_empty():
            hiring = game.start_construction(faction_id, tile, "Tavern")
            continue
        # A safe town can invest before unlocking another production line.
        if standing_heroes > 0 and not _settlement_threatened(game, tile) \
                and game.ai_difficulty(faction_id) != AiDifficulty.HARD \
                and game.construction_restriction(faction_id, tile, "Market").is_empty():
            game.start_construction(faction_id, tile, "Market")
            continue
        for building: String in (WAR_BUILD_ORDER if _duels(game) else BUILD_ORDER):
            if game.construction_restriction(faction_id, tile, building).is_empty():
                game.start_construction(faction_id, tile, building)
                break
        # Spend surplus on reserves before production hits its cap.
        if standing_heroes >= game.faction_hero_limit() and game.ai_difficulty(faction_id) != AiDifficulty.EASY \
                and game.factions[faction_id].gold >= 1000:
            _muster(game, tile)

static func _settlement_threatened(game: GameState, gate: Vector2i) -> bool:
    for rival: int in game.factions:
        if rival == game.player:
            continue
        for enemy: Dictionary in game.factions[rival].armies.values():
            if game.tile_visibility(game.player, enemy.tile) == Visibility.VISIBLE \
                    and _range(gate, enemy.tile) <= DEFENSE_RANGE:
                return true
    return false

# The visible site identifies its troop type. Do not inspect reserves remotely.
static func _can_shop(game: GameState, tile: Vector2i) -> bool:
    var army := game.selected_army(game.player)
    for troop: String in game.locations[tile].get("production", {}):
        if game.room_for(army, troop) > 0 \
                and GameState.Production.NEUTRAL_LINES[troop].price <= game.factions[game.player].gold:
            return true
    return false

static func _clear_watch(game: GameState, army: Dictionary) -> bool:
    for side: Vector2i in Movement.DIRECTIONS:
        var tile: Vector2i = army.tile + side
        if game.can_attack_tower(game.player, tile) \
                and game.observed_estimate(game.player, tile) == "Favorable":
            return _attacked(army.tile, tile, "tower", game.attack_tower(game.player, tile))
    return false

# Commit a small detachment from a surplus stack, never the last escort.
static func _staff_watch(game: GameState, army: Dictionary) -> void:
    var actor := game.player
    var watch := game.tower_garrison(actor, army.tile)
    if watch.is_empty() or watch.used > 0:
        return
    for unit in ["spearmen", "archers"]:
        var count: int = watch.available.get(unit, 0)
        if count >= 3:
            var posted := 2 if game.ai_difficulty(actor) == AiDifficulty.HARD and count >= 8 else 1
            game.transfer_at_tower(actor, army.tile, unit, posted, false)
            return

# Local detours only after emergency orders, favorable field attacks and relics.
static func _nearby_watch(game: GameState, army: Dictionary, visited: Dictionary, safe: Dictionary) -> Vector2i:
    var actor := game.player
    var towers := game.known_towers(actor)
    for tile: Vector2i in towers:
        var watch: Dictionary = towers[tile]
        if _range(army.tile, tile) > 3 or visited.has(tile):
            continue
        if watch.owner == 0 and not watch.staffed and not watch.surveyed and safe.has(tile):
            return tile
        if game.ai_difficulty(actor) != AiDifficulty.HARD or not watch.staffed or watch.owner == actor:
            continue
        var entry: Vector2i = tile + watch.approach
        if not visited.has(entry) and safe.has(entry) and game.observed_estimate(actor, tile) == "Favorable":
            return entry
    return NO_TARGET

# The Hard campaign plan (#908), on every map but Extra Small: gather what lies free around the own cities, raise one
# champion, take the villages, join forces, and only then march. It reads what a player could read: the known map, the
# markers on it and estimates of what is in sight. Threats and clear chances (_response) come before it. It keeps no
# memory, so a loaded campaign goes on in the same way.

## How far from an own city the champion gathers and explores before it marches; the others go farther.
const REALM_RANGE := 18
const EXPLORE_RANGE := 13
const HELPER_RANGE := 6
## Goals this many days away are still compared.
const PLAN_DAYS := 3
## What a goal is worth, in movement units of detour.
const WORTH := {"artifact": 40, "tome": 48, "chest": 40, "gold": 8, "upgrade": 40, "fragment": 16,
    "village": 96, "fight": 48}
## Troops, in leadership, before the champion goes to see a village or a guarded relic that is out of sight.
const VILLAGE_FORCE := 75
const RELIC_FORCE := 45
## Troops, in leadership, that make an army ready to march: more with every day, as rivals grow too.
const MARCH_FORCE := 60
const MARCH_FORCE_DAILY := 2
## On the way, this far from every own city, two thirds of that keep it marching.
const MARCH_RANGE := 10
## An army this full marches in any case.
const MARCH_PERCENT := 90
## How far ahead the search for a rival city looks, and what it expects a square of unknown ground to cost.
const SEARCH_DAYS := 6
const SEARCH_STEP := 6
const SEARCH_STRIDE := 24
## A way counts this many times for an army that is ready to march, or it would gather at home while the rival recovers (#959).
const MARCH_DETOUR := 3
## Armies this near to each other and to a gate too strong for one of them join, unless a weaker city is in sight.
const SIEGE_RANGE := 8
## Against a single kingdom the champion meets other armies this near before it marches (#965).
const MUSTER_RANGE := 20
## What a chest, tome or relic is worth to an army ready to march against a single kingdom: not quite half a day of its way.
const MARCH_FINDS := 50
## With troops worth this much its champion leaves at once, past villages and recruits: the rival is weakest early (#965).
const STRIKE_FORCE := 110
## After this day villages and recruits count again: the early blow has landed or failed.
const STRIKE_DAYS := 14
## Fresh troops, in leadership, that are worth a way to a city.
const REFILL_LEAST := 12
## A marching army goes back for recruits that add at least one part in so many to it.
const DEPOT_SHARE := 3
## Once on the road a smaller part is enough: the recruits on offer change a little every day, and it would turn around.
const DEPOT_SHARE_ON_THE_ROAD := 4
## Up to this level a chest teaches the champion instead of paying the kingdom.
const TRAINING_LEVEL := 8

## The army of the hero with the highest leadership limit. It gets the experience and the reinforcements.
static func _champion(game: GameState) -> int:
    var armies: Dictionary = game.factions[game.player].armies
    var best := 0
    var most := Vector2i(-1, -1)
    for army_id: int in armies:
        var army: Dictionary = armies[army_id]
        var limit := 0
        for hero: Dictionary in army.heroes:
            limit = maxi(limit, GameState.HeroLanes.capacity(hero))
        var rank := Vector2i(limit, Movement.leadership_used(army.troops))
        if rank > most or (rank == most and army_id < best):
            most = rank
            best = army_id
    return best

## Experience first while the champion's limit, not the treasury, holds the army back.
static func _trains(game: GameState, army: Dictionary) -> bool:
    return game.army_id_at(game.player, army.tile) == _champion(game) and army.heroes.front().level < TRAINING_LEVEL \
        and Movement.leadership_used(army.troops) * 2 >= game.leadership(army)

static func _within(cities: Array[Dictionary], tile: Vector2i, reach: int) -> bool:
    return cities.any(func(city: Dictionary) -> bool: return _range(city.tile, tile) <= reach)

static func _ready_to_march(game: GameState, army: Dictionary, cities: Array[Dictionary]) -> bool:
    var used := Movement.leadership_used(army.troops)
    var needed := mini(MARCH_FORCE + MARCH_FORCE_DAILY * game.day, floori(game.leadership(army) * MARCH_PERCENT / 100.0))
    return used * 3 >= needed * (3 if _within(cities, army.tile, MARCH_RANGE) else 2)

## {"move": tile}, {"join": army}, {"hold": true}, or {} when it is time to march.
static func _campaign_order(game: GameState, army_id: int, visited: Dictionary) -> Dictionary:
    var p := game.player
    var cities := game.owned_settlements(p)
    if cities.is_empty() or game.victory_progress(p).relics == game.victory_progress(p).total_relics:
        return {}
    var army := game.selected_army(p)
    var plan := game._movement_plan(p)
    var near := _quiet_ways(plan, PLAN_DAYS)
    var leads := _champion(game) == army_id
    var champion: Dictionary = game.factions[p].armies[_champion(game)]
    var used := Movement.leadership_used(army.troops)
    # Every strong army marches, not only the champion's: one army alone does not finish a beaten rival (#959).
    var ready := _ready_to_march(game, army, cities)
    # Troops belong to the champion while there is room for them. Afterwards the others go on gathering.
    var joins: bool = not leads and champion.heroes.size() + army.heroes.size() <= GameState.ARMY_HERO_LIMIT \
        and used >= REFILL_LEAST and game.leadership(champion) - Movement.leadership_used(champion.troops) >= used
    var goals := _realm_goals(game, army, army_id, leads, ready, cities, plan, near)
    goals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return a.cost < b.cost or (a.cost == b.cost and a.tile < b.tile))
    var strikes := _strikes(game, army)
    for goal: Dictionary in goals:
        if strikes and not goal.get("find", false):
            continue
        if goal.has("siege"):
            var order := _approach(game, plan, goal.siege, false, visited)
            if not order.is_empty():
                return {"hold": true} if order.get("hold", false) else order
            continue
        if visited.has(goal.tile):
            continue
        # Whoever has somewhere to be only takes what is worth more than the way to it.
        if (joins or ready) and goal.cost > 0:
            break
        if _may_walk(game, plan, goal.tile, visited):
            return {"move": goal.tile}
    if joins:
        return {"join": _champion(game)}
    if ready and leads and _duels(game) and _within(cities, army.tile, MARCH_RANGE):
        var muster := _muster_order(game, plan, army_id, visited)
        if not muster.is_empty():
            return muster
    if ready:
        return _march(game, plan, army, cities, visited)
    var frontier := {}
    for city: Dictionary in cities:
        var reach := EXPLORE_RANGE + (0 if leads else HELPER_RANGE)
        var realm := Rect2i(city.tile - Vector2i.ONE * reach, Vector2i.ONE * (reach * 2 + 1))
        for tile: Vector2i in near:
            if realm.has_point(tile):
                frontier[tile] = near[tile]
    var unknown := _nearest_frontier(game.map_size, plan.terrain, GameState.Heroes.highest(army.heroes, "scouting"), visited, frontier)
    if unknown != NO_TARGET and _may_walk(game, plan, unknown, visited):
        return {"move": unknown}
    return _wait_in_city(game, plan, army, cities, visited)

static func _strikes(game: GameState, army: Dictionary) -> bool:
    return _duels(game) and game.day <= STRIKE_DAYS and Movement.leadership_used(army.troops) >= STRIKE_FORCE \
        and game.army_id_at(game.player, army.tile) == _champion(game)

## Before it leaves home, the champion's army meets each other one that adds at least a quarter to it and that it has room
## for: one attack with every hero and troop instead of one after the other (#965). The others come to it in any case.
static func _muster_order(game: GameState, plan: GameState.MovementPlan, army_id: int, visited: Dictionary) -> Dictionary:
    var p := game.player
    var armies: Dictionary = game.factions[p].armies
    var army: Dictionary = armies[army_id]
    var used := Movement.leadership_used(army.troops)
    var partner := 0
    for id: int in armies:
        var other: Dictionary = armies[id]
        var steps := _range(other.tile, army.tile)
        var troops := Movement.leadership_used(other.troops)
        if id == army_id or steps > MUSTER_RANGE or troops * 4 < used or troops > game.leadership(army) - used \
                or other.heroes.size() + army.heroes.size() > GameState.ARMY_HERO_LIMIT:
            continue
        if partner == 0 or steps < _range(armies[partner].tile, army.tile):
            partner = id
    if partner == 0:
        return {}
    # It does not turn back from a rival city that is nearer.
    var steps := _range(armies[partner].tile, army.tile)
    if game.settlements().any(func(city: Dictionary) -> bool:
            return _range(city.tile, army.tile) < steps and game.scouted_settlement_owner(p, city) not in [0, -1, p]):
        return {}
    if _range(armies[partner].tile, army.tile) <= 1:
        return {"join": partner} if game.preview_merge(p, army_id, partner).available else {}
    var order := _approach(game, plan, armies[partner].tile, false, visited)
    return order if order.has("move") else {}

## What the army can reach in so many days without a fight, and the cost.
static func _quiet_ways(plan: GameState.MovementPlan, days: int) -> Dictionary:
    return Movement.reachable(plan.terrain, plan.source, plan.allowance * days, plan.safe, plan.flies, plan.relief)

static func _may_walk(game: GameState, plan: GameState.MovementPlan, tile: Vector2i, visited: Dictionary) -> bool:
    var route := plan.route(tile)
    return route.get("today", 0) > 0 and not visited.has(route.stops.front().tile) \
        and not route.encounters.any(func(foe: Vector2i) -> bool: return game.observed_estimate(game.player, foe) != "Favorable")

## To the nearest rival city it has seen, or on into the unknown toward the far corners to find one. Before a city that
## is too strong the army waits until its own cities have many recruits for it, then fetches them.
static func _march(game: GameState, plan: GameState.MovementPlan, army: Dictionary, cities: Array[Dictionary],
        visited: Dictionary) -> Dictionary:
    var p := game.player
    var gates: Array[Vector2i] = []
    var barred := false
    var besieging := false
    for city: Dictionary in game.settlements():
        var owner := game.scouted_settlement_owner(p, city)
        if owner <= 0 or owner == p:
            continue
        if game.tile_visibility(p, city.tile) == Visibility.VISIBLE and not _can_win(game, city.tile):
            barred = true
            besieging = besieging or _range(army.tile, city.tile) <= SIEGE_RANGE
        else:
            gates.append(city.tile)
    gates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
        var near := _range(army.tile, a)
        var far := _range(army.tile, b)
        return near < far or (near == far and a < b))
    if besieging and not gates.any(func(gate: Vector2i) -> bool: return game.tile_visibility(p, gate) == Visibility.VISIBLE):
        var partner := _siege_partner(game, army)
        if partner != 0:
            return {"join": partner}
    if barred or (not gates.is_empty() and not _strikes(game, army)):
        # In sight of the gate and out of it, or the army would turn around every day.
        var depot := _depot(game, army, cities, DEPOT_SHARE if barred else DEPOT_SHARE_ON_THE_ROAD)
        if depot != NO_TARGET:
            var order := _approach(game, plan, depot, true, visited)
            if order.has("move"):
                return order
    for gate in gates:
        # From a gate too strong it does not leave for another out of sight: it would come back for this one.
        if barred and game.tile_visibility(p, gate) != Visibility.VISIBLE:
            continue
        var order := _approach(game, plan, gate, false, visited)
        if not order.is_empty():
            return {"hold": true} if order.get("hold", false) else order
    if barred:
        return {"hold": true}
    var sector := _expedition(game, army)
    if sector == NO_TARGET:
        return {}
    var ahead := _quiet_ways(plan, SEARCH_DAYS)
    for tile: Vector2i in ahead:
        # One stride instead of a new search after every square.
        ahead[tile] += _range(tile, sector) * SEARCH_STEP + (SEARCH_STRIDE if _range(tile, plan.source) < 3 else 0)
    var next := _nearest_frontier(game.map_size, plan.terrain, GameState.Heroes.highest(army.heroes, "scouting"), visited, ahead)
    return {"move": next} if next != NO_TARGET and _may_walk(game, plan, next, visited) else {}

## The nearest own city with so many recruits for the army that it is worth going back for them.
static func _depot(game: GameState, army: Dictionary, cities: Array[Dictionary], share: int) -> Vector2i:
    var rivals := _visible_rivals(game)
    var best := NO_TARGET
    for city: Dictionary in cities:
        if city.tile == army.tile or GameState.Economy.is_occupied(city) \
                or (best != NO_TARGET and _range(army.tile, city.tile) >= _range(army.tile, best)):
            continue
        if _refill_gain(game, army, city, rivals) * share >= Movement.leadership_used(army.troops):
            best = city.tile
    return best

## What the army could gain around the own cities, cheapest first after its worth.
static func _realm_goals(game: GameState, army: Dictionary, army_id: int, leads: bool, ready: bool, cities: Array[Dictionary],
        plan: GameState.MovementPlan, near: Dictionary) -> Array[Dictionary]:
    var p := game.player
    var goals: Array[Dictionary] = []
    var used := Movement.leadership_used(army.troops)
    var reach := REALM_RANGE + (0 if leads else HELPER_RANGE)
    var others: Array[Vector2i] = []
    for id: int in game.factions[p].armies:
        if id != army_id:
            others.append(game.factions[p].armies[id].tile)
    var landmarks := game.scouted_landmarks(p)
    var detour := MARCH_DETOUR if ready else 1
    var duels := _duels(game)
    var guarded := {}
    for tile: Vector2i in landmarks:
        var marker: Dictionary = landmarks[tile]
        var find: bool = duels and marker.kind in [GameState.Landmark.CHEST, GameState.Landmark.TOME, GameState.Landmark.ARTIFACT]
        # On the way to a single rival a find beside the road counts, however far from home (#965).
        if not _within(cities, tile, reach) and not (find and _range(army.tile, tile) <= DETOUR):
            continue
        if marker.hostile:
            var seen := game.tile_visibility(p, tile) == Visibility.VISIBLE
            var worth_a_look: bool = leads and used >= RELIC_FORCE and marker.kind == GameState.Landmark.ARTIFACT
            if game.observed_estimate(p, tile) == "Favorable" if seen else worth_a_look:
                if guarded.is_empty():
                    guarded = plan.costs(plan.allowance * PLAN_DAYS).danger
                var side := _cheapest_side(tile, guarded, plan.zones)
                if side != NO_TARGET:
                    goals.append({"tile": side, "cost": guarded[side] * detour - WORTH.fight})
            continue
        if not near.has(tile):
            continue
        var kind := _pickup_kind(game, tile, marker)
        if kind.is_empty() or (kind == "tome" and not leads):
            continue
        # Another army that is nearer gets it, but the champion does not leave experience to others.
        if not (leads and kind in ["tome", "chest"]) \
                and others.any(func(other: Vector2i) -> bool: return _range(other, tile) < _range(army.tile, tile)):
            continue
        goals.append({"tile": tile, "cost": near[tile] * detour - (MARCH_FINDS if ready and find else WORTH[kind]), "find": find})
    for city: Dictionary in game.settlements():
        if game.scouted_settlement_owner(p, city) != 0 or not _within(cities, city.tile, reach):
            continue
        var seen := game.tile_visibility(p, city.tile) == Visibility.VISIBLE
        if _can_win(game, city.tile) if seen else leads and used >= VILLAGE_FORCE:
            var side := _cheapest_side(city.tile, near)
            if side != NO_TARGET:
                goals.append({"tile": city.tile, "siege": city.tile, "cost": near[side] * detour - WORTH.village})
    # A small group of recruits is worth the way only while the army is still weak.
    if game.leadership(army) - used >= maxi(REFILL_LEAST, used >> 2):
        var rivals := _visible_rivals(game)
        for city: Dictionary in cities:
            if not near.has(city.tile) or GameState.Economy.is_occupied(city) \
                    or (ready and _range(army.tile, city.tile) > DETOUR):
                continue
            var gain := _refill_gain(game, army, city, rivals)
            if gain >= maxi(REFILL_LEAST, used >> 2):
                goals.append({"tile": city.tile, "cost": near[city.tile] - gain * 3})
    return goals

static func _pickup_kind(game: GameState, tile: Vector2i, marker: Dictionary) -> String:
    match marker.kind:
        GameState.Landmark.ARTIFACT:
            return "artifact"
        GameState.Landmark.TOME:
            return "tome"
        GameState.Landmark.CHEST:
            return "chest"
        GameState.Landmark.GOLD:
            return "gold"
        GameState.Landmark.IMPROVEMENT:
            return "upgrade" if _improves(game, tile) else ""
        GameState.Landmark.FRAGMENT:
            return "" if game.has_fragment(game.player, tile) else "fragment"
    return ""

## The nearest square beside `target`; with `zones`, one that only this group guards.
static func _cheapest_side(target: Vector2i, costs: Dictionary, zones := {}) -> Vector2i:
    var best := NO_TARGET
    for direction: Vector2i in Movement.DIRECTIONS:
        var tile := target + direction
        if costs.has(tile) and (zones.is_empty() or zones.get(tile, []) == [target]) and (best == NO_TARGET or costs[tile] < costs[best]):
            best = tile
    return best

## The nearest army with more troops that has room for these heroes, or 0. Of two equal armies the newer one joins.
static func _siege_partner(game: GameState, army: Dictionary) -> int:
    var armies: Dictionary = game.factions[game.player].armies
    var own := game.army_id_at(game.player, army.tile)
    var used := Movement.leadership_used(army.troops)
    var partner := 0
    for id: int in armies:
        var other: Dictionary = armies[id]
        var steps := _range(other.tile, army.tile)
        var troops := Movement.leadership_used(other.troops)
        if id == own or steps > SIEGE_RANGE or other.heroes.size() + army.heroes.size() > GameState.ARMY_HERO_LIMIT \
                or troops < used or (troops == used and id > own):
            continue
        if partner == 0 or steps < _range(armies[partner].tile, army.tile):
            partner = id
    return partner

static func _wait_in_city(game: GameState, plan: GameState.MovementPlan, army: Dictionary, cities: Array[Dictionary],
        visited: Dictionary) -> Dictionary:
    var nearest: Vector2i = cities.front().tile
    for city: Dictionary in cities:
        if _range(army.tile, city.tile) < _range(army.tile, nearest):
            nearest = city.tile
    if nearest == army.tile:
        return {"hold": true}
    var order := _approach(game, plan, nearest, true, visited)
    return order if order.has("move") else {"hold": true}

## Whether the army moved on. After a merge it is part of the champion's army.
static func _join(game: GameState, army_id: int, champion: int) -> bool:
    if _merge_into(game, champion):
        return false
    var armies: Dictionary = game.factions[game.player].armies
    if _range(armies[army_id].tile, armies[champion].tile) <= 1 or not _approach_army(game, army_id, armies[champion].tile):
        return false
    # At once when it gets there: out of sight of the gate it would turn back to it (#959). The way can also cost the army.
    return not (armies.has(army_id) and armies.has(champion) and _merge_into(game, champion))

static func _merge_into(game: GameState, army_id: int) -> bool:
    return game.actions.status(game, game.player).blocked == "" and game.merge_with_army(game.player, army_id)
