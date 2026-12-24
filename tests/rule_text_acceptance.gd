extends RefCounted

## Rule numbers in the Game Guide and in bonus descriptions are the engine's (#738). A balance change that a text does
## not follow fails here.
const Game = preload("res://scripts/core/game_state.gd")
const Guide = preload("res://scripts/ui/game_guide.gd")

static func run(check: Callable, _tree: SceneTree) -> void:
    var text := {}
    for topic: Dictionary in Guide.topics():
        for section: Array in topic.sections:
            text[section[0]] = section[1]
            check.call(not section[1].contains("%d") and not section[1].contains("%s"), "the guide fills in every number: %s" % section[0])
    var city: Dictionary = Game.new().factions[1].capital.duplicate(true)
    city.occupation_turns = 0
    city.occupied_this_turn = false
    city.buildings = []
    var bare := Game.Economy.settlement_income(city)
    var incomes: Array[int] = [Game.Economy.faction_income([city]) - bare, bare]
    for building: String in ["Market", "Town Hall", "City Hall"]:
        city.buildings = [building]
        incomes.append(Game.Economy.settlement_income(city) - bare)
    check.call(_numbers(text.Income) == incomes.map(str), "the guide's incomes are the engine's: %s" % text.Income)
    var costs := Game.Movement.GROUND_COSTS
    var kinds := Game.Movement.Terrain
    var steps := {"grass": kinds.GRASSLAND, "road": kinds.ROAD, "forest": kinds.FOREST, "hills": kinds.HILLS, "snow": kinds.SNOW, "swamp": kinds.SWAMP}
    for kind: String in steps:
        var cost: float = float(costs[steps[kind]]) / Game.Movement.UNITS_PER_POINT
        var said := RegEx.create_from_string(kind + " ([\\d.]+\\d|\\d)").search(text.Terrain)
        check.call(said != null and is_equal_approx(said.get_string(1).to_float(), cost), "the guide's cost of %s is the engine's: %s" % [kind, text.Terrain])
    check.call(_numbers(text.Merge) == [str(Game.ARMY_HERO_LIMIT)], "the guide knows how many heroes an army holds")
    for hero_class: String in Game.Heroes.MILESTONES:
        var ranks: Dictionary = Game.Heroes.MILESTONES[hero_class]
        check.call(_numbers(text["Level up"]) == ranks.keys().map(str), "the guide's rank levels are the %s's" % hero_class)
        for level: int in ranks:
            for key: String in HeroRankSheet.SUMS:
                if ranks[level].has(key):
                    var amount := roundi(ranks[level][key] * HeroRankSheet.SUMS[key][1])
                    check.call(_numbers(ranks[level].description).has(str(amount)), "%s, level %d says %d: %s" % [hero_class, level, amount, ranks[level].description])
    for attribute: String in Game.Heroes.IMPROVEMENTS:
        var improvement: Dictionary = Game.Heroes.IMPROVEMENTS[attribute]
        var amount := roundi(improvement.amount * (100 if improvement.amount < 1 else 1))
        check.call(_numbers(improvement.description) == [str(amount)], "a level-up says what it gives: %s" % improvement.description)

static func _numbers(text: String) -> Array:
    return RegEx.create_from_string("\\d+").search_all(text).map(func(found: RegExMatch) -> String: return found.get_string())
