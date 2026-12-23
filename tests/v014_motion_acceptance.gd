extends RefCounted

## Motion is optional, short and never in the way (#564).

const Motion = preload("res://scripts/ui/motion.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const BattleStage = preload("res://scripts/ui/battle_stage.gd")
const NewDayReport = preload("res://scripts/ui/new_day_report.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var before: int = ReducedMotion.override
    ReducedMotion.override = 1
    var still := _label(tree)
    for move: Callable in [Motion.arrive, Motion.settle, Motion.glow]:
        move.call(still)
        check.call(_resting(still), "reduced motion shows the final state at once")
    ReducedMotion.override = 0
    var moving := _label(tree)
    Motion.arrive(moving)
    var hidden: float = moving.modulate.a
    Motion.settle(moving)
    var whole: float = moving.modulate.a
    Motion.glow(moving)
    check.call(hidden < 1.0 and whole == 1.0 and moving.scale == Vector2.ONE and moving.modulate != Color.WHITE,
        "a new movement finishes the one before it")
    await tree.create_timer(Motion.GLOW_SECONDS + 0.15).timeout
    check.call(_resting(moving), "a movement ends in the resting state and does not repeat")
    # The verdict sits in a container, which resets the scale of its children when it sorts them.
    var box := VBoxContainer.new()
    tree.root.add_child(box)
    var verdict := Label.new()
    verdict.text = "Victory"
    box.add_child(verdict)
    Motion.settle(verdict)
    await tree.process_frame
    await tree.process_frame
    check.call(verdict.scale.x > 1.0, "the verdict settles although its container sorts")
    await tree.create_timer(Motion.VERDICT_SECONDS + 0.15).timeout
    check.call(_resting(verdict), "and ends at its own size")
    box.queue_free()
    # Turning animations off reaches a battle screen that already exists.
    var stage := BattleStage.new()
    tree.root.add_child(stage)
    var forces := [{"troops": {"spearmen": 5}, "heroes": 1}, {"troops": {"archers": 5}, "heroes": 0}]
    ReducedMotion.override = 1
    stage.show_state(["A", "B"], forces, forces, [0, 1])
    check.call(stage.reduced_motion and stage.flash_remaining(0) == 0.0 and is_zero_approx(stage.lunge_offset(0)),
        "Animations Off stops the strike of a stage built before")
    ReducedMotion.override = 0
    stage.show_state(["A", "B"], forces, forces, [0, 1])
    check.call(stage.flash_remaining(0) > 0.0, "and On brings it back")
    stage.queue_free()
    await _on_the_map(check, tree)
    # The report can be dismissed in the frame it opens.
    var report := NewDayReport.new()
    tree.root.add_child(report)
    var closed: Array[bool] = []
    report.finished.connect(func() -> void: closed.append(true))
    report.open({"turn": Vector2i(1, 2), "gold_received": 5, "treasury": 10}, "Blue Kingdom")
    report.done.pressed.emit()
    check.call(closed.size() == 1, "Continue works while the report is still fading in")
    for control: Control in [still, moving, report]:
        control.queue_free()
    ReducedMotion.override = before
    await tree.process_frame

## The treasury glows on a change the player can see, and the ending fades in once.
static func _on_the_map(check: Callable, tree: SceneTree) -> void:
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-motion-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    if instance.start_menu.visible or instance.reward_panel.visible:
        instance._hide_start_menu()
        instance._close_reward()
    ReducedMotion.override = 0
    instance.board_and_controls.show()
    instance._refresh()
    instance._refresh()
    await tree.process_frame
    var calm: bool = instance.gold_label.modulate == Color.WHITE
    instance.board_and_controls.hide()
    instance.state.factions[instance.state.player].gold += 50
    instance._refresh()
    # The rival's turn shows the map with the new income already paid; the glow waits for the player.
    instance.enemy_turn_running = true
    instance.board_and_controls.show()
    instance._refresh()
    await tree.process_frame
    instance.enemy_turn_running = false
    var unseen: bool = instance.gold_label.modulate == Color.WHITE
    instance.board_and_controls.hide()  # the report covers the map
    instance._close_new_day_report()
    await tree.process_frame
    check.call(calm and unseen and instance.gold_label.modulate != Color.WHITE,
        "the treasury glows when a change comes into view, and only then")
    # A purchase in a city glows as soon as the city closes.
    await tree.create_timer(Motion.GLOW_SECONDS + 0.15).timeout
    instance._open_settlement_from_carousel(instance.state.factions[instance.state.player].capital.tile)
    var in_city: bool = not instance.board_and_controls.visible
    instance.state.factions[instance.state.player].gold -= 30
    instance._refresh()
    await tree.process_frame
    var still: bool = instance.gold_label.modulate == Color.WHITE
    instance._close_settlement_management()
    await tree.process_frame
    check.call(in_city and still and instance.gold_label.modulate != Color.WHITE, "a purchase glows when its city closes")
    # The same through a real new day: the map is refreshed before the report covers it.
    await tree.create_timer(Motion.GLOW_SECONDS + 0.15).timeout
    instance.state.end_turn(1)
    instance.state.end_turn(2)
    instance._accept_handoff()
    await tree.process_frame
    var covered: bool = instance.new_day_report.visible and instance.gold_label.modulate == Color.WHITE
    instance.new_day_report.hide()
    instance._close_new_day_report()
    await tree.process_frame
    check.call(covered and instance.gold_label.modulate != Color.WHITE, "a day's income glows when its report closes, not under it")
    # Following the report's link into a city keeps the glow for the way back to the map.
    await tree.create_timer(Motion.GLOW_SECONDS + 0.15).timeout
    instance.state.end_turn(1)
    instance.state.end_turn(2)
    instance._accept_handoff()
    await tree.process_frame
    instance.new_day_report.hide()
    instance._report_open_settlement(instance.state.factions[instance.state.player].capital.tile)
    await tree.process_frame
    var linked: bool = not instance.board_and_controls.visible and instance.gold_label.modulate == Color.WHITE
    instance._close_settlement_management()
    await tree.process_frame
    check.call(linked and instance.gold_label.modulate != Color.WHITE, "the report's link to a city keeps the glow for the map")
    instance.state.campaign_outcome = instance.GameState.CampaignOutcome.STEEL
    instance.state.winner = instance.state.player
    instance._show_finished_campaign()
    var fading: float = instance.reward_choices.modulate.a
    await tree.create_timer(Motion.PAGE_SECONDS + 0.15).timeout
    instance._show_finished_campaign()
    check.call(fading < 1.0 and instance.reward_choices.modulate.a == 1.0, "the ending fades in once, not again after saving")
    instance.free()
    await tree.process_frame

static func _label(tree: SceneTree) -> Label:
    var label := Label.new()
    label.text = "100"
    tree.root.add_child(label)
    return label

static func _resting(control: Control) -> bool:
    return control.modulate.is_equal_approx(Color.WHITE) and control.scale.is_equal_approx(Vector2.ONE)
