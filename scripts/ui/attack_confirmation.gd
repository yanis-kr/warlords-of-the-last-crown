extends CenterContainer

# Presentation receives only the engine's already-scouted prediction. It never
# reads defender state, so a low-knowledge preview cannot disclose hidden data.
signal confirmed
signal canceled

var title_label: Label
var details: Label
var scroll: ScrollContainer
var confirm_button: Button
var cancel_button: Button

func _ready() -> void:
    var panel := PanelContainer.new()
    panel.custom_minimum_size.x = 400
    add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    title_label = Label.new()
    title_label.text = tr("Confirm attack")
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(title_label)
    scroll = ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(390, 175)
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    details = Label.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    scroll.add_child(details)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    cancel_button = Button.new()
    cancel_button.text = tr("Cancel")
    cancel_button.custom_minimum_size.y = 56
    cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cancel_button.pressed.connect(func() -> void: hide(); canceled.emit())
    actions.add_child(cancel_button)
    confirm_button = Button.new()
    confirm_button.text = tr("Attack")
    confirm_button.custom_minimum_size.y = 56
    confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    confirm_button.pressed.connect(func() -> void: hide(); confirmed.emit())
    actions.add_child(confirm_button)
    get_window().size_changed.connect(_resize_touch_targets)
    _resize_touch_targets()
    hide()

func _resize_touch_targets() -> void:
    var window_height := float(get_window().size.y)
    var logical_height := get_viewport_rect().size.y
    var height := maxf(44.0, ceilf(44.0 * logical_height / maxf(window_height, 1.0)))
    cancel_button.custom_minimum_size.y = height
    confirm_button.custom_minimum_size.y = height

func open(attacker: Dictionary, target_name: String, prediction: Dictionary, known_rewards: Array = [],
        order_note := "", can_confirm := true, approaches := false) -> void:
    title_label.text = tr("Attack %s?") % target_name
    var lines := PackedStringArray()
    if not prediction.is_empty():
        lines.append(tr("Estimated victory: %s · Difficulty: %s") % [
            _estimate_text(prediction.get("victory")), str(prediction.get("difficulty", tr("Unknown"))).capitalize()])
    if not order_note.is_empty():
        lines.append(order_note)
    if not lines.is_empty():
        lines.append("")
    lines.append(tr("Enemy information"))
    var known: Dictionary = prediction.get("enemy", {})
    for troop: String in known.get("troops", {}):
        var count: Array = known.troops[troop]
        lines.append("• %s: %s" % [troop.replace("_", " ").capitalize(), _range_text(count)])
    var enemy_heroes: Array = known.get("heroes", [])
    if not enemy_heroes.is_empty():
        lines.append(tr("Enemy heroes: %d") % enemy_heroes.size())
        for hero: Dictionary in enemy_heroes:
            if hero.has("class"):
                lines.append("• " + str(hero["class"]))
    if known.is_empty():
        lines.append(tr("Unknown"))
    if not known_rewards.is_empty():
        lines.append(tr("Known protected rewards: %s") % ", ".join(PackedStringArray(known_rewards)))
    lines.append("")
    lines.append(tr("Your army"))
    for hero: Dictionary in attacker.get("heroes", []):
        lines.append("• " + str(hero.get("name", hero.get("class", tr("Hero")))))
    for troop: String in attacker.get("troops", {}):
        lines.append("• %d %s" % [attacker.troops[troop], troop.replace("_", " ").capitalize()])
    lines.append("")
    lines.append(tr("Estimates — combat results can vary"))
    if prediction.is_empty():
        lines.append(tr("Insufficient information for an estimate."))
    else:
        lines.append(tr("Difficulty: %s") % str(prediction.get("difficulty", tr("Unknown"))).capitalize())
        for outcome: String in ["victory", "defeat", "mutual"]:
            var labels := {"victory": tr("Victory"), "defeat": tr("Defeat"), "mutual": tr("Mutual defeat")}
            lines.append("%s: %s" % [labels[outcome], _estimate_text(prediction.get(outcome))])
        if prediction.has("losses"):
            lines.append(tr("Expected troop losses (all outcomes): %s") % _range_text(prediction.losses))
            for troop: String in prediction.get("losses_by_type", {}):
                lines.append("• %s: %s" % [troop.replace("_", " ").capitalize(), _range_text(prediction.losses_by_type[troop])])
        elif prediction.has("loss_risk"):
            lines.append(tr("Troop loss risk: %s") % str(prediction.loss_risk).capitalize())
        for hero_id in prediction.get("hero_survival", {}):
            var hero_name := tr("Hero")
            for hero: Dictionary in attacker.get("heroes", []):
                if hero.get("id") == hero_id:
                    hero_name = str(hero.get("name", hero_name))
                    break
            lines.append(tr("%s survival estimate: %s") % [hero_name, _estimate_text(prediction.hero_survival[hero_id])])
    details.text = "\n".join(lines)
    scroll.scroll_vertical = 0
    confirm_button.disabled = not can_confirm
    confirm_button.text = tr("Approach and attack") if approaches else tr("Attack")
    show()
    cancel_button.grab_focus()

func _range_text(values: Array) -> String:
    if values.size() < 2:
        return tr("Unknown")
    return str(values[0]) if values[0] == values[1] else "%s–%s" % [values[0], values[1]]

func _estimate_text(value: Variant) -> String:
    if value is Array:
        return _range_text(value) + "%"
    return str(value).capitalize() if value != null else tr("Unknown")
