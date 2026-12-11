extends CenterContainer

signal recruitment_requested(tile: Vector2i)
signal construction_requested(capital: Dictionary)
signal tavern_requested(tile: Vector2i)
signal army_selected(army_id: int)
signal location_selected(tile: Vector2i)
signal finished

const Construction = preload("res://scripts/core/construction.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Production = preload("res://scripts/core/production.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const PORTRAITS = preload("res://assets/heroes/hero-portraits.png")
const PORTRAIT_CLASSES := ["Warlord", "Warden", "Ranger"]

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
var tavern: Button
var done: Button

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 440
    box.add_theme_constant_override("separation", 5)
    add_child(box)
    heading = Label.new()
    box.add_child(heading)
    tabs = TabBar.new()
    for title in ["Recruitment", "Settlements", "Heroes"]:
        tabs.add_tab(title)
    box.add_child(tabs)
    recruitment_options = HBoxContainer.new()
    box.add_child(recruitment_options)
    recruitment_filter = OptionButton.new()
    for label: String in ["All settlements", "Available troops", "Newly replenished", "Visiting heroes", "Garrison space"]:
        recruitment_filter.add_item(label)
    for troop: String in Production.LINES:
        recruitment_filter.add_item("Produces " + troop.capitalize())
    recruitment_sort = OptionButton.new()
    for label: String in ["Sort by name", "Sort by troops", "Sort by replenishment", "Sort by value"]:
        recruitment_sort.add_item(label)
    for button: OptionButton in [recruitment_filter, recruitment_sort]:
        button.custom_minimum_size.y = 44
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.item_selected.connect(func(_index: int) -> void: _refresh())
        recruitment_options.add_child(button)
    var content := HBoxContainer.new()
    box.add_child(content)
    selected_portrait = TextureRect.new()
    selected_portrait.custom_minimum_size = Vector2(58, 58)
    selected_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    selected_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    selected_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    content.add_child(selected_portrait)
    details_scroll = ScrollContainer.new()
    details_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content.add_child(details_scroll)
    details = Label.new()
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details_scroll.add_child(details)
    targets = OptionButton.new()
    targets.custom_minimum_size.y = 44
    box.add_child(targets)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    action = _button(actions, "Recruit", _perform_action)
    map_button = _button(actions, "Show on Map", _show_selected_location)
    next_army = _button(actions, "Next Available Army", _next_available)
    tavern = _button(actions, "Tavern", _open_tavern)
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

func _button(parent: Container, label: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size.y = 44
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _refresh() -> void:
    if state == null:
        return
    recruitment_options.visible = history_faction == 0 and tabs.current_tab == Tab.RECRUITMENT
    details_scroll.custom_minimum_size.y = 112 if recruitment_options.visible else 165
    if history_faction != 0:
        var victor: Dictionary = state.factions[history_faction]
        heading.text = "%s hero histories" % victor.civilization
        targets.clear()
        _show_heroes(victor.armies, history_faction)
        targets.hide()
        action.hide()
        map_button.hide()
        next_army.hide()
        tavern.hide()
        _update_portrait(history_faction)
        return
    action.show()
    var capitals: Array = state.owned_settlements(state.player)
    var faction: Dictionary = state.factions[state.player]
    var army_count: int = state.active_hero_count(state.player)
    heading.text = "%s · %d gold · %d gold/day\n%d %s · %d / %d heroes" % [
        faction.civilization, faction.gold, state.daily_income(state.player), capitals.size(),
        "settlement" if capitals.size() == 1 else "settlements", army_count, state.faction_hero_limit(),
    ]
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    var progress: Dictionary = state.victory_progress(state.player)
    heading.text += "\nCrown Relics %d / %d · Map fragments: %d / %d" % [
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
        _show_heroes(faction.armies, state.player)
    else:
        _show_settlements(capitals, current_tile)
    action.disabled = targets.item_count == 0
    targets.visible = not action.disabled
    next_army.visible = tabs.current_tab == Tab.HEROES
    map_button.visible = tabs.current_tab != Tab.HEROES and targets.item_count > 0
    _update_selection_details()

func _update_selection_details() -> void:
    _update_tavern_action()
    _update_portrait(state.player if tabs.current_tab == Tab.HEROES else 0)

func _update_portrait(faction_id: int) -> void:
    selected_portrait.hide()
    if faction_id == 0 or targets.selected < 0:
        return
    var target: Dictionary = targets.get_selected_metadata()
    var column := PORTRAIT_CLASSES.find(target.hero.class)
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
        for notice: String in state.settlement_notices(settlement):
            lines.append(notice)
        if recruiting:
            lines.append_array(_describe_stock(settlement))
        else:
            lines.append_array(_describe_development(settlement))
        lines.append("")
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

func _describe_stock(settlement: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray()
    if settlement.production.is_empty():
        lines.append("No recruitment buildings")
    for troop: String in settlement.production:
        var stock: Dictionary = settlement.production[troop]
        var cycle := "paused" if Economy.is_occupied(settlement) else "%dd" % stock.days_remaining
        lines.append("%s · %d / %d available · %s" % [
            troop.capitalize(), stock.reserve, Production.LINES[troop].cap, cycle,
        ])
    return lines

func _describe_development(settlement: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray(["Income · %d gold/day" % Economy.settlement_income(settlement)])
    lines.append("No completed buildings" if settlement.buildings.is_empty() else ", ".join(settlement.buildings))
    if settlement.has("pending_construction"):
        var project: Dictionary = settlement.pending_construction
        var days: int = maxi(0, project.completes_day - state.day)
        lines.append("%s · %dd left" % [project.building, days])
    else:
        lines.append("No construction underway")
    for job in settlement.get("pending_recruits", []):
        lines.append("%s arrives on Day %d" % [job.hero.name, job.completes_day])
    return lines

func _show_heroes(armies: Dictionary, faction_id: int) -> void:
    var lines := PackedStringArray()
    action.text = "Show on Map"
    var mobile := false
    var active: Dictionary = state.selected_army(faction_id)
    for army_id: int in armies:
        var army: Dictionary = armies[army_id]
        var remaining := Movement.army_remaining(army)
        var tile: Vector2i = army.tile
        lines.append("Army %d · Tile %d, %d · %s MP · %d / %d leadership" % [
            army_id, tile.x + 1, tile.y + 1, remaining / float(Movement.UNITS_PER_POINT),
            Movement.leadership_used(army.troops), state.leadership(army),
        ])
        for hero: Dictionary in army.heroes:
            _add_hero_target(hero, tile, army_id)
            if army == active and hero == army.heroes.front():
                targets.select(targets.item_count - 1)
            lines.append(_hero_progress(hero))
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
        mobile = mobile or state.army_can_move(state.player, army_id)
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
        _show_selected_location()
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
    var armies: Dictionary = state.factions[state.player].armies
    var ids := armies.keys()
    var active := ids.find(armies.find_key(state.selected_army(state.player)))
    for offset in range(1, ids.size() + 1):
        var army_id: int = ids[(active + offset) % ids.size()]
        if state.army_can_move(state.player, army_id):
            army_selected.emit(army_id)
            return
