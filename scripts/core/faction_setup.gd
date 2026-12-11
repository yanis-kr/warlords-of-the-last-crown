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
const CIVILIZATIONS := ["Human", "Orc"]

static func resolve(seats: Array, seat_count: int, starting_seat: int, seed_value: int) -> Array[Dictionary]:
    if seats.size() != seat_count or starting_seat < 1 or starting_seat > seat_count:
        return []
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var used_colors := {}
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
            if index + 1 == starting_seat or not difficulty is int or difficulty not in AiDifficulty.values():
                return []
        var settings := seat.duplicate()
        if civilization == "Random":
            settings.civilization = CIVILIZATIONS[rng.randi_range(0, CIVILIZATIONS.size() - 1)]
        used_colors[color] = true
        resolved.append(settings)
    return resolved
