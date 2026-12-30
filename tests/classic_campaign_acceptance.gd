extends RefCounted

## The hand-drawn Classic map and what New Campaign says about each map (#917, TAD 4.6).

const Game = preload("res://scripts/core/game_state.gd")
const Classic = preload("res://scripts/core/classic_scenario.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const Movement = preload("res://scripts/core/movement.gd")
const SmallAcceptance = preload("res://tests/small_campaign_acceptance.gd")
const StandardAcceptance = preload("res://tests/standard_campaign_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _counts(check)
    _land(check)
    _openings(check)
    _save(check)
    StandardAcceptance.verify_crown(check, Game.CLASSIC, 5)
    StandardAcceptance.verify_steel(check, Game.CLASSIC, 6)
    await _screen(check, tree)

## The numbers on New Campaign are those of the real maps.
static func _counts(check: Callable) -> void:
    for map in Choices.MAPS.size():
        var game := Game.new(1, 42, Choices.MAP_SCENARIOS[map])
        var cities := game.hamlets.size()
        var words := "%d warlords · %s" % [game.factions.size(), "no neutral cities" if cities == 0 else "%d neutral cities" % cities]
        check.call(game.scenario_id == Choices.MAP_SCENARIOS[map] and Choices.map_count(map) == words,
            "%s says how many warlords and neutral cities it has: %s" % [Choices.MAPS[map], Choices.map_count(map)])
    check.call(Choices.map_note(4) == "80 × 120 squares. The same land every time.", "Classic is announced as a map that stays the same")

## Land, cities, roads and sites never change; the last relic, the gold and the extra treasures do.
static func _land(check: Callable) -> void:
    check.call(Classic.LAND.size() * 2 == Classic.MAP_SIZE.y and Classic.LAND.all(func(row: String) -> bool: return row.length() * 2 == Classic.MAP_SIZE.x), "the drawing is complete")
    var first := Game.new(1, 1, Game.CLASSIC)
    var burials := {}
    var fixed := true
    var drawn: Dictionary = Classic.create_map(1)
    for map_seed in range(1, 7):
        var other: Dictionary = Classic.create_map(map_seed)
        fixed = fixed and other.terrain == drawn.terrain and other.locations == drawn.locations and other.hamlets == drawn.hamlets
        burials[other.burial_tile] = true
        var played := Game.new(1, map_seed, Game.CLASSIC)
        fixed = fixed and played.terrain == first.terrain and played._towers.keys() == first._towers.keys()
    check.call(fixed and burials.size() > 2, "the Classic land is the same for every seed, but not where the last relic lies")
    check.call(first.snapshot() == Game.new(1, 1, Game.CLASSIC).snapshot(), "one seed always gives the same Classic campaign")
    var names := {}
    for city: Dictionary in first.hamlets.values():
        names[city.name] = true
    check.call(names.size() == Classic.NEUTRAL_CITIES, "every Classic city has a name of its own")
    var counts := {"fragments": 0, "improvements": 0, "camps": 0, "lesser": 0}
    var relics := []
    for site: Dictionary in first.locations.values():
        counts.fragments += int(site.get("fragment", false))
        counts.improvements += int(site.has("improvement"))
        counts.camps += int(site.has("production"))
        if site.has("artifact"):
            if Game.Artifacts.ITEMS[site.artifact].ultimate:
                relics.append(site.artifact)
            else:
                counts.lesser += 1
    relics.sort()
    var wanted := Classic.SURFACE_RELICS.duplicate()
    wanted.sort()
    check.call(relics == wanted and counts == {"fragments": 4, "improvements": 30, "camps": 7, "lesser": 24},
        "the Classic map has every relic and site: %s" % counts)

static func _openings(check: Callable) -> void:
    var game := Game.new(1, 42, Game.CLASSIC)
    for seat in range(1, Classic.FACTION_COUNT + 1):
        var home: Vector2i = game.factions[seat].capital.tile
        var near := home + Classic.FIRST_CITY
        var costs := Movement.reachable(game.terrain, home, 2048, {})
        var missed := (game.locations.keys() + game.hamlets.keys() + [game.burial_tile]).filter(func(tile: Vector2i) -> bool: return not costs.has(tile))
        check.call(missed.is_empty() and costs.get(near, 0) == 2 * Movement.UNITS_PER_POINT,
            "Classic seat %d reaches every place and has a city 2 MP away: %s" % [seat, missed])
        for other in range(1, Classic.FACTION_COUNT + 1):
            check.call(other == seat or costs.get(game.factions[other].capital.tile, 0) > Movement.allowance({}),
                "Classic seats %d and %d cannot reach each other on the first day" % [seat, other])
        var wins := 0
        for battle_seed in range(1, 5):
            wins += int(SmallAcceptance._capture_opening_hamlet(Game.new(seat, battle_seed, Game.CLASSIC), home, near))
        check.call(wins >= 3, "Classic seat %d can take its first city on day 1 (%d/4)" % [seat, wins])

static func _save(check: Callable) -> void:
    var choices := Choices.new()
    choices.map = 4
    var game: Game = choices.create()
    var path := "user://classic-save-%d.save" % Time.get_ticks_usec()
    check.call(CampaignSave.write(game, false, path) == OK, "a Classic campaign can be saved")
    var restored := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(restored.error == OK and restored.state.snapshot() == game.snapshot(), "a Classic campaign resumes as it was")

## The screen fits phones without scrolling or cut words, and the numbers follow the chosen map.
static func _screen(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    for css: Vector2i in [Vector2i(390, 844), Vector2i(390, 664), Vector2i(375, 667), Vector2i(320, 568)]:
        tree.root.size = css
        var main = load("res://scenes/main.tscn").instantiate()
        main.campaign_path = "user://classic-menu-%d.save" % Time.get_ticks_usec()
        tree.root.add_child(main)
        await tree.process_frame
        var menu = main.start_menu
        menu.preference_path = "user://classic-menu-%d.cfg" % Time.get_ticks_usec()
        menu.open_setup("Day 188 · Normal · Orange Kingdom")
        for map in Choices.MAPS.size():
            (menu.find_child("Map" + Choices.MAPS[map], true, false) as Button).button_pressed = true
            for step in 3:
                await tree.process_frame
            var body: ScrollContainer = menu.find_child("Body", true, false)
            var sheet: Control = body.get_child(0)
            check.call(menu.find_child("MapCount", true, false).text == Choices.map_count(map) and menu.choices.map == map,
                "%s at %s shows its warlords and neutral cities" % [Choices.MAPS[map], css])
            check.call(sheet.size.x <= body.size.x + 0.5 and (css.x < 375 or sheet.size.y <= body.size.y + 0.5),
                "New Campaign with %s fits %s: %s in %s" % [Choices.MAPS[map], css, sheet.size, body.size])
        var pixels: float = float(css.x) / menu.get_viewport_rect().size.x
        var low: Array = menu.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.size.y * pixels < 43.9)
        check.call(low.is_empty(), "every New Campaign button has the height of a finger at %s: %s" % [css, low])
        main.free()
    tree.root.size = window
    var picture = load("res://scripts/ui/map_preview.gd").new()
    tree.root.add_child(picture)
    var choices := Choices.new()
    choices.map = 4
    picture.open(choices, 1.0)
    var image: Image = picture.find_child("Picture", true, false).texture.get_image()
    var home: Vector2i = choices.land().factions[1].capital.tile
    check.call(image.get_size() == Classic.MAP_SIZE and image.get_pixel(0, 0).is_equal_approx(picture.LAND[Movement.Terrain.WATER])
        and not image.get_pixelv(home).is_equal_approx(picture.LAND[Movement.Terrain.WATER]), "the preview of Classic shows its land")
    choices = Choices.new()
    choices.change(1)
    picture.open(choices, 1.0)
    check.call(choices.people().is_empty() and picture.find_child("Picture", true, false) != null, "the preview works before a person has a kingdom")
    choices.change(2)
    choices.change(2)
    check.call(choices.create().ai_difficulties == {1: 0}, "and the campaign then has the players chosen since")
    picture.free()
