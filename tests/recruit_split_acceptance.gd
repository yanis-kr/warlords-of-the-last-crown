extends RefCounted

# One order for a city, hero first and then the garrison (TAD v0.15 §9.9, #694).
const Game = preload("res://scripts/core/game_state.gd")
const ORDER: Array = Game.Production.RECRUIT_ALL_ORDER
const ALL := {"heavy_shooters": 1, "giant_eagles": 2, "cavalry": 4, "archers": 8, "spearmen": 16}

static func run(check: Callable) -> void:
    _projected_purchase(check)
    _hero_then_garrison(check)
    _sides_without_room(check)
    _armies_at_the_gate(check)
    _chosen_orders(check)
    _refusals(check)
    _matches_two_purchases(check)

# A capital with every building. The hero uses 24 of 60 leadership, the garrison 10 of 60.
static func _city(gold := 2000, reserves := ALL) -> Game:
    var game := Game.new()
    var city: Dictionary = game.factions[1].capital
    city.buildings = ["Barracks", "Archery Range", "Stables", "Aerie", "Siege Workshop"]
    for troop: String in ORDER:
        city.production[troop] = {"reserve": reserves.get(troop, 0), "days_remaining": 1}
    city.garrison = {"spearmen": 10}
    city.garrison_origins = {}
    city.garrison_capacity = 60
    var army := game.selected_army(1)
    army.troops = {"spearmen": 24}
    army.troop_origins = {}
    army.heroes[0].leadership = 60
    army.heroes[0].equipment = {}
    game.factions[1].gold = gold
    return game

static func _gate(game: Game) -> Vector2i:
    return game.factions[1].capital.tile

static func _hero_id(game: Game) -> int:
    return game.army_id_at(1, _gate(game))

static func _quote(game: Game, quantities = null) -> Dictionary:
    return game.preview_recruit_split(1, _gate(game), _hero_id(game), quantities)

static func _some(quantities: Dictionary) -> Dictionary:
    var some := {}
    for troop: String in quantities:
        if quantities[troop] > 0:
            some[troop] = quantities[troop]
    return some

static func _line(quote: Dictionary, troop: String) -> Dictionary:
    return quote.lines[ORDER.find(troop)]

static func _hero_then_garrison(check: Callable) -> void:
    var game := _city()
    var before := game.snapshot()
    var quote := _quote(game)
    check.call(quote.available and _some(quote.hero.quantities) == {"heavy_shooters": 1, "giant_eagles": 2, "cavalry": 4, "archers": 2}
        and _some(quote.garrison.quantities) == {"archers": 6, "spearmen": 16},
        "everything: the hero takes the strongest up to his leadership, the garrison the rest")
    check.call(quote.hero.cost == 1065 and quote.garrison.cost == 310 and quote.total_cost == 1375
        and quote.gold_remaining == 625, "the split shows the cost of each side, of both, and the gold left")
    check.call([quote.hero.capacity_used, quote.hero.capacity_after, quote.hero.capacity] == [24, 60, 60]
        and [quote.garrison.capacity_used, quote.garrison.capacity_after, quote.garrison.capacity] == [10, 38, 60],
        "the split shows the room on both sides before and after")
    check.call(quote.hero.movement_before == 8 and quote.hero.movement_after == 6,
        "the split shows that the Ballista slows the hero from 8 to 6")
    check.call(game.snapshot() == before, "the split preview changes nothing")
    check.call(_quote(game, quote.quantities) == quote, "everything, sent back as a chosen order, gives the same split")

    var city: Dictionary = game.factions[1].capital
    var army := game.selected_army(1)
    army.movement_spent = Vector2i(1, 4)
    quote = _quote(game)
    var result := game.recruit_split(1, _gate(game), _hero_id(game), quote)
    check.call(result.success and result.total_cost == 1375 and game.factions[1].gold == 625, "one purchase pays once for both sides")
    check.call(_some(army.troops) == {"spearmen": 24, "heavy_shooters": 1, "giant_eagles": 2, "cavalry": 4, "archers": 2}
        and _some(city.garrison) == {"spearmen": 26, "archers": 6}, "both sides hold what the preview said")
    var empty := true
    for troop: String in ORDER:
        empty = empty and city.production[troop].reserve == 0
    check.call(empty and city.garrison_origins.archers == {city.civilization: 6}
        and army.troop_origins.cavalry == {city.civilization: 4}, "reserves and troop origins follow the purchase")
    check.call(army.movement_spent == Vector2i(1, 4) and Game.Movement.army_allowance(army) == 6 * Game.Movement.UNITS_PER_POINT,
        "the hero keeps the share of the day he has used, and moves as slowly as the preview said")

    game = _city()
    army = game.selected_army(1)
    army.heroes[0].movement_bonus = 2
    var bonus := 2
    quote = _quote(game)
    game.recruit_split(1, _gate(game), _hero_id(game), quote)
    check.call(quote.hero.movement_before == 8 + bonus and quote.hero.movement_after == 6 + bonus
        and Game.Movement.army_allowance(army) == quote.hero.movement_after * Game.Movement.UNITS_PER_POINT,
        "a movement bonus of %d is part of both numbers" % bonus)

