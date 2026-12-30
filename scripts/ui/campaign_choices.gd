extends RefCounted

## The New Campaign choices (issues #609, #920): who plays each kingdom, how that is remembered and how it becomes engine
## seats. Any number of kingdoms can be played by people, who share the device (Hot Seat, #807); a computer plays each of
## the others at its own difficulty. The kingdoms move in the order of their colors, Blue first.

const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const PREFERENCE_PATH := "user://preferences.cfg"
const SECTION := "campaign"
const DIFFICULTIES: Array[String] = ["Easy", "Normal", "Hard"]  # index = FactionSetup.AiDifficulty
const HUMAN := 3  # beside the three difficulties of a computer
const PLAYED_BY: Array[String] = ["AI Easy", "AI Normal", "AI Hard", "Human"]

## The maps to choose from. Extra Small and Classic are drawn by hand; of the others every campaign gets a new one.
const MAPS: Array[String] = ["Extra Small", "Small", "Standard", "Large", "Classic"]
const MAPS_SHORT: Array[String] = ["XS", "Small", "Standard", "Large", "Classic"]  # five in a row on a phone
const MAP_SCENARIOS: Array[String] = [GameState.EXTRA_SMALL, GameState.SEEDED_SMALL, GameState.STANDARD, GameState.LARGE,
    GameState.CLASSIC]
const SEED_ATTEMPTS := 20

var map := 0:
    set(value):
        var before := people().size() if not played_by.is_empty() else 0
        var resized := kingdoms_on(value) != kingdoms_on(map)
        map = value
        _land = null
        if resized and before > 1:  # other seats are far apart on a map with more or fewer kingdoms
            share(mini(before, kingdoms_on(map)))
        else:
            _keep_a_player()
var played_by: Array[int] = []  # index + 1 = seat, for the largest map; a smaller one uses the first of them
var _host := 1  # the seat that stays when share() places the other people
var _land: GameState  # the campaign map that the preview showed, waiting to be played
var _land_seats: Array[Dictionary] = []  # the players it was made for

func _init() -> void:
    played_by.resize(FactionSetup.COLORS.size())
    played_by.fill(FactionSetup.AiDifficulty.NORMAL)
    played_by[0] = HUMAN

static func load_saved(path := PREFERENCE_PATH) -> RefCounted:
    var choices := new()
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return choices
    choices.map = _choice(config, "map", choices.map, 0, MAPS.size() - 1)
    var saved: Variant = config.get_value(SECTION, "played_by", 0)
    if saved is Array and saved.size() == choices.played_by.size() \
            and saved.all(func(who: Variant) -> bool: return who is int and who >= 0 and who <= HUMAN):
        choices.played_by.assign(saved)
        choices._keep_a_player()
        if choices.people().is_empty():
            choices.played_by[0] = HUMAN
    else:  # before #920: one difficulty for all, and Blue, Orange or two people
        choices.set_rivals(_choice(config, "difficulty", FactionSetup.AiDifficulty.NORMAL, 0, 2))
        if _choice(config, "players", 1, 1, 2) == 2:
            choices.share(2)
        else:
            choices.set_people([_choice(config, "kingdom", 1, 1, 2)])
    return choices

static func _choice(config: ConfigFile, key: String, fallback: int, low: int, high: int) -> int:
    var value: Variant = config.get_value(SECTION, key, fallback)
    return value if value is int and value >= low and value <= high else fallback

func save(path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)  # keeps the other preferences
    config.set_value(SECTION, "map", map)
    config.set_value(SECTION, "played_by", played_by)
    config.save(path)

## The seats of this map that people play.
func people() -> Array[int]:
    var found: Array[int] = []
    for seat in range(1, kingdoms_on(map) + 1):
        if played_by[seat - 1] == HUMAN:
            found.append(seat)
    return found

func hot_seat() -> bool:
    return people().size() > 1

## The difficulty of each of this map's computer kingdoms.
func rival_levels() -> Array[int]:
    return played_by.slice(0, kingdoms_on(map)).filter(func(who: int) -> bool: return who != HUMAN)

## Every computer gets this difficulty; people stay.
func set_rivals(difficulty: int) -> void:
    for index in played_by.size():
        if played_by[index] != HUMAN:
            played_by[index] = difficulty

## People play exactly these seats. A seat that they leave goes to a computer as strong as the first of the others.
func set_people(seats_played: Array) -> void:
    var levels := rival_levels()
    for index in played_by.size():
        if index + 1 in seats_played:
            played_by[index] = HUMAN
        elif played_by[index] == HUMAN:
            played_by[index] = levels[0] if not levels.is_empty() else FactionSetup.AiDifficulty.NORMAL

