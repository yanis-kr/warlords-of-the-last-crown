extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const Access = Movement.TileAccess

# One ephemeral observation per query. No game reference or hidden location
# table is retained by the planner.
var terrain: Dictionary
var access: Dictionary
var safe: Dictionary
var zones := {}
var source: Vector2i
var flies: bool
var relief: int
var allowance: int
var remaining: int
var day: int
var army_id: int

func _init(known: Dictionary, occupancy: Dictionary, landmarks: Dictionary, army: Dictionary, today: int, selected_id: int) -> void:
    terrain = known
    access = occupancy
    source = army.tile
    flies = Movement.can_fly(army.troops)
    relief = Movement.terrain_relief(army.heroes)
    allowance = Movement.army_allowance(army)
    remaining = Movement.army_remaining(army)
    day = today
    army_id = selected_id
    safe = access.duplicate()
    var ids := landmarks.keys()
    ids.sort()
    for id: Vector2i in ids:
        if not landmarks[id].get("hostile", false):
            continue
        for direction in Movement.DIRECTIONS:
            var tile: Vector2i = id + direction
            if not terrain.has(tile) or tile == source or access.get(tile) == Access.BLOCKED:
                continue
            var air: bool = access.get(tile) == Access.WALL or not Movement.is_ground_passable(terrain, tile)
            if air and (not flies or not landmarks[id].flying):
                continue
            zones.get_or_add(tile, []).append(id)
            safe[tile] = Access.BLOCKED

func costs(budget := -1) -> Dictionary:
    if budget < 0:
        budget = remaining
    var clear := Movement.reachable(terrain, source, budget, safe, flies, relief)
    var danger := {}
    if not zones.is_empty():
        var possible := Movement.reachable(terrain, source, budget, access, flies, relief)
        for tile in possible:
            if not clear.has(tile):
                danger[tile] = possible[tile]
    return {"safe": clear, "danger": danger, "zones": zones, "remaining": remaining}

func route(goal: Vector2i) -> Dictionary:
    if not terrain.has(goal) or goal == source or access.get(goal) in [Access.BLOCKED, Access.WALL]:
        return {}
    var path := Movement.route(terrain, source, goal, safe, flies, relief)
    if path.is_empty() and not zones.is_empty():
        # Prefer a route that enters danger only at the intended destination.
        if zones.has(goal):
            var approach := safe.duplicate()
            if access.has(goal):
                approach[goal] = access[goal]
            else:
                approach.erase(goal)
            path = Movement.route(terrain, source, goal, approach, flies, relief)
        if path.is_empty():
            path = Movement.route(terrain, source, goal, access, flies, relief)
    if path.is_empty():
        return {}
    return _schedule(path)

func _schedule(path: Array[Vector2i]) -> Dictionary:
    var plan := {"path": [], "steps": [], "stops": [], "balances": [], "encounters": [],
        "army_id": army_id, "destination": path.back(), "start": source, "today": 0, "cost": 0, "day": day}
    var rest := source
    var balance := remaining
    var travel_day := day
    var previous := source
    var segment := []
    var segment_cost := 0
    for tile in path:
        var cost := Movement.step_cost(terrain, previous, tile, flies, relief, access)
        segment.append({"tile": tile, "cost": cost})
        segment_cost += cost
        previous = tile
        if access.get(tile) == Access.WALL:
            continue
        # Only enter a crossing if it can be completed, even when interception
        # is expected. Charge through the trigger, never through the fallback.
        if segment_cost > allowance:
            return {}
        if segment_cost > balance:
            plan.stops.append({"tile": rest, "day": travel_day})
            plan.balances.append(balance)
            travel_day += 1
            balance = allowance
        for step in segment:
            balance -= step.cost
            step.day = travel_day
            step.remaining = balance
            plan.cost += step.cost
            plan.path.append(step.tile)
            plan.steps.append(step)
            if travel_day == day:
                plan.today += 1
            if zones.has(step.tile):
                plan.encounters = zones[step.tile]
                if access.get(step.tile) != Access.WALL:
                    rest = step.tile
                break
        if not plan.encounters.is_empty():
            break
        rest = tile
        segment = []
        segment_cost = 0
    plan.stops.append({"tile": rest, "day": travel_day})
    plan.balances.append(balance)
    return plan
