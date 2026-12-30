extends RefCounted

## The New Campaign choices (issue #609): what the player picked, how it is remembered and how it becomes engine seats.
## One player against one to five computer rivals, or two players sharing the device (Hot Seat, #807) with a computer in
## every other seat of the map; all kingdoms are Human.

const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const PREFERENCE_PATH := "user://preferences.cfg"
const SECTION := "campaign"
const DIFFICULTIES: Array[String] = ["Easy", "Normal", "Hard"]  # index = FactionSetup.AiDifficulty
const KINGDOMS: Array[String] = ["Blue", "Orange"]  # index + 1 = seat
const PLAYERS: Array[String] = ["One Player", "Hot Seat"]  # index + 1 = people playing
const PLAYER_FIRST := 0
const COMPUTER_FIRST := 1  # in Hot Seat the first two mean Blue and Orange
const RANDOM_FIRST := 2

## The maps to choose from. Extra Small and Classic are drawn by hand; of the others every campaign gets a new one.
const MAPS: Array[String] = ["Extra Small", "Small", "Standard", "Large", "Classic"]
const MAPS_SHORT: Array[String] = ["XS", "Small", "Standard", "Large", "Classic"]  # five in a row on a phone
const MAP_SCENARIOS: Array[String] = [GameState.EXTRA_SMALL, GameState.SEEDED_SMALL, GameState.STANDARD, GameState.LARGE,
    GameState.CLASSIC]
const SEED_ATTEMPTS := 20

var map := 0
var players := 1
var difficulty: int = FactionSetup.AiDifficulty.NORMAL
var kingdom := 1
var first_turn := PLAYER_FIRST

static func load_saved(path := PREFERENCE_PATH) -> RefCounted:
    var choices := new()
    var config := ConfigFile.new()
    if config.load(path) == OK:
        choices.map = _choice(config, "map", choices.map, 0, MAPS.size() - 1)
        choices.players = _choice(config, "players", choices.players, 1, PLAYERS.size())
        choices.difficulty = _choice(config, "difficulty", choices.difficulty, 0, 2)
        choices.kingdom = _choice(config, "kingdom", choices.kingdom, 1, 2)
        choices.first_turn = _choice(config, "first_turn", choices.first_turn, 0, 2)
    return choices

static func _choice(config: ConfigFile, key: String, fallback: int, low: int, high: int) -> int:
    var value: Variant = config.get_value(SECTION, key, fallback)
    return value if value is int and value >= low and value <= high else fallback

func save(path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)  # keeps the other preferences
    config.set_value(SECTION, "map", map)
    config.set_value(SECTION, "players", players)
    config.set_value(SECTION, "difficulty", difficulty)
    config.set_value(SECTION, "kingdom", kingdom)
    config.set_value(SECTION, "first_turn", first_turn)
    config.save(path)

func rival() -> int:
    return 3 - kingdom

func hot_seat() -> bool:
    return players > 1

## The seats people play. In Hot Seat they start on opposite sides of the map (#915): the larger maps number their
## seats clockwise, so the seat across from Blue's is half the way round.
func people() -> Array[int]:
    if not hot_seat():
        return [kingdom]
    return [1, 1 + floori(kingdoms_on(map) / 2.0)]

func computer_rivals() -> int:
    return kingdoms_on(map) - players

func seats() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var colors: Array = FactionSetup.COLORS.keys().slice(0, kingdoms_on(map))  # Blue and Orange come first
    if hot_seat():
        colors.erase("Orange")
        colors.insert(people()[1] - 1, "Orange")  # the second player is Orange in any seat
    for color: String in colors:
        result.append({"color": color, "civilization": "Human", "ai_difficulty": difficulty})
    for seat: int in people():
        result[seat - 1].erase("ai_difficulty")
    return result

static func kingdoms_on(map_index: int) -> int:
    return GameState.SCENARIOS[MAP_SCENARIOS[map_index]].FACTION_COUNT

## "40 × 40 squares, one rival. A new map every time."
static func map_note(map_index: int, people := 1) -> String:
    var land: Vector2i = GameState.SCENARIOS[MAP_SCENARIOS[map_index]].MAP_SIZE
    var rivals := kingdoms_on(map_index) - people
    var note := TranslationServer.translate("%d × %d squares, no computer rivals.") % [land.x, land.y] if rivals == 0 \
        else TranslationServer.translate("%d × %d squares, one rival.") % [land.x, land.y] if rivals == 1 \
        else TranslationServer.translate("%d × %d squares, %d computer rivals.") % [land.x, land.y, rivals] if people > 1 \
        else TranslationServer.translate("%d × %d squares, %d rivals.") % [land.x, land.y, rivals]
    if map_index == 0:
        return note
    return "%s %s" % [note, TranslationServer.translate("The same land every time." if MAP_SCENARIOS[map_index] == GameState.CLASSIC
        else "A new map every time.")]

## "6 warlords · 24 neutral cities": everyone who starts with a kingdom, and the cities that nobody holds yet.
static func map_count(map_index: int) -> String:
    var cities: int = GameState.SCENARIOS[MAP_SCENARIOS[map_index]].NEUTRAL_CITIES
    return "%s · %s" % [TranslationServer.translate("%d warlords") % kingdoms_on(map_index),
        TranslationServer.translate("no neutral cities") if cities == 0 else TranslationServer.translate("%d neutral cities") % cities]

## The campaign these choices describe, or null when none could be made.
func create() -> GameState:
    var game := _create()
    if game != null:
        game.campaign_id = randi_range(1, 2147483647)
    return game

func _create() -> GameState:
    var first := starting_seat()
    if map == 0:
        var fixed := GameState.new()
        return fixed if fixed.reset(first, MAP_SCENARIOS[map], seats()) else null
    for attempt in SEED_ATTEMPTS:
        var game := GameState.new(1, randi_range(1, 2147483647))
        if game.reset(first, MAP_SCENARIOS[map], seats()):
            return game
    return null

## The seat that opens. Random is settled here, once per campaign.
func starting_seat() -> int:
    match first_turn:
        COMPUTER_FIRST: return people()[1] if hot_seat() else rival()
        RANDOM_FIRST: return randi_range(1, kingdoms_on(map))
    return 1 if hot_seat() else kingdom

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
        TranslationServer.translate(DIFFICULTIES[rivals.max()]), state.faction_label(seat)]
