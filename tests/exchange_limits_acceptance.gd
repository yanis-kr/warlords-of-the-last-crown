extends RefCounted

## Limits for the exchange screens (#658, TAD 33.3): the answers must match the transfer previews exactly.

const Game = preload("res://scripts/core/game_state.gd")

static func run(check: Callable) -> void:
    _armies(check)
    _both_ways(check)
    _water(check)
    _garrison(check)
    _private(check)

static func _pair(tile := Vector2i(5, 4)) -> Dictionary:
    var game := Game.new()
    game.add_scenario_army(1, Game.Scenario.create_warlord_army(3, tile, {}))
    var a: int = game.army_roster(1, 1).front()
    var b := game.army_id_at(1, tile)
    return {"game": game, "a": a, "b": b, "first": game.factions[1].armies[a], "second": game.factions[1].armies[b]}

static func _troops(army: Dictionary, troops: Dictionary) -> void:
    army.troops = troops
    army.troop_origins = {}
    for troop: String in troops:
        army.troop_origins[troop] = {"Human": troops[troop]}

static func _garrison_troops(city: Dictionary, troops: Dictionary) -> void:
    city.garrison = troops
    city.garrison_origins = {}
    city.garrison_fatigue = {}
    for troop: String in troops:
        city.garrison_origins[troop] = {"Human": troops[troop]}

static func _preview(game: Game, from: Variant, to: Variant, batches: Dictionary) -> Dictionary:
    if from is Vector2i:
        return game.preview_garrison_transfer(1, to, from, true, batches)
    if to is Vector2i:
        return game.preview_garrison_transfer(1, from, to, false, batches)
    return game.preview_troops(1, from, to, batches)

# Every quantity is tried through the preview the transfer itself uses, then compared with the answer.
static func _agrees(game: Game, from: Variant, to: Variant, troop: String) -> bool:
    var before := game.snapshot()
    var limit := game.exchange_limit(1, from, to, troop)
    var most := 0
    for quantity in range(1, limit.held + 1):
        var quote := game.exchange_quote(1, from, to, troop, quantity)
        var offer := _preview(game, from, to, quote.batches)
        if offer.available != quote.available or offer.reason != quote.reason:
            return false
        if not offer.available:
            continue
        most = quantity
        if to is int:
            var receiver: Dictionary = game.factions[1].armies[to].duplicate(true)
            var now := Game.Movement.army_remaining(receiver)
            receiver.troops = offer.army_troops if from is Vector2i else offer.target_troops
            receiver.movement_spent = offer.spent if from is Vector2i else offer.target_spent
            Game.Movement.set_stacks(receiver, offer.stacks.duplicate())
            if quote.movement_now != now or quote.movement_left != Game.Movement.army_remaining(receiver):
                return false
    return limit.max == most and (limit.reason == "") == (most == limit.held) and game.snapshot() == before

static func _armies(check: Callable) -> void:
    var pair := _pair()
    var game: Game = pair.game
    _troops(pair.first, {"spearmen": 20})
    pair.second.heroes[0].leadership = 12
    var cost: int = Game.Movement.TROOPS.spearmen.leadership
    var room: int = game.leadership(pair.second)
    var limit := game.exchange_limit(1, pair.a, pair.b, "spearmen")
    @warning_ignore("integer_division")
    var fits := room / cost
    check.call(fits > 0 and fits < 20 and limit.max == fits and limit.held == 20 and limit.reason == "capacity"
        and limit.short_all == 20 * cost - room and _agrees(game, pair.a, pair.b, "spearmen"),
        "exchange limits: leadership stops part of a stack and the shortfall is stated")
    _troops(pair.second, {"spearmen": fits})
    limit = game.exchange_limit(1, pair.a, pair.b, "spearmen")
    check.call(limit.max == 0 and limit.reason == "capacity" and limit.short_one == (fits + 1) * cost - room
        and _agrees(game, pair.a, pair.b, "spearmen"), "exchange limits: a full army takes nothing and says how much to free")
    _troops(pair.second, {"spearmen": 50})
    limit = game.exchange_limit(1, pair.a, pair.b, "spearmen")
    check.call(limit.max == 0 and limit.reason == "capacity" and limit.short_one == 51 * cost - room and limit.short_all == 70 * cost - room,
        "exchange limits: the shortfall includes what the receiver is already over")
    check.call(game.exchange_limit(1, pair.b, pair.a, "spearmen").held == 50 and _agrees(game, pair.b, pair.a, "spearmen"),
        "exchange limits: an army over its leadership can only give")
    _troops(pair.second, {})
    pair.second.heroes[0].leadership = 100
    pair.first.movement_spent = Vector2i(3, 4)
    limit = game.exchange_limit(1, pair.a, pair.b, "spearmen")
    var quote := game.exchange_quote(1, pair.a, pair.b, "spearmen", 1)
    check.call(limit.max == 20 and limit.reason == "" and limit.short_all == 0 and quote.available
        and quote.movement_left < quote.movement_now and _agrees(game, pair.a, pair.b, "spearmen"),
        "exchange limits: a tired stack shows the movement it costs before it moves")
    var offer := game.preview_troops(1, pair.a, pair.b, quote.batches)
    check.call(game.transfer_troops(1, pair.a, pair.b, quote.batches, offer).success
        and Game.Movement.army_remaining(pair.second) == quote.movement_left,
        "exchange limits: the transfer leaves exactly the movement that was announced")
    check.call(game.exchange_limit(1, pair.a, pair.b, "knights").held == 0
        and not game.exchange_quote(1, pair.a, pair.b, "spearmen", 0).available
        and not game.exchange_quote(1, pair.a, pair.b, "spearmen", 99).available,
        "exchange limits: absent troops and impossible numbers are refused")

