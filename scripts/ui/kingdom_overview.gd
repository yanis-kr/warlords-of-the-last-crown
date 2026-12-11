extends CenterContainer

signal recruitment_requested(tile: Vector2i)
signal construction_requested(capital: Dictionary)
signal tavern_requested(tile: Vector2i)
signal army_selected(army_id: int)
signal finished

const Construction = preload("res://scripts/core/construction.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Production = preload("res://scripts/core/production.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Heroes = preload("res://scripts/core/heroes.gd")

enum Tab { RECRUITMENT, SETTLEMENTS, HEROES }

var state
var history_faction := 0
var tabs: TabBar
var heading: Label
var details: Label
var targets: OptionButton
var action: Button
var next_army: Button
var tavern: Button
var done: Button

func _ready() -> void:
    var box := VBoxContainer.new()
    box.custom_minimum_size.x = 440
    box.add_theme_constant_override("separation", 8)
    add_child(box)
    heading = Label.new()
    box.add_child(heading)
    tabs = TabBar.new()
    for title in ["Recruitment", "Settlements", "Heroes"]:
        tabs.add_tab(title)
    box.add_child(tabs)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size.y = 165
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    details = Label.new()
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(details)
    targets = OptionButton.new()
    targets.custom_minimum_size.y = 44
    box.add_child(targets)
    var actions := HBoxContainer.new()
    box.add_child(actions)
    action = _button(actions, "Recruit", _perform_action)
    next_army = _button(actions, "Next Available Army", _next_available)
    tavern = _button(actions, "Tavern", _open_tavern)
    done = _button(actions, "Done", func() -> void: finished.emit())
    tabs.tab_changed.connect(func(_tab: int) -> void: _refresh())
    targets.item_selected.connect(func(_index: int) -> void: _update_tavern_action())

func open(game_state, finished_faction := 0) -> void:
    state = game_state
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
    if history_faction != 0:
        var victor: Dictionary = state.factions[history_faction]
        heading.text = "%s hero histories" % victor.civilization
        targets.clear()
        _show_heroes(victor.armies, history_faction)
        targets.hide()
        action.hide()
        next_army.hide()
        tavern.hide()
        return
    action.show()
    var capitals: Array = state.owned_settlements(state.player)
    var faction: Dictionary = state.factions[state.player]
    var army_count := 0
    for army: Dictionary in faction.armies.values():
        army_count += army.heroes.size()
    heading.text = "%s · %d gold · %d gold/day\n%d %s · %d / %d heroes" % [
        faction.civilization, faction.gold, state.daily_income(state.player), capitals.size(),
        "settlement" if capitals.size() == 1 else "settlements", army_count, state.MAX_HEROES,
    ]
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    heading.text += "\nMap fragments: %d / %d" % [
        state.fragment_count(state.player), state.Scenario.FRAGMENT_SITES.size(),
    ]
    if state.terrain.has(burial):
        heading.text += "  |  Burial site: %d, %d" % [burial.x + 1, burial.y + 1]
    targets.clear()
    if tabs.current_tab == Tab.HEROES:
        _show_heroes(faction.armies, state.player)
    else:
        _show_capitals(capitals)
    action.disabled = targets.item_count == 0
    targets.visible = not action.disabled
    next_army.visible = tabs.current_tab == Tab.HEROES
    _update_tavern_action()

func _update_tavern_action() -> void:
    tavern.visible = tabs.current_tab == Tab.SETTLEMENTS and targets.selected >= 0
    if tavern.visible:
        var capital: Dictionary = targets.get_selected_metadata()
        tavern.disabled = not capital.buildings.has("Tavern")

func _open_tavern() -> void:
    if targets.selected >= 0:
        var capital: Dictionary = targets.get_selected_metadata()
        tavern_requested.emit(capital.tile)

func _show_capitals(capitals: Array) -> void:
    var lines := PackedStringArray()
    var totals := {}
    action.text = "Recruit" if tabs.current_tab == Tab.RECRUITMENT else "Build"
    for capital: Dictionary in capitals:
        var name: String = state.settlement_name(capital)
        targets.add_item(name)
        targets.set_item_metadata(targets.item_count - 1, capital)
        var occupation := " · Occupied" if Economy.is_occupied(capital) else ""
        lines.append("%s · %s%s" % [name, Construction.classification(capital.buildings), occupation])
        var army_id: int = state.army_id_at(state.player, capital.tile)
        var visiting := 0
        if army_id != 0:
            visiting = state.factions[state.player].armies[army_id].heroes.size()
        lines.append("Garrison · %d / %d leadership · %d visiting %s" % [
            Movement.leadership_used(capital.garrison), capital.garrison_capacity, visiting,
            "hero" if visiting == 1 else "heroes",
        ])
        if tabs.current_tab == Tab.RECRUITMENT:
            if capital.production.is_empty():
                lines.append("No recruitment buildings")
            for troop: String in capital.production:
                var stock: Dictionary = capital.production[troop]
                totals[troop] = totals.get(troop, 0) + stock.reserve
                lines.append("%s · %d / %d available · %d days" % [
                    troop.capitalize(), stock.reserve, Production.LINES[troop].cap, stock.days_remaining,
                ])
        else:
            lines.append("Income · %d gold/day" % Economy.settlement_income(capital))
            lines.append(", ".join(capital.buildings))
            if capital.has("pending_construction"):
                lines.append("%s completes on Day %d" % [
                    capital.pending_construction.building, capital.pending_construction.completes_day,
                ])
            else:
                lines.append("No construction underway")
            for job in capital.get("pending_recruits", []):
                lines.append("%s arrives on Day %d" % [job.hero.name, job.completes_day])
        lines.append("")
    if not totals.is_empty():
        var available := PackedStringArray()
        for troop: String in totals:
            available.append("%d %s" % [totals[troop], troop.capitalize()])
        lines.append("Total available · %s" % ", ".join(available))
    details.text = "No controlled settlements" if lines.is_empty() else "\n".join(lines)

func _show_heroes(armies: Dictionary, faction_id: int) -> void:
    var lines := PackedStringArray()
    action.text = "Select Army"
    var mobile := false
    for army_id: int in armies:
        var army: Dictionary = armies[army_id]
        targets.add_item("Army %d" % army_id, army_id)
        if army == state.selected_army(state.player):
            targets.select(targets.item_count - 1)
        var remaining := Movement.army_remaining(army)
        var tile: Vector2i = army.tile
        lines.append("Army %d · Tile %d, %d · %s MP · %d / %d leadership" % [
            army_id, tile.x + 1, tile.y + 1, remaining / float(Movement.UNITS_PER_POINT),
            Movement.leadership_used(army.troops), state.leadership(army),
        ])
        for hero: Dictionary in army.heroes:
            lines.append("%s · %s · Level %d · Hero %d · %d XP" % [
                hero.name, hero.class, hero.level, hero.id, hero.get("experience", 0),
            ])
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
            fallen.append("%s · %s · Level %d · Hero %d" % [
                marker.hero.name, marker.hero.class, marker.hero.level, marker.hero.id,
            ])
            fallen.append_array(_hero_history_lines(marker.hero))
    if not fallen.is_empty():
        lines.append("Fallen heroes")
        lines.append_array(fallen)
    next_army.disabled = not mobile
    details.text = "\n".join(lines)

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
        army_selected.emit(targets.get_selected_id())
        return
    var capital: Dictionary = targets.get_selected_metadata()
    if tabs.current_tab == Tab.RECRUITMENT:
        recruitment_requested.emit(capital.tile)
    else:
        construction_requested.emit(capital)

func _next_available() -> void:
    for offset in range(1, targets.item_count + 1):
        var index := (targets.selected + offset) % targets.item_count
        var army_id := targets.get_item_id(index)
        if state.army_can_move(state.player, army_id):
            army_selected.emit(army_id)
            return
