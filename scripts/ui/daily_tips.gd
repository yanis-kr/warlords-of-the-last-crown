extends RefCounted

## The Tip of the day (issue #889): one short piece of advice in the report that opens each day. The day and the map
## alone decide which one, so a resumed day shows the same tip and saves hold nothing about it. Numbers are the engine's.

const Battle = preload("res://scripts/core/battle.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Game = preload("res://scripts/core/game_state.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Production = preload("res://scripts/core/production.gd")
const PREFERENCE_PATH := "user://preferences.cfg"

## Maps where the only cities are the capitals, and maps where piles of gold lie about.
const CAPITALS_ONLY: Array[String] = [Game.EXTRA_SMALL]
const GOLD_MAPS: Array[String] = Game.WIDE_MAPS

static var override := -1  # -1 = the player's saved choice, 0 = force off, 1 = force on (tests)

static func enabled(path := PREFERENCE_PATH) -> bool:
    return override == 1 if override >= 0 else saved(path)

static func saved(path := PREFERENCE_PATH) -> bool:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return true
    var value: Variant = config.get_value("tips", "enabled", true)
    return value if value is bool else true

static func save(on: bool, path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)  # keeps the other preferences
    config.set_value("tips", "enabled", on)
    config.save(path)

## The opening tips in order, one a day, then the general ones in order, again and again.
static func for_day(day: int, scenario_id: String) -> String:
    var first := opening(scenario_id)
    if day <= first.size():
        return first[maxi(day, 1) - 1]
    var rest := general(scenario_id)
    return rest[(day - first.size() - 1) % rest.size()]

static func opening(scenario_id: String) -> Array[String]:
    return [
        _tr("Don't rush at your rival with a small force. Hire the Spearmen waiting in your Barracks and build an Archery Range first.")
            if scenario_id in CAPITALS_ONLY else
            _tr("Don't rush to attack a nearby settlement with a small force. Hire the Spearmen waiting in your Barracks and build an Archery Range first."),
        _tr("A new Archery Range has Archers ready to hire at once. They hit hard but fall quickly, so keep Spearmen in the army to take the blows."),
        _tr("A hero alone moves %d points a day, and only %d with Spearmen. But a hero without an army is very weak: scout with one, don't fight.")
            % [Movement.INDEPENDENT_HERO_POINTS, Movement.TROOPS.spearmen.points],
        _tr("You can take garrison troops along to strengthen an attack. An empty city falls without a fight, so leave them home when a rival is near."),
        _tr("Tap an enemy to see the forecast before you attack. If the odds are poor, come back with more troops."),
    ]

static func general(scenario_id: String) -> Array[String]:
    var market: int = Construction.BUILDINGS.Market.cost
    var market_income := _city_income(["Market"]) - _city_income([])
    var tips: Array[String] = [
        _tr("New recruits arrive every %d days, and a building holds only two deliveries. Hire them before the places are full.") % Production.CYCLE_DAYS,
        _tr("A Market costs %d gold and earns %d a day. It pays for itself in %d days, so build it early.")
            % [market, market_income, ceili(float(market) / market_income)],
        _tr("Roads cost half as much movement as grass. The longer way by road is often the faster one."),
        _tr("Hostile armies attack anyone who steps onto a square beside them. Leave a gap when you pass."),
        _tr("Troops who survive a battle recover fully. Winning with a strong army costs far less than winning narrowly."),
        _tr("A second hero can collect treasure while the first one fights. Hire heroes at a Tavern."),
        _tr("Each city can build one thing at a time. A city that builds nothing is wasting days."),
        _tr("The slowest troop sets the pace. One Ballista slows a whole army of Cavalry."),
        _tr("Spearmen fall first and heroes last. Cheap Spearmen protect your expensive troops."),
        _tr("A chest gives gold or experience. Early gold buys troops; experience makes a hero stronger for the whole campaign."),
        _tr("A captured city earns nothing and trains no one on the first day after. Leave some troops to hold it."),
        _tr("Special places improve each hero once. Bring your other heroes there too."),
        _tr("Cavalry moves %d points a day, twice as far as Spearmen. An army of Cavalry alone is good for quick strikes.") % Movement.TROOPS.cavalry.points,
        _tr("City Walls give the troops inside +%d%% attack and +%d%% defense, and the garrison more room.")
            % [roundi(Battle.CITY_WALLS.attack_bonus * 100), roundi(Battle.CITY_WALLS.defense_bonus * 100)],
        _tr("More leadership means more troops. If your hero has no room left, choose it when a level up offers it."),
        _tr("An army on a watchtower sees farther. Leave troops there to keep watch and report enemies on the road."),
        _tr("Up to %d heroes can share an army. Each leads their own troops, but only the best bonus of each kind counts.") % Game.ARMY_HERO_LIMIT,
        _tr("One Crown relic is buried. Obelisks show where. Digging needs a full day's movement, so arrive the day before."),
        _tr("A fallen hero is not lost. Send another hero to the place where they fell and pay to bring them back."),
        _tr("Dragons guard their own lair. Come late, with a large army, %d gold and a hero with %d leadership to spare.")
            % [Production.NEUTRAL_LINES.dragons.price, Movement.TROOPS.dragons.leadership],
        _tr("Watch for news that a rival is forging the Crown. Taking one relic from them stops it.")
            if scenario_id == Game.EXTRA_SMALL else
            _tr("The Crown is forged at the Ancient Forge by one hero with all its relics. Don't let a rival hero gather them."),
    ]
    if scenario_id in GOLD_MAPS:
        tips.insert(6, _tr("Piles of gold lie away from the roads. Some are guarded, so bring a few troops."))
    return tips

static func _city_income(buildings: Array) -> int:
    return Economy.settlement_income({"occupation_turns": 0, "occupied_this_turn": false, "buildings": buildings})

static func _tr(text: String) -> String:
    return TranslationServer.translate(text)