static func _sides_without_room(check: Callable) -> void:
    var game := _city()
    var army := game.selected_army(1)
    for leadership: int in [24, 10]:
        army.heroes[0].leadership = leadership
        var quote := _quote(game)
        check.call(quote.available and _some(quote.hero.quantities).is_empty() and quote.hero.cost == 0
            and quote.hero.movement_after == quote.hero.movement_before and quote.garrison.cost > 0
            and game.recruit_split(1, _gate(game), _hero_id(game), quote).success,
            "a hero with 24 of %d leadership gets nothing, and the garrison still does" % leadership)
        game = _city()
        army = game.selected_army(1)
    for capacity: int in [10, 5]:
        game.factions[1].capital.garrison_capacity = capacity
        var quote := _quote(game)
        check.call(quote.available and quote.hero.capacity_after == 60 and quote.garrison.cost == 0
            and _line(quote, "spearmen").exclusions == ["capacity"]
            and game.recruit_split(1, _gate(game), _hero_id(game), quote).success,
            "a garrison with 10 of %d room gets nothing, and the hero still does" % capacity)
        game = _city()
    game.factions[1].capital.garrison_capacity = 10
    game.selected_army(1).heroes[0].leadership = 24
    var full := _quote(game)
    check.call(full.available and full.total_cost == 0 and _line(full, "cavalry").maximum == 0
        and _line(full, "cavalry").exclusions == ["capacity"]
        and game.recruit_split(1, _gate(game), _hero_id(game), full).reason == "empty_allocation",
        "with both sides full nothing can be chosen or bought")

    game = _city(100)
    var poor := _quote(game)
    check.call(_some(poor.hero.quantities) == {"cavalry": 1, "archers": 1, "spearmen": 1} and poor.garrison.cost == 0
        and _line(poor, "heavy_shooters").exclusions == ["gold"], "with little gold the hero is filled first")
    game = _city(1110)
    var short := _quote(game)
    check.call(short.hero.cost == 1065 and _some(short.garrison.quantities) == {"archers": 1, "spearmen": 2},
        "the garrison gets what the gold still pays for")

    game = _city()
    game.selected_army(1).heroes[0].leadership = 26
    var partial := _quote(game, {"cavalry": 2, "archers": 2, "spearmen": 2})
    check.call(_some(partial.hero.quantities) == {"archers": 1}
        and _some(partial.garrison.quantities) == {"cavalry": 2, "archers": 1, "spearmen": 2},
        "smaller troops fill the room that a larger one leaves with the hero")

static func _armies_at_the_gate(check: Callable) -> void:
    var game := _city()
    var alone := game.preview_recruit_split(1, _gate(game), 0)
    check.call(alone.available and alone.hero.is_empty() and alone.garrison.capacity_after == 60
        and _line(alone, "cavalry").hero == 0, "without a hero everything joins the garrison")
    var troops: Dictionary = game.selected_army(1).troops.duplicate()
    check.call(game.recruit_split(1, _gate(game), 0, alone).success and game.selected_army(1).troops == troops,
        "a purchase without a hero leaves the army at the gate alone")

    game = _city()
    var first := _hero_id(game)
    var second: Dictionary = game.selected_army(1).duplicate(true)
    second.heroes[0].id = 901
    second.heroes[0].leadership = 28
    game.factions[1].armies[901] = second
    var quote := game.preview_recruit_split(1, _gate(game), 901)
    check.call(quote.available and quote.hero.capacity == 28 and _some(quote.hero.quantities) == {"giant_eagles": 1}
        and game.recruit_split(1, _gate(game), 901, quote).success and second.troops.giant_eagles == 1
        and game.factions[1].armies[first].troops == {"spearmen": 24}, "of two armies at the gate the named one is served")

    game = _city()
    var merged := game.selected_army(1)
    var companion: Dictionary = merged.heroes[0].duplicate(true)
    companion.id = 902
    companion.leadership = 20
    merged.heroes.append(companion)
    check.call(_quote(game).hero.capacity == 80 and game.leadership(merged) == 80, "a merged army fills its common leadership")
    game.selected_army(1).tile += Vector2i(0, 3)
    check.call(game.preview_recruit_split(1, _gate(game), first).reason == "invalid_destination"
        and game.preview_recruit_split(1, _gate(game), 999).reason == "invalid_destination", "an army that is not there is refused")

