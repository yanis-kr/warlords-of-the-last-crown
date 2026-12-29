extends RefCounted

## Each hero of an army has their own troops and their own leadership limit (#888). The army's `troops` stay the total
## that battles, movement and scouting read; `hero_troops` holds each hero's share of it by hero ID, only while the army
## has two or more heroes. `of()` is the one way to read the shares: they always add up to the total, also after a battle
## and in saves from before the shares existed.
const Movement = preload("res://scripts/core/movement.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Heroes = preload("res://scripts/core/heroes.gd")

## Troops with at least this many points a day count as fast.
const FAST_POINTS := 16

static func capacity(hero: Dictionary) -> int:
    var base: int = hero.leadership + int(Artifacts.bonus(hero, "leadership"))
    @warning_ignore("integer_division")
    return base * (100 + int(Heroes.milestone_bonus(hero, "leadership_percent"))) / 100

static func weight(troop: String) -> int:
    return Movement.TROOPS.get(troop, {}).get("leadership", 0)

static func of(army: Dictionary) -> Dictionary:
    return settle(army.heroes, army.get("hero_troops", {}), army.troops)

## Shares of exactly these troops, as close as possible to the ones the heroes had. Losses fall on every hero in
## proportion. What nobody had goes where there is room, and past every limit only when there is none left.
static func settle(heroes: Array, kept: Dictionary, troops: Dictionary) -> Dictionary:
    var lanes := {}
    for hero: Dictionary in heroes:
        lanes[hero.id] = {}
    if heroes.size() == 1:
        lanes[heroes[0].id] = troops.duplicate()
    if heroes.size() < 2:
        return lanes
    var missing := {}
    for troop: String in troops:
        var held := {}
        var sum := 0
        for id: int in lanes:
            var count: int = kept.get(id, {}).get(troop, 0)
            if count > 0:
                held[id] = count
                sum += count
        if sum > troops[troop]:
            held = _shrink(held, sum, troops[troop])
            sum = troops[troop]
        for id: int in held:
            lanes[id][troop] = held[id]
        if troops[troop] > sum:
            missing[troop] = troops[troop] - sum
    _place(heroes, lanes, missing, true)
    return lanes

static func _shrink(held: Dictionary, sum: int, total: int) -> Dictionary:
    var result := {}
    var rests := []
    var left := total
    for id: int in held:
        @warning_ignore("integer_division")
        var share: int = held[id] * total / sum
        result[id] = share
        left -= share
        rests.append([-(held[id] * total % sum), rests.size(), id])
    rests.sort()
    for index in left:
        result[rests[index][2]] += 1
    for id: int in result.keys():
        if result[id] == 0:
            result.erase(id)
    return result

# Heaviest troops first, to the hero with the most room; `first` is filled before the others. False when some have no
# room, unless `force` lets the hero with the most room take them anyway.
static func _place(heroes: Array, lanes: Dictionary, additions: Dictionary, force: bool, first := 0) -> bool:
    var order: Array = additions.keys()
    order.sort_custom(func(a: String, b: String) -> bool:
        return weight(a) > weight(b) or (weight(a) == weight(b) and a < b))
    for troop: String in order:
        var count: int = additions[troop]
        while count > 0:
            var best: Dictionary = {}
            var room := 0
            for hero: Dictionary in heroes:
                var free := capacity(hero) - Movement.leadership_used(lanes[hero.id])
                if hero.id == first and free >= weight(troop):
                    best = hero
                    room = free
                    break
                if best.is_empty() or free > room:
                    best = hero
                    room = free
            var taking := count
            if weight(troop) > 0 and room >= weight(troop):
                @warning_ignore("integer_division")
                taking = mini(count, room / weight(troop))
            elif not force:
                return false
            lanes[best.id][troop] = lanes[best.id].get(troop, 0) + taking
            count -= taking
    return true

## Whether every hero stays within their limit. A hero who is over it already may keep what they have, not take more.
static func within(heroes: Array, lanes: Dictionary, before: Dictionary) -> bool:
    for hero: Dictionary in heroes:
        var used := Movement.leadership_used(lanes[hero.id])
        if used < 0 or used > maxi(capacity(hero), Movement.leadership_used(before.get(hero.id, {}))):
            return false
    return true

## The shares once the army has these troops, or {} when some hero would be past their limit.
static func arrange(army: Dictionary, troops: Dictionary) -> Dictionary:
    var before := of(army)
    var lanes := settle(army.heroes, before, troops)
    return lanes if within(army.heroes, lanes, before) else {}

## The shares with these troops added, `first` filled before the others, or {} when they do not all fit.
static func join(army: Dictionary, additions: Dictionary, first := 0) -> Dictionary:
    var lanes := of(army)
    return lanes if _place(army.heroes, lanes, additions, false, first) else {}

## [hero ID, free leadership] of every hero, `first` before the others.
static func rooms(army: Dictionary, first := 0) -> Array:
    var lanes := of(army)
    var result := []
    for hero: Dictionary in army.heroes:
        var row := [hero.id, maxi(0, capacity(hero) - Movement.leadership_used(lanes[hero.id]))]
        if hero.id == first:
            result.push_front(row)
        else:
            result.append(row)
    return result

## How many more of one troop the heroes can take between them.
static func most(army: Dictionary, troop: String) -> int:
    var count := 0
    for row: Array in rooms(army):
        @warning_ignore("integer_division")
        count += row[1] / maxi(1, weight(troop))
    return count

static func store(army: Dictionary, lanes: Dictionary) -> void:
    if army.heroes.size() > 1:
        army.hero_troops = lanes
    else:
        army.erase("hero_troops")

static func valid(army: Dictionary) -> bool:
    var shares: Variant = army.get("hero_troops", {})
    if not shares is Dictionary:
        return false
    for id: Variant in shares:
        if not id is int or not shares[id] is Dictionary:
            return false
        for troop: Variant in shares[id]:
            if not troop is String or not Movement.TROOPS.has(troop) or not shares[id][troop] is int or shares[id][troop] <= 0:
                return false
    return true

## Ways to share out the troops of two lanes (as GameState.lane() gives them): what each would hold afterwards.
## "even" halves every kind, "leadership" follows the limits, "first" and "second" send all that fits one way, "fast"
## sends the quick troops to the first, "swap" changes everything over. Whether it is allowed, preview_lanes() says.
static func plan(kind: String, first: Dictionary, second: Dictionary) -> Array:
    if kind == "swap":
        return [second.troops.duplicate(), first.troops.duplicate()]
    var sums := {}
    for lane: Dictionary in [first, second]:
        for troop: String in lane.troops:
            sums[troop] = sums.get(troop, 0) + lane.troops[troop]
    var order: Array = sums.keys()
    order.sort_custom(func(a: String, b: String) -> bool:
        return weight(a) > weight(b) or (weight(a) == weight(b) and a < b))
    var result := [{}, {}]
    var one_way := kind in ["first", "second"]
    var room: Array = [first.capacity, second.capacity]
    if one_way:
        room = [maxi(0, first.capacity - first.used), maxi(0, second.capacity - second.used)]
    for troop: String in order:
        var each := maxi(1, weight(troop))
        var held: int = first.troops.get(troop, 0)
        var share := held
        if one_way:
            var to := 0 if kind == "first" else 1
            var giving: int = [second, first][to].troops.get(troop, 0)
            @warning_ignore("integer_division")
            giving = mini(giving, room[to] / each)
            room[to] -= giving * each
            share += giving if to == 0 else -giving
        else:
            var wanted := 0
            match kind:
                "even": wanted = ceili(sums[troop] / 2.0)
                "leadership": wanted = roundi(float(sums[troop]) * first.capacity / maxi(1, first.capacity + second.capacity))
                "fast": wanted = sums[troop] if Movement.TROOPS[troop].points >= FAST_POINTS else 0
            @warning_ignore("integer_division")
            share = mini(maxi(wanted, sums[troop] - room[1] / each), room[0] / each)
            share = maxi(0, share)
            room[0] -= share * each
            room[1] -= (sums[troop] - share) * each
        if share > 0:
            result[0][troop] = share
        if sums[troop] > share:
            result[1][troop] = sums[troop] - share
    return result
