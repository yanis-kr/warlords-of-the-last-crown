extends RefCounted

## Moving artifacts on the hero screen with real touches on a merged army: drag, tap into place, swap, hand over (#556).

const HeroSheet = preload("res://scripts/ui/hero_sheet.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")

const FINGER := 7  # Safari gives fingers arbitrary numbers

static func _touch(tree: SceneTree, at: Vector2, pressed: bool, finger := FINGER, canceled := false) -> void:
    var event := InputEventScreenTouch.new()
    event.position = tree.root.get_final_transform() * at
    event.pressed = pressed
    event.canceled = canceled
    event.index = finger
    Input.parse_input_event(event)
    Input.flush_buffered_events()

static func _slide(tree: SceneTree, at: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = FINGER
    event.position = tree.root.get_final_transform() * at
    Input.parse_input_event(event)
    Input.flush_buffered_events()

static func _settle(tree: SceneTree) -> void:
    for frame in 4:
        await tree.process_frame

## Rest for `seconds` by the clock the game uses. An engine timer also counts a slow frame from before the touch, so on a
## busy computer it can end before the finger has rested long enough, and the move is then rightly taken for a swipe.
static func _rest(tree: SceneTree, seconds: float) -> void:
    var until := Time.get_ticks_msec() + ceili(seconds * 1000.0)
    while Time.get_ticks_msec() < until:
        await tree.process_frame
    await tree.process_frame

static func _middle(control: Control) -> Vector2:
    return control.get_global_rect().get_center()

## One finger through the real input path: rest on `from`, slide to the target, let go. `hold` 0 is a swipe.
static func _drag(tree: SceneTree, from: Control, to: Control, hold := 0.4) -> void:
    var start := _middle(from)
    var end := _middle(to)
    _touch(tree, start, true)
    if hold > 0.0:
        await _rest(tree, hold)
    for step in 5:
        _slide(tree, start.lerp(end, (step + 1) / 5.0))
        await tree.process_frame
    _touch(tree, end, false)
    await _settle(tree)

static func _tap(tree: SceneTree, control: Control, hold := 0.0) -> void:
    var at := _middle(control)
    _touch(tree, at, true)
    if hold > 0.0:
        await _rest(tree, hold)
    _touch(tree, at, false)
    await _settle(tree)

static func _packed(sheet: HeroSheet, artifact_id: String) -> Button:
    for tile: Button in sheet.backpack_row.get_children():
        if tile.get_meta("artifact", "") == artifact_id:
            return tile
    return null

static func run(check: Callable, tree: SceneTree) -> void:
    var previous: Vector2i = tree.root.size
    tree.root.size = Vector2i(390, 844)
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-items-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    if instance.start_menu.visible or instance.reward_panel.visible:
        instance._hide_start_menu()
        instance._close_reward()
    var game = instance.state
    var army: Dictionary = game.selected_army(game.player)
    var mira: Dictionary = Heroes.create(game._next_hero_id, "Warden", "Mira")
    game._next_hero_id += 1
    army.heroes.append(mira)
    army.combined_number = 1
    var hero: Dictionary = army.heroes[0]
    hero.equipment = {"boots": Artifacts.BOOTS}
    hero.backpack.assign(["marching_boots", Artifacts.IRON_HELM, Artifacts.HELM])
    instance._open_hero()
    var panel = instance.troop_panel
    var sheet: HeroSheet = panel.hero_sheet
    await _settle(tree)
    check.call(sheet.slot_tiles.boots.crown.visible and not sheet.slot_tiles.helmet.crown.visible
        and sheet.slot_tiles.boots.panel.accessibility_name.ends_with("Crown relic")
        and _packed(sheet, Artifacts.HELM).has_node("CrownMark") and not _packed(sheet, Artifacts.IRON_HELM).has_node("CrownMark"),
        "Crown relics carry a crown, worn or packed; ordinary finds do not")
    await _own_items(check, tree, game, army, sheet)
    await _interrupted(check, tree, instance, army, panel)
    await _hand_over(check, tree, game, army, panel)
    await _still_page(check, tree, army, panel)
    await _sizes(check, tree, army, panel)
    instance.free()
    tree.root.size = previous
    await tree.process_frame

## Frames that take longer than the rest itself (#815): one of them must not turn a swipe into a drag, and a phone that
## is slow all the time must still lift an item.
static func _slow_frames(check: Callable, tree: SceneTree, army: Dictionary, sheet: HeroSheet) -> void:
    var before := JSON.stringify(army.heroes)
    var from := _middle(_packed(sheet, Artifacts.IRON_HELM))
    var to := _middle(sheet.slot_tiles.helmet.panel)
    _touch(tree, from, true)
    await tree.process_frame
    OS.delay_msec(400)
    _slide(tree, from + (to - from).normalized() * UiStyle.touch_px(sheet) * 0.2)  # the first step, still within the slack
    for frame in 2:
        await tree.process_frame
    var lifted: bool = sheet.drag.is_carrying()
    _slide(tree, to)
    _touch(tree, to, false)
    await _settle(tree)
    check.call(not lifted and JSON.stringify(army.heroes) == before, "one slow frame does not turn a swipe into a drag")
    _touch(tree, from, true)
    var started := Time.get_ticks_msec()
    while not sheet.drag.is_carrying() and Time.get_ticks_msec() - started < 2000:
        OS.delay_msec(200)
        await tree.process_frame
    var took := Time.get_ticks_msec() - started
    var carried: bool = sheet.drag.is_carrying()
    sheet.drag.cancel()
    _touch(tree, from, false)
    await _settle(tree)
    check.call(carried and took < 800 and JSON.stringify(army.heroes) == before,
        "at five frames a second resting still lifts the item, after %d ms" % took)

static func _own_items(check: Callable, tree: SceneTree, game, army: Dictionary, sheet: HeroSheet) -> void:
    var hero: Dictionary = army.heroes[0]
    var defense: float = Artifacts.bonus(hero, "defense_bonus")
    await _drag(tree, _packed(sheet, Artifacts.IRON_HELM), sheet.slot_tiles.helmet.panel)
    check.call(hero.equipment.get("helmet") == Artifacts.IRON_HELM and not hero.backpack.has(Artifacts.IRON_HELM)
        and is_equal_approx(Artifacts.bonus(hero, "defense_bonus"), defense + 0.03), "an item dragged to its slot is worn and counts")
    var capacity: int = game.leadership(army)
    await _drag(tree, _packed(sheet, Artifacts.HELM), sheet.slot_tiles.helmet.panel)
    check.call(hero.equipment.get("helmet") == Artifacts.HELM and hero.backpack.has(Artifacts.IRON_HELM)
        and game.leadership(army) == capacity + 10, "dropped on a worn item it takes its place, and the old one goes to the backpack")
    await _drag(tree, sheet.slot_tiles.helmet.panel, sheet.backpack_place)
    check.call(not hero.equipment.has("helmet") and hero.backpack.has(Artifacts.HELM) and game.leadership(army) == capacity,
        "a worn item dragged to the backpack is taken off and no longer counts")
    var before := JSON.stringify(army.heroes)
    await _drag(tree, _packed(sheet, Artifacts.HELM), sheet.slot_tiles.weapon.panel)
    check.call(JSON.stringify(army.heroes) == before and sheet.chosen().get("id") == Artifacts.HELM and not sheet.drag.is_carrying(),
        "an item dropped where it does not fit stays where it was")
    await _drag(tree, _packed(sheet, Artifacts.IRON_HELM), sheet.slot_tiles.helmet.panel, 0.0)
    check.call(JSON.stringify(army.heroes) == before, "a swipe that starts on an item never moves it")
    await _slow_frames(check, tree, army, sheet)
    var at := _middle(sheet.slot_tiles.helmet.panel)
    _touch(tree, _middle(_packed(sheet, Artifacts.HELM)), true)
    await _rest(tree, 0.4)
    var carried: bool = sheet.drag.is_carrying()
    _slide(tree, at)
    sheet.drag.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    _touch(tree, at, false)
    await _settle(tree)
    check.call(carried and not sheet.drag.is_carrying() and JSON.stringify(army.heroes) == before,
        "leaving the game while carrying an item puts it back")

    sheet.select_artifact("")
    await _settle(tree)
    await _tap(tree, _packed(sheet, Artifacts.IRON_HELM))
    check.call(JSON.stringify(army.heroes) == before and sheet.chosen() == {"id": Artifacts.IRON_HELM, "place": "backpack"},
        "a tap selects and moves nothing")
    await _tap(tree, sheet.slot_tiles.helmet.panel)
    check.call(hero.equipment.get("helmet") == Artifacts.IRON_HELM, "the next tap on its slot puts it there")
    await _tap(tree, sheet.slot_tiles.boots.panel, 0.4)
    check.call(sheet.chosen() == {"id": Artifacts.BOOTS, "place": "boots"} and hero.equipment.boots == Artifacts.BOOTS,
        "a slow tap is still a tap")
    await _tap(tree, sheet.backpack_place)
    check.call(not hero.equipment.has("boots") and hero.backpack.has(Artifacts.BOOTS), "a worn item goes to the tapped backpack place")
    await _tap(tree, sheet.backpack_place)
    check.call(not hero.equipment.has("boots"), "the free place does nothing without a worn item selected")
    await _tap(tree, _packed(sheet, Artifacts.BOOTS))
    await _tap(tree, _packed(sheet, Artifacts.BOOTS))
    check.call(sheet.chosen().is_empty() and hero.backpack.has(Artifacts.BOOTS), "a second tap on an item lets go of it")

## Lifting an item closes the longer card of a chosen troop; the places must not slide away from the finger (#719).
static func _still_page(check: Callable, tree: SceneTree, army: Dictionary, panel) -> void:
    var sheet: HeroSheet = panel.hero_sheet
    tree.root.size = Vector2i(375, 667)
    await _settle(tree)
    panel._army_stack_selected(army.troops.keys()[0])
    await _settle(tree)
    sheet.drag.scroll.scroll_vertical = 100000
    await _settle(tree)
    var item: Button
    for tile: Button in sheet.backpack_row.get_children().filter(func(node: Node) -> bool: return node.has_meta("artifact")):
        item = item if item != null else tile
    var card_open: bool = panel.unit_card.visible
    var place := _middle(sheet.slot_tiles.helmet.panel)
    _touch(tree, _middle(item), true)
    await _rest(tree, 0.4)
    await _settle(tree)
    check.call(card_open and sheet.drag.is_carrying() and _middle(sheet.slot_tiles.helmet.panel).is_equal_approx(place),
        "the page stands still when an item is lifted while a troop is chosen: %s, %s" % [place, _middle(sheet.slot_tiles.helmet.panel)])
    _touch(tree, _middle(item), false)
    await _settle(tree)
    check.call(not sheet.drag.is_carrying() and is_zero_approx(sheet.detail_area.custom_minimum_size.y),
        "letting go keeps no spare height")
    sheet.select_artifact("")
    tree.root.size = Vector2i(390, 844)
    await _settle(tree)

## Whatever ends a carry early, the item stays where it was and can be used again.
static func _interrupted(check: Callable, tree: SceneTree, instance, army: Dictionary, panel) -> void:
    var sheet: HeroSheet = panel.hero_sheet
    var before := JSON.stringify(army.heroes)
    for cause: String in ["a second finger", "a cancelled touch", "closing the screen"]:
        await _settle(tree)
        var from := _middle(_packed(sheet, Artifacts.HELM))
        var target := _middle(sheet.slot_tiles.helmet.panel)
        _touch(tree, from, true)
        await _rest(tree, 0.4)
        var carried: bool = sheet.drag.is_carrying()
        _slide(tree, target)
        match cause:
            "a second finger":
                _touch(tree, from, true, FINGER + 1)
                _touch(tree, from, false, FINGER + 1)
            "a cancelled touch":
                _touch(tree, target, false, FINGER, true)
            "closing the screen":
                instance._close_troops()
                await _settle(tree)
        if cause != "a cancelled touch":
            _touch(tree, target, false)
        await _settle(tree)
        if cause == "closing the screen":
            instance._open_hero()
            await _settle(tree)
        check.call(carried and not sheet.drag.is_carrying() and JSON.stringify(army.heroes) == before
            and not _packed(sheet, Artifacts.HELM).disabled and is_zero_approx(sheet.detail_area.custom_minimum_size.y), "%s puts the carried item back" % cause)
    panel.confirmation.popup_centered()
    await _settle(tree)
    _touch(tree, _middle(_packed(sheet, Artifacts.HELM)), true)
    await _rest(tree, 0.4)
    check.call(not sheet.drag.is_carrying(), "an open question keeps the items behind it still")
    _touch(tree, _middle(_packed(sheet, Artifacts.HELM)), false)
    panel.confirmation.hide()
    await _settle(tree)

static func _hand_over(check: Callable, tree: SceneTree, game, army: Dictionary, panel) -> void:
    var sheet: HeroSheet = panel.hero_sheet
    var hero: Dictionary = army.heroes[0]
    var mira: Dictionary = army.heroes[1]
    var capacity: int = game.leadership(army)
    await _drag(tree, sheet.slot_tiles.helmet.panel, panel._hero_tab_controls()[mira.id])
    check.call(mira.backpack == [Artifacts.IRON_HELM] and not hero.equipment.has("helmet") and not hero.backpack.has(Artifacts.IRON_HELM)
        and not Artifacts.bonus(hero, "defense_bonus") > 0.0 and panel.selected_hero_id == hero.id,
        "an item dragged to another hero belongs to that hero alone, and its bonus leaves with it")
    await _tap(tree, _packed(sheet, Artifacts.HELM))
    var tabs: Dictionary = panel._hero_tab_controls()
    check.call(tabs[mira.id].text.contains("Give it here") and not tabs[hero.id].text.contains("Give it here"),
        "a selected item marks the army's other hero as a place for it, and only that one")
    await _tap(tree, tabs[mira.id])
    check.call(mira.backpack == [Artifacts.IRON_HELM, Artifacts.HELM] and sheet.item_name.text.contains("Mira")
        and panel.selected_hero_id == hero.id and not panel._hero_tab_controls()[mira.id].text.contains("Give it here"),
        "a tap on the marked hero hands it over and says so")
    await _tap(tree, panel._hero_tab_controls()[mira.id])
    check.call(panel.selected_hero_id == mira.id, "with nothing selected the same tap shows that hero")
    check.call(sheet.slot_tiles.helmet.item.text == "—" and _packed(sheet, Artifacts.HELM) != null,
        "the other hero's items are shown on that hero")
    await _drag(tree, _packed(sheet, Artifacts.HELM), sheet.slot_tiles.helmet.panel)
    check.call(mira.equipment.get("helmet") == Artifacts.HELM and game.leadership(army) == capacity + 10,
        "the bonus counts again once the new owner wears it")

    # The army's leadership is full with the Helm's share: it may be neither taken off nor given away.
    army.troops = {"spearmen": game.leadership(army)}
    panel._refresh()
    await _settle(tree)
    var before := JSON.stringify(army.heroes)
    await _drag(tree, sheet.slot_tiles.helmet.panel, sheet.backpack_place)
    var refused: bool = JSON.stringify(army.heroes) == before and sheet.item_name.text.contains("the troops need its leadership. Free 10 first")
    await _drag(tree, sheet.slot_tiles.helmet.panel, panel._hero_tab_controls()[hero.id])
    check.call(refused and JSON.stringify(army.heroes) == before and sheet.item_name.text.contains("the troops need its leadership. Free 10 first"),
        "an item the troops depend on stays, with the reason")

    var path := "user://test-items-kept-%d.save" % Time.get_ticks_usec()
    var loaded: Dictionary = CampaignSave.read(path) if CampaignSave.write(game, false, path) == OK else {}
    check.call(loaded.get("error", FAILED) == OK and JSON.stringify(loaded.state.selected_army(game.player).heroes) == before,
        "a saved campaign keeps every item with its owner and slot")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func _sizes(check: Callable, tree: SceneTree, army: Dictionary, panel) -> void:
    var sheet: HeroSheet = panel.hero_sheet
    var mira: Dictionary = army.heroes[1]
    for window: Vector2i in [Vector2i(390, 844), Vector2i(375, 667)]:
        tree.root.size = window
        await _settle(tree)
        panel._select_hero(army.heroes[0].id)
        sheet._select_backpack(Artifacts.BOOTS)
        await _settle(tree)
        var scale: float = minf(float(window.x) / panel.get_viewport_rect().size.x, float(window.y) / panel.get_viewport_rect().size.y)
        var small := []
        var touched: Array = sheet.slot_tiles.values().map(func(tile: Dictionary) -> Control: return tile.panel)
        touched.append_array([_packed(sheet, Artifacts.BOOTS), sheet.backpack_place, panel.portrait_button,
            panel._hero_tab_controls()[mira.id]])
        for control: Control in touched:
            if minf(control.size.x, control.size.y) * scale < 43.5:
                small.append("%s %s" % [control.name, control.size * scale])
        check.call(small.is_empty(), "every item, place and hero is at least 44 pt at %s %s" % [window, small])
    panel.shell.content.scroll_vertical = 0
    await _settle(tree)
    sheet._select_backpack(Artifacts.BOOTS)
    await _settle(tree)
    var shown: Rect2 = panel.shell.content.get_global_rect()
    check.call(panel.shell.content.scroll_vertical == 0 and shown.encloses(sheet.detail.get_global_rect())
        and shown.encloses(sheet.slot_tiles.boots.panel.get_global_rect()) and shown.encloses(panel.army_stacks.get_global_rect())
        and shown.encloses(panel._hero_tab_controls()[mira.id].get_global_rect()),
        "on the smallest phone the heroes, the army, the slots and a selected item's text are in view without scrolling")
    # Lifting an item at the lower edge keeps the screen still; carrying it away and back to the edge scrolls.
    # Everything fits, so the backpack is pushed to the lower edge by a tall abilities text.
    panel.portrait_button.pressed.emit()
    panel.hero_facts.custom_minimum_size.y = 300
    var view: ScrollContainer = panel.shell.content
    view.scroll_vertical = 0
    await _settle(tree)
    var item := _packed(sheet, Artifacts.BOOTS)
    view.scroll_vertical = roundi(item.get_global_rect().end.y - view.get_global_rect().end.y)
    await _settle(tree)
    var held: int = view.scroll_vertical
    var from := _middle(item)
    _touch(tree, from, true)
    await _rest(tree, 0.7)
    var still: bool = sheet.drag.is_carrying() and view.scroll_vertical == held
    _slide(tree, view.get_global_rect().get_center())
    await _settle(tree)
    _slide(tree, from)
    await _rest(tree, 0.2)
    check.call(still and view.scroll_vertical > held, "only a carried item brought to the edge scrolls the screen")
    _touch(tree, from, false)
    await _settle(tree)
    army.heroes.erase(mira)
    panel._refresh()
    sheet._select_backpack(Artifacts.BOOTS)
    check.call(not panel.hero_tabs.visible and sheet._drag_targets(sheet.chosen()).size() == 1, "a hero alone has nobody to give to")
