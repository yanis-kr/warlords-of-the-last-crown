extends CenterContainer

signal finished

const Heroes = preload("res://scripts/core/heroes.gd")

var state
var tile: Vector2i
var option: OptionButton
var summary: Label
var recruit_button: Button
var done: Button

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 330
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    option = OptionButton.new()
    option.custom_minimum_size.y = 44
    option.item_selected.connect(func(_index: int) -> void: _describe())
    box.add_child(option)
    summary = Label.new()
    box.add_child(summary)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    recruit_button = _button(actions, "Hire Hero", _hire)
    done = _button(actions, "Done", func() -> void: finished.emit())

func open(game_state, capital_tile: Vector2i) -> void:
    state = game_state
    tile = capital_tile
    _refresh_candidates()
    show()

func _button(parent: Container, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 44
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _refresh_candidates() -> void:
    option.clear()
    var status: Dictionary = state.tavern_status(state.player, tile)
    for candidate: Dictionary in status.get("candidates", []):
        option.add_item("%s · %s" % [candidate.name, candidate.class], candidate.id)
        option.set_item_metadata(option.item_count - 1, candidate.class)
    _describe()

func _describe() -> void:
    var status: Dictionary = state.tavern_status(state.player, tile)
    var restriction: String = state.hero_recruitment_restriction(state.player, tile)
    recruit_button.disabled = option.item_count == 0 or not restriction.is_empty()
    if status.is_empty():
        summary.text = restriction
        return
    var lines := PackedStringArray(["%d gold to hire" % status.price, "Candidates refresh on Day %d" % status.refresh_day])
    if option.selected >= 0:
        var attributes: Dictionary = Heroes.CLASSES[option.get_selected_metadata()]
        lines.append("%d leadership · %d MP alone · %d scouting" % [
            attributes.leadership, 12 + attributes.movement_bonus, attributes.scouting,
        ])
    if not status.pending.is_empty():
        var job: Dictionary = status.pending.front()
        lines.append("%s arrives on Day %d." % [job.hero.name, job.completes_day])
    elif not restriction.is_empty():
        lines.append(restriction)
    summary.text = "\n".join(lines)

func _hire() -> void:
    if option.selected >= 0:
        state.recruit_hero(state.player, tile, option.get_selected_id())
    _refresh_candidates()