static func _chosen_orders(check: Callable) -> void:
    var game := _city()
    game.selected_army(1).heroes[0].leadership = 32
    var small := _quote(game, {"archers": 4})
    var mixed := _quote(game, {"archers": 4, "cavalry": 2})
    check.call(small.hero.quantities.archers == 4 and mixed.hero.quantities.cavalry == 2
        and mixed.hero.quantities.archers == 1 and mixed.garrison.quantities.archers == 3,
        "adding a larger troop moves the smaller ones to the garrison")
    game.selected_army(1).troops = {"heavy_shooters": 1}
    var slow := _quote(game, {"heavy_shooters": 1})
    check.call(slow.hero.quantities.heavy_shooters == 1 and slow.hero.movement_before == 6 and slow.hero.movement_after == 6,
        "a hero who is already that slow is not slowed further")
    var none := _quote(game, {})
    check.call(none.available and none.total_cost == 0 and _line(none, "spearmen").maximum == 16
        and _line(none, "spearmen").exclusions == ["unselected"], "an order starts at nothing and shows how much can be chosen")
    for bad: Variant in [{"spearmen": -1}, {"spearmen": 1.5}, {"dragons": 1}, 3]:
        check.call(_quote(game, bad).reason == "invalid_quantity", "the order %s is refused" % [bad])
    check.call(_quote(game, {"spearmen": 17}).reason == "invalid_allocation", "more than the reserve is refused")
    game.factions[1].capital.buildings.erase("Stables")
    check.call(_line(_quote(game), "cavalry").exclusions == ["production_unavailable"]
        and _quote(game, {"cavalry": 1}).reason == "invalid_allocation", "a troop without its building cannot be bought")

static func _refusals(check: Callable) -> void:
    var game := _city()
    var city: Dictionary = game.factions[1].capital
    var gate := _gate(game)
    var id := _hero_id(game)
    var quote := _quote(game)
    var changes := {
        "gold": func() -> void: game.factions[1].gold += 1,
        "the garrison": func() -> void: game.factions[1].capital.garrison.spearmen += 1,
        "the reserve": func() -> void: game.factions[1].capital.production.archers.reserve += 1,
        "the army": func() -> void: game.selected_army(1).troops.spearmen += 1,
        "occupation": func() -> void: game.factions[1].capital.occupied_this_turn = true,
        "a decision on the map": func() -> void: game.locations[gate] = {"guarded": false, "chest": {"gold": 10, "experience": 10}},
    }
    var fresh := game.snapshot()
    for what: String in changes:
        changes[what].call()
        var before := game.snapshot()
        var result := game.recruit_split(1, gate, id, quote)
        check.call(not result.success and game.snapshot() == before
            and result.reason == ("mandatory_decision" if what == "a decision on the map" else "state_changed"),
            "a preview from before a change of %s buys nothing" % what)
        check.call(game.restore_snapshot(fresh), "the campaign is restored after %s" % what)
        city = game.factions[1].capital
    city.occupied_this_turn = true
    var paused := game.preview_recruit_split(1, gate, id)
    check.call(paused.reason == "occupation" and paused.gold == 2000 and paused.hero.capacity_used == 24
        and paused.garrison.capacity_used == 10 and not game.recruit_split(1, gate, id, game.preview_recruit_split(1, gate, id, {})).success,
        "an occupied city shows its room and sells nothing")
    var foreign := game.preview_recruit_split(1, game.factions[2].capital.tile, 0)
    var unknown := game.preview_recruit_split(1, Vector2i(-1, -1), 0)
    foreign.tile = unknown.tile
    check.call(foreign == unknown and not foreign.available, "a foreign city tells no more than an unknown place")
    check.call(not game.preview_recruit_split(2, gate, 0).available
        and game.recruit_split(1, gate, id, {}).reason == "invalid_preview", "another player and an empty order are refused")

