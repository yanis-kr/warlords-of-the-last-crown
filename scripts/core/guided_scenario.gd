extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Map = Game.TutorialScenario
const Sites = Game.Scenario
const HOME = Map.CAPITAL
const RIVAL = Map.RIVAL
const CHEST = Map.EXPERIENCE
const BAND := Vector2i(9, 10)
const CONTACT := Vector2i(8, 10)
const ALLY := Vector2i(6, 10)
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
    for id in g.factions:
        g.factions[id].scouted_landmarks = {}
        g._explored[id].clear()
        g._update_scouting(id)
    if not g.add_scenario_army(1, Sites.create_warlord_army(3, ALLY, {})):
        return null
    return g

# Chapter, stable step ID, command, camera/map coordinate, control, explanation, expected result.
const STEPS := [
    [1, "kingdom", "inspect", HOME, "treasury", "Your capital funds the expedition.", "Human capital and 650 gold"],
    [2, "hero", "select", HOME, "army", "Select the visiting Warlord.", "Army 1 selected"],
    [2, "range", "range", HOME, "range", "The army can reach the chest this turn.", "Chest in safe range"],
    [3, "pan", "pan", CHEST, "map", "Pan north to the chest.", "Chest centered"],
    [3, "zoom", "pinch_zoom", CHEST, "map", "Zoom in on the path.", "Closer map view"],
    [3, "preview", "preview", CHEST, "map", "Inspect the route before moving.", "No movement spent"],
    [3, "move", "confirm_route", CHEST, "move", "Confirm the route.", "Chest choices available"],
    [4, "gold", "claim_gold", CHEST, "chest_gold", "Take the gold to fund construction.", "150 gold collected"],
    [5, "scout", "inspect_guard", BAND, "guardian", "The patrol attacks adjacent travellers.", "Contact zone identified"],
    [6, "forecast", "predict", BAND, "prediction", "Review the odds before entering the zone.", "Estimate without a battle"],
    [6, "battle", "confirm_route", CONTACT, "attack", "Confirm the patrol encounter.", "Patrol defeated"],
    [6, "losses", "review", CONTACT, "battle_report", "Review casualties and experience.", "Four spearmen defeated and 40 XP earned"],
    [7, "level", "improve", CONTACT, "level_option", "Apply the offered improvement.", "Warlord reaches level 15"],
    [8, "gate", "travel", HOME, "gate", "Return through the capital gate.", "Visiting army inside"],
    [8, "build", "construct", HOME, "archery_range", "Pay 200 gold for an Archery Range.", "Construction underway"],
    [9, "complete", "next_day", HOME, "end_turn", "Advance through the passive rival turn.", "Range complete and archers ready"],
    [9, "hire", "recruit", HOME, "recruit_archers", "Hire four archers into the garrison.", "Four archers recruited"],
    [9, "transfer", "transfer", HOME, "to_army", "Transfer them within leadership capacity.", "Four archers join the Warlord"],
    [10, "next_hero", "next_hero", ALLY, "next_hero", "Cycle to the other hero.", "Second army selected"],
    [10, "wait", "wait", ALLY, "wait", "Wait with that army for the rest of the day.", "First army selected"],
    [10, "next_city", "next_city", HOME, "next_city", "Jump to an actionable city.", "Capital in focus"],
    [10, "done", "done", HOME, "done", "Finish managing the capital.", "First army remains"],
    [10, "warning", "request_end", HOME, "end_turn", "Check unfinished actions.", "Turn remains active"],
    [10, "confirm_end", "next_day", HOME, "confirm_end", "Confirm End Turn.", "New faction turn"],
    [11, "find_sword", "travel", SWORD, "map", "Visit the Sword of Dominion.", "Sword available"],
    [11, "equip", "collect", SWORD, "collect_artifact", "Collect and equip the Sword.", "Weapon equipped"],
    [11, "obelisk", "travel", OBELISKS[0], "map", "Visit an obelisk for a map fragment.", "First fragment recorded"],
    [12, "fork", "checkpoint", OBELISKS[0], "end_turn", "Begin a fresh day and remember this position.", "Both endings available"],
    [12, "road", "travel", Vector2i(14, 14), "map", "Take the road around Roadwatch.", "Rival capital in sight"],
    [12, "approach", "travel", APPROACH, "map", "Approach the rival capital from the south road.", "Siege in range"],
    [12, "steel", "siege", RIVAL, "attack", "Capture the last rival capital.", "Victory of Steel"],
    [12, "return", "restore", OBELISKS[0], "continue", "Return to the fork for the Crown route.", "Rival restored"],
    [12, "find_ring", "travel", RING, "map", "Reach the Ring of Abundance.", "Ring available"],
    [12, "ring", "collect", RING, "collect_artifact", "Collect the second relic.", "Two relics carried"],
    [12, "fragment_2", "travel", OBELISKS[1], "map", "Recover a second fragment.", "Two fragments"],
    [12, "fragment_3", "travel", OBELISKS[2], "map", "Recover a third fragment.", "Three fragments"],
    [12, "fragment_4", "travel", OBELISKS[3], "map", "Complete the map.", "Burial site revealed"],
    [12, "burial", "travel", FORGE, "map", "Reach the marked site.", "Army at the burial site"],
    [12, "rest", "next_day", FORGE, "end_turn", "Excavation needs a fresh turn.", "Full movement"],
    [12, "dig", "excavate", FORGE, "excavate", "Begin excavating the Helm.", "Excavation ordered"],
    [12, "assembly", "next_day", FORGE, "end_turn", "Recover the last relic at the Ancient Forge.", "All three relics held without victory"],
    [12, "offer", "offer_forge", FORGE, "forge", "Select a Crown Relic at the Forge.", "Confirmation available"],
    [12, "crown", "forge", FORGE, "confirm_forge", "Confirm forging the Lost Crown.", "Victory of the Crown"],
]
