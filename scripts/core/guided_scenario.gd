extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Map = Game.TutorialScenario
const Sites = Game.Scenario
const HOME = Map.CAPITAL
const RIVAL = Map.RIVAL
const CHEST = Map.EXPERIENCE
const BAND := Vector2i(9, 8)  # far enough up that the way from the gate to the chest is direct (#741)
const RIDERS := Vector2i(10, 10)
const CAMP := Vector2i(7, 8)
const LAIR := Vector2i(5, 9)
const NEST := Vector2i(5, 7)
## Mara goes to the Lair first (#955). With her troops she always falls there and takes one or two of the three Dragons with
## her, whatever the luck; what is left the hero of the lesson beats without a loss. guided_acceptance.gd proves both.
const MARA_ID := 5
const MARA := Vector2i(4, 11)
const MARA_LEVEL := 5
const MARA_TROOPS := {"spearmen": 30, "archers": 20, "cavalry": 10, "heavy_shooters": 2}
const LAIR_GUARDS := {"dragons": 3}
const ROWAN_ID := 3
## Every kind of place that improves a hero, in the order of the lesson.
const PLACES := {
    Vector2i(6, 15): "Library",
    Vector2i(8, 16): "Raven Shrine",
    Vector2i(10, 16): "Warrior's Academy",
    Vector2i(12, 16): "Fountain of Endurance",
    Vector2i(11, 14): "Ranger's Lodge",
}
const ALLY := Vector2i(8, 13)
const SWORD := Vector2i(9, 12)
const RING := Vector2i(11, 11)
const OBELISKS := [Vector2i(11, 12), Vector2i(11, 10), Vector2i(11, 9), Vector2i(11, 8)]
const FORGE := Vector2i(15, 2)  # in land nobody has seen when the last obelisk is read (#897)
const DIG_ROAD := Vector2i(15, 4)  # seen from the last obelisk; from here the burial site comes out of the dark
const APPROACH := Vector2i(16, 12)
## A rival hero far from everything the lesson visits: with it the campaign goes on after the castle has fallen (#897).
const EXILE := Vector2i(22, 21)

# One isolated opening. Once built, every step uses ordinary game commands.
static func create() -> Game:
    var g := Game.new(1, 38, Game.TUTORIAL)
    g.factions[1].gold = 200 + Game.Production.NEUTRAL_LINES.dragons.price + Game.Production.LINES.cavalry.price \
        + Game.Production.NEUTRAL_LINES.giant_eagles.price + Game.Heroes.resurrection_price({"level": MARA_LEVEL}) \
        + Game.Construction.BUILDINGS["Archery Range"].cost + Game.Production.LINES.archers.price * Game.Production.LINES.archers.batch
    var capital: Dictionary = g.factions[1].capital
    capital.buildings = ["Barracks", "Tavern"]
    capital.military_completion_days = {"Barracks": 1}
    capital.production = {"spearmen": capital.production.spearmen}
    capital.garrison.clear()
    capital.garrison_origins.clear()
    capital.garrison_capacity = 40
    var army := g.selected_army(1)
    army.troops = {"dragons": 2}
    army.troop_origins = Game.TroopRoster.from_counts(army.troops, Game.TroopRoster.NEUTRAL)
    army.heroes[0].level = 14
    army.heroes[0].leadership = 240
    army.heroes[0].experience = Game.Heroes.experience_for_level(15) - 40
    var rival: Dictionary = g.factions[2].capital
    rival.garrison = {"spearmen": 2}
    rival.garrison_origins = Game.TroopRoster.from_counts(rival.garrison, "Human")
    g.locations = {
        CHEST: Sites.chest_site("Small"),
        BAND: {"name": "Patrol", "neutral_encounter": true, "guarded": true, "guardians": {"spearmen": 4}},
        RIDERS: {"name": "Free Riders", "neutral_encounter": true, "guarded": true, "guardians": {"cavalry": 3},
            "civilization": "Human", "join_offer": "free"},
        CAMP: _open_camp("Mercenary Camp", "cavalry", Game.Production.CYCLE_DAYS, "Human"),
        LAIR: Sites.neutral_recruitment_site("Dragon Lair", LAIR_GUARDS.duplicate(),
            {"dragons": Game.Production.NEUTRAL_LINES.dragons.batch}, Game.Production.DRAGON_CYCLE_DAYS),
        NEST: _open_camp("Eagle Nest", "giant_eagles", Game.Production.CYCLE_DAYS),
        SWORD: Sites.artifact_site(Game.Artifacts.SWORD),
        RING: Sites.artifact_site(Game.Artifacts.RING),
    }
    for tile: Vector2i in PLACES:
        g.locations[tile] = Sites.improvement_site(PLACES[tile])
    for tile in OBELISKS:
        g.locations[tile] = {"name": "Obelisk", "guarded": false, "fragment": true}
    g.burial_tile = FORGE
    var guard: Dictionary = g.factions[2].armies.values()[0]
    guard.troops = {"archers": 3}
    guard.troop_origins = Game.TroopRoster.from_counts({"archers": 3}, "Human")
    for id in g.factions:
        g.factions[id].scouted_landmarks = {}
        g._explored[id].clear()
        g._update_scouting(id)
    # Three classes: merged, the army has a bonus from each of them.
    var mara := _named_army(MARA_ID, "Warden", "Mara", MARA, MARA_TROOPS)
    mara.heroes[0].level = MARA_LEVEL
    mara.heroes[0].experience = Game.Heroes.experience_for_level(MARA_LEVEL)
    mara.heroes[0].leadership = 120
    mara.troop_origins = Game.TroopRoster.from_counts(mara.troops, "Human")
    for companion: Dictionary in [_named_army(ROWAN_ID, "Ranger", "Rowan", ALLY, {}), mara]:
        if not g.add_scenario_army(1, companion):
            return null
    var exile := Sites.create_warlord_army(4, EXILE, {"spearmen": 1})
    exile.troop_origins = Game.TroopRoster.from_counts(exile.troops, "Human")
    if not g.add_scenario_army(2, exile):
        return null
    return g

