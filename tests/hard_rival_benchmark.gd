extends SceneTree
## How a computer rival grows on its own on a generated Small map: the other kingdom only ends its
## turns behind a garrison too strong to storm.
## Prints one row per campaign with the day of each city, and what is owned and left on days 10, 18 and 25.
## Arguments after --: difficulty name, first seed, number of seeds, and "trace" for one line per day.
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const COLORS := ["Blue", "Orange", "Purple", "Green", "Rose", "Yellow"]
const LAST_DAY := 25

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var difficulty: int = Game.AiDifficulty[args[0]] if args.size() > 0 else Game.AiDifficulty.HARD
    var first := int(args[1]) if args.size() > 1 else 101
    var count := int(args[2]) if args.size() > 2 else 10
    for seed_value in range(first, first + count):
        _campaign(seed_value, difficulty, args.has("trace"))
    quit()

func _campaign(seed_value: int, difficulty: int, trace: bool) -> void:
    var game := Game.new(1, seed_value)
    if not game.reset(1, Game.SEEDED_SMALL, [{"color": "Blue", "civilization": "Human"},
            {"color": "Orange", "civilization": "Human", "ai_difficulty": difficulty}]):
        printerr("setup failed")
        quit(1)
        return
    var capital: Dictionary = game.factions[1].capital
    capital.garrison = {"spearmen": 600}
    capital.garrison_origins = Game.TroopRoster.from_counts(capital.garrison, "Human")
    var cities := []
    var marks := {}
    while game.day <= LAST_DAY and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
        var day := game.day
        if game.player == 1:
            game.end_turn(1)
            continue
        var moves := []
        AI.play_turn(game, func(kind: String, data: Dictionary) -> void:
            moves.append("%s>%s" % [data.from, data.to] if kind == "move" else "ATTACK %s %s" % [data.target, data.tile]))
        while _cities(game) > cities.size() + 1:
            cities.append(day)
        if trace:
            var armies := []
            for army: Dictionary in game.factions[2].armies.values():
                armies.append("%s lead %d/%d lvl %s %s" % [army.tile, Game.Movement.leadership_used(army.troops), game.leadership(army),
                    army.heroes.map(func(hero: Dictionary) -> int: return hero.level), army.troops])
            print("  day %d gold %d %s\n      %s\n      home %s %s" % [day, game.factions[2].gold, armies, moves,
                game.factions[2].capital.garrison, game.factions[2].capital.buildings])
        if day in [10, 18, 25]:
            marks[day] = _mark(game)
    if trace:
        for tile: Vector2i in game.locations:
            if tile.y >= 20 and game.locations[tile].has("chest"):
                print("  left: chest %s known %s guarded by %s, capital %s" % [tile, game.scouted_landmarks(2).has(tile),
                    game.locations[tile].get("protected_by", []), game.factions[2].capital.tile])
    print("ROW seed %d cities on days %s %s" % [seed_value, cities, marks])

func _cities(game: Game) -> int:
    return game.settlements().filter(func(city: Dictionary) -> bool: return city.owner == 2).size()

func _mark(game: Game) -> String:
    var best := 0
    var level := 0
    var total := 0
    for army: Dictionary in game.factions[2].armies.values():
        var used: int = Game.Movement.leadership_used(army.troops)
        total += used
        best = maxi(best, used)
        for hero: Dictionary in army.heroes:
            level = maxi(level, hero.level)
    # Sites left within 15 squares of its capital.
    var home: Vector2i = game.factions[2].capital.tile
    var left := {}
    for tile: Vector2i in game.locations:
        if maxi(absi(tile.x - home.x), absi(tile.y - home.y)) > 15:
            continue
        var kind := "chest" if game.locations[tile].has("chest") else "artifact" if game.locations[tile].has("artifact") else ""
        if kind != "":
            left[kind] = left.get(kind, 0) + 1
    return "cities %d heroes %d best army %d of %d level %d gold %d left %s" % [_cities(game),
        game.active_hero_count(2), best, total, level, game.factions[2].gold, left]
