extends Control

const GameState = preload("res://scripts/core/game_state.gd")
const Movement = preload("res://scripts/core/movement.gd")
const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")
const CapitalPanel = preload("res://scripts/ui/capital_panel.gd")
const DIRECTIONS := [
    Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
    Vector2i(-1, 0), Vector2i.ZERO, Vector2i(1, 0),
    Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]
const DIRECTION_LABELS := ["NW", "N", "NE", "W", "Done", "E", "SW", "S", "SE"]
var state = GameState.new()
var player_label: Label
var day_label: Label
var first_player_option: OptionButton
var board: TerrainBoard
var movement_label: Label
var move_hint: Label
var board_and_controls: BoxContainer
var dial: GridContainer
var direction_buttons: Dictionary
var reset_button: Button
var follow_button: Button
var handoff: CenterContainer
var handoff_label: Label
var ready_button: Button
var preview_destination := Vector2i(-1, -1)
var capital_button: Button
var capital_panel: CapitalPanel

func _ready() -> void:
    var background = ColorRect.new()
    background.color = Color("182438")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "top", "right", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 16)
    add_child(margin)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    margin.add_child(layout)
    var title = Label.new()
    title.text = "Warlords of the Last Crown"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    layout.add_child(title)
    board_and_controls = BoxContainer.new()
    board_and_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board_and_controls.add_theme_constant_override("separation", 16)
    layout.add_child(board_and_controls)
    board = TerrainBoard.new()
    board.state = state
    board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    board.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board.tile_pressed.connect(_on_tile_pressed)
    board_and_controls.add_child(board)
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 260
    box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    box.add_theme_constant_override("separation", 8)
    board_and_controls.add_child(box)
    player_label = Label.new()
    player_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_label.add_theme_font_size_override("font_size", 24)
    box.add_child(player_label)
    day_label = Label.new()
    day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    day_label.add_theme_font_size_override("font_size", 22)
    box.add_child(day_label)
    movement_label = Label.new()
    movement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(movement_label)
    move_hint = Label.new()
    move_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    move_hint.clip_text = true
    box.add_child(move_hint)
    dial = GridContainer.new()
    dial.columns = 3
    box.add_child(dial)
    for index in DIRECTIONS.size():
        var direction: Vector2i = DIRECTIONS[index]
        var direction_button := Button.new()
        direction_button.text = DIRECTION_LABELS[index]
        direction_button.custom_minimum_size.y = 36
        direction_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        direction_button.pressed.connect(_step_direction.bind(direction))
        dial.add_child(direction_button)
        direction_buttons[direction] = direction_button
    follow_button = Button.new()
    follow_button.name = "FollowRoute"
    follow_button.text = "Move to Today’s Stop"
    follow_button.custom_minimum_size.y = 36
    follow_button.pressed.connect(_follow_preview)
    box.add_child(follow_button)
    var end_button = Button.new()
    end_button.name = "EndTurn"
    end_button.text = "End Turn"
    end_button.custom_minimum_size.y = 56
    end_button.pressed.connect(_end_turn)
    box.add_child(end_button)
    first_player_option = OptionButton.new()
    first_player_option.name = "FirstPlayer"
    first_player_option.add_item("Start as Human (Player 1)", 1)
    first_player_option.add_item("Start as Orc (Player 2)", 2)
    first_player_option.custom_minimum_size.y = 56
    box.add_child(first_player_option)
    reset_button = Button.new()
    reset_button.name = "ResetGame"
    reset_button.text = "Reset Game"
    reset_button.custom_minimum_size.y = 56
    reset_button.pressed.connect(_reset)
    box.add_child(reset_button)
    capital_button = Button.new()
    capital_button.name = "ManageCapital"
    capital_button.text = "Manage Capital"
    capital_button.custom_minimum_size.y = 44
    capital_button.pressed.connect(_open_capital)
    box.add_child(capital_button)
    _add_handoff(layout)
    capital_panel = CapitalPanel.new()
    capital_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    capital_panel.finished.connect(_close_capital)
    layout.add_child(capital_panel)
    capital_panel.hide()
    var version = Label.new()
    version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    version.text = "Version 0.1.0 · " + _build_commit()
    layout.add_child(version)
    resized.connect(_resize_board)
    _resize_board()
    _refresh()

func _add_handoff(layout: VBoxContainer) -> void:
    handoff = CenterContainer.new()
    handoff.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(handoff)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 16)
    handoff.add_child(content)
    handoff_label = Label.new()
    handoff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    handoff_label.add_theme_font_size_override("font_size", 24)
    content.add_child(handoff_label)
    ready_button = Button.new()
    ready_button.name = "Ready"
    ready_button.text = "Ready"
    ready_button.custom_minimum_size.y = 56
    ready_button.pressed.connect(_accept_handoff)
    content.add_child(ready_button)
    handoff.hide()

