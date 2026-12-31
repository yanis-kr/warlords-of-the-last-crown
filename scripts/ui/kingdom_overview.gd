extends MarginContainer

signal recruitment_requested(tile: Vector2i)
signal garrison_requested(tile: Vector2i)
signal construction_requested(capital: Dictionary)
signal settlement_manage_requested(tile: Vector2i)
signal tavern_requested(tile: Vector2i)
signal army_selected(army_id: int)
signal army_manage_requested(army_id: int)
signal location_selected(tile: Vector2i)
signal finished
signal presentation_changed

const Construction = preload("res://scripts/core/construction.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Economy = preload("res://scripts/core/economy.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const Production = preload("res://scripts/core/production.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

enum Tab { RECRUITMENT, SETTLEMENTS, HEROES }
enum Filter { ALL, STOCK, RESTOCKED, VISITORS, SPACE, TROOP }
enum SortOrder { NAME, STOCK, REPLENISHMENT, VALUE }

var state
var history_faction := 0
var viewed_faction := 0
var tabs: TabBar
var heading: Label
var details: Label
var details_scroll: ScrollContainer
var selected_portrait: TextureRect
var targets: OptionButton
var recruitment_options: HBoxContainer
var recruitment_filter: OptionButton
var recruitment_sort: OptionButton
var action: Button
var map_button: Button
var next_army: Button
var next_city: Button
var previous_entity: Button
var next_entity: Button
var navigation_row: HBoxContainer
var tavern: Button
var done: Button
var shell: ResponsiveShell
## What the player sees: a header, the tabs and one card for each settlement or army. The dropdown, the text and the
## buttons of the earlier screen stay as the hidden model behind the cards; only the victor's histories still show text.
var title: Label
var gold: Label
var income: Label
var coin: TextureRect
var facts: HBoxContainer
var burial_button: Button
var summary_strip := RealmUi.label("", 15, RealmUi.GOLD, true)
var attention := HFlowContainer.new()
var alert_cursor := {}
var return_index := 0
var return_action := ""
var return_scroll := 0
var return_tile := Vector2i(-1, -1)
var cards: GridContainer
var quick_filters := HBoxContainer.new()
var quick_mode := 0
var pinned := Vector2i(-1, -1)
var receipt := ""
var quotes := {}
var recruit_blocked := false

var histories: PanelContainer
var model: VBoxContainer
var _histories_open := {}  # hero id -> true while the whole history is on the card

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    shell.use_realm_style()
    heading = shell.heading
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    heading.add_theme_font_size_override("font_size", 16)
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _build_header()
    model = VBoxContainer.new()
    model.hide()
    add_child(model)
    tabs = TabBar.new()
    tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
    tabs.clip_tabs = false
    for label: String in ["Recruit", "Cities", "Heroes"]:
        tabs.add_tab(tr(label))
    shell.add_header(tabs)
    shell.track_touch(tabs)
    recruitment_options = HBoxContainer.new()
    shell.add_header(recruitment_options)
    recruitment_filter = OptionButton.new()
    for label: String in ["All settlements", "Available troops", "Newly replenished", "Visiting heroes", "Garrison space"]:
        recruitment_filter.add_item(label)
    for troop: String in Production.LINES:
        recruitment_filter.add_item("Produces " + SettlementSummary.troop_name(troop, ""))
    recruitment_sort = OptionButton.new()
    for label: String in ["Sort by name", "Sort by troops", "Sort by replenishment", "Sort by value"]:
        recruitment_sort.add_item(label)
    for button: OptionButton in [recruitment_filter, recruitment_sort]:
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.item_selected.connect(func(_index: int) -> void: _filter_cities(quick_mode))
        recruitment_options.add_child(button)
        shell.track_action(button)
    var page := VBoxContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    shell.content.add_child(page)
    summary_strip.name = "KingdomNote"
    summary_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.add_child(summary_strip)
    page.add_child(quick_filters)
    page.add_child(attention)
    cards = GridContainer.new()
    cards.name = "KingdomCards"
    cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.add_child(cards)
    histories = PanelContainer.new()
    histories.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 1, 12.0))
    page.add_child(histories)
    var content := HBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    histories.add_child(content)
    selected_portrait = TextureRect.new()
    selected_portrait.custom_minimum_size = Vector2(58, 58)
    selected_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    selected_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    selected_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    content.add_child(selected_portrait)
    details_scroll = shell.content
    details = Label.new()
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(details)
    targets = OptionButton.new()
    targets.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    shell.track_action(targets)
    navigation_row = HBoxContainer.new()
    navigation_row.add_theme_constant_override("separation", 4)
    model.add_child(navigation_row)
    previous_entity = Button.new()
    previous_entity.text = "Prev"
    previous_entity.custom_minimum_size = Vector2(68, 44)
    previous_entity.pressed.connect(func() -> void: _navigate_current(-1, false))
    navigation_row.add_child(previous_entity)
    shell.track_action(previous_entity)
    navigation_row.add_child(targets)
    next_entity = Button.new()
    next_entity.text = "Next"
    next_entity.custom_minimum_size = Vector2(68, 44)
    next_entity.pressed.connect(_navigate_next)
    navigation_row.add_child(next_entity)
    shell.track_action(next_entity)
    var actions := HFlowContainer.new()
    model.add_child(actions)
    shell.actions.hide()
    action = _button(actions, "Recruit", _perform_action)
    map_button = _button(actions, "Show on Map", _show_selected_location)
    next_army = _button(actions, "Next Available Army", _next_available)
    tavern = _button(actions, "Tavern", _open_tavern)
    next_city = _button(actions, "Next Actionable City", func() -> void: _navigate_current(1, true))
    tabs.tab_changed.connect(func(_tab: int) -> void: _filter_cities(0))
    targets.item_selected.connect(func(_index: int) -> void: _update_selection_details())
    CityUi.on_resize(self, func() -> void:
        if visible:
            _refresh())

