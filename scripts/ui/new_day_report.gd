extends CenterContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")
const WatchtowerSighting = preload("res://scripts/ui/watchtower_sighting.gd")

signal finished
signal settlement_selected(tile: Vector2i)
signal hero_selected(hero_id: int)
signal sighting_selected(tile: Vector2i)
signal tips_hidden
signal rumors_hidden

const Movement = preload("res://scripts/core/movement.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Production = preload("res://scripts/core/production.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Motion = preload("res://scripts/ui/motion.gd")
## Within this many squares a battle in the open is told by its direction from a city.
const NEAR := 10

var report_panel: PanelContainer
var heading: Label
var summary: Label
var details: Label
var rows: VBoxContainer
var _names := {}
var _hero_names := {}
var done: Button
var seal: TextureRect
var scroll: ScrollContainer
## Facts read from the state beside the receipt: "viewer", "factions" {id: label}, "heroes" {id: hero},
## "castles" [capital tiles], "fallen" [markers], "tip" (Tip of the day, or empty), "tip_only" (a day without news)
## and "rumors" [lines about the other kingdoms].
var _context := {}
var _receipt := {}
var _finished_once := false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    report_panel = PanelContainer.new()
    report_panel.add_theme_stylebox_override("panel", RealmUi.window_style(16.0))
    add_child(report_panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    report_panel.add_child(box)
    seal = CityUi.picture(ArtAssets.plate("report_seal"), 0, 0)
    seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    box.add_child(seal)
    heading = Label.new()
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(heading)
    summary = Label.new()
    summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(summary)
    scroll = ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(content)
    rows = VBoxContainer.new()
    rows.name = "KingdomReportRows"
    rows.add_theme_constant_override("separation", 6)
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rows.minimum_size_changed.connect(_fit)
    content.add_child(rows)
    # The plain-text receipt stays available to assistive technology and tests; the rows above are the display.
    details = Label.new()
    details.visible = false
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(details)
    done = Button.new()
    done.text = "Continue"
    done.custom_minimum_size.y = 48
    UiStyle.keep_touch_height(done, 48.0)  # stays at least 44pt after canvas scaling on small phones
    done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    done.pressed.connect(_finish)
    box.add_child(done)
    resized.connect(_fit)
    hide()

func open(receipt: Dictionary, incoming_faction_name: String, settlement_names := {}, hero_names := {},
        context := {}) -> void:
    _receipt = receipt.duplicate(true)
    _names = settlement_names
    _hero_names = hero_names
    _context = context
    _finished_once = false
    var turn: Vector2i = _receipt.get("turn", Vector2i.ZERO)
    heading.text = "Day %d · %s" % [turn.y, incoming_faction_name]
    summary.text = "Week %d · Day %d of %d" % [
        Production.week_of(turn.y), Production.day_of_week(turn.y), Production.CYCLE_DAYS]
    details.text = "" if _context.get("tip_only", false) else "\n".join(receipt_lines(_receipt, settlement_names))
    _build_rows()
    var points := CityUi.unit(self)
    RealmUi.style_title(heading, int(27 * points))
    summary.add_theme_font_size_override("font_size", int(15 * points))
    summary.add_theme_color_override("font_color", RealmUi.TEXT)
    RealmUi.style_button(done, true, int(18 * points))
    # The seal is decoration: a short screen gives its height to the news.
    seal.visible = seal.texture != null and not CityUi.compact(self)
    seal.custom_minimum_size.y = 78.0 * points
    report_panel.custom_minimum_size.x = _panel_width(UiStyle.room(self).x)
    show()
    scroll.scroll_vertical = 0
    _fit()
    Motion.arrive(report_panel)
    done.grab_focus()

## A quiet day makes a short report; a busy one fills the screen and scrolls. Continue stays on screen either way.
func _fit() -> void:
    if not visible or scroll == null:
        return
    var screen := UiStyle.room(self).y
    var room := (minf(size.y, screen) if size.y > 0.0 else screen) - 12.0
    var frame := report_panel.get_combined_minimum_size().y - scroll.custom_minimum_size.y
    var wanted := minf(rows.get_combined_minimum_size().y, maxf(120.0, room - frame))
    if not is_equal_approx(wanted, scroll.custom_minimum_size.y):
        scroll.custom_minimum_size.y = wanted

static func _panel_width(viewport_width: float) -> float:
    return minf(620.0, maxf(0.0, viewport_width - 20.0))

static func receipt_lines(receipt: Dictionary, settlement_names := {}, with_movement := true) -> PackedStringArray:
    var lines := PackedStringArray()
    lines.append("Gold received · %+d" % int(receipt.get("gold_received", 0)))
    lines.append("Treasury · %d" % int(receipt.get("treasury", 0)))
    if receipt.has("previous_treasury"):
        lines.append(tr_static("Previous treasury · %d") % receipt.previous_treasury)
    lines.append_array(_income_lines(receipt, settlement_names))
    settlement_names = receipt.get("city_names", settlement_names)
    var settlements: Dictionary = receipt.get("settlements", {})
    var gates: Array = settlements.keys()
    gates.sort_custom(func(first: Vector2i, second: Vector2i) -> bool:
        return first.y < second.y or (first.y == second.y and first.x < second.x))
    var reported_settlement := false
    for gate: Variant in gates:
        if not gate is Vector2i or not settlements[gate] is Dictionary:
            continue
        var updates: Dictionary = settlements[gate]
        var name: String = str(settlement_names.get(gate, "Settlement %d, %d" % [gate.x + 1, gate.y + 1]))
        if updates.has("building"):
            lines.append("%s · %s completed" % [name, _display_name(str(updates.building))])
            reported_settlement = true
        var produced: Dictionary = updates.get("produced", {})
        var troop_types: Array = produced.keys()
        troop_types.sort()
        for troop: Variant in troop_types:
            var quantity: int = int(produced[troop])
            if quantity <= 0:
                continue
            lines.append("%s · +%d %s reserve" % [name, quantity, _display_name(str(troop))])
            reported_settlement = true
        if updates.has("recruit"):
            lines.append("%s · %s joined your kingdom" % [name, str(updates.recruit)])
            reported_settlement = true
        if produced.is_empty() and not updates.get("restocked", []).is_empty():
            lines.append("%s · production quantity unavailable" % name)
            reported_settlement = true
    if not reported_settlement:
        lines.append("No construction or troop production reported.")
    if not with_movement:
        return lines
    var movement: Dictionary = receipt.get("movement_restored", {})
    var army_ids: Array = movement.keys()
    army_ids.sort()
    if army_ids.is_empty():
        lines.append("No army movement was restored.")
    else:
        for army_id: Variant in army_ids:
            var units: int = int(movement[army_id])
            lines.append("Army #%d · +%s movement" % [int(army_id), _format_movement(units)])
    return lines

static func _display_name(identifier: String) -> String:
    if identifier in RosterNames.TROOP_NAMES:
        return RosterNames.troop_name(identifier, "")
    return identifier.replace("_", " ").capitalize()

static func _format_movement(units: int) -> String:
    if units % Movement.UNITS_PER_POINT == 0:
        return str(units / Movement.UNITS_PER_POINT)
    return "%.2f" % (float(units) / Movement.UNITS_PER_POINT)

func _section(title: String) -> void:
    var label := CityUi.label(title, 17.0 * CityUi.unit(self), RealmUi.GOLD, true)
    label.set_meta("section", true)
    rows.add_child(label)

## One piece of news on its own plate. `lines` are [badge id, text]; a `target` (city tile or hero id) makes it tappable.
func _card(title: String, lines: Array, picture: Texture2D, badge_id: String, target: Variant = null) -> void:
    var points := CityUi.unit(self)
    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(card, 44.0)
    card.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 0.0))
    var line := HBoxContainer.new()
    line.add_theme_constant_override("separation", int(8 * points))
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var inset := MarginContainer.new()  # not the plate's own margin: the button covers the whole plate
    inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for side: String in ["left", "top", "right", "bottom"]:
        inset.add_theme_constant_override("margin_" + side, 10)
    inset.add_child(line)
    card.add_child(inset)
    var image: Control = CityUi.picture(picture, 46 * points, 46 * points) if picture != null \
        else StatusBadge.make(badge_id, 30.0 * points)
    image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    line.add_child(image)
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 2)
    line.add_child(column)
    column.add_child(_text(title, 16.0 * points, true))
    for entry: Array in lines:
        var item := HBoxContainer.new()
        item.mouse_filter = Control.MOUSE_FILTER_IGNORE
        item.add_theme_constant_override("separation", int(6 * points))
        var badge := StatusBadge.make(entry[0], 20.0 * points)
        badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        item.add_child(badge)
        item.add_child(_text(entry[1], 15.0 * points))
        column.add_child(item)
    if target != null:
        # Drawn, because the game fonts have no arrow glyphs.
        var arrow := Control.new()
        arrow.custom_minimum_size = Vector2(10, 18) * points
        arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
        arrow.draw.connect(func() -> void:
            arrow.draw_polyline(PackedVector2Array([Vector2(0.1, 0.1) * arrow.size, Vector2(0.8, 0.5) * arrow.size,
                Vector2(0.1, 0.9) * arrow.size]), RealmUi.GOLD, 3.0 * points, true))
        line.add_child(arrow)
        # The transparent button covers the whole card, so the card keeps its natural height around wrapped text.
        var button := Button.new()
        for state: String in ["normal", "hover", "disabled"]:
            button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
        button.add_theme_stylebox_override("pressed", RealmUi.box(Color(RealmUi.GOLD, 0.12), RealmUi.GOLD))
        button.add_theme_stylebox_override("focus", RealmUi.box(Color.TRANSPARENT, Color.WHITE, 3))
        # Dragging a card scrolls the report.
        button.mouse_filter = Control.MOUSE_FILTER_PASS
        var spoken := PackedStringArray([title])
        for entry: Array in lines:
            spoken.append(entry[1])
        button.accessibility_name = ". ".join(spoken)
        if target is Vector2i:
            button.pressed.connect(func() -> void: settlement_selected.emit(target))
        else:
            button.pressed.connect(func() -> void: hero_selected.emit(int(target)))
        card.add_child(button)
    rows.add_child(card)