func _resize_board() -> void:
    board_and_controls.vertical = size.x < size.y

func _open_capital() -> void:
    if not handoff.visible and state.can_manage_capital(state.player):
        _clear_selection()
        board_and_controls.hide()
        capital_panel.open(state)

func _close_capital() -> void:
    capital_panel.hide()
    _refresh()
    board_and_controls.show()

func _build_commit() -> String:
    if FileAccess.file_exists("res://build_commit.txt"):
        return FileAccess.get_file_as_string("res://build_commit.txt").strip_edges()
    return "local build"

func _end_turn() -> void:
    if handoff.visible:
        return
    state.end_turn(state.player)
    board_and_controls.hide()
    _clear_selection()
    handoff_label.text = "Pass to %s · Day %d" % [state.factions[state.player].civilization, state.day]
    handoff.show()
    ready_button.grab_focus()

func _accept_handoff() -> void:
    handoff.hide()
    _refresh()
    board_and_controls.show()

func _reset() -> void:
    if handoff.visible:
        return
    state.reset(first_player_option.get_selected_id())
    _clear_selection()
    _refresh()

func _on_tile_pressed(tile: Vector2i) -> void:
    if handoff.visible:
        return
    var hero: Dictionary = state.factions[state.player].hero
    if tile == hero.tile:
        board.selected = not board.selected
        preview_destination = Vector2i(-1, -1)
        _refresh()
    elif board.selected:
        preview_destination = Vector2i(-1, -1)
        var previous: int = state.movement_left(state.player)
        if board.reachable.has(tile):
            state.move_hero(state.player, tile)
            _refresh(_movement_result(previous, hero.tile != tile))
        else:
            preview_destination = tile
            _refresh("No known route to that tile.")

func _step_direction(direction: Vector2i) -> void:
    if handoff.visible or not board.selected:
        return
    if direction == Vector2i.ZERO:
        _clear_selection()
        _refresh()
        return
    var previous: int = state.movement_left(state.player)
    if state.move_direction(state.player, direction):
        preview_destination = Vector2i(-1, -1)
        _refresh(_movement_result(previous))

func _follow_preview() -> void:
    if handoff.visible or board.preview.is_empty():
        return
    var previous: int = state.movement_left(state.player)
    var today_stop: Vector2i = board.preview.stops.front().tile
    var reached: Vector2i = state.follow_route(state.player, preview_destination)
    preview_destination = Vector2i(-1, -1)
    _refresh(_movement_result(previous, reached != today_stop))

func _clear_selection() -> void:
    board.selected = false
    board.reachable = {}
    board.preview = {}
    preview_destination = Vector2i(-1, -1)

func _movement_result(previous: int, blocked := false) -> String:
    var hero: Dictionary = state.factions[state.player].hero
    if blocked:
        return "Route blocked."
    if state.locations.has(hero.tile):
        return "%s · stopped" % state.locations[hero.tile].name
    var spent: int = previous - state.movement_left(state.player)
    return "Moved · %s MP spent" % (spent / float(Movement.UNITS_PER_POINT))

func _refresh(hint: String = "") -> void:
    var faction: Dictionary = state.factions[state.player]
    player_label.text = "Player %d · %s" % [state.player, faction.civilization]
    day_label.text = "Day %d" % state.day
    movement_label.text = "%s / %d MP" % [
        state.movement_left(state.player) / float(Movement.UNITS_PER_POINT),
        Movement.allowance(faction.hero.army) / float(Movement.UNITS_PER_POINT),
    ]
    board.reachable = state.reachable_tiles(state.player) if board.selected else {}
    board.preview = state.preview_route(state.player, preview_destination) if board.selected else {}
    dial.visible = board.selected
    first_player_option.visible = not board.selected
    reset_button.visible = not board.selected
    capital_button.visible = not board.selected and state.can_manage_capital(state.player)
    if board.selected:
        for direction: Vector2i in direction_buttons:
            if direction != Vector2i.ZERO:
                var cost: int = state.direction_cost(state.player, direction)
                var button: Button = direction_buttons[direction]
                button.disabled = cost == 0
                button.tooltip_text = "%s MP" % (cost / float(Movement.UNITS_PER_POINT)) if cost else ""
    follow_button.visible = not board.preview.is_empty()
    if follow_button.visible:
        var stops: Array = board.preview.stops
        hint = "Route to Day %d · %d stops" % [stops.back().day, stops.size()]
        follow_button.disabled = stops.front().tile == faction.hero.tile
    elif hint.is_empty():
        hint = "Tap a tile or use the dial." if board.selected else "Tap your Warlord to select."
    move_hint.text = hint
    board.queue_redraw()
