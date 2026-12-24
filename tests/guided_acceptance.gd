extends RefCounted

## The campaign of the Guided Tutorial and its steps, without a screen. The screen is in guided_ui_acceptance.gd.

const Guided = preload("res://scripts/core/guided_tutorial.gd")
const Scenario = Guided.Scenario
const Game = Guided.Game

static func run(check: Callable) -> void:
    var lesson := Guided.new()
    var opening := lesson.game.snapshot()
    var ids := {}
    for row: Array in Scenario.STEPS:
        ids[row[2]] = true
        check.call(not lesson.reached(row[2]) or row[2] in ["home", "level"], "the lesson does not begin with %s done" % row[2])
        check.call(not row[3].is_empty() and not row[1].is_empty(), "step %s has a name and a result" % row[2])
    check.call(ids.size() == Scenario.STEPS.size() and lesson.current().total == ids.size() and lesson.current().number == 1,
        "every step is there once")
    check.call(lesson.advance().is_empty() and lesson.index == 0, "nothing done, nothing achieved")
    check.call(Guided.new().game.snapshot() == opening, "the lesson always begins with the same campaign")

    var game := lesson.game
    check.call(game.preview_route(1, Scenario.CHEST).get("path", []).size() == 2, "the way from the gate to the first chest is direct (#741)")
    var shown := Scenario.PLACES.values()
    for place: String in Game.Scenario.IMPROVEMENT_SITES:
        check.call(shown.has(place), "the lesson shows a %s" % place)
    for tile: Vector2i in [Scenario.RIDERS, Scenario.CAMP, Scenario.LAIR] + Scenario.PLACES.keys():
        check.call(game.locations.has(tile) and not game.is_wall(tile), "%s stands on open ground" % game.locations.get(tile, {}).get("name", tile))
    check.call(game.commit_route(1, Scenario.CHEST).status == "arrived" and lesson.advance().is_empty(), "reaching the chest is not enough")
    check.call(game.claim_chest(1, Game.ChestReward.GOLD) and lesson.advance() == Scenario.STEPS[0][3] and lesson.current().id == "patrol",
        "taking the treasure ends the step")
    var step := game.snapshot()
    game.commit_route(1, Scenario.HOME)
    check.call(game.snapshot() != step and lesson.rewind() and game.snapshot() == step, "a step can begin again")

    lesson.index = 3
    lesson._starts[3] = step
    lesson._failures = 0  # as advance() does when the lesson gets further
    var went := []
    for failure in 4:
        lesson.rewind()
        went.append(lesson.index)
        lesson.index = 3  # it comes to the same step again without getting past it
    check.call(went == [3, 1, 1, 0], "a step that fails again goes back further: %s" % [went])

    lesson.index = 1
    lesson._starts = {0: opening, 1: step}
    lesson.game.restore_snapshot(step)
    lesson.store()
    var other := Guided.new()
    check.call(other.resume() and other.index == 1 and other.game.snapshot() == step, "the lesson goes on where it was left")
    var kept := ConfigFile.new()
    kept.load(Guided.PROGRESS_PATH)
    kept.erase_section_key("guided", "lesson")  # as v0.15.0 wrote it, with other steps on another map
    kept.save(Guided.PROGRESS_PATH)
    check.call(not Guided.new().resume(), "progress of the lesson before #741 is ignored")
    lesson.restart()
    check.call(lesson.index == 0 and lesson.game.snapshot() == opening, "it can start again")
    lesson.store()
    check.call(not FileAccess.file_exists(Guided.SAVE_PATH) and not Guided.new().resume(), "then there is nothing to go on with")
    var old := ConfigFile.new()
    old.set_value("guided", "step", 20)  # written by v0.14, whose lesson had other steps
    old.save(Guided.PROGRESS_PATH)
    check.call(not Guided.new().resume(), "progress of the former lesson is ignored")
    DirAccess.remove_absolute(Guided.PROGRESS_PATH)

    lesson.game.factions[1].armies.erase(1)
    check.call(lesson.army().is_empty() and lesson.hero().is_empty() and lesson.advance().is_empty(), "without the hero no step is reached")
