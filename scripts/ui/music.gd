extends Node

## Background music (#731): quiet on the map and every other screen, dramatic while a battle is shown. One node under the
## main scene plays it. In a browser web/music.js decodes and plays the files: Godot would mix them between the frames of
## the game, where a slow frame can be heard. Everywhere else Godot's own players do it.

const PREFERENCE_PATH := "user://preferences.cfg"
const MAP := "map"
const BATTLE := "battle"
## Level: how loud it plays, below the sound effects. From and to: the part that repeats, in seconds, as made by
## tools/make-music.py. The battle piece starts with a short opening that is heard once.
const TRACKS := {
    MAP: {"stream": preload("res://assets/music/map.mp3"), "level": 0.22, "from": 4.0, "to": 232.0},
    BATTLE: {"stream": preload("res://assets/music/battle.mp3"), "level": 0.4, "from": 8.58, "to": 68.01},
}
const FADE_SECONDS := 1.2

static var enabled := true
static var _node: Node

## The piece that belongs to the screen, also while music is off (tests read this).
var mood := MAP
var _battle: Control
var _players := {}
var _fades := {}
var _browser: JavaScriptObject
var _loaded := false

func _enter_tree() -> void:
    _node = self
    enabled = saved()

func _exit_tree() -> void:
    if _node == self:
        _node = null
    if _browser != null:
        _browser.play("")

func _ready() -> void:
    if OS.has_feature("web"):
        _browser = JavaScriptBridge.get_interface("wotlcMusic")
    elif AudioServer.get_driver_name() != "Dummy":
        for piece: String in TRACKS:
            _players[piece] = make_player(piece)
            add_child(_players[piece])
    _apply()

static func make_player(piece: String) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    var stream: AudioStreamMP3 = TRACKS[piece].stream
    stream.loop = true
    stream.loop_offset = TRACKS[piece].from
    # Godot ends the repeated part after a number of beats: here 100 "beats" that together last until "to".
    stream.beat_count = 100
    stream.bpm = 100 * 60.0 / TRACKS[piece].to
    player.stream = stream
    player.volume_linear = 0.0
    return player

func _notification(what: int) -> void:
    # The browser script watches its own page.
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
        for player: AudioStreamPlayer in _players.values():
            player.stream_paused = what == NOTIFICATION_APPLICATION_PAUSED

## Battle music while a battle is shown. Two battles in a row stay one piece, so it looks after the screens settle.
static func follow(battle: Control) -> void:
    _node._battle = battle
    battle.visibility_changed.connect(_node._look, CONNECT_DEFERRED)

func _look() -> void:
    if is_instance_valid(_battle):
        _set_mood(BATTLE if _battle.visible else MAP)

func _set_mood(next: String) -> void:
    if next != mood:
        mood = next
        _apply()

## What is heard now: "map", "battle" or nothing.
func playing() -> String:
    return mood if enabled else ""

func _apply() -> void:
    if _browser != null:
        if enabled and not _loaded:
            _loaded = true
            for piece: String in TRACKS:
                var track: Dictionary = TRACKS[piece]
                _browser.load(piece, Marshalls.raw_to_base64(track.stream.data), track.level, track.from, track.to)
        _browser.play(playing())
    for piece: String in _players:
        _fade(piece, TRACKS[piece].level if piece == playing() else 0.0)

func _fade(piece: String, level: float) -> void:
    var player: AudioStreamPlayer = _players[piece]
    if level > 0.0 and (not player.playing or piece == BATTLE):
        player.play()  # every battle begins with the opening; the map piece goes on where it was
    if _fades.has(piece):
        _fades[piece].kill()
    if not player.playing:
        return
    _fades[piece] = create_tween()
    _fades[piece].tween_property(player, "volume_linear", level, FADE_SECONDS)
    if level == 0.0 and (piece == BATTLE or not enabled):
        _fades[piece].tween_callback(player.stop)

static func saved(path := PREFERENCE_PATH) -> bool:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return true
    var value: Variant = config.get_value("sound", "music", true)
    return value if value is bool else true

static func save(on: bool, path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)
    config.set_value("sound", "music", on)
    config.save(path)
    enabled = on
    if is_instance_valid(_node):
        _node._apply()
