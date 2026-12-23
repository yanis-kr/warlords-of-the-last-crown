extends CenterContainer
const ChoiceStrip = preload("res://scripts/ui/choice_strip.gd")

signal finished
signal presentation_changed

const Heroes = preload("res://scripts/core/heroes.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")

var state
var tile: Vector2i
var option: ChoiceStrip
var heading: Label
var summary: Label
var box: VBoxContainer
var recruit_button: Button
var done: Button
var hire_notice := ""
var notice_key: Array = []
var shown_tile := Vector2i(-1, -1)

func _ready() -> void:
    box = VBoxContainer.new()
    box.custom_minimum_size.x = 330
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    heading = Label.new()
    heading.name = "TavernHeading"
    heading.text = tr("Tavern · Hire a hero")
    heading.add_theme_font_override("font", RavenTheme.body_font(true))
    box.add_child(heading)
    option = ChoiceStrip.new()
    option.custom_minimum_size.y = 76
    option.item_selected.connect(func(_index: int) -> void:
        hire_notice = ""
        _describe())
    box.add_child(option)
    summary = Label.new()
    box.add_child(summary)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    recruit_button = _button(actions, "Hire Hero", _hire)
    done = _button(actions, "Done", func() -> void: finished.emit())

## The city screen gives the page its full width, so the facts read in one line each.
func fit_width(width: float) -> void:
    box.custom_minimum_size.x = maxf(330.0, width)

func open(game_state, capital_tile: Vector2i) -> void:
    state = game_state
    tile = capital_tile
    # A settlement refresh re-opens the panel after a hire; keep that day's notice for the same tile.
    if notice_key != [capital_tile, state.day, state.player]:
        hire_notice = ""
    _refresh_candidates()
    show()

func _button(parent: Container, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 76
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func selected_candidate_id(at_tile: Vector2i) -> int:
    return option.get_selected_id() if option.selected >= 0 and shown_tile == at_tile else -1

func _refresh_candidates() -> void:
    # A refresh (a resize, a purchase) keeps the hero the player chose, so Hire never changes hands under the finger.
    var chosen := selected_candidate_id(tile)
    shown_tile = tile
    option.clear()
    var status: Dictionary = state.tavern_status(state.player, tile)
    for candidate: Dictionary in status.get("candidates", []):
        option.add_icon_item(ArtAssets.hero_portrait(candidate, state.factions[state.player].civilization), "%s · %s" % [candidate.name, candidate.class], candidate.id)
        option.set_item_metadata(option.item_count - 1, candidate.class)
        if candidate.id == chosen:
            option.select(option.item_count - 1)
    _describe()

func _describe() -> void:
    var status: Dictionary = state.tavern_status(state.player, tile)
    var restriction: String = state.hero_recruitment_restriction(state.player, tile)
    recruit_button.text = tr("Hire Hero")
    recruit_button.disabled = option.item_count == 0 or not restriction.is_empty()
    if status.is_empty():
        summary.text = restriction
        presentation_changed.emit()
        return
    var lines := PackedStringArray(["%d gold to hire" % status.price, "Candidates refresh on Day %d" % status.refresh_day])
    if not hire_notice.is_empty():
        lines.append(hire_notice)
    if option.selected >= 0:
        recruit_button.text = tr("Hire %s · %d gold") % [option.get_item_text(option.selected).get_slice(" · ", 0), status.price]
        var attributes: Dictionary = Heroes.CLASSES[option.get_selected_metadata()]
        lines.append("%d leadership · %d movement without troops · %d scouting" % [
            attributes.leadership, 12 + attributes.movement_bonus, attributes.scouting,
        ])
    if not status.pending.is_empty():
        var job: Dictionary = status.pending.front()
        lines.append("%s arrives on Day %d." % [job.hero.name, job.completes_day])
    elif not restriction.is_empty():
        lines.append(restriction)
    summary.text = "\n".join(lines)
    presentation_changed.emit()

func _hire() -> void:
    if option.selected >= 0:
        var candidate := option.get_item_text(option.selected)
        if state.recruit_hero(state.player, tile, option.get_selected_id()):
            hire_notice = tr("%s joined the visiting army and is available immediately.") % candidate
            notice_key = [tile, state.day, state.player]
        else:
            hire_notice = state.hero_recruitment_restriction(state.player, tile)
    _refresh_candidates()
