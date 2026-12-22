extends RefCounted

enum AiDifficulty { EASY, NORMAL, HARD }

const COLORS := {
    "Blue": Color("a2ceff"),
    "Orange": Color("ffab85"),
    "Green": Color("9ee3a0"),
    "Purple": Color("d9b5fa"),
    "Yellow": Color("fff0a1"),
    "Rose": Color("ff9fbf"),
}
const CIVILIZATIONS := ["Human"]
const SAVE_CIVILIZATIONS := ["Human", "Orc"]

static func resolve(seats: Array, seat_count: int, starting_seat: int, _seed_value: int) -> Array[Dictionary]:
    if seats.size() != seat_count or starting_seat < 1 or starting_seat > seat_count:
        return []
    var used_colors := {}
    var computers := 0
    var resolved: Array[Dictionary] = []
    for index in seats.size():
        if not seats[index] is Dictionary:
            return []
        var seat: Dictionary = seats[index]
        var color: Variant = seat.get("color")
        var civilization: Variant = seat.get("civilization")
        if not color is String or not COLORS.has(color) or used_colors.has(color):
            return []
        if not civilization is String or (civilization != "Random" and civilization not in CIVILIZATIONS):
            return []
        if seat.has("ai_difficulty"):
            var difficulty: Variant = seat.ai_difficulty
            if not difficulty is int or difficulty not in AiDifficulty.values():
                return []
            computers += 1
        var settings := seat.duplicate()
        if civilization == "Random":
            settings.civilization = "Human"
        used_colors[color] = true
        resolved.append(settings)
    # Any seat may take the first turn, but someone has to play.
    return resolved if computers < seat_count else ([] as Array[Dictionary])

## Saves made before kingdoms had plain names stored "Blue Human Capital"; they now read "Blue Capital".
static func update_saved_capital_names(factions: Dictionary) -> void:
    for faction: Variant in factions.values():
        if not faction is Dictionary or not faction.get("capital") is Dictionary:
            continue
        for civilization: String in SAVE_CIVILIZATIONS:
            if str(faction.capital.get("name", "")) == "%s %s Capital" % [faction.get("color", ""), civilization]:
                faction.capital.name = "%s Capital" % faction.color
