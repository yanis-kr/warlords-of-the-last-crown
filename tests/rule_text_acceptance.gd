extends RefCounted

## Rule numbers in the Game Guide and in bonus descriptions are the engine's (#738). A balance change that a text does
## not follow fails here.
const Game = preload("res://scripts/core/game_state.gd")
const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Guide = preload("res://scripts/ui/game_guide.gd")
const CampaignChoices = preload("res://scripts/ui/campaign_choices.gd")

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
        city.buildings = []
        for step: String in ["Town Hall", building] if building == "City Hall" else [building]:
            city.pending_construction = {"building": step, "completes_day": 1}
            Game.Construction.complete_due(city, 1)
        incomes.append(Game.Economy.settlement_income(city) - bare)
    check.call(_numbers(text.Income) == incomes.map(str), "the guide's incomes are the engine's: %s" % text.Income)
    var costs := Game.Movement.GROUND_COSTS
    var kinds := Game.Movement.Terrain
    var steps := {"grass": kinds.GRASSLAND, "road": kinds.ROAD, "forest": kinds.FOREST, "hills": kinds.HILLS, "snow": kinds.SNOW, "swamp": kinds.SWAMP}
    for kind: String in steps:
        var cost: float = float(costs[steps[kind]]) / Game.Movement.UNITS_PER_POINT
        var said := RegEx.create_from_string(kind + " ([\\d.]+\\d|\\d)").search(text.Terrain)
        check.call(said != null and is_equal_approx(said.get_string(1).to_float(), cost), "the guide's cost of %s is the engine's: %s" % [kind, text.Terrain])
    check.call(_numbers(text["Hiring heroes"]) == [str(Game.Tavern.price(1)), str(Game.Tavern.price(2) - Game.Tavern.price(1))], "the guide's hero prices are the engine's")
    var limits := CampaignChoices.MAP_SCENARIOS.map(func(id: String) -> String: return str(Game.new(1, 42, id).faction_hero_limit()))
    check.call(_numbers(text["Most heroes at once"]) == limits and limits == ["3", "4", "6", "8", "8"], "the guide knows the hero limit of every map: %s" % text["Most heroes at once"])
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
        check.call(_numbers(improvement.description) == [_shown(improvement.amount)], "a level-up says what it gives: %s" % improvement.description)

    for item: Dictionary in Game.Artifacts.ITEMS.values():
        check.call(_numbers(item.description) == item.bonuses.values().map(_shown), "%s says what it gives: %s" % [item.name, item.description])
    var places := Opening.IMPROVEMENT_SITES.values()
    for site: Dictionary in preload("res://scripts/core/tutorial_scenario.gd").create_map(0).locations.values():
        if site.has("improvement"):
            places.append(site.improvement)
    check.call(places.size() > Opening.IMPROVEMENT_SITES.size(), "the tutorial's place is compared too")
    for place: Dictionary in places:
        check.call(_numbers(place.description) == [_shown(place.bonus)], "a place says what it gives: %s" % place.description)

## A bonus as texts show it: fractions as percent.
static func _shown(amount: float) -> String:
    return str(roundi(amount * (100.0 if amount < 1.0 else 1.0)))

static func _numbers(text: String) -> Array:
    return RegEx.create_from_string("\\d+").search_all(text).map(func(found: RegExMatch) -> String: return found.get_string())
