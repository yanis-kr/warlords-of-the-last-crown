extends MarginContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

signal confirmed
signal canceled
signal attack_requested

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")

var heading: Label
var details: Label
var confirm_button: Button
var attack_button: Button
var cancel_button: Button
var scroll: ScrollContainer

func _ready() -> void:
    var shell := ResponsiveShell.new()
    add_child(shell)
    heading = shell.heading
    scroll = shell.content
    details = Label.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    scroll.add_child(details)
    cancel_button = Button.new()
    cancel_button.text = tr("Cancel")
    cancel_button.pressed.connect(func() -> void: hide(); canceled.emit())
    shell.add_action(cancel_button)
    attack_button = Button.new()
    attack_button.text = tr("Attack")
    attack_button.pressed.connect(func() -> void: hide(); attack_requested.emit())
    shell.add_action(attack_button)
    confirm_button = Button.new()
    confirm_button.pressed.connect(func() -> void: hide(); confirmed.emit())
    shell.add_action(confirm_button)
    hide()

func open_preview(order: Dictionary, can_attack: bool) -> void:
    var disclosure: Dictionary = order.disclosure
    heading.text = tr("Neutral offer")
    var lines := PackedStringArray()
    lines.append(tr("Offer: free") if disclosure.intention == "free" else tr("Offer: paid"))
    for troop: String in disclosure.troops:
        lines.append("%s · %s" % [RosterNames.troop_name(troop, ""), _range(disclosure.troops[troop])])
    lines.append(tr("Price: %s gold") % _range(disclosure.price) if disclosure.price is Array else tr("Price: unknown"))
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
    var lines := PackedStringArray([tr("Troops joining your army")])
    if changed:
        lines.insert(0, tr("The offer or your army changed. Review the updated quote."))
    for troop: String in quote.joining:
        lines.append("%s · %d" % [RosterNames.troop_name(troop, ""), quote.joining[troop]])
    lines.append(tr("Price: %d gold") % quote.price)
    if not quote.restriction.is_empty():
        lines.append(str(quote.restriction))
    lines.append(tr("The offer and your army will be checked again before joining."))
    details.text = "\n".join(lines)
    confirm_button.text = tr("Join")
    confirm_button.disabled = not quote.restriction.is_empty()
    attack_button.visible = can_attack
    scroll.scroll_vertical = 0
    show()

func _range(value: Array) -> String:
    if value.size() < 2:
        return tr("Unknown")
    return str(value[0]) if value[0] == value[1] else "%s–%s" % [value[0], value[1]]
