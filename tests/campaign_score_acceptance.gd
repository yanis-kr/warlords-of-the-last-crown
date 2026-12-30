extends RefCounted

## The victory score (#802) and the Hall of Fame (#803): the numbers of the published design, the list and the screens.
const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Score = preload("res://scripts/core/campaign_score.gd")
const Hall = preload("res://scripts/core/hall_of_fame.gd")
const ScoreText = preload("res://scripts/ui/score_text.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Gains = preload("res://tests/gains_acceptance.gd")

## map, day, battles lost, Easy, Normal, Hard: written down by hand from the design.
const TABLE := [
    ["extra_small", 5, 1, 1700, 2550, 4250], ["extra_small", 15, 2, 1450, 2175, 3625], ["extra_small", 25, 4, 1150, 1725, 2875],
    ["seeded_small", 12, 1, 3450, 5175, 8625], ["seeded_small", 25, 3, 2950, 4425, 7375], ["seeded_small", 38, 6, 2280, 3420, 5700],
    ["standard", 18, 3, 6550, 9825, 16375], ["standard", 30, 6, 5650, 8475, 14125], ["standard", 50, 10, 4250, 6375, 10625],
    ["large", 30, 5, 13000, 19500, 32500], ["large", 50, 10, 11500, 17250, 28750], ["large", 90, 16, 8900, 13350, 22250],
    ["standard", 18, 7, 6150, 9225, 15375],
]

static func run(check: Callable, tree: SceneTree) -> void:
    _formula(check)
    _facts(check)
    _through_the_engine(check)
    _list(check)
    _file(check)
    var before := tree.root.size
    var canvas := tree.root.content_scale_size
    for css: Vector2 in [Vector2(390, 844), Vector2(390, 700), Vector2(320, 568), Vector2(844, 390)]:
        await _screens(check, tree, css)
    tree.root.size = before
    tree.root.content_scale_size = canvas

static func _entry(map: String, difficulty: int, day: int, lost: int, more := {}) -> Dictionary:
    var entry := {"scenario_id": map, "difficulty": difficulty, "day": day, "battles_lost": lost, "tracked": true, "outcome": 1,
        "rivals": 1, "color": "Blue", "campaign_id": 1, "match_seed": 1, "first_seat": 1, "seat": 1, "captured": 0,
        "lost_settlements": 0, "battles_won": 0, "heroes_defeated": 0, "artifacts_found": 0}
    entry.merge(more, true)
    return entry

static func _formula(check: Callable) -> void:
    for row: Array in TABLE:
        for difficulty in 3:
            var score: int = Score.calculate(_entry(row[0], difficulty, row[1], row[2])).score
            check.call(score == row[3 + difficulty], "%s, day %d, %d lost, difficulty %d scores %d (%d)" % [row[0], row[1], row[2], difficulty, row[3 + difficulty], score])
    var owner_win := Score.calculate(_entry("standard", 1, 18, 7))
    check.call([owner_win.map, owner_win.speed, owner_win.defeats, owner_win.rivals] == [4000, 1850, 300, 3075], "the four parts are right %s" % owner_win)
    check.call([0, 1999, 2000, 4000, 8000, 14000, 24000].map(Score.title) == ["Squire", "Squire", "Knight", "Baron", "Duke", "Regent", "Sovereign"], "titles begin at their scores")
    var sound := true
    var falling := true
    var ordered := true
    for map: String in Score.MAPS:
        for difficulty in 3:
            var most := 0
            var least := 1 << 30
            for lost in 31:
                for day in range(1, 131):
                    var found := _entry(map, difficulty, day, lost)
                    var parts := Score.calculate(found)
                    sound = sound and parts.map + parts.speed + parts.defeats + parts.rivals == parts.score \
                        and (parts.map + parts.speed + parts.defeats) * Score.DIFFICULTY_PERCENT[difficulty] % 100 == 0
                    falling = falling and Score.calculate(_entry(map, difficulty, day + 1, lost)).score <= parts.score \
                        and Score.calculate(_entry(map, difficulty, day, lost + 1)).score <= parts.score
                    most = maxi(most, parts.score)
                    least = mini(least, parts.score)
            var rule: Array = Score.MAPS[map]
            ordered = ordered and least == rule[0] * (100 + Score.DIFFICULTY_PERCENT[difficulty]) / 100 and most == least * 7 / 4
    check.call(sound, "the parts always add up, without a remainder")
    check.call(falling, "another day or lost battle never raises the score")
    check.call(ordered, "each map keeps to its lowest and highest score")
    var deeds := _entry("large", 2, 40, 3, {"captured": 90, "battles_won": 90, "heroes_defeated": 90, "artifacts_found": 90, "lost_settlements": 90})
    check.call(Score.calculate(deeds).score == Score.calculate(_entry("large", 2, 40, 3)).score, "deeds that can be repeated earn nothing")
    check.call(Score.calculate(_entry("standard", 1, 18, 0, {"tracked": false})).defeats == 0, "what an old save did not count earns nothing")

static func _won(map := Game.STANDARD, seat := 1) -> Game:
    var game := Game.new(1, 42, map)
    game.ai_difficulties = {}
    for other: int in game.factions:
        if other != seat:
            game.ai_difficulties[other] = 1
    game.winner = seat
    game.campaign_outcome = Game.CampaignOutcome.STEEL
    game.day = 18
    game._campaign_stats[seat].battles_lost = 7
    game._campaign_stats[3 - seat].battles_lost = 1
    return game

static func _facts(check: Callable) -> void:
    for seat: int in [1, 2]:
        var found := Score.facts(_won(Game.STANDARD, seat))
        check.call(not found.is_empty() and found.battles_lost == 7 and found.seat == seat and Score.calculate(found).score == 9225, "seat %d is scored with its own totals" % seat)
    for change: Callable in [
            func(game: Game) -> void: game.winner = 2,
            func(game: Game) -> void: game.campaign_outcome = Game.CampaignOutcome.DRAW; game.winner = 0,
            func(game: Game) -> void: game.campaign_outcome = Game.CampaignOutcome.ONGOING,
            func(game: Game) -> void: game.ai_difficulties.erase(2),
            func(game: Game) -> void: game.scenario_id = Game.TUTORIAL]:
        var game := _won()
        change.call(game)
        check.call(Score.facts(game).is_empty(), "no score for a defeat, a draw, a running campaign, two players or a lesson")
    for mixed: Array in [[{2: 2, 3: 0, 4: 0}, 0], [{2: 2, 3: 1, 4: 0}, 1], [{2: 2, 3: 2, 4: 1}, 1], [{2: 2, 3: 2, 4: 2}, 2]]:
        var several := _won()
        several.ai_difficulties = mixed[0]
        check.call(Score.facts(several).get("difficulty") == mixed[1], "rivals %s count as difficulty %d" % mixed)
    var kept := _won()
    kept.campaign_id = 77
    var restored := Game.new()
    check.call(restored.restore_snapshot(kept.snapshot()) and Score.facts(restored) == Score.facts(kept) and restored.campaign_id == 77, "a loaded victory has the same score")
    var old := kept.snapshot()
    old.erase("campaign_id")
    old.erase("campaign_stats")
    check.call(restored.restore_snapshot(old) and restored.campaign_id == 0 and not Score.facts(restored).tracked, "a save from before the totals and the id still loads")
    old.campaign_id = "x"
    check.call(restored.restore_snapshot(old) and restored.campaign_id == 0, "a damaged id does not refuse the save")
    var choices := Choices.new()
    var first: Game = choices.create()
    check.call(first.campaign_id > 0 and choices.create().campaign_id != first.campaign_id, "each new campaign has its own id")

static func _through_the_engine(check: Callable) -> void:
    # An empty city falls: one lost battle for its owner, and the last one ends the campaign.
    var game := Game.new(2, 711)
    game.ai_difficulties = {1: 2}
    var city: Dictionary = game.factions[1].capital
    game.factions[1].armies.clear()
    city.garrison.clear()
    city.garrison_origins.clear()
    game.selected_army(2).tile = city.tile + Vector2i.RIGHT
    game._update_scouting(2)
    game.attack_settlement(2, city.tile)
    var found := Score.facts(game)
    check.call(game.campaign_stats(1).battles_lost == 1 and found.get("outcome", 0) == Game.CampaignOutcome.STEEL
        and Score.calculate(found).score == 4375, "a conquest in the engine on day 1 against a Hard rival scores (1,000 + 500 + 250) × 2.5: %s" % found)
    var crown := Game.new(1, 5)
    crown.ai_difficulties = {2: 0}
    crown.selected_army(1).heroes[0].backpack = crown._scenario_relics.duplicate()
    crown.day = 5
    check.call(crown.forge_xs_crown(1) and crown.end_turn(1) and crown.end_turn(2) and crown.day == 6, "the Crown is forged in a day")
    check.call(crown.campaign_outcome == Game.CampaignOutcome.CROWN and Score.calculate(Score.facts(crown)).score == 1000 + 480 + 250, "a Crown victory is scored like one of Steel")

static func _list(check: Callable) -> void:
    var path := "user://test-hall-%d.json" % Time.get_ticks_usec()
    var hall: Hall = Hall.open(path)
    check.call(hall.entries.is_empty() and hall.player == "Player", "a missing file is an empty list")
    for index in 11:
        hall.enter(_entry("standard", 1, 20 + index, 0, {"campaign_id": 100 + index}), 1000 + index)
    hall.enter(_entry("extra_small", 0, 20, 0, {"campaign_id": 50}), 2000)
    check.call(hall.best(["standard"]).size() == 10 and hall.best(["standard"])[0].day == 20 and hall.best(["standard"])[9].day == 29
        and hall.best(["extra_small"]).size() == 1, "the ten best of a map are kept, other maps untouched")
    check.call(hall.enter(_entry("standard", 1, 54, 9, {"campaign_id": 200}), 1) == -1, "a result below them is not entered")
    var again: int = hall.enter(_entry("standard", 1, 25, 0, {"campaign_id": 105}), 9999)
    check.call(hall.entries.size() == 11 and hall.entries[again].finished_at == 1005, "the same ending opened again changes nothing")
    hall.rename(again, "  Bertha of the Northern Hills\n")
    var better: int = hall.enter(_entry("standard", 1, 19, 0, {"campaign_id": 105}), 9999)
    check.call(better == 0 and hall.entries.size() == 11 and hall.entries[0].player == "Bertha of the No", "a better ending of it replaces the entry and keeps the name: %s" % hall.entries[0].player)
    check.call(hall.place(0) == 1 and hall.best([], 0).size() == 1 and hall.best([], 2).is_empty(), "place and difficulty")
    var twins: Hall = Hall.open(path + "2")
    for id: int in [7, 8]:
        twins.enter(_entry("extra_small", 1, 10, 0, {"campaign_id": id}), 5)
    twins.enter(_entry("extra_small", 1, 10, 0, {"campaign_id": 0}), 5)
    twins.enter(_entry("extra_small", 1, 10, 0, {"campaign_id": 0}), 6)
    check.call(twins.entries.size() == 3, "two campaigns with equal results are two entries; one old campaign is one")
    var ties: Hall = Hall.open(path + "3")
    # Equal scores: from day 5 back the bonus for days is full.
    for row: Array in [[4, 0, true, 30], [3, 0, true, 40], [3, 0, true, 20]]:
        ties.enter(_entry("extra_small", 0, row[0], row[1], {"campaign_id": row[3]}), row[3])
    check.call(ties.entries.map(func(entry: Dictionary) -> int: return entry.campaign_id) == [20, 40, 30], "equal scores: fewer days first, then the earlier one")
    var loaded: Hall = Hall.open(path)
    check.call(loaded.entries == hall.entries and loaded.player == hall.player, "the list is the same after loading")
    for file: String in [path, path + "2", path + "3"]:
        DirAccess.remove_absolute(file)

static func _file(check: Callable) -> void:
    var path := "user://test-hall-bad-%d.json" % Time.get_ticks_usec()
    var write := func(text: String) -> void:
        var file := FileAccess.open(path, FileAccess.WRITE)
        file.store_string(text)
        file.close()
    for text: String in ["", "{\"entries\": [", "[]", "{\"entries\": 5}"]:
        write.call(text)
        var hall: Hall = Hall.open(path)
        check.call(hall.entries.is_empty() and FileAccess.file_exists(path + ".unreadable") and hall.enter(_entry("large", 1, 9, 0), 1) == 0,
            "an unreadable list is set aside and a new one begins")
        DirAccess.remove_absolute(path)
        DirAccess.remove_absolute(path + ".unreadable")
    var good := _entry("large", 1, 40, 2, {"finished_at": 5, "player": "Ann", "score": 999999})
    var wrong: Array = [7, {}, _entry("moon", 1, 4, 0), _entry("large", 9, 4, 0), _entry("large", 1, -4, 0), _entry("large", 1, 4, 0, {"tracked": "yes"}), _entry("large", 1, 4, 0, {"battles_lost": "many"})]
    write.call(JSON.stringify({"formula": 0, "player": "Ann", "entries": wrong + [good]}))
    var hall: Hall = Hall.open(path)
    check.call(hall.entries.size() == 1 and hall.entries[0].player == "Ann" and hall.entries[0].score == Score.calculate(good).score,
        "wrong entries are left out, and a stored score is calculated again from its facts")
    DirAccess.remove_absolute(path)

static func _screens(check: Callable, tree: SceneTree, css: Vector2) -> void:
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    var main = await Gains.campaign(tree)
    main.css_window_override = css
    main.hall_path = "user://test-hall-screen-%d.json" % Time.get_ticks_usec()
    var game := _won()
    main.state = game
    main.board.state = game
    main._show_finished_campaign()
    main._show_finished_campaign()  # a second build in the same frame
    for tick in 6:
        await tree.process_frame
    var screen: Rect2 = main.get_viewport_rect().grow(0.5)
    var score: Control = main.reward_choices.find_child("VictoryScore", true, false)
    var words := "\n".join(score.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
    for part: String in ["Standard map", "+4,000", "Won on day 18", "+1,850", "Battles lost: 7", "+300", "Normal rivals (×1.5)", "+3,075", "9,225", "Duke", "Player · No. 1 on this map"]:
        check.call(words.contains(part), "%s: the score shows %s" % [css, part])
    var scroll: ScrollContainer = main.reward_choices.get_node("CampaignSummaryScroll")
    var wide: Hall = Hall.open(main.hall_path)
    wide.rename(wide.find(Score.facts(game)), "W".repeat(16))
    main._show_finished_campaign()
    for tick in 6:
        await tree.process_frame
    check.call(Hall.clean_name("a\u0085b\u2028c\u202ed") == "abcd", "a name keeps no line break or change of direction")
    check.call(main.reward_choices.find_child("ScorePlace", true, false).text.contains("W".repeat(16)) and screen.encloses(main.reward_frame.get_global_rect()),
        "%s: sixteen wide letters keep the ending on the screen (got %s in %s)" % [css, main.reward_frame.get_global_rect(), screen])
    wide.rename(wide.find(Score.facts(game)), "Player")
    main._show_finished_campaign()
    for tick in 6:
        await tree.process_frame
    scroll = main.reward_choices.get_node("CampaignSummaryScroll")
    score = main.reward_choices.find_child("VictoryScore", true, false)
    var tiles: Control = scroll.find_child("CampaignSummary", true, false)
    var actions: Control = main.reward_choices.get_node("EndingActions").get_child(0)
    check.call(absf(tiles.global_position.x - actions.global_position.x) < 1.5 and absf(tiles.size.x - actions.size.x) < 1.5, "%s: the buttons are as wide as the totals" % css)
    var story: Label = main.reward_choices.get_node("VictoryNarrative")
    check.call(screen.encloses(main.reward_choices.get_global_rect()) and scroll.get_child(0).size.x <= scroll.size.x + 0.5, "%s: the ending fits the screen" % css)
    check.call(scroll.size.y >= minf(score.size.y, 40.0) and scroll.get_global_rect().position.y >= story.get_global_rect().end.y - 0.5, "%s: the score is in view" % css)
    for id: String in ["NewCampaignAfterVictory", "HallOfFameAfterVictory", "NameAfterVictory"]:
        var button: Button = main.reward_choices.find_child(id, true, false)
        check.call(screen.encloses(button.get_global_rect()) and button.size.y * UiStyle.canvas_scale(main) >= 43.5, "%s: %s can be touched" % [css, id])
    main._ask_player_name(Score.facts(game))
    await tree.process_frame
    var dialog: ConfirmationDialog = main.get_node("PlayerName")
    dialog.find_child("Name", true, false).text = "Berta"
    dialog.confirmed.emit()
    dialog.hide()
    for tick in 4:
        await tree.process_frame
    check.call(Gains.texts(main.reward_choices).contains("Berta · No. 1 on this map"), "%s: the new name is on the ending" % css)
    main.reward_choices.find_child("HallOfFameAfterVictory", true, false).pressed.emit()
    for tick in 4:
        await tree.process_frame
    var listed: String = Gains.texts(main.start_menu)
    check.call(main.start_menu.visible and listed.contains("Berta") and listed.contains("Standard · Normal") and listed.contains("Steel on day 18") and listed.contains("9,225"), "%s: the Hall of Fame lists the victory" % css)
    var body: ScrollContainer = main.start_menu.find_child("Body", true, false)
    check.call(screen.encloses(body.get_global_rect()) and body.get_child(0).size.x <= body.size.x + 0.5, "%s: the Hall of Fame fits the screen" % css)
    main.start_menu.find_child("HallMapLarge", true, false).button_pressed = true
    for tick in 4:
        await tree.process_frame
    check.call(Gains.texts(main.start_menu).contains("No victories with this choice yet."), "%s: the list is narrowed by map" % css)
    main.start_menu.find_child("Back", true, false).pressed.emit()
    for tick in 4:
        await tree.process_frame
    check.call(main.reward_panel.visible and not main.start_menu.visible and Hall.open(main.hall_path).entries.size() == 1, "%s: Back leads to the ending, still with one entry" % css)
    game.winner = 2
    main._show_finished_campaign()
    await tree.process_frame
    check.call(main.reward_choices.find_child("VictoryScore", true, false) == null and Hall.open(main.hall_path).entries.size() == 1, "%s: a defeat has no score" % css)
    DirAccess.remove_absolute(main.hall_path)
    main.queue_free()
    await tree.process_frame
