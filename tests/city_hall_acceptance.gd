extends RefCounted

## A Town Hall teaches each hero who comes to the gate, once in a lifetime for each city, and a City Hall again (#933, #966).
const Game = preload("res://scripts/core/game_state.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Settlement = preload("res://scripts/core/settlement.gd")
const Opponent = preload("res://scripts/core/computer_opponent.gd")
const Gains = preload("res://tests/gains_acceptance.gd")
const Sheet = preload("res://scripts/ui/city_building_sheet.gd")
const Guide = preload("res://scripts/ui/game_guide.gd")
const HALL := 100  # one hall
const XP := 200  # a City Hall without an earlier visit to its Town Hall

static func run(check: Callable, tree: SceneTree) -> void:
    _visits(check)
    _town_hall(check)
    _merge(check)
    _completion(check)
    _capture(check)
    _hiring(check)
    _resurrection(check)
    _saves(check)
    _rivals(check)
    await _screen(check, tree)
    await _question(check, tree)

static func _hero(id: int) -> Dictionary:
    return Heroes.create(id, "Warden", "Hero %d" % id)

## The capital of the first kingdom with a City Hall, and its army one step away. [game, army, city]
static func _outside(hall := true) -> Array:
    var game := Game.new(1, 42)
    game.locations.clear()
    var city: Dictionary = game.factions[1].capital
    if hall:
        city.buildings.append("City Hall")
    var army := game.selected_army(1)
    army.tile = _road(game, city.tile)
    return [game, army, city]

static func _road(game: Game, gate: Vector2i) -> Vector2i:
    for way: Vector2i in Game.Movement.DIRECTIONS:
        if not game.footprint_cells.has(gate + way) and Game.Movement.is_ground_passable(game.terrain, gate + way) \
                and Game.Movement.army_step_cost(game.terrain, gate + way, gate, {"troops": {}, "heroes": []}, game._wall_access) > 0:
            return gate + way
    return Game.NO_TILE

static func _open_side(game: Game, from: Vector2i) -> Vector2i:
    for way: Vector2i in Game.Movement.DIRECTIONS:
        if not game.footprint_cells.has(from + way) and Game.Movement.is_ground_passable(game.terrain, from + way):
            return from + way
    return Game.NO_TILE

static func _enter(game: Game, army: Dictionary, gate: Vector2i) -> bool:
    army.movement_spent = Vector2i(0, 1)
    return game.move_direction(1, gate - army.tile)

static func _visits(check: Callable) -> void:
    var made := _outside()
    var game: Game = made[0]
    var army: Dictionary = made[1]
    var gate: Vector2i = made[2].tile
    army.heroes.append(_hero(50))
    var outside: Vector2i = army.tile
    var entered := _enter(game, army, gate)
    var told := game.take_site_gains(1)
    check.call(entered and army.heroes.all(func(hero: Dictionary) -> bool: return hero.experience == XP),
        "City Hall: both heroes of an army get the full 200 XP at the gate")
    check.call(told.size() == 1 and told[0].name == game.settlement_name(made[2]) and "+200 XP" in told[0].description
        and "City Hall" in told[0].description and told[0].heroes.size() == 2, "City Hall: the news names the city, the bonus and both heroes")
    check.call(army.heroes[0].level_options.size() == 3, "City Hall: it is enough for level 2, offered as usual")
    army.movement_spent = Vector2i(0, 1)
    game.move_direction(1, outside - gate)
    _enter(game, army, gate)
    check.call(army.heroes[0].experience == XP and game.take_site_gains(1).is_empty(), "City Hall: a second visit gives nothing")
    made = _outside(false)
    _enter(made[0], made[1], made[2].tile)
    check.call(made[1].heroes[0].experience == 0, "City Hall: a city without one gives nothing")

## Each hall teaches once: 100 in the Town Hall, 100 more when it has become a City Hall (#966).
static func _town_hall(check: Callable) -> void:
    var made := _outside(false)
    var game: Game = made[0]
    var army: Dictionary = made[1]
    var city: Dictionary = made[2]
    var outside: Vector2i = army.tile
    city.buildings.append("Town Hall")
    _enter(game, army, city.tile)
    var told := game.take_site_gains(1)
    check.call(army.heroes[0].experience == HALL and told.size() == 1 and told[0].description == "Town Hall: +100 XP"
        and told[0].picture == "town_hall", "Town Hall: a hero gets 100 XP at the gate")
    army.movement_spent = Vector2i(0, 1)
    game.move_direction(1, outside - city.tile)
    _enter(game, army, city.tile)
    check.call(army.heroes[0].experience == HALL and game.take_site_gains(1).is_empty(), "Town Hall: a second visit gives nothing")
    # Saved and loaded between the two halls, then a hero who knows the Town Hall and one who does not meet the City Hall.
    var copy := Game.new()
    var loaded := copy.restore_snapshot(game.snapshot())
    city = copy.factions[1].capital
    city.buildings.erase("Town Hall")
    city.buildings.append("City Hall")
    var heroes := [copy.selected_army(1).heroes[0], _hero(50)]
    copy._visit_hall(1, city.tile, heroes)
    told = copy.take_site_gains(1)
    check.call(loaded and heroes[0].experience == 2 * HALL and heroes[1].experience == 2 * HALL, "City Hall: another 100 XP, and both lessons for a newcomer")
    check.call(told.map(func(gain: Dictionary) -> String: return gain.description) == ["City Hall: +100 XP", "City Hall: +200 XP"]
        and told[0].heroes == [heroes[0].id] and told[1].heroes == [50], "City Hall: the news tells each hero's own amount")
    copy._visit_hall(1, city.tile, heroes)
    check.call(heroes[0].experience == 2 * HALL and heroes[1].experience == 2 * HALL, "City Hall: then nothing more")
    # Before #966 only the City Hall taught, and the mark was true.
    var veteran := _hero(51)
    veteran.visited_improvements[city.tile] = true
    copy._visit_hall(1, city.tile, [veteran])
    check.call(veteran.experience == 0, "City Hall: one visited in an older save pays nothing more")
    # Finished while a hero stands at the gate.
    made = _outside(false)
    game = made[0]
    made[1].tile = made[2].tile
    made[2].pending_construction = {"building": "Town Hall", "completes_day": game.day + 1}
    game.end_turn(1)
    game.end_turn(2)
    check.call(game.selected_army(1).heroes[0].experience == HALL, "Town Hall: a hero inside gets it when it is finished")

static func _merge(check: Callable) -> void:
    var made := _outside()
    var game: Game = made[0]
    var gate: Vector2i = made[2].tile
    var waiting := Game.Scenario.create_warlord_army(60, gate, {})
    var placed := game.add_scenario_army(1, waiting)
    var host := game.army_id_at(1, gate)
    var resident: Dictionary = game.factions[1].armies[host].heroes[0]
    var arriving: Dictionary = made[1].heroes[0]
    var before: int = resident.experience
    var merged := game.merge_with_army(1, host)
    check.call(placed and merged and arriving.experience == XP and resident.experience == before,
        "City Hall: joining an army at the gate is an arrival for those who come, not for those who stood there")

static func _completion(check: Callable) -> void:
    var game := Game.new(1, 42)
    game.locations.clear()
    var city: Dictionary = game.factions[1].capital
    city.buildings.append("Town Hall")
    game.factions[1].gold = 5000
    game._store_army(1, Game.Scenario.create_warlord_army(60, city.tile, {}))
    var started := game.start_construction(1, city.tile, "City Hall")
    while not city.buildings.has("City Hall") and game.day < 10:
        check.call(game.selected_army(1).heroes[0].experience == 0, "City Hall: nothing before it is finished")
        game.end_turn(game.player)
    var told := game.take_site_gains(1)
    var heroes := []
    for army_id: int in game.army_ids_at(1, city.tile):
        heroes.append_array(game.factions[1].armies[army_id].heroes)
    check.call(started and heroes.size() == 2 and heroes.all(func(hero: Dictionary) -> bool: return hero.experience == XP)
        and told.size() == 1 and told[0].heroes.size() == 2, "City Hall: heroes of every army inside get it when it is finished")
    game.end_turn(1)
    game.end_turn(2)
    check.call(heroes[0].experience == XP, "City Hall: staying there gives nothing more")

static func _capture(check: Callable) -> void:
    var made := _outside(false)
    var game: Game = made[0]
    var army: Dictionary = made[1]
    army.tile += (army.tile - made[2].tile) * 3
    var before: Vector2i = army.tile
    var tile: Vector2i = _open_side(game, before)
    game.hamlets[tile] = Settlement.create(tile, "Human", 0, {})
    game.hamlets[tile].name = "Eastford"
    game.hamlets[tile].buildings = ["City Hall"]
    game._update_scouting(1)
    army.movement_spent = Vector2i(0, 1)
    var result := game.attack_settlement(1, tile)
    var first: int = army.heroes[0].experience  # a battle puts copies in place of the heroes
    check.call(result.get("captured", false) and result.capture_experience == Game.FIRST_CAPTURE_XP and first == Game.FIRST_CAPTURE_XP + XP,
        "City Hall: a captured one pays at once, besides the capture XP")
    # Lost and taken again: the capture counts a little, the City Hall no more.
    game.hamlets[tile].owner = 2
    game.hamlets[tile].garrison = {}
    army.tile = before
    army.movement_spent = Vector2i(0, 1)
    game._update_scouting(1)
    result = game.attack_settlement(1, tile)
    check.call(result.get("captured", false) and army.heroes[0].experience == first + Game.RECAPTURE_XP, "City Hall: a recaptured city does not pay the same hero again")
    var other := _hero(70)
    game._visit_hall(2, tile, [other])
    check.call(other.experience == 0, "City Hall: it teaches only heroes of its own kingdom")
    game.hamlets[tile].owner = 2
    game._visit_hall(2, tile, [other])
    check.call(other.experience == XP, "City Hall: after a capture it counts for the new owner")

static func _hiring(check: Callable) -> void:
    var made := _outside()
    var game: Game = made[0]
    var gate: Vector2i = made[2].tile
    game.factions[1].gold = 5000
    var status := game.tavern_status(1, gate)
    var hired := game.recruit_hero(1, gate, status.candidates[0].id)
    var army: Dictionary = game.factions[1].armies[game.army_id_at(1, gate)]
    var recruit: Dictionary = army.heroes[0]
    check.call(hired and recruit.experience == 0 and recruit.level_options.is_empty(), "City Hall: a hero hired there does not start with it")
    game.end_turn(1)
    game.end_turn(2)
    check.call(recruit.experience == 0, "City Hall: nor on the next day")
    game.select_army(1, game.army_id_at(1, gate))
    var outside := _road(game, gate)
    made[1].tile = outside + Vector2i(3, 0)
    game.move_direction(1, outside - gate)
    _enter(game, army, gate)
    check.call(recruit.experience == XP, "City Hall: but gets it on coming back")

static func _resurrection(check: Callable) -> void:
    var made := _outside()
    var game: Game = made[0]
    var army: Dictionary = made[1]
    var gate: Vector2i = made[2].tile
    var hero := _hero(50)
    army.heroes.append(hero)
    _enter(game, army, gate)
    var learned: int = hero.experience
    game._record_fallen(1, gate, [hero], [])
    army.heroes.erase(hero)
    game.factions[1].gold = 5000
    var raised := game.resurrect_hero(1, 50)
    var back: Dictionary = army.heroes.back()
    game._visit_hall(1, gate, army.heroes)
    check.call(raised and back.id == 50 and learned == XP and back.experience == XP, "City Hall: death and resurrection do not reset it")

static func _saves(check: Callable) -> void:
    var made := _outside()
    _enter(made[0], made[1], made[2].tile)
    var copy := Game.new()
    var loaded := copy.restore_snapshot(made[0].snapshot())
    copy._visit_hall(1, made[2].tile, copy.selected_army(1).heroes)
    check.call(loaded and copy.selected_army(1).heroes[0].experience == XP, "City Hall: a saved campaign remembers who has had it")
    # A save from before the rule: the hero stands there without a visit, and loading pays nothing.
    var older := _outside()
    var game: Game = older[0]
    var outside: Vector2i = older[1].tile
    var gate: Vector2i = older[2].tile
    older[1].tile = gate
    copy = Game.new()
    loaded = copy.restore_snapshot(game.snapshot())
    var army := copy.selected_army(1)
    var untouched: bool = army.heroes[0].experience == 0
    army.movement_spent = Vector2i(0, 1)
    copy.move_direction(1, outside - gate)
    _enter(copy, army, gate)
    check.call(loaded and untouched and army.heroes[0].experience == XP, "City Hall: in an older save it pays on the next arrival")

static func _rivals(check: Callable) -> void:
    var made := _outside()
    var game: Game = made[0]
    game.ai_difficulties = {1: Game.AiDifficulty.NORMAL}
    _enter(game, made[1], made[2].tile)
    var hero: Dictionary = made[1].heroes[0]
    Opponent.play_turn(game)
    check.call(hero.experience >= XP and hero.level == 2, "City Hall: a computer rival learns there too and uses the level")

## A City Hall finished overnight, with the turn ended through the warning and a computer rival in between: the news waits
## for the player's own turn, and the question for the level names it.
static func _question(check: Callable, tree: SceneTree) -> void:
    var instance = await Gains.campaign(tree)
    var game: Game = instance.state
    game.locations.clear()
    game.ai_difficulties[2] = Game.AiDifficulty.EASY
    var city: Dictionary = game.factions[1].capital
    var hero: Dictionary = game.selected_army(1).heroes[0]
    game.selected_army(1).tile = city.tile
    city.buildings.append("Town Hall")
    game.factions[1].gold = 5000
    game.start_construction(1, city.tile, "City Hall")
    city.pending_construction.completes_day = game.day + 1
    instance._refresh()
    instance._end_turn()
    var warned: bool = instance.reward_panel.visible
    if warned:
        instance._confirm_queue_end()
    var early := false
    var patience := Time.get_ticks_msec() + 30000
    while Time.get_ticks_msec() < patience:
        await tree.process_frame
        early = early or (Gains.gain(instance) != null and not instance.new_day_report.visible)
        if instance.new_day_report.visible:
            break
    check.call(warned and instance.new_day_report.visible and not early and game.day == 2 and hero.experience == XP,
        "City Hall: no card during the rival's turn")
    instance.new_day_report.done.pressed.emit()
    for frame in 6:
        await tree.process_frame
    var question := Gains.texts(instance.reward_panel)
    check.call(instance.reward_panel.visible and hero.name in question and "City Hall: +200 XP" in question,
        "City Hall: the question for a level says what the hero gained: %s" % question)
    instance.free()
    await tree.process_frame

static func _screen(check: Callable, tree: SceneTree) -> void:
    var instance = await Gains.campaign(tree)
    var game: Game = instance.state
    game.locations.clear()
    var city: Dictionary = game.factions[1].capital
    city.buildings.append("Town Hall")
    game.factions[1].gold = 5000
    # Two armies are inside, and the news comes with the new day.
    game._store_army(1, Game.Scenario.create_warlord_army(60, city.tile, {}))
    game.start_construction(1, city.tile, "City Hall")
    city.pending_construction.completes_day = game.day + 1
    var before: Array = game.factions[1].armies.values().map(func(army: Dictionary) -> int: return army.heroes[0].experience)
    game.end_turn(1)
    game.end_turn(2)
    instance._open_day_report()
    var report: bool = instance.new_day_report.visible
    await tree.process_frame
    await tree.process_frame
    check.call(report and Gains.gain(instance) == null and before == [0, 0], "City Hall: the card waits while the Kingdom Report is open")
    instance.level_asked = {}
    for army: Dictionary in game.factions[1].armies.values():
        instance.level_asked[army.heroes[0].id] = army.heroes[0].level  # the question has a test of its own, _question
    instance.new_day_report.done.pressed.emit()
    await tree.process_frame
    await tree.process_frame
    var card := Gains.gain(instance)
    var words := "" if card == null else Gains.texts(card)
    var names: Array = []
    for army: Dictionary in game.factions[1].armies.values():
        names.append(army.heroes[0].name)
    check.call(game.settlement_name(city) in words and "City Hall: +200 XP" in words and "can level up" in words
        and names.size() == 2 and names.all(func(hero: String) -> bool: return hero in words), "City Hall: a card names the city, the bonus and every hero: %s" % words)
    # Capturing a city with a City Hall tells of it after the capture card.
    Gains.Notice.dismiss(instance.map_shell)
    Gains.capture(instance, ["City Hall"])
    check.call(instance.reward_panel.visible and Gains.gain(instance) == null, "City Hall: the capture card comes first")
    game._site_gains.append({"faction": 1, "name": "Westford", "description": "City Hall: +100 XP", "picture": "city_hall", "heroes": [game.selected_army(1).heroes[0].id]})
    check.call(Gains.press(instance, "Continue"), "City Hall: Continue closes the capture card")
    await tree.process_frame
    await tree.process_frame
    words = "" if Gains.gain(instance) == null else Gains.texts(Gains.gain(instance))
    check.call("Eastford · City Hall: +200 XP" in words and "Westford · City Hall: +100 XP" in words, "City Hall: then one card tells of every city: %s" % words)
    var facts := "\n".join(Sheet.effects(city, "City Hall"))
    check.call("+100 XP" in facts and "+100 XP" in "\n".join(Sheet.effects(city, "Town Hall")) and not "XP" in "\n".join(Sheet.effects(city, "Market")), "City Hall: its sheet in the Build tab names the bonus")
    var guide := str(Guide.topics())
    check.call("Town Hall gains %d experience" % Construction.HALL_XP in guide and "City Hall gives another %d" % Construction.HALL_XP in guide, "City Hall: the Game Guide explains both halls")
    instance.free()
    await tree.process_frame
