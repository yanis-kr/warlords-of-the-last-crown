extends ConfirmationDialog

const Picker = preload("res://scripts/ui/quantity_picker.gd")
const RavenDialog = preload("res://scripts/ui/raven_dialog.gd")
const Summary = preload("res://scripts/ui/settlement_summary.gd")
const Movement = preload("res://scripts/core/movement.gd")

var panel
var ids: Array
var before: Array
var after: Array
var removed := {}
var types: Array
var index := 0
var syncing := false
var heading := RealmUi.label("", 22)
var recipient: Label
var status := RealmUi.label("", 20)
var split := Picker.new()
var dismiss := Picker.new()
var previous := Button.new()
var next := Button.new()
var warning := ConfirmationDialog.new()

func _ready() -> void:
    title = tr("Regroup")
    ok_button_text = tr("Apply")
    exclusive = true
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 450
    add_child(box)
    var row := HBoxContainer.new()
    box.add_child(row)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    previous.text = "Prev"
    next.text = "Next"
    previous.accessibility_name = tr("Previous troop")
    next.accessibility_name = tr("Next troop")
    row.add_child(previous)
    row.add_child(heading)
    row.add_child(next)
    previous.pressed.connect(func(): select_type(index - 1))
    next.pressed.connect(func(): select_type(index + 1))
    box.add_child(status)
    for picker: Picker in [split, dismiss]:
        var line := HBoxContainer.new()
        box.add_child(line)
        var caption := RealmUi.label(tr("Keep") if picker == split else tr("Disband"), 19)
        caption.custom_minimum_size.x = 100
        if picker == split:
            recipient = caption
        line.add_child(caption)
        picker.compact = true
        picker.min_value = 0
        picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        line.add_child(picker)
        picker.slider.accessibility_name = caption.text
        picker.value_changed.connect(_edit)
    dismiss.minus.accessibility_name = tr("Disband one fewer")
    dismiss.plus.accessibility_name = tr("Disband one more")
    for button: Button in [previous, next, split.minus, split.plus, dismiss.minus, dismiss.plus]:
        RealmUi.style_button(button, false, 23)
        button.custom_minimum_size = Vector2(56, 48)
    warning.title = tr("Disband troops?")
    warning.ok_button_text = tr("Disband")
    warning.exclusive = true
    confirmed.connect(_apply)
    warning.confirmed.connect(_commit)

func begin(owner_panel) -> void:
    panel = owner_panel
    ids = [panel.halves[0].side, panel.halves[1].side]
    var armies: Dictionary = panel.state.factions[panel.state.player].armies
    before = [armies[ids[0]], armies[ids[1]]].duplicate(true)
    after = [before[0].troops.duplicate(), before[1].troops.duplicate()]
    removed.clear()
    var all: Dictionary = after[0].duplicate()
    all.merge(after[1])
    types = all.keys()
    if types.is_empty():
        panel._say(tr("Neither army has troops."))
        return
    recipient.text = tr("To %s") % panel._owner(panel.halves[0])
    split.slider.accessibility_name = recipient.text
    select_type(0)
    RavenDialog.ask(self, panel, get_ok_button())

func select_type(at: int) -> void:
    index = wrapi(at, 0, types.size())
    var key: String = types[index]
    heading.text = "%s  %d/%d" % [Summary.troop_name(key, ""), index + 1, types.size()]
    previous.disabled = types.size() == 1
    next.disabled = previous.disabled
    # Shrinking a slider emits a change before the new stack has loaded.
    syncing = true
    dismiss.max_value = before[0].troops.get(key, 0) + before[1].troops.get(key, 0)
    dismiss.set_value_no_signal(removed.get(key, 0))
    split.max_value = dismiss.max_value - dismiss.value
    split.set_value_no_signal(after[0].get(key, 0))
    syncing = false
    _edit(0)

func _put(counts: Dictionary, key: String, n: int) -> void:
    if n == 0:
        counts.erase(key)
    else:
        counts[key] = n

func _edit(_value: float) -> void:
    if syncing:
        return
    syncing = true
    var key: String = types[index]
    split.max_value = dismiss.max_value - dismiss.value
    split.set_value_no_signal(minf(split.value, split.max_value))
    syncing = false
    _put(removed, key, int(dismiss.value))
    _put(after[0], key, int(split.value))
    _put(after[1], key, int(split.max_value - split.value))
    var lines := PackedStringArray()
    var valid := true
    for i in 2:
        var used := Movement.leadership_used(after[i])
        var capacity: int = panel.state.leadership(before[i])
        var name_of: String = panel._owner(panel.halves[i])
        lines.append(tr("%s: %d   ·   Leadership %d/%d") % [name_of, after[i].get(key, 0), used, capacity])
        if used > panel.state.exchange_capacity(before[i]):
            valid = false
    status.text = "\n".join(lines)
    status.modulate = Color.WHITE if valid else RealmUi.WARN
    get_ok_button().disabled = not valid or after == [before[0].troops, before[1].troops]
    ok_button_text = tr("Review") if not removed.is_empty() else tr("Apply")
    panel.presentation_changed.emit()

func _apply() -> void:
    if removed.is_empty():
        _commit()
        return
    var losses := PackedStringArray()
    for key: String in removed:
        losses.append("%d %s" % [removed[key], Summary.troop_name(key, "")])
    warning.dialog_text = tr("Permanently disband these troops?") + "\n" + "\n".join(losses)
    RavenDialog.ask(warning, panel)

func _commit() -> void:
    var reason: String = panel.state.regroup(panel.state.player, ids[0], ids[1], before, after, removed)
    panel.refresh()
    if reason == "terrain":
        panel._say(tr("Keep flying troops where a hero cannot stand on foot."))
    else:
        panel._say(tr("Troops regrouped.") if reason.is_empty() else tr("Armies changed. No troops moved."))
