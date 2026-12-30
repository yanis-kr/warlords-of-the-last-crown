extends RefCounted
## A city with troops in it sees 3 squares around its walls (#922).

const Game = preload("res://scripts/core/game_state.gd")
const Visibility = Game.Visibility

static func run(check: Callable) -> void:
    for layout: String in [Game.EXTRA_SMALL, Game.SMALL, Game.LARGE]:
        _area(check, layout)
    _hamlet(check)
    _commands(check)

## The squares the rule names, worked out the slow way: from every wall and gate square on its own.
static func _around(game: Game, gate: Vector2i) -> Dictionary:
    var area := {}
    for cell: Vector2i in game.footprint_cells:
        if game.footprint_cells[cell] == gate:
            for y in range(-3, 4):
                for x in range(-3, 4):
                    if game.terrain.has(cell + Vector2i(x, y)):
                        area[cell + Vector2i(x, y)] = true
    return area

## Nothing but the city can see: no heroes and no towers.
static func _alone(game: Game, seat: int) -> void:
    game.factions[seat].armies.clear()
    game._towers.clear()

static func _sees_exactly(game: Game, seat: int, area: Dictionary) -> bool:
    game._update_scouting(seat)
    var seen: Dictionary = game._visible[seat]
    return seen.size() == area.size() and seen.has_all(area.keys())

static func _area(check: Callable, layout: String) -> void:
    var game := Game.new(1, 42, layout)
    for seat: int in game.factions:
        _alone(game, seat)
        var city: Dictionary = game.factions[seat].capital
        var area := _around(game, city.tile)
        city.garrison = {"spearmen": 1}
        check.call(_sees_exactly(game, seat, area), "%s: one Spearman in the city of kingdom %d sees 3 squares from every wall and no farther" % [layout, seat])
        city.garrison = {}
        check.call(_sees_exactly(game, seat, {city.tile: true}), "%s: the empty city of kingdom %d sees only its gate" % [layout, seat])
        check.call(area.keys().all(func(tile): return game.tile_visibility(seat, tile) != Visibility.UNEXPLORED),
            "%s: ground kingdom %d has seen stays explored" % [layout, seat])

static func _hamlet(check: Callable) -> void:
    var game := Game.new(1, 42, Game.SMALL)
    _alone(game, 1)
    _alone(game, 2)
    var capital: Vector2i = game.factions[1].capital.tile
    game.factions[1].capital.garrison = {}
    game.factions[2].capital.garrison = {}
    var hamlet: Dictionary = game.hamlets.values()[0]
    var area := _around(game, hamlet.tile)
    hamlet.garrison = {"archers": 1}
    hamlet.owner = 0
    check.call(_sees_exactly(game, 1, {capital: true}), "A neutral hamlet with troops gives nobody sight")
    hamlet.owner = 1
    var both := area.duplicate()
    both[capital] = true
    check.call(_sees_exactly(game, 1, both), "A held hamlet with troops sees 3 squares from every wall")
    hamlet.owner = 2
    check.call(_sees_exactly(game, 1, {capital: true}), "A lost hamlet no longer sees for its old kingdom")

## Sight follows every command that brings the first troop or takes the last one.
static func _commands(check: Callable) -> void:
    var game := Game.new(1, 42, Game.SMALL)
    game._towers.clear()
    var city: Dictionary = game.factions[1].capital
    var army := game.selected_army(1)
    army.tile = city.tile
    army.troops = {"spearmen": 1}
    army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
    army.erase("hero_troops")
    for hero: Dictionary in army.heroes:
        hero.scouting = 0
    city.garrison = {}
    city.garrison_origins = {}
    var area := _around(game, city.tile)
    # Artifacts and ranks can add to a hero's scouting: compare with what the hero sees alone.
    var radius: int = Game.Heroes.highest(army.heroes, "scouting")
    check.call(radius < 3, "The hero alone sees less than the city")
    var far := area.keys().filter(func(tile): return Game.Watch.distance(tile, city.tile) > maxi(radius, 3))
    check.call(not far.is_empty(), "The walls see farther than 3 squares from the gate")
    var watched := func() -> bool: return far.all(func(tile): return game.tile_visibility(1, tile) == Visibility.VISIBLE)
    var dark := func() -> bool: return far.all(func(tile): return game.tile_visibility(1, tile) != Visibility.VISIBLE)
    game._update_scouting(1)
    check.call(watched.call(), "Troops of an army at the gate watch from the walls")
    check.call(game.transfer_at_capital(1, "spearmen", 1, false) and watched.call(), "They still do in the garrison")
    check.call(game.transfer_at_capital(1, "spearmen", 1, true) and game.disband_troops(1, "spearmen", 1) and dark.call(),
        "Disbanding the last troop ends the sight at once")
    game.factions[1].gold = 10000
    city.production.spearmen.reserve = 5
    var quote := game.preview_recruit_split(1, city.tile, 0, {"spearmen": 1})
    check.call(quote.available and game.recruit_split(1, city.tile, 0, quote).success and watched.call(),
        "The first recruit in an empty city restores it at once")