func _text(content: String, font_size: float, bold := false) -> Label:
    var label := CityUi.label(content, font_size, RealmUi.TEXT, bold)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return label

func _by_position(a: Vector2i, b: Vector2i) -> bool:
    return a.y < b.y or (a.y == b.y and a.x < b.x)

## What happened and what waits for the player come first; routine income is last.
func _build_rows() -> void:
    CityUi.clear(rows)
    if _context.get("tip_only", false):
        _build_tip()
        return
    for message: String in _context.get("proclamations", []):
        _card(message, [], null, "battle")
    _build_forging()
    for sighting: Dictionary in _receipt.get("sightings", []):
        var warning := WatchtowerSighting.new()
        rows.add_child(warning)
        warning.location_requested.connect(sighting_selected.emit)
        warning.present(sighting, str(_context.get("factions", {}).get(sighting.faction, tr("Unknown kingdom"))))
    _build_war()
    _build_heroes()
    _build_rumors()
    _build_tip()
    _build_treasury()
    _build_cities()

## Advice for the day, with its own way out: hiding the tips here is the same choice as in Settings.
func _build_tip() -> void:
    var tip := str(_context.get("tip", ""))
    if not tip.is_empty():
        _optional_card(tr("Tip of the day"), "DailyTip", [tip], "HideTips", tr("Hide tips"),
            tr("Tips are off. You can turn them on in Settings."), tips_hidden)

