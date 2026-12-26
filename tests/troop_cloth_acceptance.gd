extends RefCounted

## #712: the soldiers' blue cloth has the color of their kingdom; the rest of the picture stays as painted.

const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const Menu = preload("res://tests/menu_acceptance.gd")
const Rounds = preload("res://tests/battle_round_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _pictures(check)
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    var main = await Menu._game(tree, Vector2(390, 844), GameState.EXTRA_SMALL)
    await _screens(check, tree, main)
    main.free()
    check.call(ArtAssets.troop_portrait("spearmen") == _painted("spearmen"), "without a game the soldiers are as painted")
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _painted(troop: String) -> Texture2D:
    return ArtAssets.texture("troop_portrait_" + troop)

static func _pictures(check: Callable) -> void:
    for color: String in FactionSetup.COLORS:
        check.call(color == "Blue" or ArtAssets.DYES.has(color), "%s has a cloth color" % color)
        for troop: String in ArtAssets.TROOP_ORDER:
            var art := ArtAssets.troop_portrait(troop, "", color)
            var changes: bool = troop == "archers" or (color != "Blue" and ArtAssets.CLOTH_FROM.has(troop))
            check.call(art == ArtAssets.troop_portrait(troop, "", color) and (art != _painted(troop)) == changes,
                "%s's %s have their own cloth only where it is painted blue, and share one picture" % [color, troop])
    check.call(ArtAssets.troop_portrait("spearmen", "Orc", "Orange") == ArtAssets.texture("troop_portrait_spearmen_orc")
        and ArtAssets.troop_portrait("spearmen", "", "") == _painted("spearmen"), "old Orc troops and neutral ones are as painted")
    var neutral := ArtAssets.troop_portrait("archers", "", "")
    var variants := {}
    for color: String in FactionSetup.COLORS:
        var portrait := ArtAssets.troop_portrait("archers", "", color)
        variants[hash(portrait.get_image().get_data())] = true
        check.call(portrait.get_size() == neutral.get_size(), "Archer proportions for " + color)
    check.call(variants.size() == FactionSetup.COLORS.size() and neutral == _painted("archers"),
        "distinct Archer cloth for every kingdom and original neutral")
    for troop: String in ArtAssets.CLOTH_FROM:
        var before := _painted(troop).get_image()
        var after := ArtAssets.troop_portrait(troop, "", "Orange").get_image()
        var cloth: int = int(before.get_height() * ArtAssets.CLOTH_FROM[troop])
        var same := true
        var deep := 0
        var left := 0
        for y in before.get_height():
            for x in before.get_width():
                var old := before.get_pixel(x, y)
                var now := after.get_pixel(x, y)
                if y < cloth:
                    same = same and old.is_equal_approx(now)
                elif old.h > 0.58 and old.h < 0.72 and old.s > 0.6 and old.v < 0.6:
                    deep += 1
                    left += int(now.b >= now.r)
        check.call(same, "the sky and the face above the %s' cloth are untouched" % troop)
        check.call(deep > 1000 and left == 0, "all deep blue cloth of the %s is orange (%d of %d left)" % [troop, left, deep])

static func _screens(check: Callable, tree: SceneTree, main) -> void:
    var game: GameState = main.state
    game.factions[1].color = "Orange"
    main.neutral_confirmation._show_pictures(["archers"])
    check.call(main.neutral_confirmation.pictures.get_child(0).texture == _painted("archers"),
        "neutral Archers keep their cloth before they join")
    game.factions[2].color = "Blue"
    var orange := ArtAssets.troop_portrait("spearmen", "", "Orange")
    check.call(orange != _painted("spearmen") and ArtAssets.troop_portrait("spearmen") == orange, "the Orange player sees orange soldiers")
    main._open_hero()
    await Menu._frames(tree)
    var shown: Array = main.find_children("*", "StackTile", true, false).filter(func(tile) -> bool: return tile.get_meta("troop", "") == "spearmen")
    check.call(not shown.is_empty() and shown.all(func(tile) -> bool: return tile.portrait == orange), "also in the army on the hero screen (%d)" % shown.size())
    main._close_troops()
    var report: Dictionary = Rounds.example().duplicate()
    for foe: int in [2, 0]:
        report.defender_faction = foe
        main._open_battle_report(report, "Defenders")
        await Menu._frames(tree)
        var tiles: Array = main.battle_report.stage._tiles
        check.call(tiles[0].spearmen.portrait == orange and tiles[1].spearmen.portrait == _painted("spearmen"),
            "in a battle each side has its own cloth (defender %d)" % foe)
    game.factions[1].color = "Blue"
    game.factions[2].color = "Orange"
    report.defender_faction = 2
    main._open_battle_report(report, "Defenders")
    await Menu._frames(tree)
    var sides: Array = main.battle_report.stage._tiles
    check.call(sides[0].spearmen.portrait == _painted("spearmen") and sides[1].spearmen.portrait == orange, "a Blue player fights orange soldiers")
    main.battle_report.hide()
    # The attack question names a kingdom by its cloth only while the player sees the square.
    var own: Vector2i = game.selected_army(1).tile
    var rival: Dictionary = game.selected_army(2)
    var home: Vector2i = rival.tile
    check.call(game.tile_visibility(1, home) != GameState.Visibility.VISIBLE and main._kingdom_seen_at(home) == "", "an army out of sight keeps its color to itself")
    for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
        if game.settlement_at(own + step).is_empty() and game.tile_visibility(1, own + step) == GameState.Visibility.VISIBLE:
            rival.tile = own + step
            check.call(main._kingdom_seen_at(rival.tile) == "Orange", "an army in sight shows it")
            rival.tile = home
            check.call(main._kingdom_seen_at(own + step) == "", "an empty square belongs to nobody")
            break
    var prediction: Dictionary = game.CombatPrediction.predict(game.selected_army(1), game.CombatPrediction.observe(
        {"tile": own, "heroes": [], "troops": {"spearmen": 5}}, 3), 3, 7, 0, false, true)
    for kingdom: String in ["Orange", ""]:
        main.attack_confirmation.enemy_kingdom = kingdom
        main.attack_confirmation.open(game.selected_army(1), "Army", prediction)
        var pictures: Array = main.attack_confirmation.enemy_cards.find_children("*", "TextureRect", true, false).map(
            func(art: TextureRect) -> Texture2D: return art.texture)
        check.call(pictures.has(orange if kingdom == "Orange" else _painted("spearmen")), "the attack question shows the defenders' cloth ('%s')" % kingdom)
    main.attack_confirmation.hide()
