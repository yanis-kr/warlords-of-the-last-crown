extends Control

const GameState = preload("res://scripts/core/game_state.gd")
var state = GameState.new()
var player_label: Label
var day_label: Label
var first_player_option: OptionButton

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
    title.text = "Warlords of the Last Crown"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    box.add_child(title)
    player_label = Label.new()
    player_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_label.add_theme_font_size_override("font_size", 24)
    box.add_child(player_label)
    day_label = Label.new()
    day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    day_label.add_theme_font_size_override("font_size", 22)
    box.add_child(day_label)
    var end_button = Button.new()
    end_button.name = "EndTurn"
    end_button.text = "End Turn"
    end_button.custom_minimum_size.y = 64
    end_button.pressed.connect(_end_turn)
    box.add_child(end_button)
    first_player_option = OptionButton.new()
    first_player_option.name = "FirstPlayer"
    first_player_option.add_item("Start as Human (Player 1)", 1)
    first_player_option.add_item("Start as Orc (Player 2)", 2)
    first_player_option.custom_minimum_size.y = 64
    box.add_child(first_player_option)
    var reset_button = Button.new()
    reset_button.name = "ResetGame"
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
    state.end_turn(state.player)
    _refresh()

func _reset() -> void:
    state.reset(first_player_option.get_selected_id())
    _refresh()

func _refresh() -> void:
    var faction: Dictionary = state.factions[state.player]
    player_label.text = "Player %d · %s" % [state.player, faction.civilization]
    day_label.text = "Day %d" % state.day