## Way back, kingdom name and treasury in one row, then the four counts of the campaign.
func _build_header() -> void:
    var row := HBoxContainer.new()
    row.name = "KingdomHeader"
    shell.column.add_child(row)
    shell.column.move_child(row, 0)
    row.add_theme_constant_override("separation", 8)
    shell.column.resized.connect(func() -> void:
        if visible and state != null:
            _dress(CityUi.unit(self)))
    done = Button.new()
    done.name = "KingdomBack"
    done.icon = UiStyle.glyph("back")
    done.pressed.connect(func() -> void: finished.emit())
    row.add_child(done)
    shell.track_action(done)
    title = Label.new()
    title.name = "KingdomTitle"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.clip_text = true
    row.add_child(title)
    coin = CityUi.picture(CityUi.COIN, 20, 20)
    row.add_child(coin)
    var money := VBoxContainer.new()
    money.alignment = BoxContainer.ALIGNMENT_CENTER
    money.add_theme_constant_override("separation", 0)
    row.add_child(money)
    gold = CityUi.label("", 18, RealmUi.GOLD, true)
    income = CityUi.label("", 13)
    money.add_child(gold)
    money.add_child(income)
    facts = HBoxContainer.new()
    facts.name = "KingdomFacts"
    shell.add_header(facts)
    burial_button = Button.new()
    burial_button.name = "ShowBurialSite"
    burial_button.text = tr("Show the burial site on the map")
    burial_button.pressed.connect(func() -> void: location_selected.emit(state.revealed_burial_tile(state.player)))
    shell.add_header(burial_button)
    shell.track_action(burial_button)

func _dress(points: float) -> void:
    var past := history_faction != 0
    heading.visible = past
    summary_strip.visible = not past and not summary_strip.text.is_empty()
    attention.visible = not past and attention.get_child_count() > 0
    cards.visible = not past
    histories.visible = past
    facts.visible = not past
    title.visible = not past
    for control: Control in [gold, income, coin]:
        control.visible = not past
    RealmUi.style_button(done, false, int(15 * points))
    done.text = tr("Back") if past else tr("Map")
    done.accessibility_name = tr("Back") if past else tr("Back to map")
    done.custom_minimum_size.x = 84 * points
    RealmUi.style_title(title, int(25 * points))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    RealmUi.style_title(heading, int(23 * points))
    gold.add_theme_font_size_override("font_size", int(18 * points))
    income.add_theme_font_size_override("font_size", int(13 * points))
    coin.custom_minimum_size = Vector2.ONE * 20 * points
    details.add_theme_color_override("font_color", RealmUi.TEXT)
    details.add_theme_font_size_override("font_size", int(15 * points))
    var chosen := RealmUi.box(RealmUi.GOLD_FILL, RealmUi.GOLD, 2, 4)
    var other := RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 2, 4)
    tabs.add_theme_font_override("font", RavenTheme.body_font(true))
    tabs.add_theme_font_size_override("font_size", int(16 * points))
    # The three tabs together fill the row, like City, Build and Recruit.
    var words := 0.0
    for index in tabs.tab_count:
        words += RavenTheme.body_font(true).get_string_size(tabs.get_tab_title(index), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * points)).x
    var room := minf(shell.column.size.x, UiStyle.room(self).x - 44.0)
    var margin := maxf((room - words) / (2.0 * tabs.tab_count) - 1.0, 8.0)
    for box: StyleBox in [chosen, other]:
        box.set_content_margin(SIDE_LEFT, margin)
        box.set_content_margin(SIDE_RIGHT, margin)
    for style: String in ["tab_unselected", "tab_hovered", "tab_disabled"]:
        tabs.add_theme_stylebox_override(style, other)
    tabs.add_theme_stylebox_override("tab_selected", chosen)
    tabs.add_theme_color_override("font_selected_color", RealmUi.ON_GOLD)
    tabs.add_theme_color_override("font_unselected_color", RealmUi.TEXT)
    tabs.add_theme_color_override("font_hovered_color", Color.WHITE)
    for button: Button in [recruitment_filter, recruitment_sort, burial_button]:
        RealmUi.style_button(button, false, int(14 * points))
        button.clip_text = true
    _fit_card_columns(points)
    for direction: String in ["h_separation", "v_separation"]:
        cards.add_theme_constant_override(direction, int(8 * points))

func _show_facts(counts: Array, points: float) -> void:
    CityUi.clear(facts)
    facts.add_theme_constant_override("separation", int(5 * points))
    for entry: Array in counts:
        var cell := PanelContainer.new()
        cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        cell.add_theme_stylebox_override("panel", CityUi.box(RealmUi.PLATE, RealmUi.EDGE, 2, 8, 3 * points))
        var column := VBoxContainer.new()
        column.add_theme_constant_override("separation", 0)
        cell.add_child(column)
        for part: Label in [CityUi.label(entry[1], 17 * points, RealmUi.GOLD, true), CityUi.label(tr(entry[0]), 13 * points)]:
            part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            column.add_child(part)
        facts.add_child(cell)

func _fit_card_columns(points: float) -> void:
    cards.columns = 2 if targets.item_count > 1 and UiStyle.room(self).x / points >= 760.0 else 1

## One card per entry of the model, in its order.
func _show_cards(points: float) -> void:
    _fit_card_columns(points)
    CityUi.clear(cards)
    CityUi.clear(attention)
    if tabs.current_tab == Tab.SETTLEMENTS and history_faction == 0:
        _attention(points)
    attention.visible = attention.get_child_count() > 0
    var note := ""
    if targets.item_count == 0:
        note = tr("No living heroes") if tabs.current_tab == Tab.HEROES else tr("No settlements match this filter") \
            if not state.owned_settlements(state.player).is_empty() else tr("No controlled settlements")
    elif tabs.current_tab == Tab.RECRUITMENT:
        var last := details.text.get_slice("\n", details.text.get_slice_count("\n") - 1)
        note = last if last.begins_with("Total available") else ""
    summary_strip.text = note
    summary_strip.visible = history_faction == 0 and not note.is_empty()
    summary_strip.add_theme_font_size_override("font_size", int(15 * points))
    summary_strip.add_theme_stylebox_override("normal", RealmUi.box(RealmUi.PLATE, RealmUi.EDGE, 2, 8 * points))
    for index in targets.item_count:
        var entry: Dictionary = targets.get_item_metadata(index)
        var body := VBoxContainer.new()
        body.add_theme_constant_override("separation", int(5 * points))
        var spoken := ""
        if tabs.current_tab == Tab.HEROES:
            spoken = _fallen_card(body, entry, points) if int(entry.army_id) == 0 else _army_card(body, entry, points)
        else:
            spoken = _city_card(body, entry, points)
        _add_card(index, body, spoken, points)

