extends Control

const GameState = preload("res://scripts/core/game_state.gd")
var state = GameState.new()
var player_label: Label
var round_label: Label

func _ready() -> void:
    var background = ColorRect.new()
    background.color = Color("182438")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)
    var center = CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var box = VBoxContainer.new()
    box.custom_minimum_size = Vector2(300, 0)
    box.add_theme_constant_override("separation", 24)
    center.add_child(box)
    var title = Label.new()
    title.text = "Turn-Based Strategy — POC"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    box.add_child(title)
    player_label = Label.new()
    player_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_label.add_theme_font_size_override("font_size", 24)
    box.add_child(player_label)
    round_label = Label.new()
    round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    round_label.add_theme_font_size_override("font_size", 22)
    box.add_child(round_label)
    var end_button = Button.new()
    end_button.text = "End Turn"
    end_button.custom_minimum_size.y = 64
    end_button.pressed.connect(_end_turn)
    box.add_child(end_button)
    var reset_button = Button.new()
    reset_button.text = "Reset Game"
    reset_button.custom_minimum_size.y = 64
    reset_button.pressed.connect(_reset)
    box.add_child(reset_button)
    var version = Label.new()
    version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    version.text = "Version 0.1.0 · " + _build_commit()
    box.add_child(version)
    _refresh()

func _build_commit() -> String:
    if FileAccess.file_exists("res://build_commit.txt"):
        return FileAccess.get_file_as_string("res://build_commit.txt").strip_edges()
    return "local build"

func _end_turn() -> void:
    state.end_turn()
    _refresh()

func _reset() -> void:
    state.reset()
    _refresh()

func _refresh() -> void:
    player_label.text = "Current player: Player %d" % state.player
    round_label.text = "Round %d" % state.round_number
