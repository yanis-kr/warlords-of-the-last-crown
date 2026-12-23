extends RefCounted

## The Guided Tutorial as a player meets it (TAD v0.15 §6): Next alone finishes it, the game's own controls finish it, and
## whatever the player does in between, there is a way on.

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Lesson = preload("res://scripts/core/guided_tutorial.gd")
const Scenario = Lesson.Scenario

const SAVE := "user://guided-ui-test.save"
const TAPS := 52  # Next alone needs about 45

static func run(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    for css: Vector2 in [Vector2(390, 664), Vector2(320, 568), Vector2(820, 1180), Vector2(1280, 720)]:
        await _with_game(tree, css, _next_only.bind(check, tree, css))
    await _with_game(tree, Vector2(390, 664), _by_hand.bind(check, tree))
    await _with_game(tree, Vector2(390, 664), _leaving.bind(check, tree))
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

static func _next_only(game, check: Callable, tree: SceneTree, css: Vector2) -> void:
    var campaign: Dictionary = game.pre_lesson_state.snapshot()
    var numbers := {}
    var taps := 0
    var lost := ""
    while not game.guided.finished and taps < TAPS:
        await _settle(game, tree)
        numbers[game.guided.current().number] = true
        var screen := Rect2(Vector2.ZERO, game.size)
        var card: Rect2 = game.guided_bar.get_global_rect()
        var target: Rect2 = game._guided_target_rect()
        if not target.has_area() or not screen.grow(1.0).encloses(target) or target.intersects(card.grow(-1.0)) or not screen.grow(1.0).encloses(card):
            lost += "\n%s target %s card %s" % [game.guided_next.text, target, card]
        game.guided_bar.continue_button.pressed.emit()
        taps += 1
    check.call(lost.is_empty(), "%s: what to tap is on the screen and the card never covers it%s" % [css, lost])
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
    var before: Dictionary = game.guided._start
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

## Presses whatever is on the screen between the steps: Next still leads to the end.
static func _wandering(game, check: Callable, tree: SceneTree, luck: int) -> void:
    var dice := RandomNumberGenerator.new()
    dice.seed = luck
    var taps := 0
    var trail := PackedStringArray()
    while not game.guided.finished and taps < 400:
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
        var tile := Vector2i(dice.randi_range(5, 18), dice.randi_range(7, 15))
        game.board.tile_pressed.emit(tile)
        return "square %s" % tile
    if buttons.is_empty():
        return "nothing"
    var button: Button = buttons[dice.randi_range(0, buttons.size() - 1)]
    var name := "%s %s" % [button.name, button.text]
    button.pressed.emit()
    return name
