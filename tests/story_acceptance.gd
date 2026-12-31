extends RefCounted

## The story turns its own pages, and the player decides whether the next campaign opens with it (#927).
const Introduction = preload("res://scripts/ui/campaign_introduction.gd")
const BlockingWindow = preload("res://scripts/ui/blocking_window.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const PATH := "user://story-test.cfg"

static func run(check: Callable, tree: SceneTree) -> void:
    _times(check)
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    var instance = await Exchange._campaign(tree)
    instance.show_campaign_introduction = true
    instance.start_menu.preference_path = PATH
    _forget()
    _pages(check, instance)
    await _window(check, tree, instance)
    await _choice(check, tree, instance)
    _forget()
    instance.queue_free()
    await tree.process_frame
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _forget() -> void:
    if FileAccess.file_exists(PATH):
        DirAccess.remove_absolute(PATH)

static func _times(check: Callable) -> void:
    var last := Introduction.SCENES.size() - 1
    for index in last:
        var words: int = Introduction.SCENES[index].caption.split(" ").size()
        var stays := Introduction.seconds(index)
        check.call(stays >= 5.0 and stays >= words * 0.3 - 0.01 and stays < 8.0, "story: picture %d stays %.1f seconds for %d words" % [index + 1, stays, words])
    check.call(Introduction.seconds(last) == 0.0, "story: the last picture waits")

## Lets `seconds` of drawing pass, in frames of `frame` seconds.
static func _pass(intro: Control, seconds: float, frame := 0.05) -> void:
    for step in ceili(seconds / frame):
        if intro.is_processing():
            intro._process(frame)

static func _begin(instance: Node, map := 0) -> void:
    var choices := Choices.new()
    choices.map = map
    instance._start_chosen_campaign(choices)

static func _pages(check: Callable, instance: Node) -> void:
    var intro = instance.campaign_introduction
    var motion: int = ReducedMotion.override
    for still: int in [0, 1]:
        ReducedMotion.override = still
        _begin(instance)
        var before: Dictionary = instance.state.snapshot()
        for index in intro.SCENES.size() - 1:
            _pass(intro, Introduction.seconds(index) - 0.2 - intro._shown)
            check.call(intro.page == index, "story: picture %d is still there just before its time" % (index + 1))
            _pass(intro, 0.3)
            check.call(intro.page == index + 1 and intro.story.text == intro.SCENES[index + 1].caption and (intro._before == -1) == (still == 1),
                "story: then picture %d comes by itself%s" % [index + 2, ", without a fade" if still == 1 else ""])
        intro.begin_button.pressed.emit()
        check.call(intro.visible, "story: a tap meant for Next does not begin the campaign when the last picture has just come")
        _pass(intro, 120.0)
        check.call(intro.visible and intro.page == 5 and instance.state.snapshot() == before, "story: the last picture waits for Begin Campaign")
        intro.begin_button.pressed.emit()
        check.call(not intro.visible and instance.state.snapshot() == before, "story: Begin Campaign starts it")
    ReducedMotion.override = motion
    # A slow device, a pause and Next.
    _begin(instance)
    intro._process(60.0)
    check.call(intro.page == 0, "story: one very long frame skips no picture")
    intro.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    _pass(intro, 30.0)
    check.call(intro.page == 0, "story: the time stops while the app is hidden")
    intro.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
    intro.begin_button.pressed.emit()
    check.call(intro.page == 1 and intro._shown == 0.0, "story: Next turns the page at once, and the new picture has its whole time")
    var tap := InputEventMouseButton.new()
    tap.button_index = MOUSE_BUTTON_LEFT
    tap.pressed = true
    intro._gui_input(tap)
    check.call(intro.page == 2, "story: so does a tap on the painting")
    intro._finish()

static func _window(check: Callable, tree: SceneTree, instance: Node) -> void:
    var intro = instance.campaign_introduction
    for size: Vector2i in [Vector2i(390, 664), Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
        Exchange._size(tree, size)
        await Exchange._settle(tree)
        _begin(instance)
        await Exchange._settle(tree)
        intro.skip_button.pressed.emit()
        await Exchange._settle(tree)
        var view: Rect2 = intro.get_viewport_rect().grow(0.5)
        var fits: bool = view.encloses(intro.question.frame.get_global_rect())
        for button: Button in [intro.show_again, intro.ok_button]:
            fits = fits and intro.question.frame.get_global_rect().encloses(button.get_global_rect()) and button.size.y >= 44.0 * instance.ui_unit - 0.5
        check.call(intro.visible and BlockingWindow.front() == intro.question and fits and intro.show_again.button_pressed and intro.ok_button.has_focus(),
            "story: Skip asks in a window that fits at %s, with the box ticked" % size)
        check.call(instance._semantic_entries().map(func(entry: Dictionary) -> String: return entry.name) == [intro.show_again.text, "OK"],
            "story: only the box and OK can be used, also with a screen reader")
        var page: int = intro.page
        _pass(intro, 30.0)
        check.call(intro.page == page, "story: it stands still behind the window")
        intro.question.dismiss()
        check.call(intro.visible and not intro.question.visible and Introduction.enabled(PATH), "story: Escape leads back to it and changes nothing")
        _pass(intro, 8.0)
        check.call(intro.page == page + 1, "story: which then goes on")
        intro._finish()

static func _choice(check: Callable, tree: SceneTree, instance: Node) -> void:
    var intro = instance.campaign_introduction
    for map in Choices.MAPS.size():
        _begin(instance, map)
        check.call(intro.visible and not instance.board.is_visible_in_tree(), "story: it opens a campaign on %s" % Choices.MAPS[map])
        intro.skip_button.pressed.emit()
        intro.ok_button.pressed.emit()
        check.call(not intro.visible and Introduction.enabled(PATH) and BlockingWindow.front() == null, "story: OK with the tick keeps it for the next campaign")
    for people: int in [1, 2]:
        Introduction.save(true, PATH)
        var choices := Choices.new()
        if people == 2:
            choices.share(2)
        instance._start_chosen_campaign(choices)
        intro.skip_button.pressed.emit()
        intro.show_again.button_pressed = false
        var before: Dictionary = instance.state.snapshot()
        intro.ok_button.pressed.emit()
        check.call(not intro.visible and not Introduction.enabled(PATH) and instance.state.snapshot() == before, "story: OK without the tick turns it off and leaves the campaign alone")
        instance._start_chosen_campaign(choices)
        check.call(not intro.visible and instance.handoff.visible == (people == 2) and (people == 2 or instance.board.is_visible_in_tree() or instance.new_day_report.visible),
            "story: the next campaign for %d starts at the first turn" % people)
    # The Legend shows it all the same and asks nothing; Settings has the same choice.
    instance._replay_story()
    intro.skip_button.pressed.emit()
    check.call(not intro.visible and not intro.question.visible and not Introduction.enabled(PATH), "story: skipping it in The Legend asks nothing")
    var menu = instance.start_menu
    menu.open_settings()
    await tree.process_frame
    var on: Button = menu.find_child("StoryOn", true, false)
    var off: Button = menu.find_child("StoryOff", true, false)
    check.call(on != null and off != null and off.button_pressed and not on.button_pressed, "story: Settings shows that it is off")
    if on != null:
        on.pressed.emit()
    check.call(Introduction.enabled(PATH), "story: and turns it on again")
