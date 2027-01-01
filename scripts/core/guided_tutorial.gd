extends RefCounted
## The Guided Tutorial (TAD 37.3): an ordinary campaign of its own and the list of what the player does in it.
## A step is over when the campaign has reached its result, whoever got it there: the player or Next.

const Scenario = preload("res://scripts/core/guided_scenario.gd")
const Game = Scenario.Game
const Saves = preload("res://scripts/core/campaign_save.gd")
const SAVE_PATH := "user://guided.save"
const PROGRESS_PATH := "user://guided_progress.cfg"
const LESSON := 4  # goes up when steps or map change: kept progress of another lesson fits neither

var game: Game
var index := 0
var finished := false
var _starts := {}  # step index -> the campaign as it was when that step began
var _failed_at := 0  # the furthest step that could not be finished
var _failures := 0  # how often, since the lesson last got past it

func _init() -> void:
    restart()

func restart() -> void:
    game = Scenario.create()
    index = 0
    finished = false
    _starts = {0: game.snapshot()}
    _failures = 0

func current() -> Dictionary:
    if finished or game == null:
        return {}
    var row: Array = Scenario.STEPS[index]
    return {"chapter": row[0], "title": row[1], "id": row[2], "result": row[3], "number": index + 1,
        "total": Scenario.STEPS.size()}

## The army of the hero this lesson is about, wherever it is. Empty when the hero has fallen.
func army() -> Dictionary:
    return _army_of(1)

## Rowan's army while it goes its own way.
func ally() -> Dictionary:
    return _apart(Scenario.ROWAN_ID)

## Mara's army while it goes its own way.
func vanguard() -> Dictionary:
    return _apart(Scenario.MARA_ID)

func _army_of(hero_id: int) -> Dictionary:
    for candidate: Dictionary in game.factions[1].armies.values():
        if candidate.heroes.any(func(hero: Dictionary) -> bool: return hero.id == hero_id):
            return candidate
    return {}

func _apart(hero_id: int) -> Dictionary:
    var found := _army_of(hero_id)
    return {} if found == army() else found

## How many Dragons still guard the Lair.
func lair_guards() -> int:
    return game.locations[Scenario.LAIR].get("guardians", {}).get("dragons", 0)

func hero() -> Dictionary:
    for candidate: Dictionary in army().get("heroes", []):
        if candidate.id == 1:
            return candidate
    return {}

func reached(id: String) -> bool:
    var mine := army()
    if mine.is_empty():
        return false
    var capital: Dictionary = game.factions[1].capital
    match id:
        "chest":
            return not game.locations.has(Scenario.CHEST)
        "patrol":
            return not game.locations.has(Scenario.BAND)
        "level":
            return hero().level_options.is_empty()
        "join":
            return not game.locations.has(Scenario.RIDERS)
        "camp":
            return _hired(Scenario.CAMP)
        "nest":
            return _hired(Scenario.NEST)
        "fall":
            return game.fallen_heroes.has(Scenario.MARA_ID) or lair_guards() == 0
        "return":
            return not game.fallen_heroes.has(Scenario.MARA_ID)
        "merge":
            return ally().is_empty()
        "lair":
            return _hired(Scenario.LAIR)
        "places":
            return next_place() == Scenario.Game.NO_TILE
        "home":
            return mine.tile == Scenario.HOME
        "build":
            return capital.get("pending_construction", {}).get("building", "") == RANGE or capital.buildings.has(RANGE)
        "day":
            return capital.buildings.has(RANGE)
        "recruit":
            return mine.troops.get("archers", 0) > 0
        "share":
            return ally().is_empty() or not ally().troops.is_empty()
        "sword":
            return carries(Game.Artifacts.SWORD)
        "castle":
            return game.settlement_at(Scenario.RIVAL).get("owner", 0) == 1
        "ring":
            return carries(Game.Artifacts.RING)
        "obelisks":
            return next_obelisk() == Game.NO_TILE
        "dig":
            return game.buried_relic_recovered and carries(Game.Artifacts.HELM)
        "forge":
            return game.campaign_outcome == Game.CampaignOutcome.CROWN and game.winner == 1
    return false