## So many people, as far from each other as the map allows: the first keeps their kingdom and the others are spread
## evenly round it. The larger maps number their seats clockwise, so two people start in opposite corners.
func share(count: int) -> void:
    var here := people()
    if _host not in here:
        _host = here[0] if not here.is_empty() else 1
    var ring := kingdoms_on(map)
    set_people(range(count).map(func(index: int) -> int: return 1 + (_host - 1 + floori(index * ring / float(count))) % ring))

## The next answer to who plays this kingdom: Human, then the computer from Easy to Hard.
func change(seat: int) -> void:
    played_by[seat - 1] = (played_by[seat - 1] + 1) % (HUMAN + 1)

## On a map without the kingdom that a person played, that person plays Blue.
func _keep_a_player() -> void:
    if played_by.is_empty() or not people().is_empty():
        return
    var beyond := played_by.find(HUMAN)
    if beyond >= 0:
        played_by[beyond] = played_by[0]
        played_by[0] = HUMAN

func seats() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for index in kingdoms_on(map):
        var seat := {"color": FactionSetup.COLORS.keys()[index], "civilization": "Human"}
        if played_by[index] != HUMAN:
            seat.ai_difficulty = played_by[index]
        result.append(seat)
    return result

static func kingdoms_on(map_index: int) -> int:
    return GameState.SCENARIOS[MAP_SCENARIOS[map_index]].FACTION_COUNT

## "40 × 40 squares. A new map every time."
static func map_note(map_index: int) -> String:
    var land_size: Vector2i = GameState.SCENARIOS[MAP_SCENARIOS[map_index]].MAP_SIZE
    return "%s %s" % [TranslationServer.translate("%d × %d squares.") % [land_size.x, land_size.y],
        TranslationServer.translate("The same land every time." if is_drawn(map_index) else "A new map every time.")]

## Drawn by hand, so it is the same in every campaign.
static func is_drawn(map_index: int) -> bool:
    return MAP_SCENARIOS[map_index] in [GameState.EXTRA_SMALL, GameState.CLASSIC]

## "6 warlords · 24 neutral cities": everyone who starts with a kingdom, and the cities that nobody holds yet.
static func map_count(map_index: int) -> String:
    var cities: int = GameState.SCENARIOS[MAP_SCENARIOS[map_index]].NEUTRAL_CITIES
    return "%s · %s" % [TranslationServer.translate("%d warlords") % kingdoms_on(map_index),
        TranslationServer.translate("no neutral cities") if cities == 0 else TranslationServer.translate("%d neutral cities") % cities]

## The campaign these choices describe, or null when none could be made. Every call makes a new one.
func create() -> GameState:
    if people().is_empty():
        return null
    var game := land()
    _land = null
    # Making a large map takes seconds: only once, unless the players changed after the preview.
    if game == null or (_land_seats != seats() and not game.reset(1, MAP_SCENARIOS[map], seats())):
        return null
    game.campaign_id = randi_range(1, 2147483647)
    return game

## The map that the next campaign will use, to look at before it starts. A new one after create() or another map size.
func land() -> GameState:
    if _land == null:
        var players := seats()
        if people().is_empty():
            players[0].erase("ai_difficulty")  # the land is the same whoever plays; create() seats the real players
        for attempt in SEED_ATTEMPTS:
            var game := GameState.new(1, 1 if map == 0 else randi_range(1, 2147483647))
            if game.reset(1, MAP_SCENARIOS[map], players):
                _land = game
                _land_seats = players
                break
    return _land

## The seat played on this device, or 0 when every seat is (or more than one is).
static func local_seat(state) -> int:
    var found := 0
    for faction_id: int in state.factions:
        if not state.ai_difficulties.has(faction_id):
            if found != 0:
                return 0
            found = faction_id
    return found

## "Day 8 · Normal · Blue Kingdom" for the Continue button and the replace-save question.
static func describe(state) -> String:
    var seat := local_seat(state)
    if seat == 0:
        return TranslationServer.translate("Day %d · Shared device") % state.day
    var rivals: Array = state.ai_difficulties.values()
    return "%s · %s · %s" % [TranslationServer.translate("Day %d") % state.day,
        TranslationServer.translate(DIFFICULTIES[rivals[0]] if rivals.min() == rivals.max() else "Mixed rivals"), state.faction_label(seat)]
