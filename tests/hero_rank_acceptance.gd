extends RefCounted

## The rank on the hero screen and the list of earned and coming bonuses behind it (#733).
const Game = preload("res://scripts/core/game_state.gd")
const Gains = preload("res://tests/gains_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var hero: Dictionary = Game.Heroes.create(1, "Warlord", "Aldric")
    check.call(HeroRankSheet.together(hero).is_empty(), "no rank, no bonuses")
    hero.level = 20
    check.call(Array(HeroRankSheet.together(hero)) == [
        "+85% leadership", "+75% troop attack", "+25% troop attack against settlements", "+25% troop defense",
        "First strike: enemies deal no damage in the first round"],
        "equal bonuses of several ranks are added up: %s" % [HeroRankSheet.together(hero)])
    for hero_class: String in Game.Heroes.MILESTONES:
        var known := Game.Heroes.create(2, hero_class, "X")
        for level: int in Game.Heroes.MILESTONES[hero_class]:
            var before := HeroRankSheet.together(known)
            known.level = level
            var kinds: Dictionary = HeroRankSheet.SUMS
            var expected := []
            for key: String in kinds:
                var sum: float = Game.Heroes.milestone_bonus(known, key) * kinds[key][1]
                if sum > 0.0:
                    expected.append(kinds[key][0] % roundi(sum))
            check.call(expected.all(func(line: String) -> bool: return HeroRankSheet.together(known).has(line)),
                "%s, level %d: the sums are the engine's" % [hero_class, level])
            check.call(HeroRankSheet.together(known) != before, "%s: the rank of level %d changes the bonuses" % [hero_class, level])
    var previous := tree.root.size
    for window: Vector2i in [Vector2i(390, 844), Vector2i(320, 568), Vector2i(844, 390)]:
        tree.root.size = window
        var instance = await Gains.campaign(tree)
        var shown: Dictionary = instance.state.selected_army(1).heroes[0]
        shown.level = 10
        instance._open_hero()
        for frame in 4:
            await tree.process_frame
        var panel = instance.troop_panel
        var button: Button = panel.rank_button
        check.call(button.is_visible_in_tree() and button.size.y + 0.5 >= UiStyle.touch_px(button) and panel.card_class.text == "Warlord · General"
            and panel.rank_sign.rank == 2, "the hero screen shows the rank as a touch target at %s" % window)
        button.pressed.emit()
        for frame in 4:
            await tree.process_frame
        var sheet: HeroRankSheet = panel.rank_sheet
        var said := "\n".join(sheet.visible_text())
        check.call(sheet.visible and panel.open_question() == sheet and said.contains("+15% leadership\n+25% troop attack")
            and said.contains("Captain · +15% leadership and +10% troop attack · Earned at level 5") and said.contains("Field Marshal · +40% leadership, +20% troop attack and +10% troop defense · Comes at level 15"),
            "the window lists the bonuses now, the earned and the coming ranks at %s" % window)
        var colors := []
        for row: Node in sheet.rows.get_children():
            if row.has_meta("earned"):
                var words: Label = row.find_children("*", "Label", true, false).front()
                colors.append([row.get_meta("earned"), words.get_theme_color("font_color") == RealmUi.TEXT])
        check.call(colors == [[true, true], [true, true], [false, false], [false, false]], "only the coming ranks are greyed")
        check.call(sheet.size.x <= panel.get_viewport_rect().size.x and sheet.size.y <= panel.get_viewport_rect().size.y, "the window fits at %s" % window)
        tree.root.size = Vector2i(window.y, window.x)  # the phone is turned with the list open
        for frame in 8:
            await tree.process_frame
        var screen: Vector2 = panel.get_viewport_rect().size
        var close := Rect2(Vector2(sheet.position) + sheet.get_ok_button().global_position, sheet.get_ok_button().size)
        check.call(sheet.visible and Rect2(Vector2.ZERO, screen).encloses(close), "Close stays on the turned screen from %s: %s in %s" % [window, close, screen])
        check.call(sheet.position.y >= sheet.get_theme_constant("title_height"), "and so does the title: %d" % sheet.position.y)
        sheet.get_ok_button().pressed.emit()
        sheet.hide()
        instance.queue_free()
        await tree.process_frame
    tree.root.size = previous
    await tree.process_frame