## What changed in the other kingdoms since the player's last turn (#899), hidden the same way.
func _build_rumors() -> void:
    var rumors: Array = _context.get("rumors", [])
    if not rumors.is_empty():
        _optional_card(tr("Rumors"), "DailyRumors", rumors, "HideRumors", tr("Hide rumors"),
            tr("Rumors are off. You can turn them on in Settings."), rumors_hidden)

## Lines on one plate, and a button that turns this kind of card off. `off` then takes the place of the lines.
func _optional_card(title: String, card_name: String, lines: Array, button_name: String, button_text: String, off: String,
        turned_off: Signal) -> void:
    var points := CityUi.unit(self)
    _section(title)
    var card := PanelContainer.new()
    card.name = card_name
    card.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 10.0))
    rows.add_child(card)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", int(8 * points))
    card.add_child(column)
    var labels: Array[Label] = []
    for text: String in lines:
        var words := _text(text, 16.0 * points)
        words.name = card_name + "Text" + ("" if labels.is_empty() else str(labels.size() + 1))
        words.accessibility_live = AccessibilityServer.LIVE_POLITE
        column.add_child(words)
        labels.append(words)
    var hide_card := Button.new()
    hide_card.name = button_name
    hide_card.text = button_text
    hide_card.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(hide_card, 44.0)
    hide_card.size_flags_horizontal = Control.SIZE_SHRINK_END
    hide_card.mouse_filter = Control.MOUSE_FILTER_PASS  # dragging it scrolls the report
    RealmUi.style_button(hide_card, false, int(15 * points))
    hide_card.pressed.connect(func() -> void:
        labels[0].text = off
        for index in range(1, labels.size()):
            labels[index].hide()
        hide_card.hide()
        done.grab_focus()
        turned_off.emit())
    column.add_child(hide_card)