static func _both_ways(check: Callable) -> void:
    var pair := _pair()
    var game: Game = pair.game
    var before := game.snapshot()
    check.call(game.can_exchange(1, pair.a, pair.b) and game.can_exchange(1, pair.b, pair.a) and game.snapshot() == before,
        "exchange limits: neighbors exchange in both directions")
    check.call(not game.can_exchange(1, pair.a, pair.a) and not game.can_exchange(1, pair.a, 9999)
        and not game.can_exchange(2, pair.a, pair.b), "exchange limits: the same, a missing or a foreign army cannot exchange")
    pair.second.tile = Vector2i(8, 4)
    check.call(not game.can_exchange(1, pair.a, pair.b) and game.exchange_limit(1, pair.a, pair.b, "spearmen").reason == "not_adjacent",
        "exchange limits: distant armies cannot exchange")
    pair.second.tile = pair.first.tile
    check.call(game.can_exchange(1, pair.a, pair.b), "exchange limits: armies on one square exchange")
    pair = _pair(Vector2i(5, 5))
    game = pair.game
    pair.first.tile = Vector2i(6, 4)
    _troops(pair.first, {"giant_eagles": 1})
    _troops(pair.second, {"giant_eagles": 1})
    var open := game.can_exchange(1, pair.a, pair.b)
    game._wall_access[Vector2i(5, 4)] = Game.TileAccess.WALL
    check.call(open and not game.can_exchange(1, pair.a, pair.b) and not game.can_exchange(1, pair.b, pair.a),
        "exchange limits: even flyers cannot exchange across a wall corner")
    pair = _pair()
    game = pair.game
    var gate: Vector2i = game.factions[1].capital.tile
    var outward: Vector2i = game._wall_access[Game.Movement.GATE_FACING][gate]
    pair.first.tile = gate
    var answers := []
    for side: Vector2i in [outward, Vector2i(outward.y, outward.x)]:
        pair.second.tile = gate + side
        game.terrain[gate + side] = Game.Movement.Terrain.GRASSLAND
        game._wall_access.erase(gate + side)
        answers.append([game.can_exchange(1, pair.a, pair.b), game.can_exchange(1, pair.b, pair.a)])
    check.call(answers == [[true, true], [false, false]], "exchange limits: a gate is reached from its front only (%s)" % str(answers))

static func _water(check: Callable) -> void:
    var pair := _pair()
    var game: Game = pair.game
    game.terrain[pair.second.tile] = Game.Movement.Terrain.WATER
    _troops(pair.first, {"spearmen": 4, "giant_eagles": 2})
    _troops(pair.second, {"giant_eagles": 3})
    pair.second.heroes[0].leadership = 100
    pair.first.heroes[0].leadership = 100
    var limit := game.exchange_limit(1, pair.a, pair.b, "spearmen")
    check.call(limit.max == 0 and limit.reason == "not_adjacent" and _agrees(game, pair.a, pair.b, "spearmen"),
        "exchange limits: ground troops have no contact with flyers over water")
    limit = game.exchange_limit(1, pair.b, pair.a, "giant_eagles")
    check.call(limit.max == 2 and limit.reason == "terrain" and _agrees(game, pair.b, pair.a, "giant_eagles"),
        "exchange limits: the last flyer over water has to stay")
    check.call(not game.can_exchange(1, pair.a, pair.b) and not game.can_exchange(1, pair.b, pair.a),
        "exchange limits: a ground army beside flyers over water is not offered an exchange")
    _troops(pair.first, {"giant_eagles": 2})
    check.call(game.can_exchange(1, pair.a, pair.b) and _agrees(game, pair.a, pair.b, "giant_eagles"),
        "exchange limits: two flying armies exchange over water")
    _last_flyer(check)

