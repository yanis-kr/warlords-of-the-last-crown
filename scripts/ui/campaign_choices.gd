extends RefCounted

## The New Campaign choices (issue #609): what the player picked, how it is remembered and how it becomes engine seats.
## Extra Small with one human and one computer kingdom; both kingdoms are Human.

const FactionSetup = preload("res://scripts/core/faction_setup.gd")
const PREFERENCE_PATH := "user://preferences.cfg"
const SECTION := "campaign"
const DIFFICULTIES: Array[String] = ["Easy", "Normal", "Hard"]  # index = FactionSetup.AiDifficulty
const KINGDOMS: Array[String] = ["Blue", "Orange"]  # index + 1 = seat
const PLAYER_FIRST := 0
const COMPUTER_FIRST := 1
const RANDOM_FIRST := 2

var difficulty: int = FactionSetup.AiDifficulty.NORMAL
var kingdom := 1
var first_turn := PLAYER_FIRST

static func load_saved(path := PREFERENCE_PATH) -> RefCounted:
    var choices := new()
    var config := ConfigFile.new()
    if config.load(path) == OK:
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
    config.set_value(SECTION, "difficulty", difficulty)
    config.set_value(SECTION, "kingdom", kingdom)
    config.set_value(SECTION, "first_turn", first_turn)
    config.save(path)

func rival() -> int:
    return 3 - kingdom

func seats() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for color: String in KINGDOMS:
        result.append({"color": color, "civilization": "Human"})
    result[rival() - 1]["ai_difficulty"] = difficulty
    return result

## The seat that opens. Random is settled here, once per campaign.
func starting_seat() -> int:
    match first_turn:
        COMPUTER_FIRST: return rival()
        RANDOM_FIRST: return randi_range(1, 2)
    return kingdom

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