func _add_card(index: int, body: Control, spoken: String, points: float) -> void:
    var card := MarginContainer.new()
    card.name = "KingdomCard%d" % index
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var open_button := Button.new()
    open_button.name = "Open"
    open_button.accessibility_name = spoken
    var fallen: bool = tabs.current_tab == Tab.HEROES and int(targets.get_item_metadata(index).army_id) == 0
    for style: String in ["normal", "hover", "pressed", "disabled"]:
        open_button.add_theme_stylebox_override(style, CityUi.box(RealmUi.PLATE if style == "pressed" else RealmUi.PLATE_DOWN,
            RealmUi.EDGE if not fallen else Color(RealmUi.EDGE, 0.45), 2, 10, 0))
    open_button.disabled = fallen
    open_button.pressed.connect(func() -> void:
        targets.select(index)
        _perform_action())
    card.add_child(open_button)
    var inset := MarginContainer.new()
    inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for side: String in ["left", "top", "right", "bottom"]:
        inset.add_theme_constant_override("margin_" + side, int(9 * points))
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", int(8 * points))
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(body)
    var place := Button.new()
    place.name = "Place"
    place.text = tr("Map")
    place.accessibility_name = tr("Show %s on the map") % targets.get_item_text(index)
    place.custom_minimum_size = Vector2(52, 44) * points
    place.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    RealmUi.style_button(place, false, int(14 * points))
    place.pressed.connect(func() -> void:
        targets.select(index)
        _show_selected_location())
    row.add_child(place)
    inset.add_child(row)
    card.add_child(inset)
    cards.add_child(card)

func _row(parent: Container, points: float, flow := false) -> Container:
    var row: Container = HFlowContainer.new() if flow else HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for direction: String in ["separation", "h_separation", "v_separation"]:
        row.add_theme_constant_override(direction, int(8 * points))
    parent.add_child(row)
    return row

func _words(parent: Container, name_text: String, line: String, points: float) -> void:
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 0)
    parent.add_child(column)
    for label: Label in [CityUi.label(name_text, 17 * points, RealmUi.TEXT, true), CityUi.label(line, 14 * points, RealmUi.QUIET)]:
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        column.add_child(label)

## A sign with its words; the shape of the sign differs, so colour is never the only signal.
func _sign(parent: Container, badge: String, words: String, points: float) -> void:
    var pair := HBoxContainer.new()
    pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pair.add_theme_constant_override("separation", int(4 * points))
    var picture := StatusBadge.make(badge, 18 * points)
    picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    pair.add_child(picture)
    pair.add_child(CityUi.label(words, 14 * points))
    parent.add_child(pair)

func _troops(parent: Container, troops: Dictionary, civilization: String, points: float) -> void:
    for troop: String in troops:
        if int(troops[troop]) <= 0:
            continue
        var pair := HBoxContainer.new()
        pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pair.add_theme_constant_override("separation", int(3 * points))
        pair.add_child(CityUi.picture(ArtAssets.troop_portrait(troop, civilization), 32 * points, 32 * points))
        pair.add_child(CityUi.label(str(int(troops[troop])), 15 * points, RealmUi.TEXT, true))
        parent.add_child(pair)