# Leadership and the flyer that has to stay can both limit a move: only leadership that would help is asked for.
static func _last_flyer(check: Callable) -> void:
    var pair := _pair()
    var game: Game = pair.game
    game.terrain[pair.second.tile] = Game.Movement.Terrain.WATER
    _troops(pair.first, {})
    var each: int = Game.Movement.TROOPS.giant_eagles.leadership
    var base: int = pair.first.heroes[0].leadership - game.leadership(pair.first)
    var seen := []
    for example: Array in [[3, 2], [1, 0], [3, 1]]:
        _troops(pair.second, {"giant_eagles": example[0]})
        pair.first.heroes[0].leadership = base + example[1] * each
        var limit := game.exchange_limit(1, pair.b, pair.a, "giant_eagles")
        seen.append([limit.max, limit.reason, limit.short_one, limit.short_all, _agrees(game, pair.b, pair.a, "giant_eagles")])
    check.call(seen[0] == [2, "terrain", 0, 0, true], "exchange limits: no leadership is asked for when only the last flyer stays (%s)" % str(seen[0]))
    check.call(seen[1] == [0, "terrain", 0, 0, true], "exchange limits: a single flyer over water stays, however full the receiver is (%s)" % str(seen[1]))
    check.call(seen[2] == [1, "capacity", each, each, true], "exchange limits: the shortfall leaves out the flyer that has to stay (%s)" % str(seen[2]))

static func _garrison(check: Callable) -> void:
    var game := Game.new()
    var army := game.selected_army(1)
    var id: int = game.army_roster(1, 1).front()
    var city: Dictionary = game.factions[1].capital
    var gate: Vector2i = city.tile
    army.heroes[0].leadership = 100
    _troops(army, {"spearmen": 6})
    _garrison_troops(city, {"spearmen": 5})
    army.movement_spent = Vector2i(3, 4)
    var offer := game.preview_garrison_transfer(1, id, gate, false, {"spearmen": {"Human": 4}})
    check.call(game.transfer_garrison(1, id, gate, false, {"spearmen": {"Human": 4}}, offer).success, "exchange limits: tired troops enter the garrison")
    army.movement_spent = Vector2i(0, 1)
    var one := game.exchange_quote(1, gate, id, "spearmen", 1)
    var more := game.exchange_quote(1, gate, id, "spearmen", 6)
    check.call(one.available and one.movement_left < one.movement_now and more.movement_left == one.movement_left
        and _agrees(game, gate, id, "spearmen") and _agrees(game, id, gate, "spearmen"),
        "exchange limits: tired troops tire the whole garrison stack they join")
    city.garrison_capacity = Game.Movement.leadership_used(city.garrison) + Game.Movement.TROOPS.spearmen.leadership
    _troops(army, {"spearmen": 6})
    var limit := game.exchange_limit(1, id, gate, "spearmen")
    check.call(limit.max == 1 and limit.reason == "capacity" and limit.short_all == 5 * Game.Movement.TROOPS.spearmen.leadership
        and _agrees(game, id, gate, "spearmen"), "exchange limits: the garrison's capacity stops the rest")
    var quote := game.exchange_quote(1, id, gate, "spearmen", 1)
    check.call(quote.available and quote.movement_now == 0 and quote.movement_left == 0, "exchange limits: a garrison has no movement to lose")
    army.tile += Vector2i.RIGHT
    check.call(game.exchange_limit(1, id, gate, "spearmen").reason == "not_local", "exchange limits: only a visiting army reaches the garrison")

static func _private(check: Callable) -> void:
    var pair := _pair()
    var game: Game = pair.game
    var gate: Vector2i = game.factions[2].capital.tile
    var foreign := game.exchange_limit(1, gate, pair.a, "spearmen")
    check.call(foreign.held == 0 and foreign.max == 0 and foreign.reason == "unavailable"
        and game.exchange_limit(1, pair.a, pair.b, "spearmen", 2).held == 0
        and game.exchange_quote(1, pair.a, pair.b, "spearmen", 1, 2) == {"available": false, "reason": "unavailable",
            "batches": {}, "movement_now": 0, "movement_left": 0}
        and game.exchange_limit(2, pair.a, pair.b, "spearmen").held == 0,
        "exchange limits: nothing is told about another kingdom's troops")
    game.end_turn(1)
    check.call(game.can_exchange(1, pair.a, pair.b, 1) and game.exchange_limit(1, pair.a, pair.b, "spearmen", 1).max > 0,
        "exchange limits: the owner can still look during another kingdom's turn")
