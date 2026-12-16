extends MarginContainer

signal recruitment_requested(tile: Vector2i)
signal construction_requested(capital: Dictionary)
signal tavern_requested(tile: Vector2i)
signal settlement_manage_requested(tile: Vector2i)
signal army_selected(army_id: int)
signal army_manage_requested(army_id: int)
signal location_selected(tile: Vector2i)
signal finished

const Construction = preload("res://scripts/core/construction.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Economy = preload("res://scripts/core/economy.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const Production = preload("res://scripts/core/production.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const PORTRAITS = preload("res://assets/heroes/hero-portraits.png")
const PORTRAIT_CLASSES := ["Warlord", "Warden", "Ranger"]
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")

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
var skip_city: Button
var previous_entity: Button
var next_entity: Button
var navigation_row: HBoxContainer
var tavern: Button
var manage_city: Button
var done: Button
var shell: ResponsiveShell

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    heading = shell.heading
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    heading.add_theme_font_size_override("font_size", 16)
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tabs = TabBar.new()
    # Preserve the theme while giving the shortest tab a usable touch width on
    # small phone canvases. The shell handles the corresponding target height.
    for style_name: String in ["tab_selected", "tab_unselected", "tab_hovered"]:
        var style: StyleBox = tabs.get_theme_stylebox(style_name).duplicate()
        style.set_content_margin(SIDE_LEFT, maxf(style.get_content_margin(SIDE_LEFT), 20.0))
        style.set_content_margin(SIDE_RIGHT, maxf(style.get_content_margin(SIDE_RIGHT), 20.0))
        tabs.add_theme_stylebox_override(style_name, style)
    for title in ["Recruitment", "Settlements", "Armies"]:
        tabs.add_tab(title)
    shell.add_header(tabs)
    shell.track_touch(tabs)
    recruitment_options = HBoxContainer.new()
    shell.add_header(recruitment_options)
    recruitment_filter = OptionButton.new()
    for label: String in ["All settlements", "Available troops", "Newly replenished", "Visiting heroes", "Garrison space"]:
        recruitment_filter.add_item(label)
    for troop: String in Production.LINES:
        recruitment_filter.add_item("Produces " + troop.capitalize())
    recruitment_sort = OptionButton.new()
    for label: String in ["Sort by name", "Sort by troops", "Sort by replenishment", "Sort by value"]:
        recruitment_sort.add_item(label)
    for button: OptionButton in [recruitment_filter, recruitment_sort]:
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.item_selected.connect(func(_index: int) -> void: _refresh())
        recruitment_options.add_child(button)
        shell.track_action(button)
    var content := HBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    shell.content.add_child(content)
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
    shell.add_footer(navigation_row)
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
    skip_city = Button.new()
    skip_city.text = tr("Skip")
    skip_city.tooltip_text = tr("Dismiss this city's optional actions for this turn")
    skip_city.custom_minimum_size = Vector2(68, 44)
    skip_city.pressed.connect(_skip_city)
    navigation_row.add_child(skip_city)
    shell.track_action(skip_city)
    var actions := HFlowContainer.new()
    shell.add_footer(actions)
    shell.actions.hide()
    action = _button(actions, "Recruit", _perform_action)
    map_button = _button(actions, "Show on Map", _show_selected_location)
    next_army = _button(actions, "Next Available Army", _next_available)
    tavern = _button(actions, "Tavern", _open_tavern)
    manage_city = _button(actions, "Manage City", _manage_city)
    next_city = _button(actions, "Next Actionable City", func() -> void: _navigate_current(1, true))
    done = _button(actions, "Done", func() -> void: finished.emit())
    tabs.tab_changed.connect(func(_tab: int) -> void: _refresh())
    targets.item_selected.connect(func(_index: int) -> void: _update_selection_details())

func open(game_state, finished_faction := 0) -> void:
    if state != game_state or viewed_faction != game_state.player:
        targets.clear()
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
    tabs.current_tab = Tab.SETTLEMENTS
    _refresh()
    for index in targets.item_count:
        if targets.get_item_metadata(index).tile == tile:
            targets.select(index)
            _update_selection_details()
            break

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
    recruitment_options.visible = history_faction == 0 and tabs.current_tab == Tab.RECRUITMENT
    if history_faction != 0:
        var victor: Dictionary = state.factions[history_faction]
        heading.text = "%s hero histories" % victor.civilization
        targets.clear()
        _show_armies(victor.armies, history_faction)
        targets.hide()
        navigation_row.hide()
        action.hide()
        map_button.hide()
        next_army.hide()
        next_city.hide()
        tavern.hide()
        manage_city.hide()
        _update_portrait(history_faction)
        return
    action.show()
    var capitals: Array = state.owned_settlements(state.player)
    var faction: Dictionary = state.factions[state.player]
    var army_count: int = state.active_hero_count(state.player)
    heading.text = "%s · %d gold · %d gold/day · %d %s · %d / %d heroes" % [
        faction.civilization, faction.gold, state.daily_income(state.player), capitals.size(),
        "settlement" if capitals.size() == 1 else "settlements", army_count, state.faction_hero_limit(),
    ]
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    var progress: Dictionary = state.victory_progress(state.player)
    heading.text += " · Crown Relics %d / %d · Map fragments: %d / %d" % [
        progress.relics, progress.total_relics, state.fragment_count(state.player), state.fragment_total(),
    ]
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
    skip_city.visible = tabs.current_tab == Tab.SETTLEMENTS
    manage_city.visible = tabs.current_tab == Tab.SETTLEMENTS and targets.item_count > 0
    previous_entity.visible = tabs.current_tab != Tab.RECRUITMENT
    next_entity.visible = tabs.current_tab != Tab.RECRUITMENT
    navigation_row.visible = tabs.current_tab != Tab.RECRUITMENT
    next_entity.tooltip_text = "Next City" if tabs.current_tab == Tab.SETTLEMENTS else "Next Army"
    map_button.visible = targets.item_count > 0
    map_button.text = "Show on Map"
    _update_selection_details()

func _update_selection_details() -> void:
    _update_tavern_action()
    if skip_city.visible:
        var city: Dictionary = targets.get_selected_metadata() if targets.selected >= 0 else {}
        skip_city.disabled = city.is_empty() or state.actions.city_opportunities(state, state.player, city).is_empty()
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
    var column := PORTRAIT_CLASSES.find(hero.class)
    if column == -1:
        return
    var row := 1 if state.factions[faction_id].civilization == "Orc" else 0
    var cell := Vector2(PORTRAITS.get_width() / 3.0, PORTRAITS.get_height() / 2.0)
    var portrait := AtlasTexture.new()
    portrait.atlas = PORTRAITS
    portrait.region = Rect2(Vector2(column, row) * cell, cell)
    selected_portrait.texture = portrait
    selected_portrait.show()

func _update_tavern_action() -> void:
    tavern.visible = tabs.current_tab == Tab.SETTLEMENTS and targets.selected >= 0
    if tavern.visible:
        var capital: Dictionary = targets.get_selected_metadata()
        tavern.disabled = not capital.buildings.has("Tavern")

func _open_tavern() -> void:
    if targets.selected >= 0:
        var capital: Dictionary = targets.get_selected_metadata()
        tavern_requested.emit(capital.tile)

func _manage_city() -> void:
    if targets.selected >= 0:
        settlement_manage_requested.emit(targets.get_selected_metadata().tile)

func _show_settlements(settlements: Array, selected_tile: Vector2i) -> void:
    var recruiting := tabs.current_tab == Tab.RECRUITMENT
    action.text = "Recruit" if recruiting else "Build"
    if settlements.is_empty():
        details.text = "No controlled settlements"
        return
    var lines := PackedStringArray()
    var rows: Array[Dictionary] = []
    var totals := {}
    for settlement: Dictionary in settlements:
        var row := _settlement_row(settlement)
        for troop: String in settlement.production:
            var stock: Dictionary = settlement.production[troop]
            totals[troop] = totals.get(troop, 0) + stock.reserve
        if not recruiting or _matches_filter(row):
            rows.append(row)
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
        lines.append("Garrison · %d / %d leadership · %d free" % [
            settlement.garrison_capacity - row.space, settlement.garrison_capacity, row.space,
        ])
        if not row.visitors.is_empty():
            lines.append("Visiting · " + ", ".join(row.visitors))
        lines.append_array(_opportunity_lines(settlement))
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
                stock_summary.append("%d %s" % [totals[troop], troop.capitalize()])
        if not stock_summary.is_empty():
            lines.append("Total available · %s" % ", ".join(stock_summary))
    details.text = "\n".join(lines)

func _opportunity_lines(settlement: Dictionary) -> PackedStringArray:
    var result := PackedStringArray()
    var opportunity: Dictionary = state.actions.city_opportunity_state(state, state.player, settlement)
    if not opportunity.get("available", false):
        return result
    var categories := _actionable_categories(opportunity)
    if not categories.is_empty():
        result.append(tr("Action available · %s") % ", ".join(categories))
    if opportunity.empty_garrison:
        result.append(tr("Advisory · Empty garrison"))
    if opportunity.visitor != 0:
        result.append(tr("Advisory · Visiting army"))
    return result

func _actionable_categories(opportunity: Dictionary) -> PackedStringArray:
    var categories := PackedStringArray()
    for key: String in opportunity.actionable:
        var label := ""
        if key.begins_with("garrison:") or key.begins_with("visitor:"):
            label = tr("Recruitment")
        elif key.begins_with("build:"):
            label = tr("Construction")
        elif key == "tavern":
            label = tr("Tavern")
        if not label.is_empty() and not categories.has(label):
            categories.append(label)
    return categories

func _settlement_row(settlement: Dictionary) -> Dictionary:
    var visitors := PackedStringArray()
    var army_id: int = state.army_id_at(state.player, settlement.tile)
    if army_id != 0:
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
                troop_counts.append("%s %d" % [troop.capitalize(), army.troops[troop]])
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
    var denominator: int = query.remaining_denominator * Movement.UNITS_PER_POINT
    var numerator: int = query.remaining_numerator
    var divisor := _gcd(numerator, denominator)
    var result := {"remaining": "%d/%d" % [numerator / divisor, denominator / divisor]}
    var strength: Dictionary = state.army_strength(faction_id, army_id, faction_id, "field")
    if strength.get("available", false):
        result.strength = strength.value
    return result

func _gcd(a: int, b: int) -> int:
    if a == 0:
        return maxi(b, 1)
    while b != 0:
        var remainder: int = a % b
        a = b
        b = remainder
    return a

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
        var label: String = entry.event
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

func _skip_city() -> void:
    if targets.selected < 0:
        return
    var city: Dictionary = targets.get_selected_metadata()
    state.actions.dismiss_city(state, state.player, city)
    _refresh()