static func _named_army(id: int, hero_class: String, hero_name: String, tile: Vector2i, troops: Dictionary) -> Dictionary:
    var army := Sites.create_warlord_army(id, tile, troops)
    army.heroes = [Game.Heroes.create(id, hero_class, hero_name)]
    army.heroes[0].portrait_variant = Game.Tavern.NAMES.Human[hero_name]
    return army

## A camp whose guards are gone already: the lesson shows how to hire.
static func _open_camp(display_name: String, troop: String, cycle_days: int, civilization := "") -> Dictionary:
    var camp := Sites.neutral_recruitment_site(display_name, {}, {troop: Game.Production.NEUTRAL_LINES[troop].batch}, cycle_days, civilization)
    camp.guarded = false
    return camp

## What these steps say when the Lair was taken without Mara's fall.
const NOBODY_FELL := {
    "fall": "The Dragons are beaten, and nobody had to fall.",
    "return": "A dragon joined your army. When a hero falls, another one can bring them back for gold where it happened.",
}

# Chapter, its name, step ID, what the player has achieved when the step is over. How to do it depends on the screen the
# player is on: scripts/ui/guided_lesson.gd.
const STEPS := [
    [1, "Exploring", "chest", "You reached the chest and took its treasure."],
    [2, "Battle", "patrol", "The patrol is defeated."],
    [2, "Battle", "level", "Your hero is ready to go on."],
    [3, "A fallen hero", "fall", "Mara has fallen, but the Dragons she killed do not come back."],
    [3, "A fallen hero", "lair", "The Lair is free, and a dragon joined your army."],
    [3, "A fallen hero", "return", "Mara is back, with her level and skills but without troops. She travels in your army now."],
    [4, "Allies", "nest", "Giant Eagles joined your army."],
    [4, "Allies", "camp", "A mercenary joined your army."],
    [4, "Allies", "join", "The Free Riders no longer stand in your way."],
    [5, "Your city", "home", "Your hero is back in the city."],
    [5, "Your city", "build", "The Archery Range is under construction."],
    [5, "Your city", "day", "A new day: the Archery Range is ready."],
    [5, "Your city", "recruit", "The archers joined your army."],
    [6, "Heroes together", "share", "That is how heroes share their troops."],
    [6, "Heroes together", "merge", "Your heroes now travel and fight as one army."],
    [7, "Places of power", "places", "Your hero has learned from every place of power."],
    [8, "Artifacts", "sword", "The Sword of Dominion belongs to your kingdom."],
    [9, "A rival castle", "castle", "The castle is yours. A rival hero is still at large, so the campaign goes on."],
    [10, "The Last Crown", "ring", "Your hero carries two of the three Crown Relics."],
    [10, "The Last Crown", "obelisks", "All four obelisks visited: the map shows where the last relic is buried."],
    [10, "The Last Crown", "dig", "Your hero carries all three Crown Relics, and the Ancient Forge is uncovered."],
    [10, "The Last Crown", "forge", "You forged the Last Crown and won the campaign!"],
]
