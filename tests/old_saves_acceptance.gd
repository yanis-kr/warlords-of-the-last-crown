extends RefCounted

## Saves written by the last v0.14 build (e8d42c7, #641) and by v0.28.0 (1e863bc, #935) load, play on and can be saved
## again.
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const AGAIN := "user://old-save-again.save"
## [folder, file, day, cities and armies of the player when it was written]
const SAVES := [["v014", "extra-small-day-14", 14, 1, 3], ["v014", "small-day-14", 14, 3, 2],
    ["v028", "extra-small-day-14", 14, 1, 2], ["v028", "seeded-small-day-14", 14, 3, 2], ["v028", "classic-day-6", 6, 1, 1]]

static func run(check: Callable, _tree: SceneTree) -> void:
    for saved: Array in SAVES:
        var title := "%s save %s" % [saved[0], saved[1]]
        var read: Dictionary = Save.read("res://tests/fixtures/saves-%s/%s.save" % [saved[0], saved[1]])
        check.call(read.error == OK, "%s loads" % title)
        if read.error != OK:
            continue
        var game: Game = read.state
        check.call(game.day == saved[2] and game.player == 1 and game.owned_settlements(1).size() == saved[3]
            and game.factions[1].armies.size() == saved[4], "%s: the day, cities and armies are as they were" % title)
        if saved[0] == "v028":
            _keeps_its_values(check, game, title)
        check.call(game.end_turn(1), "%s: the player can end the turn" % title)
        for _seat in game.factions.size():
            if game.is_computer_turn():
                AI.play_turn(game)
        check.call(game.player == 1 and game.day == saved[2] + 1, "%s: the rivals play and the next day begins" % title)
        check.call(Save.write(game, false, AGAIN) == OK and Save.read(AGAIN).state.snapshot() == game.snapshot(),
            "%s: it can be saved and loaded again" % title)
        DirAccess.remove_absolute(AGAIN)

## What a campaign was started with stays (#930, #931); only the name of the obelisks is new (#929).
static func _keeps_its_values(check: Callable, game: Game, title: String) -> void:
    var places := {}
    var camps := []
    for site: Dictionary in game.locations.values():
        if site.has("improvement"):
            places[site.name] = site.improvement.bonus
        if site.get("guarded", false) and site.name in ["Mercenary Camp", "Forest Encampment"]:
            camps.append(site.guardians)
    check.call(places.get("Warrior's Academy") == 5 and places.get("Raven Shrine", 50) == 50, "%s: Academy and Shrine keep their values" % title)
    check.call(camps.all(func(guards: Dictionary) -> bool: return guards == {"spearmen": 24, "archers": 12, "cavalry": 6}),
        "%s: camps keep their guards" % title)
    var stones: Array = game.locations.values().filter(func(site: Dictionary) -> bool: return site.get("fragment", false))
    check.call(stones.size() == 4 and stones.all(func(site: Dictionary) -> bool: return site.name == "Obelisk"),
        "%s: four obelisks" % title)
