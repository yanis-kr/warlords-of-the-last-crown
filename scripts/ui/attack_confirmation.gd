extends MarginContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

# Presentation receives only the engine's already-scouted prediction. It never
# reads defender state, so a low-knowledge preview cannot disclose hidden data.
signal confirmed
signal canceled

var title_label: Label
var details: Label
var scroll: ScrollContainer
var confirm_button: Button
var cancel_button: Button
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const TIER_NAMES := ["Poor", "Basic", "Good", "Excellent"]
var enemy_cards: VBoxContainer

func _ready() -> void:
    var shell := ResponsiveShell.new()
    add_child(shell)
    title_label = shell.heading
    title_label.text = tr("Confirm attack")
    scroll = shell.content
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 8)
    scroll.add_child(content)
    enemy_cards = VBoxContainer.new()
    enemy_cards.name = "EnemyCards"
    enemy_cards.add_theme_constant_override("separation", 4)
    content.add_child(enemy_cards)
    details = Label.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(details)
    cancel_button = Button.new()
    cancel_button.text = tr("Cancel")
    cancel_button.pressed.connect(func() -> void: hide(); canceled.emit())
    shell.add_action(cancel_button)
    confirm_button = Button.new()
    confirm_button.text = tr("Attack")
    confirm_button.pressed.connect(func() -> void: hide(); confirmed.emit())
    shell.add_action(confirm_button)
    hide()

func open(attacker: Dictionary, target_name: String, prediction: Dictionary, known_rewards: Array = [],
        order_note := "", can_confirm := true, approaches := false) -> void:
    title_label.text = tr("Attack %s?") % target_name
    var lines := PackedStringArray()
    if not prediction.is_empty():
        var summary := tr("Estimated victory: %s · Difficulty: %s") % [
            _estimate_text(prediction.get("victory")), str(prediction.get("difficulty", tr("Unknown"))).capitalize()]
        if prediction.has("losses"):
            summary += " · " + tr("Estimated troop losses (all outcomes): %s") % _range_text(prediction.losses)
        elif prediction.has("loss_risk"):
            summary += " · " + tr("Troop loss risk: %s") % str(prediction.loss_risk).capitalize()
        for hero_id in prediction.get("hero_survival", {}):
            var hero_name := tr("Hero")
            for hero: Dictionary in attacker.get("heroes", []):
                if hero.get("id") == hero_id:
                    hero_name = str(hero.get("name", hero_name))
                    break
            summary += " · " + tr("%s survival: %s") % [hero_name, _estimate_text(prediction.hero_survival[hero_id])]
        lines.append(summary)
    if not order_note.is_empty():
        lines.append(order_note)
    if not lines.is_empty():
        lines.append("")
    lines.append(tr("Enemy information"))
    var known: Dictionary = prediction.get("enemy", {})
    for troop: String in known.get("troops", {}):
        var count: Array = known.troops[troop]
        lines.append("• %s: %s" % [RosterNames.troop_name(troop, ""), _range_text(count)])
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
        lines.append("• %d %s" % [attacker.troops[troop], RosterNames.troop_name(troop, "")])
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
                lines.append("• %s: %s" % [RosterNames.troop_name(troop, ""), _range_text(prediction.losses_by_type[troop])])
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
    _build_enemy_cards(prediction)
    scroll.scroll_vertical = 0
    confirm_button.disabled = not can_confirm
    confirm_button.text = tr("Approach and attack") if approaches else tr("Attack")
    show()
    cancel_button.grab_focus()

## Scouted enemy as troop cards (#532). Only what the engine already disclosed for this scouting tier is drawn:
## a range per troop type and a confidence name; nothing is read from the defender.
func _build_enemy_cards(prediction: Dictionary) -> void:
    for child in enemy_cards.get_children():
        enemy_cards.remove_child(child)
        child.queue_free()
    var known: Dictionary = prediction.get("enemy", {})
    if known.get("troops", {}).is_empty():
        return
    var tier := int(prediction.get("tier", 0))
    var heading := Label.new()
    heading.text = tr("Scouted forces · confidence %s") % TIER_NAMES[clampi(tier, 0, TIER_NAMES.size() - 1)]
    heading.add_theme_font_size_override("font_size", 14)
    heading.add_theme_color_override("font_color", Color("e9c46a"))
    enemy_cards.add_child(heading)
    for troop: String in known.troops:
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        var art := TextureRect.new()
        art.custom_minimum_size = Vector2(44, 44)
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        art.texture = SettlementTroopSlots.portrait_for(troop, "")
        row.add_child(art)
        var label := Label.new()
        label.text = "%s  %s" % [RosterNames.troop_name(troop, ""), _range_text(known.troops[troop])]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(label)
        enemy_cards.add_child(row)

func _range_text(values: Array) -> String:
    if values.size() < 2:
        return tr("Unknown")
    return str(values[0]) if values[0] == values[1] else "%s–%s" % [values[0], values[1]]

func _estimate_text(value: Variant) -> String:
    if value is Array:
        return _range_text(value) + "%"
    return str(value).capitalize() if value != null else tr("Unknown")