## A rival is forging the Crown: this turn is the last chance to stop it, so it comes before everything else (#789).
func _build_forging() -> void:
    for forger: Dictionary in _context.get("forging", []):
        _card(tr("The %s is forging the Crown!") % _faction(forger.faction),
            [["battle", tr("They win when their next turn begins. Take a relic from them before you end this turn.")]],
            ArtAssets.artifact_icon(Artifacts.HELM), "battle")
        for bearer: Dictionary in forger.bearers:
            var relics := PackedStringArray()
            for relic: String in bearer.relics:
                relics.append(tr(Artifacts.ITEMS[relic].name))
            _card(tr("%s holds %s") % [bearer.name, ", ".join(relics)], [["visitor", tr("Show on the map")]],
                ArtAssets.artifact_icon(bearer.relics[0]), "visitor", bearer.tile)

func _build_heroes() -> void:
    var levelups: Array = _receipt.get("levelups", [])
    var fallen: Array = _context.get("fallen", [])
    if not levelups.is_empty() or not fallen.is_empty():
        _section(tr("Heroes"))
    for marker: Dictionary in fallen:
        _card(tr("%s has fallen") % str(marker.hero.name), [], ArtAssets.hero_portrait(marker.hero,
            str(_context.get("civilization", marker.hero.get("civilization", "")))), "battle", marker.tile)
    for hero_id: Variant in levelups:
        var hero: Dictionary = _context.get("heroes", {}).get(hero_id, {})
        _card(tr("%s can level up") % str(_hero_names.get(hero_id, tr("A hero"))), [],
            ArtAssets.hero_portrait(hero, str(_context.get("civilization", hero.get("civilization", "")))), "levelup", int(hero_id))

## Battles and lost or captured cities since the previous report, as the engine recorded them.
func _build_war() -> void:
    var events: Array = _receipt.get("events", [])
    if events.is_empty():
        return
    _section(tr("Battles"))
    var viewer := int(_context.get("viewer", _receipt.get("turn", Vector2i.ZERO).x))
    for event: Dictionary in events:
        var tile: Vector2i = event.tile
        var attacked := int(event.get("attacker", 0)) == viewer
        var other := _faction(int(event.get("defender" if attacked else "attacker", 0)))
        var line := tr("Day %d · you attacked the %s") % [int(event.day), other] if attacked \
            else tr("Day %d · the %s attacked you") % [int(event.day), other]
        var where := place_words(tile, _names)
        var title := tr("Both armies lost %s") % where
        var won := false
        if event.get("captured", false):
            won = attacked
            title = (tr("%s was captured") if won else tr("%s was lost")) % _settlement(tile)
        elif int(event.get("outcome", Battle.Outcome.MUTUAL_ELIMINATION)) != Battle.Outcome.MUTUAL_ELIMINATION:
            won = (int(event.outcome) == Battle.Outcome.ATTACKER_WINS) == attacked
            title = (tr("Victory %s") if won else tr("Defeat %s")) % where
        _card(title, [["visitor", line]], null, "built" if won else "battle", tile)

