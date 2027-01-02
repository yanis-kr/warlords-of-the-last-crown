extends RefCounted

## The Game Guide (issue #609): what a player needs to know, in the words of the deployed rules. Numbers that the engine
## owns are read from it, so the guide cannot drift from the game.

const Battle = preload("res://scripts/core/battle.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Game = preload("res://scripts/core/game_state.gd")
const GoldPiles = preload("res://scripts/core/gold_piles.gd")
const Treasures = preload("res://scripts/core/treasures.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const Production = preload("res://scripts/core/production.gd")
const Tavern = preload("res://scripts/core/tavern.gd")
const CampaignChoices = preload("res://scripts/ui/campaign_choices.gd")
const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

const TROOP_ORDER: Array[String] = ["spearmen", "archers", "cavalry", "giant_eagles", "heavy_shooters", "dragons"]

const LEGEND: Array[String] = [
    "Long ago, the First King united the rival kingdoms through the power of a magical Crown. Their realm was the First Kingdom.",
    "After his death, the kingdom fell into war. To prevent the Crown from falling into the wrong hands, its guardians broke it at the Ancient Forge, sealed its power in legendary relics and scattered them across the land.",
    "Centuries later, rival warlords rise again. It is said that one of them will uncover the relics and reforge the Crown. Whoever does will command the ancient powers of the First Kingdom — powers no mortal army can withstand.",
    "Conquer your rivals or reclaim the Crown.",
    "The fate of the kingdom is yours to decide.",
]

## [{title, art (manifest id), sections: [[heading, body], ...]}]
static func topics() -> Array[Dictionary]:
    return [
        {"title": "How to win", "art": "plate_report_seal", "sections": [
            ["Victory of Steel", "Take every rival city and defeat every rival hero."],
            ["Victory of the Crown", "In Extra Small, hold the Helm of Sovereignty, Sword of Dominion and Ring of Abundance across your heroes, then choose Forge Crown, wherever they stand. Forging takes a day: the Crown is yours when your next turn begins. The other kingdoms are warned and see your relic bearers, and losing a relic stops the forging. Rivals forge the same way. Elsewhere, one hero must forge the Crown at the Ancient Forge."],
            ["Finding the relics", "Some relics are guarded in the open. One is buried: visit all obelisks to learn where. Then tap Burial Site on the map to be shown the place, even in undiscovered land, and dig there with a hero. The find also reveals the Forge."],
        ]},
        {"title": "Your turn", "art": "plate_journal_spread", "sections": [
            ["What to do each day", "Move your heroes, collect what you find, build in your cities and recruit troops. Then press End Turn."],
            ["Your rivals", "Every rival kingdom then takes its own turn. You see only what happens within sight of your heroes and cities."],
            ["Hot Seat", "Several players can share one device. Under New Campaign, choose the number of humans. They start far apart; tap a kingdom to change who plays it. After each turn the map is hidden until the next player presses Ready. Computers play the other kingdoms."],
            ["The Kingdom Report", "Each new day opens with a report of your treasury, finished buildings, battles, rumors about your rivals and a tip of the day. Settings turns the rumors or the tips off, and the story before a campaign too. Open the menu, then World to see each realm’s cities and heroes. Tap an entry with an arrow to go there."],
        ]},
        {"title": "Moving", "art": "hero_mounted_ranger_human", "sections": [
            ["Tap twice", "Select a hero, tap a destination to see the route, then tap again to go. A long route continues on later days when you press Move again."],
            ["Looking around", "Drag the map to move it. Pinch, or turn the mouse wheel, to zoom. Tap a hero or city in the Heroes and Cities lists to go there."],
            ["Hold and double tap", "Hold one of your cities to open it. Double tap it to send the selected hero there; with no hero to send, that opens the city too. Hold an enemy hero to compare your army with theirs, as far as your scouting tells. Hold any other square to read about it. With a mouse, hold the left button."],
            ["Large maps", "On maps larger than Extra Small, Map shows the whole land. Tap a place to go there. This moves no hero. Back returns to your hero."],
            ["Pace", "The slowest troop sets the pace of the whole army. A hero without troops has %d movement points a day.\n%s" % [Movement.INDEPENDENT_HERO_POINTS, _paces()]],
            ["Terrain", "Movement points for one step: %s. Mountains and water stop everyone who cannot fly. An army flies only when all its troops do. A Ranger of the highest rank takes any army across." % _terrain()],
        ]},
        {"title": "Fighting", "art": "plate_battle_field", "sections": [
            ["Before you attack", "Tap an enemy to compare both sides. The forecast tells you whether the odds are in your favor. Tap again to attack, or to read the offer of an army that is willing to join."],
            ["Passing an enemy", "Hostile armies, neutral or of another kingdom, attack anyone who steps onto a square beside them. An army inside a city waits there. Routes go around the enemies you see, if there is a way."],
            ["What decides a battle", "Heroes fight beside their troops with their own attack and defense, and artifacts add to both.
Bonuses for troops do not add up between heroes: only the hero with the best bonus counts.
City Walls give the troops defending the city +%d%% attack and +%d%% defense, on top of their hero's bonus, and every defender +%d defense.
Luck changes each side's damage by up to a fifth in every round. The forecast allows for that; Army Power leaves luck out." % [roundi(Battle.CITY_WALLS.attack_bonus * 100), roundi(Battle.CITY_WALLS.defense_bonus * 100), Battle.CITY_WALLS.defense]],
            ["Who falls first", "Battles are fought automatically, round by round. Troops fall in this order: %s. Heroes fall last." % ", ".join(Battle.TROOPS.keys().map(_name))],
            ["Afterwards", "The report shows who fell, who survived and what you won. To bring back a fallen hero, stop an army with room for one more hero where they fell and pay in gold. Your kingdom needs a free hero place too."],
            ["Troops", _troops()],
        ]},
        {"title": "Building", "art": "building_town_hall_human", "sections": [
            ["One at a time", "Open a city and tap a building site. Each city builds one thing at a time, and work stops while the city is occupied."],
            ["Income", "Your kingdom earns %d gold a day plus %d for each city. A Market adds %d. A Town Hall adds %d, and a City Hall raises that to %d." % [
                Economy.BASIC_FACTION_INCOME, _city_income([]), _added_income("Market"), _added_income("Town Hall"), _added_income("City Hall")]],
            ["Town Hall and City Hall", "Each hero who comes to a city of your kingdom with a Town Hall gains %d experience, once in each city. A City Hall gives another %d. A new hero gains it on returning, not when hired." % [Construction.HALL_XP, Construction.HALL_XP]],
            ["Buildings", _buildings()],
        ]},
        {"title": "Recruiting", "art": "building_barracks_human", "sections": [
            ["Hiring troops", "Each military building trains one kind of troop. New recruits arrive every %d days and wait in the city until you hire them." % Production.CYCLE_DAYS],
            ["Prices", _prices()],
            ["Dragons", "Dragons cannot be trained. Hire one at a dragon lair for %d gold." % Production.NEUTRAL_LINES.dragons.price],
            ["Garrison", "Recruits join the hero in the city first, up to his leadership. The rest join the garrison, which defends the city. Tap troops on the city screen to move them between the two."],
        ]},
        {"title": "Armies", "art": "troop_portrait_cavalry", "sections": [
            ["Leadership", "A hero can lead only so many troops. Stronger troops take more leadership, and the same amount of room in a garrison. The Recruit screen shows it beside a crown:\n%s" % _leadership()],
            ["Sharing a square", "Your armies can stop on the same square. They stay separate until you merge them. The strongest one defends the square."],
            ["Merge", "Press Merge when two of your armies share a square. It costs no movement, and the new army is as tired as the more tired of the two. An army can have up to %d heroes." % Game.ARMY_HERO_LIMIT],
            ["Split", "An army with more than one hero can split. Choose who goes. The troops are shared out, and you can move them between the two armies right away. Both armies stay on the square, and it costs no movement."],
            ["Exchange", "Send a hero to another of your heroes, or press Meet Hero when they stand together or side by side. Drag troops and artifacts from one to the other. Divide moves only part of a stack. It costs no movement, but tired troops slow the army that takes them."],
        ]},
        {"title": "Heroes", "art": "hero_portrait_warlord_human", "sections": [
            ["Three classes", "A Warlord makes troops attack harder. A Warden makes them harder to hurt. A Ranger moves farther and sees farther."],
            ["Experience", "Heroes gain experience from battles, captured cities and discoveries. The highest level is %d." % Heroes.MAX_LEVEL],
            ["Level up", "At each new level you choose one of three improvements. It works at once, even in the middle of a move. Levels %s bring a new title with its own power." % _rank_levels()],
            ["Hiring heroes", "Hire more heroes at a Tavern. The first costs %d gold, and each further one %d more. Hire one a day at most."
                % [Tavern.BASE_PRICE, Tavern.PRICE_STEP]],
            ["Most heroes at once", "The size of the map sets how many living heroes your kingdom can have, the first one included. A fallen hero frees a place.\n%s" % _hero_limits()],
        ]},
        {"title": "Artifacts", "art": "artifact_sword_of_dominion", "sections": [
            ["Wearing them", "A hero wears one artifact of each kind. A better one is put on by itself, and the other goes into the backpack. You can change this on the hero screen."],
            ["Moving them", "On the hero screen, hold an artifact and drag it to its slot, the backpack or another hero of the same army. Or tap it, then tap a green place or the other hero. An artifact stays if the troops need its leadership."],
            ["What they do", "Artifacts raise attack, defense, leadership, movement, sight or income. Tap one to read its effect."],
            ["Treasure chests", "A chest offers a choice: gold for the kingdom or experience for the hero."],
            ["Ancient Tomes", "Walk onto a tome to read it. Every hero in the army gains %d experience, and the tome is gone." % Treasures.TOME_EXPERIENCE],
            ["Places of power", "Libraries, shrines, academies, lodges and fountains improve every hero in the army that comes by, once for each hero."],
            ["Gold piles", "On every map but Extra Small, piles of %d to %d gold lie away from the roads. Walk onto one to take it. Some have a few guards, and those hold more. They suit a second hero with a small army." % [GoldPiles.OPEN_GOLD.x, GoldPiles.GUARDED_GOLD.y]],
            ["Crown relics", "Relics are artifacts too. Equipped and backpack relics both count. Only equipped relics grant bonuses."],
        ]},
    ]

static func _name(troop: String) -> String:
    return RosterNames.troop_name(troop, "Human")

## What a city with these buildings earns in a day, asked of the engine.
static func _city_income(buildings: Array) -> int:
    return Economy.settlement_income({"occupation_turns": 0, "occupied_this_turn": false, "buildings": buildings})

static func _added_income(building: String) -> int:
    return _city_income([building]) - _city_income([])

static func _terrain() -> String:
    var kinds := {"grass": Movement.Terrain.GRASSLAND, "road": Movement.Terrain.ROAD, "forest": Movement.Terrain.FOREST,
        "hills": Movement.Terrain.HILLS, "snow": Movement.Terrain.SNOW, "swamp": Movement.Terrain.SWAMP}
    return ", ".join(kinds.keys().map(func(kind: String) -> String:
        return "%s %s" % [kind, MovementFormat.from_units(Movement.GROUND_COSTS[kinds[kind]])]))

static func _hero_limits() -> String:
    var lines := PackedStringArray()
    for map: int in CampaignChoices.MAPS.size():
        lines.append("%s: %d" % [CampaignChoices.MAPS[map], Game.SCENARIOS[CampaignChoices.MAP_SCENARIOS[map]].FACTION_HERO_LIMIT])
    return "\n".join(lines)

static func _rank_levels() -> String:
    var levels: Array = Heroes.MILESTONES.values()[0].keys()
    return "%s and %d" % [", ".join(levels.slice(0, -1).map(str)), levels.back()]

static func _paces() -> String:
    return " · ".join(TROOP_ORDER.map(func(troop: String) -> String:
        return "%s %d" % [_name(troop), Movement.TROOPS[troop].points]))

static func _leadership() -> String:
    return " · ".join(TROOP_ORDER.map(func(troop: String) -> String:
        return "%s %d" % [_name(troop), Movement.TROOPS[troop].leadership]))

static func _troops() -> String:
    return "\n".join(TROOP_ORDER.map(func(troop: String) -> String:
        var stats: Dictionary = Battle.TROOPS[troop]
        return "%s: attack %d, defense %d, health %d" % [_name(troop), stats.attack, stats.defense, stats.hp]))

static func _prices() -> String:
    var lines := PackedStringArray()
    for troop: String in TROOP_ORDER:
        if Production.LINES.has(troop):
            var line: Dictionary = Production.LINES[troop]
            lines.append("%s: %d gold each, %d arrive at a time" % [_name(troop), line.price, line.batch])
    return "\n".join(lines)

static func _buildings() -> String:
    var lines := PackedStringArray()
    for building: String in Construction.BUILDINGS:
        var facts: Dictionary = Construction.BUILDINGS[building]
        var line := "%s: %d gold, %d %s" % [building, facts.cost, facts.days, "day" if facts.days == 1 else "days"]
        if not facts.requires.is_empty():
            line += " (needs %s)" % " and ".join(facts.requires)
        lines.append(line)
    return "\n".join(lines)
