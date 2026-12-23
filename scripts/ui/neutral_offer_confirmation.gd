extends MarginContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

signal confirmed
signal canceled
signal attack_requested

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const PICTURE := 96.0

var heading: Label
var details: Label
## A picture of every troop type the offer names, above its text.
var pictures: HFlowContainer
var confirm_button: Button
var attack_button: Button
var cancel_button: Button
var scroll: ScrollContainer
## What scouting discloses about the group's power (#651); set before opening.
var known_power := {}

func _ready() -> void:
    var shell := ResponsiveShell.new()
    add_child(shell)
    heading = shell.heading
    RavenTheme.title_label(heading, 40)
    scroll = shell.content
    var page := PanelContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger drag on the page scrolls it
    page.add_theme_stylebox_override("panel", RavenTheme.page_style())
    scroll.add_child(page)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 14)
    page.add_child(column)
    pictures = HFlowContainer.new()
    pictures.alignment = FlowContainer.ALIGNMENT_CENTER
    pictures.add_theme_constant_override("h_separation", 10)
    pictures.add_theme_constant_override("v_separation", 10)
    column.add_child(pictures)
    details = Label.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.add_theme_font_size_override("font_size", 24)
    details.add_theme_color_override("font_color", RavenTheme.INK)
    column.add_child(details)
    cancel_button = Button.new()
    cancel_button.text = tr("Cancel")
    RavenTheme.apply_wood_button(cancel_button, 24)
    cancel_button.pressed.connect(func() -> void: hide(); canceled.emit())
    shell.add_action(cancel_button)
    attack_button = Button.new()
    attack_button.text = tr("Attack")
    RavenTheme.apply_wood_button(attack_button, 24)
    attack_button.pressed.connect(func() -> void: hide(); attack_requested.emit())
    shell.add_action(attack_button)
    confirm_button = Button.new()
    RavenTheme.apply_brass_button(confirm_button, 24)
    confirm_button.pressed.connect(func() -> void: hide(); confirmed.emit())
    shell.add_action(confirm_button)
    hide()

func open_preview(order: Dictionary, can_attack: bool) -> void:
    var disclosure: Dictionary = order.disclosure
    heading.text = tr("Neutral offer")
    _show_pictures(disclosure.troops.keys())
    var lines := PackedStringArray()
    lines.append(tr("Offer: free") if disclosure.intention == "free" else tr("Offer: paid"))
    for troop: String in disclosure.troops:
        lines.append("%s · %s" % [RosterNames.troop_name(troop, ""), _range(disclosure.troops[troop])])
    lines.append(tr("Price: %s gold") % _range(disclosure.price) if disclosure.price is Array else tr("Price: unknown"))
    if not known_power.is_empty():
        lines.append(tr("Army Power %s") % ArmyPowerSheet.known_text(known_power))
    if not disclosure.known_guardians.is_empty() or not order.risks.is_empty():
        lines.append(tr("A known guardian blocks this approach and needs separate confirmation."))
    match order.status:
        "contact":
            lines.append(tr("At contact. Review the exact offer before joining."))
        "approach":
            lines.append(tr("Expected contact: Day %d. Travel may stop if a danger appears.") % order.contact_day)
        "pending":
            lines.append(tr("Resolve the pending %s decision first.") % order.reason)
        "insufficient":
            lines.append(tr("Not enough movement to begin the approach this turn."))
        _:
            lines.append(tr("No legal approach is currently available."))
    details.text = "\n".join(lines)
    confirm_button.text = tr("Review offer") if order.status == "contact" else tr("Approach")
    confirm_button.disabled = order.status not in ["contact", "approach"]
    attack_button.visible = can_attack
    scroll.scroll_vertical = 0
    show()

func open_quote(quote: Dictionary, can_attack: bool, changed := false) -> void:
    heading.text = tr("Confirm recruitment")
    _show_pictures(quote.joining.keys())
    var lines := PackedStringArray([tr("Troops joining your army")])
    if changed:
        lines.insert(0, tr("The offer or your army changed. Review the updated quote."))
    for troop: String in quote.joining:
        lines.append("%s · %d" % [RosterNames.troop_name(troop, ""), quote.joining[troop]])
    lines.append(tr("Price: %d gold") % quote.price)
    if not known_power.is_empty():
        lines.append(tr("Army Power %s") % ArmyPowerSheet.known_text(known_power))
    if not quote.restriction.is_empty():
        lines.append(str(quote.restriction))
    lines.append(tr("The offer and your army will be checked again before joining."))
    details.text = "\n".join(lines)
    confirm_button.text = tr("Join")
    confirm_button.disabled = not quote.restriction.is_empty()
    attack_button.visible = can_attack
    scroll.scroll_vertical = 0
    show()

## Only troop types the engine disclosed; a far group names none, so it has no picture.
func _show_pictures(troops: Array) -> void:
    for child in pictures.get_children():
        pictures.remove_child(child)
        child.queue_free()
    for troop: String in troops:
        if not ArtAssets.has_troop_portrait(troop):
            continue
        var picture := TextureRect.new()
        picture.texture = ArtAssets.troop_portrait(troop, "Human")
        picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        picture.custom_minimum_size = Vector2.ONE * PICTURE
        pictures.add_child(picture)
    pictures.visible = pictures.get_child_count() > 0

func _range(value: Array) -> String:
    if value.size() < 2:
        return tr("Unknown")
    return str(value[0]) if value[0] == value[1] else "%s–%s" % [value[0], value[1]]
