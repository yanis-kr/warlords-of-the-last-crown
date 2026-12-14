extends VBoxContainer

## Presents the existing settlement transfer command as a source and destination.
signal transfer_requested(troop: String, to_army: bool)

const PORTRAITS = preload("res://assets/troops/troop-portraits.png")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const CELLS := {
    "spearmen": [0, 5], "archers": [1, 6], "cavalry": [2, 7],
    "giant_eagles": [3, 8], "heavy_shooters": [4, 9], "dragons": [10, 10],
}

var selected_troop := ""
var selected_from_army := false
var hint: Label
var army_slots: HFlowContainer
var garrison_slots: HFlowContainer
var army_destination: Button
var garrison_destination: Button

func _ready() -> void:
    hint = Label.new()
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(hint)
    army_destination = _destination("Visiting army", true)
    army_slots = HFlowContainer.new()
    add_child(army_slots)
    garrison_destination = _destination("Garrison", false)
    garrison_slots = HFlowContainer.new()
    add_child(garrison_slots)
    get_window().size_changed.connect(_resize_targets)
    _resize_targets()
    _update_hint()

func _destination(label: String, to_army: bool) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 44
    button.pressed.connect(_choose_destination.bind(to_army))
    add_child(button)
    return button

func show_rosters(army: Dictionary, garrison: Dictionary, army_origins: Dictionary, garrison_origins: Dictionary) -> void:
    _show_slots(army_slots, army, army_origins, true)
    _show_slots(garrison_slots, garrison, garrison_origins, false)
    _update_hint()

func _show_slots(container: HFlowContainer, troops: Dictionary, origins: Dictionary, from_army: bool) -> void:
    for child: Node in container.get_children():
        container.remove_child(child)
        child.queue_free()
    var keys := troops.keys()
    keys.sort()
    for troop: String in keys:
        var button := Button.new()
        var cohort: Dictionary = origins.get(troop, {})
        var description := PackedStringArray()
        for origin: String in TroopRoster.ORIGINS:
            if cohort.get(origin, 0) > 0:
                description.append("%s %d" % [origin, cohort[origin]])
        var single_origin: String = cohort.keys().front() if cohort.size() == 1 else ""
        var display_name := SettlementSummary.cohort_name(troop, single_origin) if not single_origin.is_empty() else troop.capitalize()
        button.text = "%s · %d (%s)" % [display_name, troops[troop], ", ".join(description)]
        button.custom_minimum_size = Vector2(135, 56)
        button.expand_icon = true
        button.icon = _portrait(troop, single_origin)
        button.set_meta("troop", troop)
        button.pressed.connect(_choose_source.bind(troop, from_army))
        container.add_child(button)
    _resize_targets()

func _resize_targets() -> void:
    if army_destination == null or garrison_destination == null:
        return
    var height := float(get_window().size.y)
    if OS.has_feature("web"):
        height = float(JavaScriptBridge.eval("window.innerHeight"))
    var target := maxf(44.0, ceilf(44.0 * get_viewport_rect().size.y / maxf(height, 1.0)))
    army_destination.custom_minimum_size.y = target
    garrison_destination.custom_minimum_size.y = target
    for row: HFlowContainer in [army_slots, garrison_slots]:
        if row == null:
            continue
        for button: Button in row.get_children():
            button.custom_minimum_size.y = maxf(56.0, target)

func _portrait(troop: String, origin: String) -> Texture2D:
    if not CELLS.has(troop) or origin not in ["Human", "Orc"]:
        return null
    var index: int = CELLS[troop][1 if origin == "Orc" else 0]
    var cell := PORTRAITS.get_size() / Vector2(4, 3)
    @warning_ignore("integer_division")
    var position := Vector2(index % 4, index / 4)
    var portrait := AtlasTexture.new()
    portrait.atlas = PORTRAITS
    portrait.region = Rect2(position * cell, cell)
    portrait.filter_clip = true
    return portrait

func _choose_source(troop: String, from_army: bool) -> void:
    selected_troop = troop
    selected_from_army = from_army
    _update_hint()

func _choose_destination(to_army: bool) -> void:
    if selected_troop.is_empty() or to_army == selected_from_army:
        return
    transfer_requested.emit(selected_troop, to_army)

func clear_selection() -> void:
    selected_troop = ""
    _update_hint()

func _update_hint() -> void:
    if hint == null:
        return
    hint.text = tr("Select a troop, choose a quantity above, then tap the other destination.") if selected_troop.is_empty() else \
        tr("Selected %s from %s. Tap the other destination.") % [selected_troop.capitalize(), tr("army") if selected_from_army else tr("garrison")]
    army_destination.disabled = selected_troop.is_empty() or selected_from_army
    garrison_destination.disabled = selected_troop.is_empty() or not selected_from_army
