extends MarginContainer

# Presentation receives only the engine's already-scouted prediction. It never
# reads defender state, so a low-knowledge preview cannot disclose hidden data.
signal confirmed
signal canceled

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const RosterNames = preload("res://scripts/ui/settlement_summary.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const BattleForecast = preload("res://scripts/ui/battle_forecast.gd")
const CROSSED_SWORDS = preload("res://assets/map-markers/crossed-swords.png")
const TIER_NAMES := ["Poor", "Basic", "Good", "Excellent"]
const PICTURE := 64.0

var title_label: Label
var details: Label
var scroll: ScrollContainer
var confirm_button: Button
var cancel_button: Button
var verdict: PanelContainer
var verdict_label: Label
## The two sides next to each other: the attacker on the left, the scouted defender on the right.
var army_cards: VBoxContainer
var enemy_cards: VBoxContainer
## The color name of the defenders' kingdom as far as the player can see it, for the troops' cloth. Set before open().
var enemy_kingdom := ""
## Both powers as the engine gives them: the own army's total, and what scouting discloses about the defender (#651).
var _own_power := {}
var _enemy_power := {}
var _walled := false

func _ready() -> void:
    var shell := ResponsiveShell.new()
    add_child(shell)
    title_label = shell.heading
    title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title_label.text = tr("Confirm attack")
    shell.use_realm_style()
    scroll = shell.content
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 12)
    scroll.add_child(content)
    content.add_child(_build_verdict())
    var sides := HBoxContainer.new()
    sides.add_theme_constant_override("separation", 10)
    content.add_child(sides)
    army_cards = _side_panel(sides, "ArmyCards")
    enemy_cards = _side_panel(sides, "EnemyCards")
    var notes := PanelContainer.new()
    notes.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 12.0))
    notes.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger drag on a page scrolls the screen
    content.add_child(notes)
    details = _words("", 20)
    notes.add_child(details)
    cancel_button = Button.new()
    cancel_button.text = tr("Cancel")
    RealmUi.style_button(cancel_button, false, 24)
    cancel_button.pressed.connect(func() -> void: hide(); canceled.emit())
    shell.add_action(cancel_button)
    confirm_button = Button.new()
    confirm_button.text = tr("Attack")
    RealmUi.style_button(confirm_button, true, 24)
    confirm_button.pressed.connect(func() -> void: hide(); confirmed.emit())
    shell.add_action(confirm_button)
    hide()

func _build_verdict() -> PanelContainer:
    verdict = PanelContainer.new()
    verdict.name = "Verdict"
    verdict.mouse_filter = Control.MOUSE_FILTER_PASS
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 12)
    verdict.add_child(row)
    var swords := TextureRect.new()
    swords.texture = CROSSED_SWORDS
    swords.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    swords.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    swords.custom_minimum_size = Vector2(52, 52)
    row.add_child(swords)
    verdict_label = Label.new()
    verdict_label.add_theme_font_override("font", RavenTheme.body_font(true))
    verdict_label.add_theme_font_size_override("font_size", 30)
    row.add_child(verdict_label)
    return verdict

func _side_panel(parent: Control, panel_name: String) -> VBoxContainer:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.size_flags_stretch_ratio = 1.0
    panel.mouse_filter = Control.MOUSE_FILTER_PASS
    panel.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 12.0))
    parent.add_child(panel)
    var column := VBoxContainer.new()
    column.name = panel_name
    column.add_theme_constant_override("separation", 6)
    panel.add_child(column)
    return column

func _words(text: String, font_size: int, bold := false) -> Label:
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.add_theme_font_override("font", RavenTheme.body_font(bold))
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", RealmUi.TEXT)
    return label

## Call before open().
func show_power(own: Dictionary, enemy: Dictionary, walled := false) -> void:
    _walled = walled
    _own_power = own
    _enemy_power = enemy

func _add_power(column: VBoxContainer, text: String) -> void:
    if not text.is_empty():
        column.add_child(_words(tr("Power %s") % text, 21, true))

func open(attacker: Dictionary, target_name: String, prediction: Dictionary, known_rewards: Array = [],
        order_note := "", can_confirm := true, approaches := false, civilization := "Human") -> void:
    title_label.text = tr("Attack %s?") % target_name
    var category := BattleForecast.category(prediction)
    _show_verdict(category)
    _build_army_cards(attacker, civilization)
    _build_enemy_cards(prediction)
    var lines := PackedStringArray()
    if not order_note.is_empty():
        lines.append(order_note)
    if prediction.has("losses"):
        lines.append(tr("Expected troop losses: %s") % _range_text(prediction.losses))
    elif prediction.has("loss_risk"):
        lines.append(tr("Troop loss risk: %s") % str(prediction.loss_risk).capitalize())
    if not known_rewards.is_empty():
        lines.append(tr("Known protected rewards: %s") % ", ".join(PackedStringArray(known_rewards)))
    if category == BattleForecast.UNKNOWN:
        lines.append(tr("Your scouts know too little to say who will win."))
    else:
        lines.append(tr("An estimate. The battle can still turn out differently."))
    if _walled and not _enemy_power.is_empty():
        lines.append(tr("The defenders' power does not include any walls."))
    details.text = "\n".join(lines)
    scroll.scroll_vertical = 0
    confirm_button.disabled = not can_confirm
    confirm_button.show()
    cancel_button.text = tr("Cancel")
    if BattleForecast.is_defeat(category):
        confirm_button.text = tr("Attack Anyway")
    else:
        confirm_button.text = tr("Approach and attack") if approaches else tr("Attack")
    show()
    cancel_button.grab_focus()

