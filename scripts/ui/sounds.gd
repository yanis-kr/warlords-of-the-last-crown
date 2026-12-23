extends Node

## Short, quiet sound effects (#655). One node under the main scene plays them; code anywhere calls `Sounds.play(kind)`
## and nothing happens without that node, with sound off, or before the browser allows audio (the first touch).
## A button with the meta "own_sound" does not click.
## Only the player's own actions and screens call it, so a sound never gives away what a rival does.

const PREFERENCE_PATH := "user://preferences.cfg"
const STREAMS := {
    "tap": preload("res://assets/sounds/tap.wav"), "step": preload("res://assets/sounds/step.wav"),
    "hit": preload("res://assets/sounds/hit.wav"), "reward": preload("res://assets/sounds/reward.wav"),
    "day": preload("res://assets/sounds/day.wav"), "victory": preload("res://assets/sounds/victory.wav"),
    "defeat": preload("res://assets/sounds/defeat.wav"),
}

static var enabled := true
static var _node: Node

## The last sounds asked for while sound was on, newest last (tests read this).
var played: Array[String] = []
var _players := {}

func _enter_tree() -> void:
    _node = self
    enabled = saved()

func _exit_tree() -> void:
    if _node == self:
        _node = null

func _ready() -> void:
    for kind: String in STREAMS:
        var player := AudioStreamPlayer.new()
        player.stream = STREAMS[kind]
        add_child(player)
        _players[kind] = player
    # Every button made from here on clicks. Watching the tree once keeps the many screens free of sound code.
    get_tree().node_added.connect(_watch)

func _watch(node: Node) -> void:
    if node is BaseButton and not node.has_meta("own_sound") and not node.pressed.is_connected(_tap):
        node.pressed.connect(_tap)

func _tap() -> void:
    play("tap")

static func play(kind: String) -> void:
    if enabled and is_instance_valid(_node):
        _node._play(kind)

func _play(kind: String) -> void:
    played.append(kind)
    if played.size() > 16:
        played.pop_front()
    # A browser without audio gets Godot's silent driver, which would log a warning for every sound.
    if AudioServer.get_driver_name() != "Dummy":
        _players[kind].play()

static func saved(path := PREFERENCE_PATH) -> bool:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return true
    var value: Variant = config.get_value("sound", "effects", true)
    return value if value is bool else true

static func save(on: bool, path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)
    config.set_value("sound", "effects", on)
    config.save(path)
    enabled = on
