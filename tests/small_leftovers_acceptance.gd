extends RefCounted

## #712: small things left after v0.15, on the screens where they were reported.

const GameState = preload("res://scripts/core/game_state.gd")
const Construction = preload("res://scripts/core/construction.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Menu = preload("res://tests/menu_acceptance.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Guided = preload("res://tests/guided_ui_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    for css: Vector2 in [Vector2(844, 390), Vector2(667, 375), Vector2(320, 568)]:
        await _construction_title(check, tree, css)
        await _decide_later(check, tree, css)
    for css: Vector2 in [Vector2(375, 667), Vector2(320, 568), Vector2(390, 664)]:
        await _dial_and_lists(check, tree, css)
    for css: Vector2 in [Vector2(320, 568), Vector2(375, 667), Vector2(390, 844), Vector2(844, 390), Vector2(1280, 720)]:
        await _part_of_a_stack(check, tree, css)
    await _pass_the_device(check, tree)
    await _conquered(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _construction_title(check: Callable, tree: SceneTree, css: Vector2) -> void:
    var main = await Menu._game(tree, css, GameState.EXTRA_SMALL)
    var city: Dictionary = main.state.factions[1].capital
    var cut := []
    for done: bool in [false, true]:
        for building: String in Construction.BUILDINGS:
            city.erase("pending_construction")
            city.turn_updates = {}
            if done:
                city.turn_updates.building = building
            else:
                city.pending_construction = {"building": building, "completes_day": 4}
            main.settlement_management.open(main.state, city.tile)
            await Menu._frames(tree)
            var title: Label = main.settlement_management.find_child("ConstructionStatusTitle", true, false)
            var needed: float = title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
            if not title.is_visible_in_tree() or not title.text.contains(building) or needed > title.size.x:
                cut.append([title.text, needed, title.size.x])
    check.call(cut.is_empty(), "%s: every construction title is shown in full: %s" % [css, cut])
    main.free()

static func _decide_later(check: Callable, tree: SceneTree, css: Vector2) -> void:
    var main = await Menu._game(tree, css, GameState.EXTRA_SMALL)
    var hero: Dictionary = main.state.selected_army(1).heroes[0]
    var outside := []
    for case: Array in [["Warlord", 1], ["Warlord", 4], ["Warlord", 9], ["Warlord", 14], ["Warlord", 19], ["Warden", 9], ["Warden", 19], ["Ranger", 19]]:
        var level: int = case[1]
        hero["class"] = case[0]
        for news: String in ["", "+300 XP for %s" % hero.name]:
            hero.level = level
            hero.level_options = ["leadership", "movement_bonus", "scouting"]
            main.level_news = news
            main._open_level_up(hero.id)
            await Menu._frames(tree)
            for button: Button in main.reward_choices.find_children("*", "Button", true, false):
                if not Rect2(Vector2.ZERO, main.size).encloses(button.get_global_rect()) or not main.reward_frame.get_global_rect().encloses(button.get_global_rect()):
                    outside.append([case, button.text, button.get_global_rect()])
    check.call(outside.is_empty(), "%s: every answer to a level-up is on the screen: %s" % [css, outside])
    main.free()
    await Guided._with_game(tree, css, func(game) -> void:
        var asks := func() -> bool:
            return game.reward_panel.visible and not game.reward_choices.find_children("LevelOption*", "Button", true, false).is_empty()
        check.call(await Guided._next_until(game, tree, asks), "%s: the lesson comes to a level-up" % css)
        for button: Button in game.reward_choices.find_children("*", "Button", true, false) + [game.guided_bar.continue_button, game.guided_bar.exit_button]:
            check.call(Rect2(Vector2.ZERO, game.size).encloses(button.get_global_rect()), "%s: in the lesson %s is on the screen (%s)" % [css, button.name, button.get_global_rect()]))

## The dial and the place buttons leave the Heroes and Cities lists free, however many buttons the square has.
static func _dial_and_lists(check: Callable, tree: SceneTree, css: Vector2) -> void:
    var main = await Menu._game(tree, css, GameState.LARGE)
    var game: GameState = main.state
    var gate: Vector2i = game.factions[1].capital.tile
    game.factions[1].capital.production.spearmen = {"days_remaining": 7, "reserve": 5}
    var friend: Dictionary = game.selected_army(1).duplicate(true)
    friend.heroes[0].id = 77
    var covered := []
    for more: String in ["", "hero", "loot"]:
        if more == "hero":
            game.factions[1].armies[9] = friend
        elif more == "loot":
            game.artifact_bags[gate] = ["iron_helm"]
        for open: bool in [false, true]:
            # The smallest phone has no room for the dial, four buttons and the hero's square beside the open lists.
            main.lists_minimized = open and css.x < 375.0 and not more.is_empty()
            main._on_dial_toggled(open)
            game.selected_army(1).tile = gate
            main.board.focus_region(gate, true)
            main.board.selected = true
            main._refresh()
            await Menu._frames(tree)
            for control: Control in main.place_box.get_children() + [main.dial, main.dial_toggle, main.whole_map_button]:
                for list: Control in [main.hero_column, main.city_column, main.hero_chip, main.city_chip]:
                    if control.is_visible_in_tree() and list.is_visible_in_tree() and control.get_global_rect().intersects(list.get_global_rect().grow(-0.5)):
                        covered.append([more, open, control.name, list.name])
                if control.is_visible_in_tree() and not main.map_shell.get_global_rect().encloses(control.get_global_rect()):
                    covered.append([more, open, control.name, "outside the map"])
    check.call(covered.is_empty(), "%s: the dial and its buttons cover no list: %s" % [css, covered])
    main.free()

## A chosen stack names its attack, defense and health also when only a part of it, or nothing, can go.
static func _part_of_a_stack(check: Callable, tree: SceneTree, css: Vector2) -> void:
    var main = await Menu._game(tree, css, GameState.EXTRA_SMALL)
    var game: GameState = main.state
    var army: Dictionary = game.selected_army(1)
    var id: int = game.army_id_at(1, army.tile)
    var other_id: int = Exchange._army(game, "Warden", "Mira", army.tile, {"spearmen": 1})
    var other: Dictionary = game.factions[1].armies[other_id]
    var each: int = GameState.Movement.leadership_used({"heavy_shooters": 1})
    for free: int in [2, 0]:
        Exchange._fill(army, {"heavy_shooters": 12})
        @warning_ignore("integer_division")
        Exchange._fill(other, {"heavy_shooters": game.leadership(other) / each - free})
        main._open_exchange(id, other_id)
        await Menu._frames(tree, 8)
        var panel = main.exchange_panel
        var before: Vector2 = panel.halves[0].global_position
        var limit: Dictionary = panel.moves.most(army.heroes[0].id, other.heroes[0].id, "heavy_shooters")
        panel.choose_troop(army.heroes[0].id, "heavy_shooters")
        panel.moves._drop(other.heroes[0].id, "")
        await Menu._frames(tree)
        var text: String = panel.message.text if free == 0 else panel.moves.words.text
        check.call(limit.max == free and (panel.open_question() != null) == (free > 0)
            and text.contains("more leadership for one, %d for all 12" % (each * 12) if free == 0 else "Only %d of 12 can go to Mira." % free),
            "%s: %d of 12 can go, and the screen says so: %s" % [css, free, text])
        panel.moves.question.hide()
        var lines: float = panel.message.get_line_count() * panel.message.get_line_height()
        check.call(Rect2(Vector2.ZERO, main.size).encloses(panel.message.get_global_rect()) and lines <= panel.message.size.y + 1.0,
            "%s: the whole line is on the screen (%d lines, %s)" % [css, panel.message.get_line_count(), panel.message.get_global_rect()])
        check.call(panel.halves[0].global_position.is_equal_approx(before), "%s: choosing does not move the pictures (%s to %s)" % [css, before, panel.halves[0].global_position])
        # A longer answer must not set off a scrollbar that comes and goes without end; at 320 points the engine crashed.
        for rows: int in [3, 4, 5]:
            panel.message.text = "\n".join(range(rows).map(func(row: int) -> String: return "Row %d" % row))
            await Menu._frames(tree)
        check.call(panel.message.get_line_count() == 5, "%s: the screen settles with an answer of any length" % css)
        panel.finished.emit()
    main.free()

## The "Pass to the …" screen of a shared device can be used with a keyboard and a screen reader.
static func _pass_the_device(check: Callable, tree: SceneTree) -> void:
    var main = await Menu._game(tree, Vector2(390, 844), GameState.EXTRA_SMALL)
    main._show_handoff()
    await Menu._frames(tree)
    var names: Array = main._semantic_entries().map(func(entry: Dictionary) -> String: return entry.name)
    check.call(names == ["Ready", main.handoff_save.text], "the shared-device screen lists its two buttons and nothing of the player before: %s" % [names])
    main.free()

## A rival that takes the relics together with the player's last hero has conquered the player. Nothing was forged, so the
## defeat must not say so: since #789 a forging is announced a day before.
static func _conquered(check: Callable, tree: SceneTree) -> void:
    var main = await Menu._game(tree, Vector2(390, 844), GameState.EXTRA_SMALL)
    var game: GameState = main.state
    game.ai_difficulties = {2: GameState.AiDifficulty.NORMAL}
    game.end_turn(1)
    game.selected_army(2).heroes[0].backpack = game._scenario_relics.duplicate()
    game.factions[1].armies.clear()
    for city: Dictionary in game.settlements():
        if city.owner == 1:
            city.owner = 2
    game._evaluate_victory(1)
    check.call(game.campaign_outcome == GameState.CampaignOutcome.CROWN and game.winner == 2, "the conqueror holds every relic and wins at once")
    main.board_and_controls.hide()
    main._show_finished_campaign()
    await Menu._frames(tree)
    var story: Label = main.reward_choices.get_node("VictoryNarrative")
    check.call(main.reward_choices.get_child(0).text == "Defeat" and story.text.begins_with("Your kingdom has fallen."),
        "a conquered player reads that the kingdom has fallen, not that a Crown was forged: %s" % story.text.get_slice("\n", 0))
    main.free()
