extends RefCounted

## Motion is optional, short and never in the way (#564).

const Motion = preload("res://scripts/ui/motion.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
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
    var larger: float = moving.scale.x
    var whole: float = moving.modulate.a
    Motion.glow(moving)
    check.call(hidden < 1.0 and larger > 1.0 and whole == 1.0 and moving.scale == Vector2.ONE and moving.modulate != Color.WHITE,
        "a new movement finishes the one before it")
    await tree.create_timer(Motion.GLOW_SECONDS + 0.15).timeout
    check.call(_resting(moving), "a movement ends in the resting state and does not repeat")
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

static func _label(tree: SceneTree) -> Label:
    var label := Label.new()
    label.text = "100"
    tree.root.add_child(label)
    return label

static func _resting(control: Control) -> bool:
    return control.modulate.is_equal_approx(Color.WHITE) and control.scale.is_equal_approx(Vector2.ONE)
