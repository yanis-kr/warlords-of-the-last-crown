class_name CityLanes
extends PanelContainer

## The troops at a city, always at the bottom of the City and Recruit tabs (#888): the chosen hero above, the garrison
## below. The tabs choose whose troops are shown; Manage opens both lanes with every way to share out.
const TroopLane = preload("res://scripts/ui/troop_lane.gd")
const LaneTabs = preload("res://scripts/ui/lane_tabs.gd")
const LaneMoves = preload("res://scripts/ui/lane_moves.gd")

signal changed
signal presentation_changed
signal manage_requested(hero_id: int)
## Another hero is served first when troops are bought.
signal hero_chosen(hero_id: int)

var state
var gate := Vector2i(-1, -1)
## The hero shown, EVERYONE, or 0 when nobody is here.
var shown: Variant = 0
var tabs: LaneTabs
var hero_lane: TroopLane
var garrison_lane: TroopLane
var moves: LaneMoves
var hint: Label
var manage_button: Button
var _column: VBoxContainer
var _lanes: VBoxContainer
var _line: HBoxContainer
var _top: HBoxContainer
var _arrivals := {}

func _init() -> void:
    name = "CityLanes"
    _column = VBoxContainer.new()
    add_child(_column)
    tabs = LaneTabs.new()
    tabs.name = "HeroTabs"
    tabs.chosen.connect(choose)
    tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _top = HBoxContainer.new()
    _column.add_child(_top)
    _top.add_child(tabs)
    _lanes = VBoxContainer.new()
    _column.add_child(_lanes)
    hero_lane = TroopLane.new()
    hero_lane.name = "HeroLane"
    garrison_lane = TroopLane.new()
    garrison_lane.name = "GarrisonLane"
    for lane: TroopLane in [hero_lane, garrison_lane]:
        lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _lanes.add_child(lane)
    var line := HBoxContainer.new()
    _line = line
    _column.add_child(line)
    hint = CityUi.label("", 13)
    hint.name = "LaneHint"
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.add_child(hint)
    manage_button = Button.new()
    manage_button.name = "ManageArmies"
    manage_button.text = tr("Manage")
    manage_button.accessibility_name = tr("Manage the armies here")
    manage_button.pressed.connect(func() -> void: _manage(shown))
    _top.add_child(manage_button)

func _ready() -> void:
    moves = LaneMoves.new()
    add_child(moves)
    moves.setup(self, [hero_lane, garrison_lane] as Array[TroopLane])
    moves.changed.connect(changed.emit)
    moves.manage.connect(_manage)
    moves.said.connect(_say)
    moves.question_changed.connect(presentation_changed.emit)
    visibility_changed.connect(func() -> void:
        if not is_visible_in_tree():
            moves.cancel())

func open(game_state, tile: Vector2i) -> void:
    state = game_state
    gate = tile
    shown = 0
    _arrivals = {}
    moves.state = state
    moves.chosen = {}
    var visitor: int = state.visiting_army_id(gate)
    if visitor != 0:
        shown = state.factions[state.player].armies[visitor].heroes.front().id
    hint.text = ""

func heroes() -> Array[int]:
    return state.heroes_at(state.player, gate)

## Nothing chosen on one tab stays chosen on the next.
func forget() -> void:
    if state != null:
        moves.clear()
        _say("", false)

## `arrivals` holds what an order would bring, by hero ID and gate.
func refresh(arrivals := {}) -> void:
    if state == null:
        return
    _arrivals = arrivals
    moves.state = state
    var here := heroes()
    var alone: bool = shown is int and shown == 0
    if not (is_same(shown, TroopLane.EVERYONE) and not here.is_empty()) and not (shown is int and here.has(shown)):
        shown = 0 if here.is_empty() else here.front()
    var points := CityUi.unit(self)
    add_theme_stylebox_override("panel", CityUi.box(RealmUi.PLATE_DOWN, RealmUi.EDGE, 1, int(8 * points), (2 if CityUi.shallow(self) else 4) * points))
    var gap := int((1 if CityUi.shallow(self) else 3) * points)
    _column.add_theme_constant_override("separation", gap)
    _lanes.add_theme_constant_override("separation", gap)
    _line.add_theme_constant_override("separation", int(8 * points))
    _top.add_theme_constant_override("separation", int(6 * points))
    # Manage stands beside the tabs; without a hero there are none, and it stands beside the hint.
    var place := _line if here.is_empty() else _top
    if manage_button.get_parent() != place:
        manage_button.reparent(place, false)
    _top.visible = not here.is_empty()
    var sides: Array = []
    sides.assign(here)
    if not sides.is_empty():
        sides.append(TroopLane.EVERYONE)
    tabs.show_sides(state, sides, shown)
    tabs.custom_minimum_size.y = 44 * points if not sides.is_empty() else 0.0
    if here.is_empty():
        hero_lane.side = 0
        hero_lane.sources.clear()
        hero_lane.hide()
    else:
        var everyone: Array = here.duplicate()
        everyone = sides.slice(0, -1) + [gate]
        hero_lane.show_side(state, shown, arrivals.get(shown, {}) if shown is int else {}, everyone)
    garrison_lane.show_side(state, gate, arrivals.get(gate, {}))
    hint.add_theme_font_size_override("font_size", int(13 * points))
    hint.custom_minimum_size.y = 34 * points  # two lines, so an answer never moves the pictures
    RealmUi.style_button(manage_button, false, int(15 * points))
    manage_button.custom_minimum_size = Vector2(82, 44) * points
    moves.marks()
    if hint.text.is_empty() or alone != here.is_empty():
        _say("", false)

func choose(side: Variant) -> void:
    shown = side
    if is_same(side, TroopLane.EVERYONE):
        moves.chosen = {}
    refresh(_arrivals)
    if moves.chosen.is_empty():
        _say(tr("All troops here together, only to look at. Choose a hero to move troops.") if is_same(side, TroopLane.EVERYONE) else "", false)
    if side is int:
        hero_chosen.emit(side)

func _manage(side: Variant) -> void:
    var hero: int = side if side is int else shown if shown is int else heroes().front()
    moves.clear()
    manage_requested.emit(hero)

func _say(text: String, refused: bool) -> void:
    if text.is_empty():
        text = tr("No hero is in the city, so these troops stay where they are.") if shown is int and shown == 0 else moves.idle_text()
    hint.text = text
    hint.add_theme_color_override("font_color", RealmUi.BAD if refused else RealmUi.TEXT)
    presentation_changed.emit()