const RANGE := "Archery Range"

func _hired(camp: Vector2i) -> bool:
    var stock: Dictionary = game.locations[camp].production
    return stock.keys().any(func(troop: String) -> bool: return stock[troop].reserve < Game.Production.NEUTRAL_LINES[troop].batch)

## Whether Mara has ever fallen; she remembers it after coming back.
func mara_fell() -> bool:
    return game.fallen_heroes.has(Scenario.MARA_ID) or _army_of(Scenario.MARA_ID).get("heroes", []).any(func(member: Dictionary) -> bool:
        return member.id == Scenario.MARA_ID and member.get("history", []).any(func(entry: Dictionary) -> bool: return entry.event == "Fallen"))

## What the step has achieved. Another army may have taken the Lair, and then nobody fell.
func _result() -> String:
    if current().id in Scenario.NOBODY_FELL and not mara_fell():
        return Scenario.NOBODY_FELL[current().id]
    return current().result

## The first place of power that has not improved the hero yet, or NO_TILE.
func next_place() -> Vector2i:
    var visited: Dictionary = hero().get("visited_improvements", {})
    for tile: Vector2i in Scenario.PLACES:
        if not visited.has(tile):
            return tile
    return Game.NO_TILE

## Whether the hero of the lesson has this Crown Relic, worn or in the backpack. One hero needs them all.
func carries(relic: String) -> bool:
    return game.carried_crown_relics(hero()).has(relic)

## The first obelisk the kingdom has not read yet, or NO_TILE.
func next_obelisk() -> Vector2i:
    for tile: Vector2i in Scenario.OBELISKS:
        if not game.has_fragment(1, tile):
            return tile
    return Game.NO_TILE

## Goes on to the first step whose result is still missing. Returns what was achieved, or "".
func advance() -> String:
    var achieved := ""
    if not finished and game.winner == 1:  # forged, or every rival defeated early
        index = Scenario.STEPS.size()
        finished = true
        return Scenario.STEPS.back()[3] if reached("forge") else "You defeated every rival and won the campaign!"
    while not finished and reached(current().id):
        achieved = _result()
        index += 1
        finished = index == Scenario.STEPS.size()
    if not achieved.is_empty() and not finished:
        _starts[index] = game.snapshot()
        if index > _failed_at:
            _failures = 0
    return achieved

## Takes back everything done since the step began. What went wrong may lie further back, such as troops given away, so
## every new failure before the lesson gets past that step goes back one step more, in the end to the opening.
func rewind() -> bool:
    _failed_at = maxi(_failed_at, index) if _failures > 0 else index
    var goal := clampi(_failed_at - _failures, 0, index)
    _failures += 1
    while not _starts.has(goal):  # after coming back only the step itself and the opening are known
        goal -= 1
    index = goal
    return game.restore_snapshot(_starts[goal])

## Leaving and coming back continues at the beginning of the step.
func store() -> void:
    var config := ConfigFile.new()
    if finished or index == 0:
        DirAccess.remove_absolute(SAVE_PATH)
        DirAccess.remove_absolute(PROGRESS_PATH)
        return
    var kept := Game.new()
    if kept.restore_snapshot(_starts[index]) and Saves.write(kept, false, SAVE_PATH) == OK:
        config.set_value("guided", "lesson", LESSON)
        config.set_value("guided", "lesson_step", index)
        config.save(PROGRESS_PATH)

func resume() -> bool:
    var config := ConfigFile.new()
    if config.load(PROGRESS_PATH) != OK or config.get_value("guided", "lesson", 1) != LESSON:
        return false
    var step: Variant = config.get_value("guided", "lesson_step", 0)
    if not step is int or step <= 0 or step >= Scenario.STEPS.size():
        return false
    var saved := Saves.read(SAVE_PATH)
    if not saved.has("state") or saved.state.scenario_id != Game.TUTORIAL:
        return false
    game = saved.state
    index = step
    finished = false
    _starts = {0: Scenario.create().snapshot(), index: game.snapshot()}
    _failures = 0
    return true
