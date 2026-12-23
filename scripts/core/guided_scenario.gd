extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Map = Game.TutorialScenario
const Sites = Game.Scenario
const HOME = Map.CAPITAL
const RIVAL = Map.RIVAL
const CHEST = Map.EXPERIENCE
const BAND := Vector2i(9, 10)
const CONTACT := Vector2i(8, 10)
const ALLY := Vector2i(8, 13)
const SWORD := Vector2i(9, 12)
const RING := Vector2i(11, 11)
const OBELISKS := [Vector2i(11, 12), Vector2i(11, 10), Vector2i(11, 9), Vector2i(11, 8)]
const FORGE := Vector2i(11, 7)
const APPROACH := Vector2i(16, 12)

# One isolated opening. Once built, every step uses ordinary game commands.
static func create() -> Game:
    var g := Game.new(1, 38, Game.TUTORIAL)
    var capital: Dictionary = g.factions[1].capital
    capital.buildings = ["Barracks", "Tavern"]
    capital.military_completion_days = {"Barracks": 1}
    capital.production = {"spearmen": capital.production.spearmen}
    capital.garrison.clear()
    capital.garrison_origins.clear()
    capital.garrison_capacity = 30
    var army := g.selected_army(1)
    army.troops = {"dragons": 2}
    army.troop_origins = Game.TroopRoster.from_counts(army.troops, Game.TroopRoster.NEUTRAL)
    army.heroes[0].level = 14
    army.heroes[0].experience = Game.Heroes.experience_for_level(15) - 40
    var rival: Dictionary = g.factions[2].capital
    rival.garrison = {"spearmen": 2}
    rival.garrison_origins = Game.TroopRoster.from_counts(rival.garrison, "Human")
    g.locations = {
        CHEST: Sites.chest_site("Small"),
        BAND: {"name": "Patrol", "neutral_encounter": true, "guarded": true, "guardians": {"spearmen": 4}},
        SWORD: Sites.artifact_site(Game.Artifacts.SWORD),
        RING: Sites.artifact_site(Game.Artifacts.RING),
    }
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
    if not g.add_scenario_army(1, ally):
        return null
    return g

# Chapter, its name, step ID, what the player has achieved when the step is over. How to do it depends on the screen the
# player is on: scripts/ui/guided_lesson.gd.
const STEPS := [
    [1, "Exploring", "chest", "You reached the chest and took its treasure."],
    [2, "Battle", "patrol", "The patrol is defeated."],
    [2, "Battle", "level", "Your hero is ready to go on."],
    [3, "Your city", "home", "Your hero is back in the city."],
    [3, "Your city", "build", "The Archery Range is under construction."],
    [3, "Your city", "day", "A new day: the Archery Range is ready."],
    [3, "Your city", "recruit", "The archers joined your army."],
    [4, "Two heroes", "share", "That is how heroes share their troops."],
    [5, "Artifacts", "sword", "The Sword of Dominion belongs to your kingdom."],
    [5, "Artifacts", "obelisk", "You know the first piece of the map."],
    [6, "Victory", "castle", "You captured the last rival castle."],
]
