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
        check.call(not lesson.reached(row[2]) or row[2] in ["home", "level", "return"], "the lesson does not begin with %s done" % row[2])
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
    for tile: Vector2i in [Scenario.RIDERS, Scenario.CAMP, Scenario.LAIR, Scenario.NEST] + Scenario.PLACES.keys():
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
    kept.set_value("guided", "lesson", 2)
    kept.save(Guided.PROGRESS_PATH)
    check.call(not Guided.new().resume(), "progress of the lesson before #897 is ignored")
    kept.set_value("guided", "lesson", 3)
    kept.save(Guided.PROGRESS_PATH)
    check.call(not Guided.new().resume(), "progress of the lesson before #955 is ignored")
    lesson.restart()
    check.call(lesson.index == 0 and lesson.game.snapshot() == opening, "it can start again")
    lesson.store()
    check.call(not FileAccess.file_exists(Guided.SAVE_PATH) and not Guided.new().resume(), "then there is nothing to go on with")
    var old := ConfigFile.new()
    old.set_value("guided", "step", 20)  # written by v0.14, whose lesson had other steps
    old.save(Guided.PROGRESS_PATH)
    check.call(not Guided.new().resume(), "progress of the former lesson is ignored")
    DirAccess.remove_absolute(Guided.PROGRESS_PATH)

    _lair(check)
    _nobody_fell(check)
    _merge(check)
    _crown(check)
    lesson.game.factions[1].armies.erase(1)
    check.call(lesson.army().is_empty() and lesson.hero().is_empty() and lesson.advance().is_empty(), "without the hero no step is reached")

## Whatever the luck (#955): Mara falls and takes one or two of the three Dragons with her, and the hero of the lesson
## beats those who are left without losing a Dragon.
static func _lair(check: Callable) -> void:
    var game := Guided.new().game
    check.call(game.locations[Scenario.LAIR].guardians == {"dragons": 3} and game.locations[Scenario.LAIR].guarded, "three Dragons guard the Lair")
    var lesson := Guided.new()
    var mara: Dictionary = lesson.vanguard()
    var mine: Dictionary = lesson.army()
    var wrong := 0
    var lost := 0
    for luck in 2000:
        var first := Game.Battle.resolve(mara, {"troops": {"dragons": 3}, "heroes": [], "lair": true}, luck)
        if first.outcome != Game.Battle.Outcome.DEFENDER_WINS or not first.defender.troops.dragons in [1, 2]:
            wrong += 1
        var second := Game.Battle.resolve(mine, {"troops": {"dragons": 2}, "heroes": [], "lair": true}, luck)
        if second.outcome != Game.Battle.Outcome.ATTACKER_WINS or second.attacker.troops != mine.troops:
            lost += 1
    check.call(wrong == 0, "Mara always falls and always kills one or two Dragons (%d of 2000 otherwise)" % wrong)
    check.call(lost == 0, "the first hero always beats the survivors without a loss (%d of 2000 otherwise)" % lost)

## A player who takes the Lair without Mara's fall is told so.
static func _nobody_fell(check: Callable) -> void:
    var lesson := Guided.new()
    while lesson.current().id != "fall":
        lesson.index += 1
    var site: Dictionary = lesson.game.locations[Scenario.LAIR]
    site.erase("guardians")
    site.guarded = false
    check.call(lesson.advance() == Scenario.NOBODY_FELL.fall and lesson.current().id == "lair", "beaten guards end the step without a fall")
    site.production.dragons.reserve = 0
    check.call(lesson.advance() == Scenario.NOBODY_FELL.return and lesson.current().id == "nest", "then nobody is brought back")

static func _merge(check: Callable) -> void:
    var lesson := Guided.new()
    var game := lesson.game
    lesson.ally().tile = lesson.army().tile
    var ids: Array = game.factions[1].armies.keys()
    var mine: int = game.factions[1].armies.find_key(lesson.army())
    var other: int = game.factions[1].armies.find_key(lesson.ally())
    check.call(ids.size() == 3 and not lesson.reached("merge"), "three heroes go their own ways at first")
    check.call(game.merge(1, mine, other, game.preview_merge(1, mine, other)).success and lesson.reached("merge") and lesson.hero().id == 1,
        "merged into Rowan's army, the hero of the lesson is still found")

## What it takes to forge the Crown (#897): every obelisk, a night on the spot, every relic on one hero, the Forge.
static func _crown(check: Callable) -> void:
    var lesson := Guided.new()
    var game := lesson.game
    game.factions[2].capital.owner = 1
    game._evaluate_victory()
    check.call(lesson.reached("castle") and game.winner == 0, "the campaign goes on after the castle: a rival hero is left")
    var hero := lesson.hero()
    hero.backpack.append_array([Game.Artifacts.SWORD, Game.Artifacts.RING])
    check.call(lesson.reached("sword") and lesson.reached("ring"), "relics in the backpack count")
    for tile: Vector2i in Scenario.OBELISKS:
        check.call(lesson.next_obelisk() == tile and not lesson.reached("obelisks") and game.revealed_burial_tile(1) == Game.NO_TILE,
            "without the obelisk at %s nobody knows where to dig" % tile)
        game.factions[1].fragments[tile] = true
    check.call(lesson.reached("obelisks") and game.revealed_burial_tile(1) == Scenario.FORGE, "all obelisks show the spot")
    var army := lesson.army()
    army.tile = Scenario.FORGE
    army.movement_spent = Vector2i(0, 1)
    check.call(game.start_excavation(1, hero.id) and not lesson.reached("dig"), "digging is not done at once")
    game.end_turn(1)
    game.end_turn(2)
    check.call(lesson.reached("dig") and game.known_forge_tile(1) == Scenario.FORGE, "after a night on the spot the relic is found")
    hero = lesson.hero()
    var worn: Dictionary = hero.equipment.duplicate()
    var packed: Array = hero.backpack.duplicate()
    for relic: String in game.carried_crown_relics(hero):
        hero.equipment = worn.duplicate()
        for slot: Variant in worn:
            if worn[slot] == relic:
                hero.equipment.erase(slot)
        hero.backpack = packed.filter(func(item: String) -> bool: return item != relic)
        check.call(not game.forge_crown(1, hero.id, Game.Artifacts.HELM), "without %s nothing is forged" % relic)
    hero.equipment = worn
    hero.backpack = packed
    lesson.army().tile = Scenario.OBELISKS[3]
    check.call(not game.forge_crown(1, hero.id, Game.Artifacts.HELM), "away from the Forge nothing is forged")
    lesson.army().tile = Scenario.FORGE
    check.call(not lesson.reached("forge") and game.forge_crown(1, hero.id, Game.Artifacts.HELM) and lesson.reached("forge"),
        "one hero with every relic on the Forge wins")
    check.call(lesson.advance() == Scenario.STEPS.back()[3] and lesson.finished, "that ends the lesson")