# Buying for the hero while the garrison is full, and then for the garrison, must give the same result.
static func _matches_two_purchases(check: Callable) -> void:
    var random := RandomNumberGenerator.new()
    random.seed = 694
    var wrong := {"split": 0, "limits": 0, "fewer": 0, "exact": 0}
    for round_number: int in 150:
        var reserves := {"heavy_shooters": random.randi_range(0, 3), "giant_eagles": random.randi_range(0, 4),
            "cavalry": random.randi_range(0, 6), "archers": random.randi_range(0, 9), "spearmen": random.randi_range(0, 16)}
        var gold := random.randi_range(0, 2500)
        var leadership := random.randi_range(24, 70)
        var capacity := random.randi_range(10, 60)
        var games: Array[Game] = [_city(gold, reserves), _city(gold, reserves)]
        for game: Game in games:
            game.selected_army(1).heroes[0].leadership = leadership
            game.factions[1].capital.garrison_capacity = capacity
        var one := games[0]
        var two := games[1]
        var id := _hero_id(one)
        var gate := _gate(one)
        var quote := _quote(one)
        one.recruit_split(1, gate, id, quote)
        for room: int in [Game.Movement.leadership_used(two.factions[1].capital.garrison), capacity]:
            two.factions[1].capital.garrison_capacity = room
            two.recruit_split(1, gate, id, two.preview_recruit_split(1, gate, id))
        if not quote.available or one.snapshot() != two.snapshot():
            wrong.split += 1
        # Afterwards nothing more can be chosen, and any smaller order can be bought.
        var game := _city(gold, reserves)
        game.selected_army(1).heroes[0].leadership = leadership
        game.factions[1].capital.garrison_capacity = capacity
        for line: Dictionary in quote.lines:
            if line.maximum != line.selected:
                wrong.limits += 1
        var order: Dictionary = quote.quantities.duplicate()
        while _some(order).size() > 0:
            var troop: String = _some(order).keys()[random.randi_range(0, _some(order).size() - 1)]
            order[troop] -= 1
            var smaller := _quote(game, order)
            if not smaller.available or _line(smaller, troop).maximum <= order[troop]:
                wrong.fewer += 1
                break
            for line: Dictionary in smaller.lines:
                var most := order.duplicate()
                most[line.troop] = line.maximum
                var fits: bool = _quote(game, most).available
                most[line.troop] += 1
                if not fits or _quote(game, most).available:
                    wrong.exact += 1
    check.call(wrong.split == 0, "150 random cities: one purchase equals buying for the hero and then the garrison (%d differ)" % wrong.split)
    check.call(wrong.limits == 0, "150 random cities: after everything is chosen nothing more can be (%d wrong)" % wrong.limits)
    check.call(wrong.fewer == 0, "150 random cities: one troop fewer can always be bought, and added again (%d wrong)" % wrong.fewer)
    check.call(wrong.exact == 0, "150 random cities: the maximum of a partly chosen order is exact (%d wrong)" % wrong.exact)

static func _projected_purchase(check: Callable) -> void:
    var game := _city()
    var army := game.selected_army(1)
    army.troops = {"cavalry": 4}
    army.heroes[0].movement_bonus = 1
    army.movement_spent = Vector2i(1, 2)
    var before := game.snapshot()
    var quote := _quote(game, {"spearmen": 3, "archers": 1})
    var side: Dictionary = quote.hero
    check.call(game.snapshot() == before and side.movement_before == 17 and side.movement_after == 9
        and side.remaining_before == 34 and side.remaining_after == 18,
        "two tied slow stacks preserve the half-day spent and preview exact quarter points")
    check.call(_line(quote, "spearmen").stack_leadership == 3 and side.power_before == game.army_power(1, _hero_id(game)).total,
        "stack leadership and current army power come from the live force")
    var bought := game.recruit_split(1, _gate(game), _hero_id(game), quote)
    check.call(bought.success and side.power_after == game.army_power(1, _hero_id(game)).total
        and side.remaining_after == Game.Movement.army_remaining(army)
        and side.capacity_after == Game.Movement.leadership_used(army.troops)
        and game.factions[1].gold == quote.gold_remaining, "preview matches committed mixed order")
    game.factions[1].gold = 10
    var city: Dictionary = game.factions[1].capital
    city.production.spearmen.reserve = 1
    city.garrison_capacity = 11
    quote = game.preview_recruit_split(1, _gate(game), 0, {})
    check.call(_line(quote, "spearmen").limits == PackedStringArray(["stock", "gold", "room"])
        and quote.hero.is_empty() and not quote.garrison.has("remaining_after"), "all three limits bind at one garrison recruit")