## The same comparison with nothing to order: a hold on an enemy hero (#969).
func open_estimate(attacker: Dictionary, target_name: String, prediction: Dictionary, note: String, civilization: String) -> void:
    open(attacker, target_name, prediction, [], note, false, false, civilization)
    title_label.text = tr("Battle estimate: %s") % target_name
    confirm_button.hide()
    cancel_button.text = tr("Close")

func _show_verdict(category: String) -> void:
    var box := StyleBoxFlat.new()
    box.bg_color = BattleForecast.color(category)
    box.border_color = RealmUi.EDGE
    box.set_border_width_all(3)
    box.set_corner_radius_all(10)
    box.set_content_margin_all(8)
    verdict.add_theme_stylebox_override("panel", box)
    verdict_label.text = BattleForecast.label(category)
    verdict_label.add_theme_color_override("font_color", BattleForecast.text_color(category))

func _clear(column: VBoxContainer) -> void:
    for child in column.get_children():
        column.remove_child(child)
        child.queue_free()

func _add_row(column: VBoxContainer, picture: Texture2D, title: String, amount: String) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    if picture != null:
        var art := TextureRect.new()
        art.custom_minimum_size = Vector2(PICTURE, PICTURE)
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        art.texture = picture
        row.add_child(art)
    var words := VBoxContainer.new()
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    words.add_theme_constant_override("separation", 0)
    if not amount.is_empty():
        words.add_child(_words(amount, 24, true))
    words.add_child(_words(title, 19))
    row.add_child(words)
    column.add_child(row)

func _build_army_cards(attacker: Dictionary, civilization: String) -> void:
    _clear(army_cards)
    army_cards.add_child(_words(tr("Your army"), 23, true))
    _add_power(army_cards, str(_own_power.total) if not _own_power.is_empty() else "")
    for hero: Dictionary in attacker.get("heroes", []):
        var picture: Texture2D = HeroPresentation.portrait(hero, civilization) if hero.has("class") else null
        _add_row(army_cards, picture, str(hero.get("name", hero.get("class", tr("Hero")))), "")
    for troop: String in attacker.get("troops", {}):
        if int(attacker.troops[troop]) > 0:
            _add_row(army_cards, SettlementTroopSlots.portrait_for(troop, ""), RosterNames.troop_name(troop, ""),
                str(attacker.troops[troop]))

## Only what the engine disclosed for this scouting tier: a range per troop type and the number of heroes.
func _build_enemy_cards(prediction: Dictionary) -> void:
    _clear(enemy_cards)
    var known: Dictionary = prediction.get("enemy", {})
    enemy_cards.add_child(_words(tr("Defenders"), 23, true))
    _add_power(enemy_cards, ArmyPowerSheet.known_text(_enemy_power))
    for hero: Dictionary in known.get("heroes", []):
        # Scouting reveals class at most, never a personal identity.
        _add_row(enemy_cards, null, str(hero.get("class", tr("Enemy hero"))), "")
    for troop: String in known.get("troops", {}):
        _add_row(enemy_cards, SettlementTroopSlots.portrait_for(troop, "", enemy_kingdom),
            RosterNames.troop_name(troop, "") if troop != "unknown" else tr("Unknown troops"), _range_text(known.troops[troop]))
    if known.is_empty():
        enemy_cards.add_child(_words(tr("Unknown"), 20))
    else:
        var tier := clampi(int(prediction.get("tier", 0)), 0, TIER_NAMES.size() - 1)
        enemy_cards.add_child(_words(tr("Scouting: %s") % tr(TIER_NAMES[tier]), 17))

## Everything on screen in reading order, for assistive technology and tests.
func visible_text() -> String:
    var parts := PackedStringArray([title_label.text, verdict_label.text])
    for column: VBoxContainer in [enemy_cards, army_cards]:
        for label: Label in column.find_children("*", "Label", true, false):
            parts.append(label.text)
    parts.append(details.text)
    return "\n".join(parts)

func _range_text(values: Array) -> String:
    if values.size() < 2:
        return tr("Unknown")
    return str(values[0]) if values[0] == values[1] else "%s–%s" % [values[0], values[1]]
