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
        LAIR: _open_camp("Dragon Lair", "dragons", Game.Production.DRAGON_CYCLE_DAYS),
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
    var ally := Sites.create_warlord_army(3, ALLY, {})
    ally.heroes[0].name = "Rowan"
    ally.heroes[0].portrait_variant = Game.Tavern.NAMES.Human.Rowan
    if not g.add_scenario_army(1, ally):
        return null
    var exile := Sites.create_warlord_army(4, EXILE, {"spearmen": 1})
    exile.troop_origins = Game.TroopRoster.from_counts(exile.troops, "Human")
    if not g.add_scenario_army(2, exile):
        return null
    return g

## A camp whose guards are gone already: the lesson shows how to hire.
static func _open_camp(display_name: String, troop: String, cycle_days: int, civilization := "") -> Dictionary:
    var camp := Sites.neutral_recruitment_site(display_name, {}, {troop: Game.Production.NEUTRAL_LINES[troop].batch}, cycle_days, civilization)
    camp.guarded = false
    return camp

# Chapter, its name, step ID, what the player has achieved when the step is over. How to do it depends on the screen the
# player is on: scripts/ui/guided_lesson.gd.
const STEPS := [
    [1, "Exploring", "chest", "You reached the chest and took its treasure."],
    [2, "Battle", "patrol", "The patrol is defeated."],
    [2, "Battle", "level", "Your hero is ready to go on."],
    [3, "Allies", "join", "The Free Riders no longer stand in your way."],
    [3, "Allies", "camp", "A mercenary joined your army."],
    [3, "Allies", "lair", "A dragon joined your army."],
    [4, "Your city", "home", "Your hero is back in the city."],
    [4, "Your city", "build", "The Archery Range is under construction."],
    [4, "Your city", "day", "A new day: the Archery Range is ready."],
    [4, "Your city", "recruit", "The archers joined your army."],
    [5, "Two heroes", "share", "That is how heroes share their troops."],
    [6, "Places of power", "places", "Your hero has learned from every place of power."],
    [7, "Artifacts", "sword", "The Sword of Dominion belongs to your kingdom."],
    [8, "A rival castle", "castle", "The castle is yours. A rival hero is still at large, so the campaign goes on."],
    [9, "The Last Crown", "ring", "Your hero carries two of the three Crown Relics."],
    [9, "The Last Crown", "obelisks", "All four obelisks visited: the map shows where the last relic is buried."],
    [9, "The Last Crown", "dig", "Your hero carries all three Crown Relics, and the Ancient Forge is uncovered."],
    [9, "The Last Crown", "forge", "You forged the Last Crown and won the campaign!"],
]
