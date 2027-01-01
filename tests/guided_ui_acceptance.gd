extends RefCounted

## The Guided Tutorial as a player meets it (TAD 37.3): Next alone finishes it, its first steps work by hand, and
## whatever the player does in between, there is a way on.

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const GuidedLesson = preload("res://scripts/ui/guided_lesson.gd")
const Lesson = preload("res://scripts/core/guided_tutorial.gd")
const Scenario = Lesson.Scenario

const SAVE := "user://guided-ui-test.save"
const TAPS := 146  # Next alone needs about 138; many more means that a tap did nothing

static func run(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    for css: Vector2 in [Vector2(390, 664), Vector2(320, 568), Vector2(820, 1180), Vector2(1280, 720)]:
        await _with_game(tree, css, _next_only.bind(check, tree, css))
    await _with_game(tree, Vector2(390, 664), _by_hand.bind(check, tree))
    await _with_game(tree, Vector2(390, 664), _leaving.bind(check, tree))
    await _with_game(tree, Vector2(390, 664), _given_away.bind(check, tree))
    for way: String in ["merged", "selected", "lair"]:
        await _with_game(tree, Vector2(390, 664), _own_way.bind(check, tree, way))
    await _with_game(tree, Vector2(390, 664), _question_open.bind(check, tree))
    await _with_game(tree, Vector2(390, 664), _question_after_the_end.bind(check, tree))
    await _with_game(tree, Vector2(390, 664), _looking_around.bind(check, tree))
    for minimized: bool in [false, true]:
        await _with_game(tree, Vector2(390, 664), _burial_site.bind(check, tree, minimized))
    for case: Array in [["castle", 8], ["castle", 16], ["lair", 2], ["join", 2], ["ring", 2], ["obelisks", 2], ["dig", 2]]:
        await _with_game(tree, Vector2(390, 664), _tired.bind(check, tree, case[0], case[1]))
    await _with_game(tree, Vector2(390, 664), _wandering.bind(check, tree, 101))  # once ended there with no movement left
    for luck in int(OS.get_environment("WANDER")) if OS.has_environment("WANDER") else 2:
        await _with_game(tree, Vector2(390, 664), _wandering.bind(check, tree, luck))
    tree.root.size = window
    tree.root.content_scale_size = canvas
    for path: String in [SAVE, Lesson.SAVE_PATH, Lesson.PROGRESS_PATH]:
        DirAccess.remove_absolute(path)

static func _with_game(tree: SceneTree, css: Vector2, body: Callable) -> void:
    for path: String in [Lesson.SAVE_PATH, Lesson.PROGRESS_PATH]:
        DirAccess.remove_absolute(path)
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    var game = load("res://scenes/main.tscn").instantiate()
    game.css_window_override = css
    game.campaign_path = SAVE
    game.show_campaign_introduction = false
    tree.root.add_child(game)
    for step in 3:
        await tree.process_frame
    game.guided_coach.tap_seconds = 0.0
    game._start_guided_tutorial()
    await body.call(game)
    game.free()

static func _settle(game, tree: SceneTree) -> void:
    for step in 6:
        await tree.process_frame
    if game.settlement_management.building_sheet.visible:  # it ignores a tap that comes too fast
        await tree.create_timer(0.35).timeout
    game._guided_sync()

static func _next_until(game, tree: SceneTree, done: Callable, most := 160) -> bool:
    for tap in most:
        await _settle(game, tree)
        if done.call():
            return true
        game.guided_bar.continue_button.pressed.emit()
    return false

## Every soldier goes to Rowan on the real exchange screen and comes back by the merge. Then they are all gone: the castle
## cannot be taken, yet Next finds a way on.
static func _given_away(game, check: Callable, tree: SceneTree) -> void:
    game.guided.ally().heroes[0].leadership = 300  # room for everyone
    game.guided._starts[0] = game.state.snapshot()
    await _next_until(game, tree, func() -> bool: return game.exchange_panel.visible)
    for troop: String in ["dragons", "giant_eagles", "cavalry", "archers"]:
        var halves: Array = game.exchange_panel.halves
        var mine: int = 0 if game.state.factions[1].armies[halves[0].army_id] == game.guided.army() else 1
        for source: Dictionary in halves[mine].lane.sources:
            if source.item.get("troop", "") == troop:
                source.control.pressed.emit()
                break
        await tree.process_frame
        halves[1 - mine].lane.figure.pressed.emit()
        await _settle(game, tree)
    check.call(game.guided.army().troops.is_empty() and game.guided.current().id == "merge", "the hero has given every soldier away")
    check.call(await _next_until(game, tree, func() -> bool: return game.guided.current().id == "places"), "Rowan and the hero merge")
    var army: Dictionary = game.guided.army()
    check.call(army.heroes.size() == 3 and army.troops.get("dragons", 0) == 3, "three heroes travel together, with everybody's troops")
    army.erase("hero_troops")
    army.troops = {}
    army.troop_origins = {}
    game.guided._starts[game.guided.index] = game.state.snapshot()
    var restart := [false]
    var finished: bool = await _next_until(game, tree, func() -> bool:
        restart[0] = restart[0] or game.guided_bar.restart_button.visible
        return game.guided.finished, 300)
    check.call(finished, "Next still leads to the end (step %s)" % game.guided.current().get("id", "end"))
    check.call(restart[0], "after going back the card offers to start again")

## The player does it another way (#955): Mara joins the hero at once and keeps archers of her own, Mara is selected when
## the lesson asks for the hero, or the hero takes the Lair before her. Next still leads on.
static func _own_way(game, check: Callable, tree: SceneTree, way: String) -> void:
    var armies: Dictionary = game.state.factions[1].armies
    var mara: int = armies.find_key(game.guided.vanguard())
    var mine: int = armies.find_key(game.guided.army())
    if way == "merged":
        armies[mara].tile = armies[mine].tile
        check.call(game.state.merge(1, mara, mine, game.state.preview_merge(1, mara, mine)).success, "Mara joins the hero at the start")
        game.guided._starts[0] = game.state.snapshot()
    elif way == "selected":
        game._ribbon_hero_tapped(mara)
        await _settle(game, tree)
        game.guided_bar.continue_button.pressed.emit()
        await _settle(game, tree)
        check.call(game.state.selected_army(1) == game.guided.army(), "with Mara selected Next chooses the first hero")
        return
    else:
        await _next_until(game, tree, func() -> bool: return game.guided.current().id == "fall" and game.board_and_controls.visible)
        check.call(game.state.selected_army(1) == game.guided.army(), "the first hero is still selected")
        for tap in 2:
            game.board.tile_pressed.emit(Scenario.LAIR)
        await _settle(game, tree)
        if game.attack_confirmation.visible:
            game.attack_confirmation.confirm_button.pressed.emit()
            await _settle(game, tree)
        check.call(not game.guided.mara_fell() and not game.guided_next.text.contains("Mara"), "the card does not say that Mara fights: %s" % game.guided_next.text)
    check.call(await _next_until(game, tree, func() -> bool: return game.guided.finished, 200), "%s: Next leads to the end (step %s)" % [way,
        game.guided.current().get("id", "end")])
    check.call(not game.guided_went_back, "%s: without going back" % way)

## Real clicks on the card work while a question of the hero screen is open.
static func _question_open(game, check: Callable, tree: SceneTree) -> void:
    game.board.tile_pressed.emit(Scenario.HOME)
    for button: Button in [game.guided_bar.continue_button, game.guided_bar.exit_button]:
        if not game.troop_panel.visible:
            game._open_selected_details()
        await _settle(game, tree)
        game.troop_panel._ask(game.troop_panel.power_sheet)
        await _settle(game, tree)
        check.call(game.troop_panel.open_question() != null, "the question is open")
        for down: bool in [true, false]:
            var click := InputEventMouseButton.new()
            click.button_index = MOUSE_BUTTON_LEFT
            click.pressed = down
            click.position = tree.root.get_final_transform() * button.get_global_rect().get_center()
            click.global_position = click.position
            tree.root.push_input(click)
            await tree.process_frame
        await _settle(game, tree)
        check.call(game.troop_panel.open_question() == null, "%s works over an open question" % button.name)
    check.call(game.guided == null and game.troop_panel.power_sheet.exclusive, "Exit leaves the lesson, and questions keep their taps again")

## After the last step the card still works over an open question.
static func _question_after_the_end(game, check: Callable, tree: SceneTree) -> void:
    check.call(await _next_until(game, tree, func() -> bool: return game.guided.finished), "the lesson ends")
    if game.battle_report.visible:
        game._close_battle_report()
    await _settle(game, tree)
    game.troop_panel.open(game.state)
    await _settle(game, tree)
    game.troop_panel._ask(game.troop_panel.power_sheet)
    await _settle(game, tree)
    check.call(game.troop_panel.open_question() != null and not game.troop_panel.open_question().exclusive, "a question leaves the card its taps")
    game.troop_panel.open_question().hide()

static func _next_only(game, check: Callable, tree: SceneTree, css: Vector2) -> void:
    var campaign: Dictionary = game.pre_lesson_state.snapshot()
    var numbers := {}
    var taps := 0
    var lost := ""
    var hidden := {}
    var tired := ""
    var drawn := func() -> void:  # as the frame before was drawn, also while a window closes
        if game.guided_bar.is_visible_in_tree() and [game.hero_column, game.city_column].any(func(list: Control) -> bool:
                return list.is_visible_in_tree() and list.get_global_rect().intersects(game.guided_bar.get_global_rect().grow(-1.0))):
            hidden[game.guided_next.get("text", "")] = true
    tree.process_frame.connect(drawn)
    while not game.guided.finished and taps < TAPS:
        await _settle(game, tree)
        numbers[game.guided.current().number] = true
        if game.exchange_panel.visible and game.exchange_panel.open_question() == game.exchange_panel.moves.question:
            tired = game.guided_next.text
        var screen := Rect2(Vector2.ZERO, game.size)
        var card: Rect2 = game.guided_bar.get_global_rect()
        var target: Rect2 = game._guided_target_rect()
        var asked: Variant = game.guided_next.get("control")
        if asked != null and asked.get_window() != tree.root:  # the button of a question in a window of its own
            var question: Window = asked.get_window()
            if not Rect2(question.position, question.size).encloses(target):
                lost += "\n%s points beside the question" % game.guided_next.text
        if not target.has_area() or not screen.grow(1.0).encloses(target) or target.intersects(card.grow(-1.0)) or not screen.grow(1.0).encloses(card) \
                or game.guided_target_covered():
            lost += "\n%s target %s card %s" % [game.guided_next.text, target, card]
        game.guided_reveal_until = 0  # the player takes their time before every tap (#906)
        game.guided_reveal_frame = 0
        game.guided_bar.continue_button.pressed.emit()
        taps += 1
    tree.process_frame.disconnect(drawn)
    check.call(hidden.is_empty(), "%s: no list lies over the card, not even for one frame %s" % [css, hidden.keys()])
    var lesson: Dictionary = game.state.snapshot()
    game._refresh()
    game._save_campaign(false, func(_message: String) -> void: pass)
    check.call(not game.save_row.visible and not game.main_menu_button.visible and game.state.snapshot() == lesson and not FileAccess.file_exists(SAVE),
        "%s: no saving in the lesson" % css)
    check.call(tired.is_empty(), "%s: sharing archers with a hero without archers causes no fatigue warning" % css)
    check.call(lost.is_empty(), "%s: what to tap is on the screen, and neither the card nor a list covers it%s" % [css, lost])
    check.call(game.guided.finished and numbers.size() == Scenario.STEPS.size() and game.state.winner == 1,
        "%s: Next alone finishes every step (%d taps, step %s)" % [css, taps, game.guided.current().get("id", "end")])
    check.call(game.guided_bar.continue_button.text == "Finish" and not game.reward_panel.visible, "%s: the end says so" % css)
    game.battle_report.done.pressed.emit()
    game.guided_bar.continue_button.pressed.emit()
    check.call(game.guided == null and game.start_menu.visible and not game.guided_bar.visible and not game.guided_coach.visible
        and game.state.snapshot() == campaign and not FileAccess.file_exists(SAVE),
        "%s: Finish leads to the menu, and the campaign and its save are untouched" % css)

## The first steps with the game's own controls and never Next.
static func _by_hand(game, check: Callable, tree: SceneTree) -> void:
    game.board.tile_pressed.emit(Scenario.HOME)
    await _settle(game, tree)
    check.call(game.guided_next.get("tile") == Scenario.CHEST, "after selecting the hero the lesson asks for the chest")
    game.board.tile_pressed.emit(Scenario.CHEST)
    game.follow_button.pressed.emit()  # the Move button does the same as the second tap
    await _settle(game, tree)
    check.call(game.guided_next.control.name == "TakeGold", "the coach follows into the question about the chest")
    game.reward_choices.find_children("*", "Button", true, false)[1].pressed.emit()  # experience instead
    await _settle(game, tree)
    check.call(game.guided.current().id == "patrol" and game.guided_bar.result_label.text == Scenario.STEPS[0][3],
        "another choice counts as well, and the card says what was achieved")
    game.board.tile_pressed.emit(Scenario.BAND)
    game.board.tile_pressed.emit(Scenario.BAND)
    if game.attack_confirmation.visible:
        game.attack_confirmation.confirm_button.pressed.emit()
    await _settle(game, tree)
    check.call(game.battle_report.visible and game.guided.current().id == "patrol", "the card waits until the battle was shown")
    game.battle_report.done.pressed.emit()
    await _settle(game, tree)
    check.call(game.guided.current().id == "level", "a battle fought by hand ends the step")
    game.end_turn_button.pressed.emit()
    var confirm: Button = game.reward_choices.find_child("EndTurnConfirm", true, false)
    if confirm != null:
        confirm.pressed.emit()
    await _settle(game, tree)
    check.call(game.state.day == 2 and game.state.player == 1 and not game.handoff.visible, "the turn can be ended early; the rival only passes")

static func _leaving(game, check: Callable, tree: SceneTree) -> void:
    while game.guided.current().number < 4:
        await _settle(game, tree)
        game.guided_bar.continue_button.pressed.emit()
    var before: Dictionary = game.guided._starts[game.guided.index]
    game.guided_bar.exit_button.pressed.emit()
    check.call(game.guided == null and game.start_menu.visible, "the lesson can be left at any point")
    game._start_guided_tutorial()
    await _settle(game, tree)
    check.call(game.guided.current().number == 4 and game.state.snapshot() == before and game.guided_bar.restart_button.visible,
        "it goes on at the same step, with the same army, and offers to start again")
    game.guided_bar.restart_button.pressed.emit()
    await _settle(game, tree)
    check.call(game.guided.current().number == 1 and game.state.locations.has(Scenario.CHEST) and not game.guided_bar.restart_button.visible,
        "Restart begins a new lesson")

    # Without the hero nothing can go on, so Next goes back to where the step began.
    game.state.factions[1].armies.erase(1)
    await _settle(game, tree)
    check.call(not game.guided_next.has("tile") and not game.guided_next.has("control"), "a fallen hero is explained")
    game.guided_bar.continue_button.pressed.emit()
    await _settle(game, tree)
    check.call(not game.guided.army().is_empty() and game.guided.current().number == 1, "Next brings the hero back")

## The last obelisk is read: the lesson shows the burial site in the dark, and the way back to the hero (#897).
static func _burial_site(game, check: Callable, tree: SceneTree, minimized := false) -> void:
    await _next_until(game, tree, func() -> bool: return game.guided.current().get("id", "") == "dig")
    await _settle(game, tree)
    check.call(game.state.tile_visibility(1, Scenario.FORGE) == GameState.Visibility.UNEXPLORED, "the burial site lies in undiscovered land")
    game.excavation_panel.visible = true
    check.call(GuidedLesson.next(game, game.guided).get("control") == game.excavation_panel.find_child("CancelExcavation", true, false),
        "on another square the lesson does not start a dig")
    game.excavation_panel.visible = false
    game._set_lists_minimized(minimized)
    await _settle(game, tree)
    check.call(game.guided_next.get("control") == game.place_buttons.burial, "the lesson asks for Burial Site: %s" % game.guided_next.text)
    game.guided_bar.continue_button.pressed.emit()
    if game.board._flight != null:
        await game.board._flight.finished
    await _settle(game, tree)
    var shown: Rect2 = game.board.tile_screen_rect(Scenario.FORGE)
    check.call(shown.size.x >= game.board._normal_cell_size() - 1.0 and not game.guided_target_covered(), "the site is on the screen")
    if minimized:
        check.call(game.guided_next.get("control") == game.hero_chip, "with the lists minimized it asks for the hero list: %s" % game.guided_next.text)
        game.guided_bar.continue_button.pressed.emit()
        await _settle(game, tree)
        check.call(game.board.tile_screen_rect(Scenario.FORGE).size.x >= game.board._normal_cell_size() - 1.0, "the site stays on the screen when the list opens")
    check.call(game.guided_next.has("control") and game.guided_next.control.name.begins_with("HeroRibbonCard"), "then it leads back: %s" % game.guided_next.text)
    game.guided_bar.continue_button.pressed.emit()
    await _settle(game, tree)
    check.call(game.board.focus_tile == game.guided.army().tile and game.guided_next.get("tile") == Scenario.DIG_ROAD, "and then closer: %s" % game.guided_next.text)
    game.board.selected = false
    game.board.tile_pressed.emit(game.guided.army().tile)
    check.call(game.board.selected and game.board.focus_tile == game.guided.army().tile, "a tap on the hero who stands on an obelisk selects the hero")

## The player may move the map as they like; only when the hero walks does the city come out from behind the lists (#906).
static func _looking_around(game, check: Callable, tree: SceneTree) -> void:
    check.call(await _next_until(game, tree, func() -> bool: return game.guided_next.text.begins_with("Go home.")), "the lesson sends the hero home")
    var home: Vector2i = game.guided_next.tile
    var text: String = game.guided_next.text
    var army: Dictionary = game.guided.army()
    var stood: Vector2i = army.tile
    for far: bool in [false, true]:
        game.guided_reveal_until = 0
        game.guided_reveal_frame = 0
        var found := false
        for x in range(-8, 9):
            for y in range(-8, 9):
                if not found:
                    game.board.look_at_tile(home + Vector2i(x, y))
                    found = not game.board.tile_screen_rect(home).has_area() if far else game.guided_target_covered()
        var where := "off the screen" if far else "behind a list"
        var seen: Rect2 = game.board.tile_screen_rect(home)
        await _settle(game, tree)
        check.call(found and game.board.tile_screen_rect(home) == seen, "a player who moves the city %s keeps that view" % where)
        army.tile = stood + (Vector2i.LEFT if far else Vector2i.RIGHT)
        await _settle(game, tree)
        check.call(game.guided_next.text == text and game.guided_next.tile == home, "the hero walks and the lesson still asks for the city")
        if far:
            check.call(game.board.tile_screen_rect(home) == seen, "a hero who walks far from the city stays in view")
        else:
            check.call(game.board.tile_screen_rect(home).has_area() and not game.guided_target_covered(), "the city comes out from behind the list when the hero walks")
        army.tile = stood
    # Another square is looked at after the first tap on the city: the words change, but a second tap must meet the same square.
    game.board.tile_pressed.emit(home)
    await _settle(game, tree)
    var tapped: String = game.guided_next.text
    game.guided_reveal_until = 0
    game.guided_reveal_frame = 0
    for up in range(1, 12):
        if game.board.tile_screen_rect(home).has_area():
            game.board.look_at_tile(home + Vector2i.UP * up)
    await _settle(game, tree)
    var kept: bool = not game.board.tile_screen_rect(home).has_area()
    for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
        if game.guided_next.text == tapped:
            var view: Rect2 = game.board.tile_screen_rect(stood + side)
            game.board.tile_pressed.emit(stood + side)
            await _settle(game, tree)
            kept = kept and view.has_area() and game.board.tile_screen_rect(stood + side).has_point(view.get_center())
    check.call(kept and tapped != text and game.guided_next.text == text and game.guided_next.get("tile") == home,
        "a player who looks at another way keeps the view: %s, then %s" % [tapped, game.guided_next.text])

## A step begins with almost no movement left (in quarters of a point): Next ends the turn instead of asking for the
## castle, or for the band that may join, again and again.
static func _tired(game, check: Callable, tree: SceneTree, step: String, left: int) -> void:
    await _next_until(game, tree, func() -> bool: return game.guided.current().get("id", "") == step)
    var army: Dictionary = game.guided.army()
    var budget: int = GameState.Movement.army_allowance(army)
    GameState.Movement.refresh(army)
    army.movement_spent = Vector2i(budget - left, budget)
    game.guided._starts[game.guided.index] = game.state.snapshot()
    check.call(game.state.movement_left(1) == left, "the step %s begins with %d quarters of a movement point left" % [step, left])
    var day: int = game.state.day
    var number: int = game.guided.current().number
    check.call(await _next_until(game, tree, func() -> bool:
        return game.guided.finished or game.guided.current().number > number, 30), "Next still leads on from %s (%s)" % [step, game.guided_next.get("text", "")])
    check.call(game.state.day > day and not game.guided_went_back, "%s: after a night, without going back" % step)

## Presses whatever is on the screen between the steps: Next still leads to the end.
static func _wandering(game, check: Callable, tree: SceneTree, luck: int) -> void:
    var dice := RandomNumberGenerator.new()
    dice.seed = luck
    var taps := 0
    var trail := PackedStringArray()
    while not game.guided.finished and taps < 450:
        await _settle(game, tree)
        if taps < 200 and dice.randf() < 0.35:
            trail.append(_stray_tap(game, dice))
            check.call(game.guided != null, "only Exit leaves the lesson: %s" % trail[-1])
            if game.guided == null:
                return
            await _settle(game, tree)
        if game.guided == null or game.guided.finished:
            break
        game.guided_bar.continue_button.pressed.emit()
        taps += 1
    check.call(game.guided != null and game.guided.finished, "Next leads to the end after stray taps (%d): step %s, %s\n%s" % [luck,
        game.guided.current().get("id", "end") if game.guided != null else "left", game.guided_next.get("text", ""), "\n".join(trail.slice(-12))])

static func _stray_tap(game, dice: RandomNumberGenerator) -> String:
    var buttons: Array = game.find_children("*", "Button", true, false).filter(func(button: Button) -> bool:
        return button.is_visible_in_tree() and not button.disabled and not game.guided_bar.is_ancestor_of(button))
    if game.board.is_visible_in_tree() and (buttons.is_empty() or dice.randf() < 0.4):
        var tile := Vector2i(dice.randi_range(5, 18), dice.randi_range(7, 16))
        game.board.tile_pressed.emit(tile)
        return "square %s" % tile
    if buttons.is_empty():
        return "nothing"
    var button: Button = buttons[dice.randi_range(0, buttons.size() - 1)]
    var name := "%s %s" % [button.name, button.text]
    button.pressed.emit()
    return name