func _shortcut(parent: Container, caption: String, points: float, callback: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(44, 44) * points
    RealmUi.style_button(button, false, int(14 * points))
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _attention(points: float) -> void:
    var groups := { "Build": [], "Recruit": [], "Garrison": [], "Hero": [] }
    for index in targets.item_count:
        var city: Dictionary = targets.get_item_metadata(index)
        if not city.has("pending_construction") and CityUi.startable(state, city) > 0:
            groups.Build.append(index)
        if not recruit_blocked and quotes[city.tile].total_cost > 0:
            groups.Recruit.append(index)
        if city.garrison.is_empty():
            groups.Garrison.append(index)
    for id: int in state.factions[state.player].armies:
        for hero: Dictionary in state.factions[state.player].armies[id].heroes:
            if not hero.get("level_options", []).is_empty():
                groups.Hero.append(id)
    var captions := [tr("Idle builds"), tr("Ready recruits"), tr("Empty garrisons"), tr("Level-ups")]
    var i := 0
    for key: String in groups:
        var caption: String = captions[i]
        i += 1
        var matches: Array = groups[key]
        if matches.is_empty():
            continue
        if attention.get_child_count() == 0:
            attention.add_child(CityUi.label(tr("Needs attention"), 15 * points, RealmUi.GOLD, true))
        _shortcut(attention, "%s · %d" % [caption, matches.size()], points, func() -> void:
            var position: int = alert_cursor.get(key, 0) % matches.size()
            var index: int = matches[position]
            alert_cursor[key] = position + 1
            if key == "Hero":
                army_manage_requested.emit(index)
            else:
                targets.select(index)
                _update_selection_details()
                var card := cards.get_node("KingdomCard%d" % index)
                card.find_child(key, true, false).grab_focus()
                shell.content.ensure_control_visible(card))

func _direct(city: Dictionary, key: String) -> void:
    for i in targets.item_count:
        if targets.get_item_metadata(i).tile == city.tile:
            targets.select(i)
            return_index = i
            break
    return_action = key
    return_tile = city.tile
    return_scroll = shell.content.scroll_vertical
    match key:
        "Build": construction_requested.emit(city)
        "Recruit": recruitment_requested.emit(city.tile)
        "Garrison": garrison_requested.emit(city.tile)

func _filter_cities(mode: int) -> void:
    quick_mode = mode
    pinned = Vector2i(-1, -1)
    receipt = ""
    shell.content.scroll_vertical = 0
    _refresh()

func _buy_ready(tile: Vector2i, quote: Dictionary) -> void:
    if state.player != viewed_faction or not is_visible_in_tree() or history_faction != 0:
        return
    var offset := 0.0
    for i in targets.item_count:
        if targets.get_item_metadata(i).tile == tile:
            targets.select(i)
            offset = cards.get_child(i).global_position.y
            break
    if state.visiting_army_id(tile) != quote.army_id:
        _refresh()
        return
    var result: Dictionary = state.recruit_split(state.player, tile, quote.army_id, quote)
    pinned = tile
    receipt = tr("Recruited for %d gold") % quote.total_cost if result.success else tr("Order changed. Check availability.")
    _refresh()
    await get_tree().process_frame
    await get_tree().process_frame
    if is_visible_in_tree() and pinned == tile and targets.selected >= 0 and targets.selected < cards.get_child_count():
        shell.content.scroll_vertical += roundi(cards.get_child(targets.selected).global_position.y - offset)

func _city_actions(body: Container, city: Dictionary, points: float) -> void:
    var quote: Dictionary = quotes[city.tile]
    var visitor: int = quote.army_id
    var ready := 0
    var buying := 0
    var lines := PackedStringArray()
    for line: Dictionary in quote.lines:
        if line.reserve > 0:
            ready += line.reserve
            buying += line.selected
            var troop := SettlementSummary.troop_name(line.troop, city.civilization)
            var allocation := tr("%d garrison") % line.garrison
            if visitor != 0:
                allocation += tr(" · %d to %s") % [line.hero, state.army_display_name(state.player, visitor, state.player)]
            if line.exclusions.has("gold"):
                allocation += tr(" · short of gold")
            if line.exclusions.has("capacity"):
                allocation += tr(" · no room")
            lines.append(tr("%s %d ready · %s") % [troop, line.reserve, allocation])
    if not lines.is_empty():
        if visitor != 0 and quote.hero.movement_after < quote.hero.movement_before:
            lines.append(tr("Army movement falls to %d") % quote.hero.movement_after)
    elif Economy.is_occupied(city):
        lines.append(tr("Recruitment paused by occupation"))
    else:
        lines.append(tr("No troops ready"))
    if visitor == 0:
        lines.append(tr("Transfers need a visiting army"))
    var note := CityUi.label("\n".join(lines), 14 * points, RealmUi.QUIET)
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.mouse_filter = Control.MOUSE_FILTER_IGNORE
    body.add_child(note)
    if pinned == city.tile and not receipt.is_empty():
        body.add_child(CityUi.label(receipt, 14 * points, RealmUi.GOLD))
    if recruit_blocked and buying > 0:
        lines.append(tr("Resolve the pending decision before recruiting."))
        note.text = "\n".join(lines)
    elif quote.available and buying > 0:
        var caption := tr("Recruit All") if buying == ready else tr("Recruit %d of %d") % [buying, ready]
        var buy := _shortcut(body, tr("%s - %d gold (%d left)") % [caption, quote.total_cost, quote.gold_remaining],
            points, _buy_ready.bind(city.tile, quote))
        buy.name = "RecruitAll"
        buy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        buy.accessibility_name = "%s - %s" % [buy.text, state.settlement_name(city)]
        RealmUi.style_button(buy, true, int(15 * points))
    var actions := _row(body, points, true)
    var full: bool = state.is_recruitment_full(state.player, city.tile)
    var captions := [tr("Build (%d)") % CityUi.startable(state, city), tr("Recruit · Full") if full else tr("Recruit"), tr("Garrison")]
    for key: String in ["Build", "Recruit", "Garrison"]:
        var button := _shortcut(actions, captions.pop_front(), points, _direct.bind(city, key))
        button.name = key
        button.accessibility_name = "%s · %s" % [button.text, state.settlement_name(city)]
        if full and key == "Recruit":
            RealmUi.style_spent(button, int(14 * points))
            button.accessibility_name = "%s · %s · %s" % [tr("Recruit"), tr("Garrison full"), state.settlement_name(city)]

func _city_card(body: VBoxContainer, city: Dictionary, points: float) -> String:
    var recruiting := tabs.current_tab == Tab.RECRUITMENT
    var row := _settlement_row(city)
    var occupied := Economy.is_occupied(city)
    var tier: String = Construction.classification(city.buildings) if state.hamlets.has(city.tile) else "Castle"
    var top := _row(body, points)
    top.add_child(CityUi.picture(ArtAssets.settlement_thumbnail(state, city.tile), 60 * points, 52 * points))
    var line := tr("%s · Garrison %d/%d") % [tr(tier), city.garrison_capacity - row.space, city.garrison_capacity]
    if not recruiting:
        line = tr("%s · +%d per day") % [tr(tier), Economy.settlement_income(city)]
    _words(top, row.name, line, points)
    if recruiting:
        if city.production.is_empty():
            body.add_child(CityUi.label(tr("No recruitment buildings"), 14 * points, CityUi.MUTED))
        for troop: String in city.production:
            var stock: Dictionary = city.production[troop]
            var each := _row(body, points)
            each.add_child(CityUi.picture(ArtAssets.troop_portrait(troop, city.civilization), 36 * points, 36 * points))
            _words(each, tr("%d %s ready") % [stock.reserve, SettlementSummary.troop_name(troop, city.civilization)],
                tr("Paused by occupation") if occupied else tr("More in %s") % CityUi.days_text(stock.days_remaining), points)
    else:
        var garrison := _row(body, points, true)
        garrison.add_child(CityUi.label(tr("Garrison %d/%d") % [city.garrison_capacity - row.space, city.garrison_capacity], 14 * points))
        _troops(garrison, city.garrison, city.civilization, points)
        var defense: Dictionary = state.settlement_defense_strength(state.player, city.tile, state.player)
        if defense.get("available", false):
            garrison.add_child(CityUi.label(tr("Defense %d") % defense.value, 14 * points))
    var signs := _row(body, points, true)
    if occupied:
        _sign(signs, "occupied", tr("Occupied until Day %d") % Economy.resume_day(city, state.day), points)
    if not recruiting:
        if city.has("pending_construction"):
            _sign(signs, "building", "%s · %s" % [tr(city.pending_construction.building), CityUi.days_text(CityUi.days_left(state, city))], points)
        elif CityUi.startable(state, city) > 0:
            _sign(signs, "plus", tr("%d to build") % CityUi.startable(state, city), points)
        if row.stock > 0:
            _sign(signs, "troops", tr("%d troops ready") % row.stock, points)
        if CityUi.can_hire(state, city):
            _sign(signs, "visitor", tr("Hero for hire"), points)
        for job: Dictionary in city.get("pending_recruits", []):
            _sign(signs, "visitor", tr("%s arrives on Day %d") % [job.hero.name, job.completes_day], points)
    if not row.visitors.is_empty():
        var visitors := CityUi.label(tr("Visiting: %s") % ", ".join(row.visitors), 14 * points)
        visitors.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        visitors.mouse_filter = Control.MOUSE_FILTER_IGNORE
        body.add_child(visitors)
    for notice: String in state.settlement_notices(city):
        _sign(signs, "battle" if notice == "Undefended" else "built", tr(notice), points)
    signs.visible = signs.get_child_count() > 0
    _city_actions(body, city, points)
    return tr("Recruit in %s") % row.name if recruiting else tr("Open %s") % row.name

func _hero_line(body: Container, hero: Dictionary, line: String, points: float, faded := false) -> void:
    var each := _row(body, points)
    var portrait := CityUi.picture(HeroPresentation.portrait(hero, state.factions[state.player].civilization), 50 * points, 50 * points)
    if faded:
        portrait.material = CityUi.grey_material()
    each.add_child(portrait)
    _words(each, hero.name, line, points)

func _rank(hero: Dictionary) -> String:
    var milestones := Heroes.unlocked_milestones(hero)
    return tr("%s · Level %d · %d XP") % [tr(hero.class if milestones.is_empty() else milestones.back().title), hero.level, hero.get("experience", 0)]

func _army_card(body: VBoxContainer, entry: Dictionary, points: float) -> String:
    var army: Dictionary = state.factions[state.player].armies[entry.army_id]
    for hero: Dictionary in army.heroes:
        _hero_line(body, hero, _rank(hero), points)
        if not hero.get("level_options", []).is_empty():
            _sign(body, "levelup", tr("%s can level up") % hero.name, points)
    var movement := _army_movement(entry.army_id, state.player)
    var line := tr("Movement %s · Leadership %d/%d") % [movement.remaining, Movement.leadership_used(army.troops), state.leadership(army)]
    if movement.has("strength"):
        line += "\n" + tr("Army Power %d") % movement.strength
    var numbers := CityUi.label(line, 14 * points)
    numbers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(numbers)
    var troops := _row(body, points, true)
    _troops(troops, army.troops, state.factions[state.player].civilization, points)
    if troops.get_child_count() == 0:
        troops.add_child(CityUi.label(tr("No troops"), 14 * points, CityUi.SHORT))
    for hero: Dictionary in army.heroes:
        _deeds(body, hero, points)
    return tr("Open %s") % ", ".join(army.heroes.map(func(hero: Dictionary) -> String: return hero.name))

func _fallen_card(body: VBoxContainer, entry: Dictionary, points: float) -> String:
    var hero: Dictionary = entry.hero
    _hero_line(body, hero, tr("Fallen · %s") % _rank(hero), points, true)
    _sign(body, "need_gold", tr("Resurrection %d gold") % Heroes.resurrection_price(hero), points)
    _deeds(body, hero, points)
    return tr("%s, fallen") % hero.name

## The hero's two latest deeds; a button opens the whole history on the card.
func _deeds(body: VBoxContainer, hero: Dictionary, points: float) -> void:
    var lines := _hero_history_lines(hero)
    var all: bool = _histories_open.has(hero.id)
    for line: String in lines if all else lines.slice(maxi(0, lines.size() - 2)):
        var label := CityUi.label(line.strip_edges(), 13 * points, RealmUi.QUIET)
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        body.add_child(label)
    if lines.size() <= 2:
        return
    var more := Button.new()
    more.name = "History%d" % hero.id
    more.text = tr("Latest deeds only") if all else tr("All %d deeds of %s") % [lines.size(), hero.name]
    more.custom_minimum_size.y = 44 * points
    more.clip_text = true
    RealmUi.style_button(more, false, int(14 * points))
    more.pressed.connect(func() -> void:
        if all:
            _histories_open.erase(hero.id)
        else:
            _histories_open[hero.id] = true
        _show_cards.call_deferred(CityUi.unit(self))
        presentation_changed.emit.call_deferred())
    body.add_child(more)

## Brings the settlement the player comes back from into view.
func _scroll_to_selected() -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    if is_inside_tree() and visible and targets.selected >= 0:
        var card := cards.find_child("KingdomCard%d" % targets.selected, false, false) as Control
        if card != null:
            shell.content.ensure_control_visible(card)

func open(game_state, finished_faction := 0) -> void:
    pinned = Vector2i(-1, -1)
    receipt = ""
    if state != game_state or viewed_faction != game_state.player:
        quick_mode = 0
        targets.clear()
        alert_cursor.clear()
        return_action = ""
        _histories_open.clear()
        recruitment_filter.select(Filter.ALL)
        recruitment_sort.select(SortOrder.NAME)
    state = game_state
    viewed_faction = state.player
    history_faction = finished_faction
    tabs.visible = history_faction == 0
    _refresh()
    show()

func open_settlement(game_state, tile: Vector2i) -> void:
    open(game_state)
    var restore := return_action if tile == return_tile else ""
    return_action = ""
    if restore.is_empty():
        tabs.current_tab = Tab.SETTLEMENTS
    _refresh()
    for index in targets.item_count:
        if targets.get_item_metadata(index).tile == tile:
            targets.select(index)
            _update_selection_details()
            if restore.is_empty():
                _scroll_to_selected()
            else:
                _restore_shortcut(index, restore)
            return
    if not restore.is_empty():
        if targets.item_count == 0:
            recruitment_filter.grab_focus()
        else:
            var nearest := mini(return_index, targets.item_count - 1)
            targets.select(nearest)
            _update_selection_details()
            _restore_shortcut(nearest, restore)

func _restore_shortcut(index: int, key: String) -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    if not visible or viewed_faction != state.player:
        return
    var card := cards.get_node_or_null("KingdomCard%d" % index)
    if card != null:
        var button := card.find_child(key, true, false) as Button
        if button != null:
            button.grab_focus()
            shell.content.scroll_vertical = return_scroll
            if not shell.content.get_global_rect().encloses(button.get_global_rect()):
                shell.content.ensure_control_visible(button)

func _button(parent: Container, label: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.x = 120
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(callback)
    parent.add_child(button)
    shell.track_action(button)
    return button

func _refresh() -> void:
    if state == null:
        return
    var points := CityUi.unit(self)
    _dress(points)
    burial_button.hide()
    quick_filters.visible = history_faction == 0 and tabs.current_tab != Tab.HEROES
    recruitment_options.visible = history_faction == 0 and tabs.current_tab == Tab.RECRUITMENT
    if history_faction != 0:
        var victor: Dictionary = state.factions[history_faction]
        heading.text = "%s hero histories" % state.faction_label(history_faction)
        targets.clear()
        _show_armies(victor.armies, history_faction)
        targets.hide()
        navigation_row.hide()
        action.hide()
        map_button.hide()
        next_army.hide()
        next_city.hide()
        tavern.hide()
        _update_portrait(history_faction)
        presentation_changed.emit()
        return
    action.show()
    var capitals: Array = state.owned_settlements(state.player)
    var faction: Dictionary = state.factions[state.player]
    var army_count: int = state.active_hero_count(state.player)
    heading.text = "%s · %d gold · %d gold/day · %d %s · %d / %d heroes" % [
        state.faction_label(state.player), faction.gold, state.daily_income(state.player), capitals.size(),
        "settlement" if capitals.size() == 1 else "settlements", army_count, state.faction_hero_limit(),
    ]
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    var progress: Dictionary = state.victory_progress(state.player)
    heading.text += " · Crown Relics %d / %d · Obelisks: %d / %d" % [
        progress.relics, progress.total_relics, state.fragment_count(state.player), state.fragment_total(),
    ]
    title.text = state.faction_label(state.player)
    gold.text = str(faction.gold)
    income.text = tr("+%d per day") % state.daily_income(state.player)
    _show_facts([["Cities", str(capitals.size())], ["Heroes", "%d/%d" % [army_count, state.faction_hero_limit()]],
        ["Relics", "%d/%d" % [progress.relics, progress.total_relics]],
        ["Obelisks", "%d/%d" % [state.fragment_count(state.player), state.fragment_total()]]], points)
    burial_button.visible = state.terrain.has(burial)
    if state.terrain.has(burial):
        heading.text += "  |  Burial site: %d, %d" % [burial.x + 1, burial.y + 1]
    var current_tile := Vector2i(-1, -1)
    if targets.selected >= 0:
        var previous: Variant = targets.get_selected_metadata()
        if previous is Dictionary:
            current_tile = previous.tile
    targets.clear()
    if tabs.current_tab == Tab.HEROES:
        _show_armies(faction.armies, state.player)
    else:
        _show_settlements(capitals, current_tile)
    action.disabled = targets.item_count == 0
    targets.visible = not action.disabled
    next_army.visible = tabs.current_tab == Tab.HEROES
    next_city.visible = tabs.current_tab == Tab.SETTLEMENTS
    previous_entity.visible = tabs.current_tab != Tab.RECRUITMENT
    next_entity.visible = tabs.current_tab != Tab.RECRUITMENT
    navigation_row.visible = tabs.current_tab != Tab.RECRUITMENT
    next_entity.tooltip_text = "Next City" if tabs.current_tab == Tab.SETTLEMENTS else "Next Army"
    map_button.visible = targets.item_count > 0
    map_button.text = "Show on Map"
    _update_selection_details()
    _show_cards(points)
    presentation_changed.emit()

func _update_selection_details() -> void:
    _update_tavern_action()
    _update_portrait(state.player if tabs.current_tab == Tab.HEROES else 0)
    if tabs.current_tab == Tab.HEROES and targets.selected >= 0:
        var selected: Dictionary = targets.get_selected_metadata()
        action.disabled = selected.get("army_id", 0) == 0

func _update_portrait(faction_id: int) -> void:
    selected_portrait.hide()
    if faction_id == 0 or targets.selected < 0:
        return
    var target: Dictionary = targets.get_selected_metadata()
    var hero: Dictionary = target.get("hero", {})
    if hero.is_empty() and not target.get("heroes", []).is_empty():
        hero = target.heroes.front()
    if hero.is_empty():
        return
    selected_portrait.texture = ArtAssets.hero_portrait(hero, state.factions[faction_id].civilization)
    selected_portrait.visible = selected_portrait.texture != null

func _update_tavern_action() -> void:
    tavern.visible = tabs.current_tab == Tab.SETTLEMENTS and targets.selected >= 0
    if tavern.visible:
        var capital: Dictionary = targets.get_selected_metadata()
        tavern.disabled = not capital.buildings.has("Tavern")

func _open_tavern() -> void:
    if targets.selected >= 0:
        var capital: Dictionary = targets.get_selected_metadata()
        tavern_requested.emit(capital.tile)

func _show_settlements(settlements: Array, selected_tile: Vector2i) -> void:
    var recruiting := tabs.current_tab == Tab.RECRUITMENT
    action.text = "Recruit" if recruiting else "Build"
    CityUi.clear(quick_filters)
    if settlements.is_empty():
        details.text = "No controlled settlements"
        return
    var lines := PackedStringArray()
    var rows: Array[Dictionary] = []
    var totals := {}
    quotes.clear()
    recruit_blocked = not state.actions.status(state, state.player).blocked.is_empty()
    var counts := [0, 0, 0, 0]
    for settlement: Dictionary in settlements:
        var row := _settlement_row(settlement)
        for troop: String in settlement.production:
            var stock: Dictionary = settlement.production[troop]
            totals[troop] = totals.get(troop, 0) + stock.reserve
        if recruiting and not _matches_filter(row) and settlement.tile != pinned:
            continue
        var quote: Dictionary = state.kingdom_recruit_quote(state.player, settlement.tile)
        quotes[settlement.tile] = quote
        var recruit: bool = not recruit_blocked and quote.available and quote.total_cost > 0
        var build := not settlement.has("pending_construction") and CityUi.startable(state, settlement) > 0
        var matches := [true, recruit, build, recruit and build]
        for i in 4:
            if matches[i]:
                counts[i] += 1
        if matches[quick_mode] or settlement.tile == pinned:
            rows.append(row)
    var labels := [tr("All"), tr("Recruit"), tr("Build"), tr("Both")]
    for i in 4:
        var chip := _shortcut(quick_filters, "%s %d" % [labels[i], counts[i]], CityUi.unit(self), _filter_cities.bind(i))
        chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        chip.toggle_mode = true
        chip.button_pressed = i == quick_mode
    rows.sort_custom(_compare_rows)
    for row in rows:
        var settlement: Dictionary = row.settlement
        targets.add_item(row.name)
        var index := targets.item_count - 1
        targets.set_item_metadata(index, settlement)
        if settlement.tile == selected_tile:
            targets.select(index)
        var occupation := " · Occupied" if Economy.is_occupied(settlement) else ""
        lines.append("%s · %s · %s%s" % [
            row.name, settlement.civilization, Construction.classification(settlement.buildings), occupation,
        ])
        lines.append("Garrison · Room %d / %d · %d free" % [
            settlement.garrison_capacity - row.space, settlement.garrison_capacity, row.space,
        ])
        if not row.visitors.is_empty():
            lines.append("Visiting · " + ", ".join(row.visitors))
        for notice: String in state.settlement_notices(settlement):
            lines.append(notice)
        if recruiting:
            lines.append_array(SettlementSummary.stock(settlement))
        else:
            lines.append_array(SettlementSummary.development(settlement, state.day))
        lines.append("")
        var defense: Dictionary = state.settlement_defense_strength(state.player, settlement.tile, state.player)
        if defense.get("available", false):
            lines.append("Defense strength · %d" % defense.value)
    if rows.is_empty():
        lines.append("No settlements match this filter")
    if recruiting:
        var stock_summary := PackedStringArray()
        for troop: String in Production.LINES:
            if totals.has(troop):
                stock_summary.append("%d %s" % [totals[troop], SettlementSummary.troop_name(troop, "")])
        if not stock_summary.is_empty():
            lines.append("Total available · %s" % ", ".join(stock_summary))
    details.text = "\n".join(lines)

func _settlement_row(settlement: Dictionary) -> Dictionary:
    var visitors := PackedStringArray()
    for army_id: int in state.army_ids_at(state.player, settlement.tile):
        for hero: Dictionary in state.factions[state.player].armies[army_id].heroes:
            visitors.append(hero.name)
    var stock_count := 0
    var stock_value := 0
    var next_batch := Production.CYCLE_DAYS + 1
    for troop: String in settlement.production:
        var stock: Dictionary = settlement.production[troop]
        stock_count += stock.reserve
        stock_value += stock.reserve * Production.LINES[troop].price
        next_batch = mini(next_batch, stock.days_remaining)
    var space: int = settlement.garrison_capacity - Movement.leadership_used(settlement.garrison)
    return {
        "settlement": settlement, "name": state.settlement_name(settlement), "visitors": visitors,
        "space": space, "stock": stock_count, "value": stock_value,
        "next_batch": next_batch if not Economy.is_occupied(settlement) else Production.CYCLE_DAYS + 1,
    }

func _matches_filter(row: Dictionary) -> bool:
    var settlement: Dictionary = row.settlement
    var filter := recruitment_filter.selected
    match filter:
        Filter.ALL:
            return true
        Filter.STOCK:
            return row.stock > 0 and not Economy.is_occupied(settlement)
        Filter.RESTOCKED:
            return not settlement.get("turn_updates", {}).get("restocked", []).is_empty()
        Filter.VISITORS:
            return not row.visitors.is_empty()
        Filter.SPACE:
            return row.space > 0
    return settlement.production.has(Production.LINES.keys()[filter - Filter.TROOP])

func _compare_rows(a: Dictionary, b: Dictionary) -> bool:
    if tabs.current_tab == Tab.RECRUITMENT:
        match recruitment_sort.selected:
            SortOrder.STOCK:
                if a.stock != b.stock:
                    return a.stock > b.stock
            SortOrder.REPLENISHMENT:
                if a.next_batch != b.next_batch:
                    return a.next_batch < b.next_batch
            SortOrder.VALUE:
                if a.value != b.value:
                    return a.value > b.value
    var name_order: int = a.name.naturalnocasecmp_to(b.name)
    return name_order < 0 if name_order != 0 else a.settlement.tile < b.settlement.tile

func _show_armies(armies: Dictionary, faction_id: int) -> void:
    var lines := PackedStringArray()
    action.text = "Manage"
    var mobile := false
    var active: Dictionary = state.selected_army(faction_id)
    var ids: Array = state.army_roster(faction_id, faction_id)
    for army_id: int in ids:
        var army: Dictionary = armies[army_id]
        var tile: Vector2i = army.tile
        var name: String = state.army_display_name(faction_id, army_id, faction_id)
        var movement := _army_movement(army_id, faction_id)
        var entry := "%s · Tile %d, %d · Movement %s MP · %d / %d leadership" % [
            name, tile.x + 1, tile.y + 1, movement.remaining,
            Movement.leadership_used(army.troops), state.leadership(army),
        ]
        if movement.has("strength"):
            entry += " · Strength %d" % movement.strength
        lines.append(entry)
        targets.add_item(name)
        var target_index: int = targets.item_count - 1
        targets.set_item_metadata(target_index, {"hero": {}, "heroes": army.heroes,
            "tile": tile, "army_id": army_id})
        if army == active:
            targets.select(target_index)
        var troop_counts := PackedStringArray()
        for troop: String in army.troops:
            if army.troops[troop] > 0:
                troop_counts.append("%s %d" % [SettlementSummary.troop_name(troop, ""), army.troops[troop]])
        lines.append("Shared troops · %s" % (", ".join(troop_counts) if not troop_counts.is_empty() else "None"))
        for hero: Dictionary in army.heroes:
            lines.append(_hero_management_summary(hero))
            if not hero.get("level_options", []).is_empty():
                lines.append("  Level-up decision pending")
            for milestone: Dictionary in Heroes.unlocked_milestones(hero):
                lines.append("  %s · %s" % [milestone.title, milestone.description])
            for artifact_id: String in hero.get("equipment", {}).values():
                lines.append("  Equipped: %s" % Artifacts.ITEMS[artifact_id].name)
            for artifact_id: String in hero.get("backpack", []):
                lines.append("  Backpack: %s" % Artifacts.ITEMS[artifact_id].name)
            lines.append_array(_hero_history_lines(hero))
        lines.append("")
        mobile = mobile or state.army_movement(faction_id, army_id, faction_id).spendable_units > 0
    if lines.is_empty():
        lines.append("No living heroes")
    var fallen := PackedStringArray()
    for marker: Dictionary in state.fallen_heroes.values():
        if marker.faction == faction_id:
            _add_hero_target(marker.hero, marker.tile, 0)
            fallen.append(_hero_progress(marker.hero))
            fallen.append("  Tile %d, %d · Resurrection %d gold" % [
                marker.tile.x + 1, marker.tile.y + 1, Heroes.resurrection_price(marker.hero),
            ])
            fallen.append_array(_hero_history_lines(marker.hero))
    if not fallen.is_empty():
        lines.append("Fallen heroes")
        lines.append_array(fallen)
    next_army.disabled = not mobile
    details.text = "\n".join(lines)

func _army_movement(army_id: int, faction_id: int) -> Dictionary:
    var query: Dictionary = state.army_movement(faction_id, army_id, faction_id)
    if not query.get("available", false):
        return {"remaining": "—"}
    var result := {"remaining": "%s / %s" % [
        MovementFormat.fraction_points(int(query.remaining_numerator), int(query.remaining_denominator)),
        MovementFormat.from_units(int(query.maximum_units))]}
    var strength: Dictionary = state.army_strength(faction_id, army_id, faction_id, "field")
    if strength.get("available", false):
        result.strength = strength.value
    return result

func _hero_management_summary(hero: Dictionary) -> String:
    var title: String = hero.class
    var milestones := Heroes.unlocked_milestones(hero)
    if not milestones.is_empty():
        title = milestones.back().title
    return "%s · %s · Level %d · Hero %d · %d XP · Personal attack %d · defense %d · HP %d/%d · Leadership %d · Scouting %d" % [
        hero.name, title, hero.level, hero.id, hero.get("experience", 0),
        Battle.HERO_ATTACK + int(Artifacts.bonus(hero, "attack")),
        Battle.HERO_DEFENSE + int(Artifacts.bonus(hero, "defense")),
        hero.get("hp", Battle.HERO_HP), hero.get("max_hp", Battle.HERO_HP),
        state.leadership({"heroes": [hero]}), Heroes.highest([hero], "scouting"),
    ]

func _add_hero_target(hero: Dictionary, tile: Vector2i, army_id: int) -> void:
    var group := "Army %d" % army_id if army_id != 0 else "Fallen"
    targets.add_item("%s · %s" % [hero.name, group], hero.id)
    targets.set_item_metadata(targets.item_count - 1, {"hero": hero, "tile": tile, "army_id": army_id})

func _hero_progress(hero: Dictionary) -> String:
    var milestones := Heroes.unlocked_milestones(hero)
    var rank: String = hero.class
    if not milestones.is_empty():
        rank += " · " + milestones.back().title
    return "%s · %s · Level %d · Hero %d · %d XP" % [
        hero.name, rank, hero.level, hero.id, hero.get("experience", 0),
    ]

func _hero_history_lines(hero: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray()
    for entry: Dictionary in hero.get("history", []):
        # Saves from before 1.0.0 (#929) keep the old words in the hero's history.
        var label: String = "Obelisk visited" if entry.event == "Map fragment discovered" else entry.event
        if entry.has("day"):
            label = "Day %d · %s" % [entry.day, label]
        if entry.has("detail"):
            label += " · " + entry.detail
        lines.append("  " + label)
    return lines

func _perform_action() -> void:
    if targets.selected < 0:
        return
    if tabs.current_tab == Tab.HEROES:
        var target: Dictionary = targets.get_selected_metadata()
        var army_id: int = target.get("army_id", 0)
        if army_id != 0:
            army_manage_requested.emit(army_id)
        return
    var capital: Dictionary = targets.get_selected_metadata()
    if tabs.current_tab == Tab.RECRUITMENT:
        recruitment_requested.emit(capital.tile)
    elif tabs.current_tab == Tab.SETTLEMENTS:
        settlement_manage_requested.emit(capital.tile)
    else:
        construction_requested.emit(capital)

func _show_selected_location() -> void:
    if targets.selected < 0:
        return
    var target: Dictionary = targets.get_selected_metadata()
    var army_id: int = target.get("army_id", 0)
    if army_id != 0:
        army_selected.emit(army_id)
    else:
        location_selected.emit(target.tile)

func _next_available() -> void:
    var current: int = state.army_id_at(state.player, state.selected_army(state.player).tile)
    var army_id: int = state.navigate_army(state.player, current, 1, true)
    if army_id != 0:
        army_selected.emit(army_id)

func _navigate_current(direction: int, actionable_only: bool) -> void:
    if tabs.current_tab == Tab.HEROES:
        var current: Dictionary = targets.get_selected_metadata() if targets.selected >= 0 else {}
        var army_id: int = state.navigate_army(state.player, int(current.get("army_id", 0)), direction, actionable_only)
        if army_id != 0:
            army_selected.emit(army_id)
    elif tabs.current_tab == Tab.SETTLEMENTS:
        var current_tile: Vector2i = targets.get_selected_metadata().get("tile", Vector2i(-1, -1)) if targets.selected >= 0 else Vector2i(-1, -1)
        var tile: Variant = state.navigate_settlement(state.player, current_tile, direction, actionable_only)
        if tile is Vector2i:
            for index in targets.item_count:
                if targets.get_item_metadata(index).tile == tile:
                    targets.select(index)
                    _update_selection_details()
                    return

func _navigate_next() -> void:
    _navigate_current(1, false)
