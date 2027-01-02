extends RefCounted

## A won campaign opens with the scene of its victory, once, and a tap leads to the final screen (#962).
const Scene = preload("res://scripts/ui/victory_scene.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var motion: int = ReducedMotion.override
    ReducedMotion.override = 0
    var instance = await Exchange._campaign(tree)
    var scene = instance.victory_scene
    var outcomes := GameState.CampaignOutcome
    for ending: Array in [[outcomes.STEEL, Scene.Kind.STEEL, "Victory of Steel"], [outcomes.CROWN, Scene.Kind.CROWN, "Victory of the Crown"],
            [outcomes.STEEL_AND_CROWN, Scene.Kind.CROWN, "Victory of the Crown and Steel"]]:
        _finish(instance, ending[0], instance.state.player)
        var before: Dictionary = instance.state.snapshot()
        check.call(scene.visible and scene.kind == ending[1] and scene.heading == ending[2] and instance.reward_panel.visible,
            "victory scene: %s plays over its final screen" % ending[2])
        check.call(scene.cloth == instance.state.faction_color(instance.state.player) and scene.relics.size() == 3,
            "victory scene: it has the winner's color and the campaign's relics")
        await tree.process_frame
        _pass(scene, Scene.SECONDS[ending[1]] - scene.elapsed - 0.1)
        check.call(scene.visible and scene.modulate.a == 1.0, "victory scene: it lasts its time")
        _pass(scene, 0.2 + Scene.LEAVE_SECONDS)
        check.call(not scene.visible and not scene.is_processing() and instance.reward_panel.visible, "victory scene: it ends by itself")
        check.call(instance.state.snapshot() == before, "victory scene: the campaign does not change")
        instance._show_finished_campaign()
        check.call(not scene.visible, "victory scene: it does not play again when the final screen is built anew")
    _finish(instance, outcomes.STEEL, instance.state.player)
    _tap(scene)
    check.call(scene._leaving < 0.0, "victory scene: a tap meant for the screen before does not skip it")
    _pass(scene, Scene.MISTAP_SECONDS + 0.1)
    _tap(scene)
    check.call(scene._leaving >= 0.0 and scene.mouse_filter == Control.MOUSE_FILTER_IGNORE, "victory scene: a tap skips it and frees the final screen")
    _pass(scene, Scene.LEAVE_SECONDS + 0.1)
    check.call(not scene.visible and instance.reward_panel.visible, "victory scene: the final screen stays")
    _finish(instance, outcomes.CROWN, instance.state.player)
    _pass(scene, Scene.MISTAP_SECONDS + 0.1)
    scene.skip_button.pressed.emit()
    check.call(scene._leaving >= 0.0, "victory scene: Continue skips it")
    instance._open_new_campaign_setup()
    check.call(not scene.visible, "victory scene: another screen ends it at once")
    instance._return_from_setup()
    check.call(not scene.visible and instance.reward_panel.visible, "victory scene: coming back does not replay it")
    _finish(instance, outcomes.DRAW, 0)
    check.call(not scene.visible, "victory scene: a draw has none")
    instance.state.ai_difficulties = {2: 1}
    _finish(instance, outcomes.STEEL, 2)
    check.call(not scene.visible and instance.reward_choices.get_child(0).text == "Defeat", "victory scene: a defeat has none")
    ReducedMotion.override = 1
    _finish(instance, outcomes.STEEL, 1)
    check.call(not scene.visible and instance.reward_panel.visible, "victory scene: reduced motion goes straight to the final screen")
    ReducedMotion.override = motion
    instance.queue_free()
    await tree.process_frame

static func _finish(instance: Node, outcome: int, winner: int) -> void:
    instance.state.campaign_outcome = outcome
    instance.state.winner = winner
    instance._ending_seen = 0
    instance._show_finished_campaign()

static func _pass(scene: Control, seconds: float) -> void:
    for step in ceili(seconds / 0.05):
        if scene.is_processing():
            scene._process(0.05)

static func _tap(scene: Control) -> void:
    var press := InputEventMouseButton.new()
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    scene._gui_input(press)
