extends RefCounted

const Heroes = preload("res://scripts/core/heroes.gd")

enum Terrain { GRASSLAND, ROAD, FOREST, HILLS, SWAMP, SNOW, MOUNTAINS, WATER }
enum TileAccess { STOP, BLOCKED, GATE, WALL }

# Metadata alongside tile access. An occupied gate retains its facing.
const GATE_FACING := "gate_facing"
const TOWER_APPROACH := "tower_approach"

const UNITS_PER_POINT := 4
const INDEPENDENT_HERO_POINTS := 12
const MAX_STEP_COST := 18
const GROUND_COSTS := [4, 2, 8, 8, 12, 8, 0, 0]
const TROOPS := {
    "spearmen": {"points": 8, "flies": false, "leadership": 1},
    "archers": {"points": 8, "flies": false, "leadership": 2},
    "cavalry": {"points": 16, "flies": false, "leadership": 3},
    "heavy_shooters": {"points": 6, "flies": false, "leadership": 12},
    "giant_eagles": {"points": 20, "flies": true, "leadership": 4},
    "wyverns": {"points": 20, "flies": true},
    "dragons": {"points": 20, "flies": true, "leadership": 70},
}
const DIRECTIONS := [
    Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
    Vector2i(-1, 0), Vector2i(1, 0),
    Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

static func allowance(army: Dictionary) -> int:
    var slowest := 0
    for troop: String in army:
        if army[troop] > 0:
            var points: int = TROOPS[troop].points
            slowest = points if slowest == 0 else mini(slowest, points)
    return (slowest if slowest > 0 else INDEPENDENT_HERO_POINTS) * UNITS_PER_POINT

static func army_allowance(army: Dictionary) -> int:
    return allowance(army.troops) + Heroes.highest(army.heroes, "movement_bonus") * UNITS_PER_POINT

static func army_remaining(army: Dictionary) -> int:
    var budget := army_allowance(army)
    if not army.has("troop_spent"):
        return remaining(budget, army.movement_spent)
    var bonus := Heroes.highest(army.heroes, "movement_bonus") * UNITS_PER_POINT
    var left := remaining(maxi(budget, INDEPENDENT_HERO_POINTS * UNITS_PER_POINT + bonus), army.movement_spent)
    for troop: String in army.troops:
        if army.troops[troop] <= 0:
            continue
        left = mini(left, remaining(TROOPS[troop].points * UNITS_PER_POINT + bonus, stack_spent(army, troop)))
    return left

## The shared value is the most tired hero. Keep individual fractions when heroes differ.
static func hero_fractions(army: Dictionary) -> Dictionary:
    var fractions := {}
    for hero: Dictionary in army.heroes:
        fractions[hero.id] = army.get("hero_spent", {}).get(hero.id, army.movement_spent)
    return fractions

static func set_heroes(army: Dictionary, fractions: Dictionary) -> void:
    var worst := Vector2i(0, 1)
    var members := {}
    for hero: Dictionary in army.heroes:
        var spent: Vector2i = fractions[hero.id]
        members[hero.id] = spent
        worst = greater_spent(worst, spent)
    army.movement_spent = worst
    if members.values().all(func(value: Vector2i) -> bool: return value == worst):
        army.erase("hero_spent")
    else:
        army.hero_spent = members

static func inherit_group(group: Dictionary, source: Dictionary) -> void:
    var stacks := {}
    for troop: String in group.troops:
        stacks[troop] = stack_spent(source, troop)
    set_heroes(group, hero_fractions(source))
    set_stacks(group, stacks)

static func stack_spent(army: Dictionary, troop: String) -> Vector2i:
    return army.get("troop_spent", {}).get(troop, army.movement_spent)

static func receive(stacks: Dictionary, army: Dictionary, troop: String, arriving: Vector2i) -> void:
    stacks[troop] = greater_spent(stack_spent(army, troop), arriving) if army.troops.get(troop, 0) > 0 else arriving

static func set_stacks(army: Dictionary, stacks: Dictionary) -> void:
    for troop: String in stacks.keys():
        if army.troops.get(troop, 0) <= 0 or stacks[troop] == army.movement_spent:
            stacks.erase(troop)
    if stacks.is_empty():
        army.erase("troop_spent")
    else:
        army.troop_spent = stacks

static func refresh(army: Dictionary) -> void:
    army.movement_spent = Vector2i(0, 1)
    army.erase("troop_spent")
    army.erase("hero_spent")

static func pay(army: Dictionary, cost: int) -> void:
    var stacks := {}
    if not army.troops.is_empty():
        var bonus := Heroes.highest(army.heroes, "movement_bonus") * UNITS_PER_POINT
        for troop: String in army.troops:
            stacks[troop] = _charge(stack_spent(army, troop), TROOPS[troop].points * UNITS_PER_POINT + bonus, cost)
    if army.has("hero_spent"):
        var fractions := hero_fractions(army)
        for id: int in fractions:
            fractions[id] = _charge(fractions[id], hero_budget(army), cost)
        set_heroes(army, fractions)
    else:
        army.movement_spent = spend(army, cost)
    set_stacks(army, stacks)

static func remaining(allowance_units: int, spent_fraction: Vector2i) -> int:
    @warning_ignore("integer_division")
    return allowance_units * (spent_fraction.y - spent_fraction.x) / spent_fraction.y

static func greater_spent(first: Vector2i, second: Vector2i) -> Vector2i:
    return first if first.x * second.y >= second.x * first.y else second

static func spend(army: Dictionary, cost: int) -> Vector2i:
    # Store the fraction exactly so composition swaps never compound rounding.
    return _charge(army.movement_spent, hero_budget(army), cost)

static func hero_budget(army: Dictionary) -> int:
    var budget := army_allowance(army)
    return maxi(budget, (INDEPENDENT_HERO_POINTS + Heroes.highest(army.heroes, "movement_bonus")) * UNITS_PER_POINT)

static func _charge(spent_fraction: Vector2i, budget: int, cost: int) -> Vector2i:
    var numerator := spent_fraction.x * budget + cost * spent_fraction.y
    var denominator := spent_fraction.y * budget
    var divisor := _greatest_common_divisor(numerator, denominator)
    @warning_ignore("integer_division")
    return Vector2i(numerator / divisor, denominator / divisor)

## The same points spent out of a larger allowance: what the allowance gained is free to use at once.
static func after_allowance_gain(spent_fraction: Vector2i, old_allowance: int, new_allowance: int) -> Vector2i:
    var numerator := spent_fraction.x * old_allowance
    var denominator := spent_fraction.y * new_allowance
    var divisor := _greatest_common_divisor(numerator, denominator)
    @warning_ignore("integer_division")
    return Vector2i(numerator / divisor, denominator / divisor)

static func _greatest_common_divisor(a: int, b: int) -> int:
    while b != 0:
        var remainder := a % b
        a = b
        b = remainder
    return a

static func leadership_used(troops: Dictionary) -> int:
    var used := 0
    for troop: String in troops:
        var leadership: int = TROOPS.get(troop, {}).get("leadership", 0)
        if typeof(troops[troop]) != TYPE_INT or troops[troop] < 0 or (troops[troop] > 0 and leadership == 0):
            return -1
        used += troops[troop] * leadership
    return used

static func can_fly(army: Dictionary) -> bool:
    var has_flyer := false
    for troop: String in army:
        if army[troop] <= 0:
            continue
        if not TROOPS[troop].flies:
            return false
        has_flyer = true
    return has_flyer

static func is_ground_passable(terrain: Dictionary, tile: Vector2i) -> bool:
    return _ground_cost(terrain, tile) > 0

static func terrain_relief(heroes: Array) -> int:
    var relief := 0
    for hero: Dictionary in heroes:
        if Heroes.milestone_bonus(hero, "forest_travel") > 0:
            relief |= 1 << Terrain.FOREST
        if Heroes.milestone_bonus(hero, "rough_travel") > 0:
            relief |= (1 << Terrain.HILLS) | (1 << Terrain.SWAMP) | (1 << Terrain.SNOW)
        if Heroes.milestone_bonus(hero, "wind_travel") > 0:
            relief |= (1 << Terrain.MOUNTAINS) | (1 << Terrain.WATER)
    return relief

## A Master of the Wild takes any army over mountains and water (#892). Roads stay cheap and towers keep their approach,
## unlike for an army that flies.
static func crosses(relief: int) -> bool:
    return relief & (1 << Terrain.WATER) != 0

## Whether these heroes and troops can stand over water or mountains.
static func holds_air(troops: Dictionary, heroes: Array) -> bool:
    return can_fly(troops) or crosses(terrain_relief(heroes))

static func army_step_cost(terrain: Dictionary, from: Vector2i, to: Vector2i, army: Dictionary,
        access := {}) -> int:
    return step_cost(terrain, from, to, can_fly(army.troops), terrain_relief(army.heroes), access)

static func is_gate_approach(offset: Vector2i, outward: Vector2i) -> bool:
    return offset in DIRECTIONS and offset.x * outward.x + offset.y * outward.y == 1

static func step_cost(terrain: Dictionary, from: Vector2i, to: Vector2i, flies := false, relief := 0,
        access := {}) -> int:
    var offset := to - from
    if not terrain.has(from) or not terrain.has(to) or not offset in DIRECTIONS:
        return 0
    if access.get(from) == TileAccess.WALL or access.get(to) == TileAccess.WALL:
        return 0
    var kind: int = terrain[to]
    if not flies and access.has(TOWER_APPROACH):
        var approaches: Dictionary = access[TOWER_APPROACH]
        if (approaches.has(from) and approaches[from] != offset.abs()) or (approaches.has(to) and approaches[to] != offset.abs()):
            return 0
        if approaches.has(to):
            kind = Terrain.ROAD  # drawn as a road, so it costs the same (#865)
    var gates: Dictionary = access.get(GATE_FACING, {})
    if (gates.has(from) and not is_gate_approach(offset, gates[from])) \
            or (gates.has(to) and not is_gate_approach(-offset, gates[to])):
        return 0
    var cost: int = GROUND_COSTS[kind]
    if flies or ((cost == 0 or cost > UNITS_PER_POINT) and relief & (1 << kind)):
        cost = UNITS_PER_POINT
    if offset.x == 0 or offset.y == 0:
        return cost
    if not flies and not crosses(relief) and not gates.has(from) and not gates.has(to) \
            and _impassable(terrain, from + Vector2i(offset.x, 0), access) \
            and _impassable(terrain, from + Vector2i(0, offset.y), access):
        return 0
    return (cost * 3) >> 1

static func _impassable(terrain: Dictionary, tile: Vector2i, access: Dictionary) -> bool:
    return access.get(tile) == TileAccess.WALL or _ground_cost(terrain, tile) == 0

static func reachable(terrain: Dictionary, start: Vector2i, budget: int,
        access: Dictionary, flies := false, relief := 0) -> Dictionary:
    var cheapest: Dictionary = _search(terrain, start, budget, access, start, flies, relief).costs
    cheapest.erase(start)
    for tile in access:
        if tile is Vector2i and access[tile] == TileAccess.WALL:
            cheapest.erase(tile)
    return cheapest

static func route(terrain: Dictionary, start: Vector2i, goal: Vector2i,
        access: Dictionary, flies := false, relief := 0) -> Array[Vector2i]:
    if goal == start or not terrain.has(goal) or access.get(goal) in [TileAccess.BLOCKED, TileAccess.WALL]:
        return []
    var parents: Dictionary = _search(terrain, start, terrain.size() * MAX_STEP_COST,
        access, goal, flies, relief).parents
    if not parents.has(goal):
        return []
    var path: Array[Vector2i] = []
    var tile := goal
    while tile != start:
        path.append(tile)
        tile = parents[tile]
    path.reverse()
    return path

static func _search(terrain: Dictionary, start: Vector2i, budget: int,
        access: Dictionary, goal: Vector2i, flies: bool, relief: int) -> Dictionary:
    # Integer costs let the search visit its frontier in increasing cost order.
    var frontier := {0: [start]}
    var cheapest := {start: 0}
    var parents := {}
    for spent in range(budget + 1):
        if frontier.is_empty():
            break
        var bucket: Array = frontier.get(spent, [])
        frontier.erase(spent)
        for tile: Vector2i in bucket:
            if cheapest[tile] != spent:
                continue
            if tile == goal and tile != start:
                return {"costs": cheapest, "parents": parents}
            if tile != start and access.get(tile) in [TileAccess.STOP, TileAccess.GATE]:
                continue
            for direction: Vector2i in DIRECTIONS:
                var next := tile + direction
                var target = access.get(next)
                if target in [TileAccess.BLOCKED, TileAccess.WALL]:
                    continue
                var step := step_cost(terrain, tile, next, flies, relief, access)
                var total := spent + step
                if step == 0 or total > budget or total >= cheapest.get(next, budget + 1):
                    continue
                cheapest[next] = total
                parents[next] = tile
                if not frontier.has(total):
                    frontier[total] = []
                frontier[total].append(next)
    return {"costs": cheapest, "parents": parents}

static func _ground_cost(terrain: Dictionary, tile: Vector2i) -> int:
    return GROUND_COSTS[terrain.get(tile, Terrain.WATER)]
