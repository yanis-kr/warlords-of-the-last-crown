extends RefCounted

## A finger that starts anywhere on a page scrolls it (#719). A control that keeps the touch for itself makes the page
## stand still, and only a real phone shows it: with a mouse the wheel still works.
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Items = preload("res://tests/hero_items_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 664))
    var screens := {
        "hero": func(main) -> void: main._open_troops(),
        "city": func(main) -> void: main._open_city_from_map(main.state.selected_army(main.state.player).tile, 0),
        "build": func(main) -> void: main._open_city_from_map(main.state.selected_army(main.state.player).tile, 1),
        "recruit": func(main) -> void: main._open_city_from_map(main.state.selected_army(main.state.player).tile, 2),
        "tavern": func(main) -> void: main._open_city_from_map(main.state.selected_army(main.state.player).tile, 3),
        "kingdom": func(main) -> void: main._open_kingdom(),
        "journal": func(main) -> void: main._open_report_history(),
        "campaign menu": func(main) -> void: main._open_campaign_menu(),
    }
    for title: String in ["setup", "settings", "how_to", "guide", "topic", "legend"]:
        screens["start: " + title] = func(main) -> void:
            main._open_main_menu()
            if title == "setup":
                main.start_menu.open_setup("", true)
            else:
                main.start_menu._show(title)
    for title: String in screens:
        var main = await Exchange._campaign(tree)
        screens[title].call(main)
        await Exchange._settle(tree)
        var found := blockers(main)
        check.call(found.is_empty(), "%s: a finger drag scrolls wherever it starts: %s" % [title, found])
        main.free()
    await _hero_card(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

## The button on the hero card and the card itself each have their own tap.
static func _hero_card(check: Callable, tree: SceneTree) -> void:
    var main = await Exchange._campaign(tree)
    main._open_city_from_map(main.state.selected_army(main.state.player).tile, 0)
    await Exchange._settle(tree)
    var tabs = main.settlement_management.hero_tabs
    var scroll: Node = tabs
    while not scroll is ScrollContainer:
        scroll = scroll.get_parent()
    var transfers := [0]
    for connection: Dictionary in tabs.transfer_pressed.get_connections():
        tabs.transfer_pressed.disconnect(connection.callable)  # stay on this screen
    tabs.transfer_pressed.connect(func() -> void: transfers[0] += 1)
    (scroll as ScrollContainer).ensure_control_visible(tabs.card)
    await Exchange._settle(tree)
    var before: bool = tabs.details_open
    await Items._tap(tree, tabs.transfer_button)
    check.call(transfers[0] == 1 and tabs.details_open == before, "Transfer troops leaves the hero's details as they are")
    await Items._tap(tree, tabs.card_portrait)
    check.call(tabs.details_open != before, "a tap on the hero card opens or closes the details once")
    main.free()

## The controls on screen that keep a drag from the page they are on. A slider needs its own drag.
static func blockers(root: Node) -> Array[String]:
    var found: Array[String] = []
    for scroll: ScrollContainer in root.find_children("*", "ScrollContainer", true, false):
        if not scroll.is_visible_in_tree():
            continue
        for control: Control in scroll.find_children("*", "Control", true, false):
            if control.is_visible_in_tree() and control.mouse_filter == Control.MOUSE_FILTER_STOP \
                    and not control is Slider and not control is ScrollBar:
                found.append("%s (%s) in %s" % [control.name, control.get_class(), control.get_parent().name])
    return found
