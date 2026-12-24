extends RefCounted

## Background music (#731): quiet everywhere, dramatic only while a battle is shown, with a setting of its own.
const Music = preload("res://scripts/ui/music.gd")
const Sounds = preload("res://scripts/ui/sounds.gd")
const BattleRound = preload("res://tests/battle_round_acceptance.gd")
const Gains = preload("res://tests/gains_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var path := "user://music-test.cfg"
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    var before := Music.enabled
    var sounds_before := Sounds.enabled
    check.call(Music.saved(path), "music: on without a saved choice")
    Music.save(false, path)
    check.call(not Music.saved(path) and Sounds.saved(path), "music: Off keeps the sound effects")
    Sounds.save(false, path)
    Music.save(true, path)
    check.call(Music.saved(path) and not Sounds.saved(path), "music: On keeps the sound effects off")
    Sounds.enabled = sounds_before

    var size := 0
    for piece: String in Music.TRACKS:
        var track: Dictionary = Music.TRACKS[piece]
        size += track.stream.data.size()
        check.call(track.stream.get_length() > 60.0, "music: %s is long enough not to tire" % piece)
        check.call(track.to == 0.0 or (track.from < track.to and track.to < track.stream.get_length()),
            "music: the repeated part of %s is inside the file" % piece)
    check.call(size < 2_000_000, "music: both pieces stay under 2 MB (got %d)" % size)

    var instance = await Gains.campaign(tree)
    var node = Music._node
    Music.enabled = true
    var screen = instance.battle_report
    screen.preference_path = path
    check.call(node.playing() == Music.MAP, "music: the map is quiet")
    screen.open(BattleRound.example(), "Blue", "Orange")
    await tree.process_frame
    check.call(node.playing() == Music.BATTLE, "music: a battle is dramatic")
    screen.hide()
    screen.open(BattleRound.example(), "Blue", "Orange")
    check.call(node.playing() == Music.BATTLE, "music: a second battle right after the first does not restart it")
    await tree.process_frame
    check.call(node.playing() == Music.BATTLE, "music: a second battle goes on with the same piece")
    Music.save(false, path)
    check.call(node.playing() == "", "music: Off is silent in a battle too")
    screen.hide()
    await tree.process_frame
    Music.save(true, path)
    check.call(node.playing() == Music.MAP, "music: On returns with the piece of the screen")
    instance._show_gain(null, "+250 gold", [])
    await tree.process_frame
    check.call(node.playing() == Music.MAP, "music: other screens keep the quiet music")
    instance.queue_free()
    await tree.process_frame
    check.call(Music._node == null, "music: nothing plays without the game")
    Music.enabled = before
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
