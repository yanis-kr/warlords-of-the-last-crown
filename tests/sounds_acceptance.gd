extends RefCounted

## Sound effects (#655): the player's own moments sound, the setting silences them, and sound never blocks play.
const Sounds = preload("res://scripts/ui/sounds.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const BattleRound = preload("res://tests/battle_round_acceptance.gd")
const Gains = preload("res://tests/gains_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var path := "user://sounds-test.cfg"
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    check.call(Sounds.saved(path), "sounds: on without a saved choice")
    var before := Sounds.enabled
    Sounds.save(false, path)
    check.call(not Sounds.saved(path) and not Sounds.enabled, "sounds: the choice is kept on the device")
    var motion_before := ReducedMotion.override
    ReducedMotion.save_mode(2, path)
    check.call(not Sounds.saved(path) and ReducedMotion.saved_mode(path) == 2, "sounds: choosing the animations keeps the sound choice")
    Sounds.save(true, path)
    check.call(ReducedMotion.saved_mode(path) == 2, "sounds: choosing the sound keeps the animation choice")
    Sounds.save(false, path)
    ReducedMotion.override = motion_before
    for kind: String in Sounds.STREAMS:
        var stream: AudioStreamWAV = Sounds.STREAMS[kind]
        check.call(stream.get_length() < 1.5 and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "sounds: %s is short and does not repeat" % kind)

    var instance = await Gains.campaign(tree)
    var node = Sounds._node
    Sounds.enabled = true
    node.played.clear()
    instance._show_gain(null, "+250 gold", [])
    var button := Button.new()
    instance.add_child(button)
    button.pressed.emit()
    check.call(node.played == ["reward", "tap"], "sounds: a gain and a button are heard (got %s)" % [node.played])
    node.played.clear()
    var screen = instance.battle_report
    screen.preference_path = path
    screen.speed.select(1)
    screen.open(BattleRound.example(), "Blue", "Orange")
    check.call(node.played.is_empty(), "sounds: opening a battle is silent")
    screen._advance()
    check.call(node.played == ["hit"], "sounds: a round with losses is heard once")
    node.played.clear()
    screen._skip()
    check.call(node.played == ["victory"], "sounds: the verdict follows the reader's side")
    var lost: Dictionary = BattleRound.example()
    screen.open(lost, "Blue", "Orange", 1)
    screen._skip()
    check.call(node.played.back() == "defeat", "sounds: the same battle sounds like a defeat to the other side")
    screen.hide()
    var ends := {GameState.CampaignOutcome.CROWN: ["victory"], GameState.CampaignOutcome.DRAW: ["day"]}
    for outcome: int in ends:
        instance.state.campaign_outcome = outcome
        instance.state.winner = 0 if outcome == GameState.CampaignOutcome.DRAW else instance.state.player
        instance._ending_seen = 0
        node.played.clear()
        instance._show_finished_campaign()
        instance.victory_scene.close()  # its fanfare waits for the Crown
        instance._show_finished_save_feedback("Saved")
        check.call(node.played == ends[outcome], "sounds: a campaign's ending is heard once (got %s)" % [node.played])
    Sounds.enabled = false
    node.played.clear()
    button.pressed.emit()
    screen._replay()
    screen._skip()
    check.call(node.played.is_empty(), "sounds: Off is silent everywhere")
    instance.queue_free()
    await tree.process_frame
    Sounds.play("tap")
    check.call(Sounds._node == null, "sounds: nothing plays without the game")
    Sounds.enabled = before
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