static func _income_lines(receipt: Dictionary, names: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray()
    if receipt.has("income_rows"):
        for row: Dictionary in receipt.income_rows:
            var source := tr_static("Adjustment")
            match row.kind:
                "stipend": source = tr_static("Kingdom stipend")
                "settlement": source = row.name
                "artifact": source = tr_static("%s · %s") % [row.name, row.bearer]
            lines.append(tr_static("%s  %+d gold") % [source, row.amount])
        return lines
    # Older receipts can only identify city totals and a combined remainder.
    var income: Dictionary = receipt.get("income", {})
    for gate: Vector2i in income:
        if income[gate]:
            lines.append(tr_static("%s  %+d gold") % [names.get(gate, tr_static("Settlement")), income[gate]])
    if receipt.get("other_income", 0):
        lines.append(tr_static("Other income  %+d gold") % receipt.other_income)
    if receipt.get("expenses", 0):
        lines.append(tr_static("Expenses  -%d gold") % receipt.expenses)
    return lines

func _build_treasury() -> void:
    var treasury := int(_receipt.get("treasury", 0))
    var previous := int(_receipt.get("previous_treasury", treasury - int(_receipt.get("gold_received", 0))))
    var lines := []
    for text: String in _income_lines(_receipt, _names):
        lines.append(["need_gold", text])
    _section(tr("Gold"))
    _card(tr("Treasury %d  (was %d, %+d)") % [treasury, previous, treasury - previous], lines, null, "need_gold")

## Where a battle was, in names the player knows: map squares have no numbers on screen.
static func place_words(tile: Vector2i, names: Dictionary) -> String:
    if names.has(tile):
        return tr_static("at %s") % names[tile]
    var closest: Variant = null
    for gate: Vector2i in names:
        var away := (gate - tile).length_squared()
        if away <= NEAR * NEAR and (closest == null or away < (closest - tile).length_squared()
                or (away == (closest - tile).length_squared() and gate < closest)):
            closest = gate
    if closest == null:
        return tr_static("in the field")
    # The direction tells several battles around one city apart.
    var side := posmod(roundi(Vector2(tile - closest).angle() / (PI / 4.0)), 8)
    return tr_static(["east of %s", "southeast of %s", "south of %s", "southwest of %s",
        "west of %s", "northwest of %s", "north of %s", "northeast of %s"][side]) % names[closest]

static func tr_static(text: String) -> String:
    return TranslationServer.translate(text)

## Completion links are independent of the payments listed above.
func _build_cities() -> void:
    var settlements: Dictionary = _receipt.get("settlements", {})
    var names: Dictionary = _receipt.get("city_names", _names)
    var ordered: Array = settlements.keys()
    ordered.sort_custom(_by_position)
    var first := true
    for gate: Vector2i in ordered:
        var update: Dictionary = settlements[gate]
        if not update.has("building"):
            continue
        if first:
            _section(tr("Cities"))
            first = false
        _card(names.get(gate, _settlement(gate)), [["built", tr("%s completed") % _display_name(str(update.building))]],
            ArtAssets.city_thumbnail(not gate in _context.get("castles", [])), "built", gate)
    var visitors := true
    for gate: Vector2i in ordered:
        if settlements[gate].has("recruit"):
            if visitors:
                _section(tr("New recruits"))
                visitors = false
            _card(names.get(gate, _settlement(gate)), [["visitor", tr("%s joined your kingdom") % settlements[gate].recruit]],
                null, "visitor", gate)

func _faction(id: int) -> String:
    return tr("neutral troops") if id == 0 else str(_context.get("factions", {}).get(id, tr("enemy")))

func _settlement(gate: Vector2i) -> String:
    return str(_names.get(gate, "Settlement %d, %d" % [gate.x + 1, gate.y + 1]))

func _finish() -> void:
    if _finished_once:
        return
    _finished_once = true
    hide()
    finished.emit()
