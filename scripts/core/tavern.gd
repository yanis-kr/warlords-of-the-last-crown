extends RefCounted

const Heroes = preload("res://scripts/core/heroes.gd")
const REFRESH_DAYS := 3
const BASE_PRICE := 500
const NAMES := {
    "Human": ["Alden", "Mara", "Rowan", "Elin", "Corin", "Lysa", "Gareth", "Tessa",
        "Cedric", "Valerian", "Edric", "Alaric", "Roderic", "Godric", "Roland", "Tristan",
        "Elowen", "Rowena", "Lyanna", "Aveline", "Osric", "Emrys", "Gawain", "Bryn",
        "Maelis", "Helena", "Ansel", "Beatrix", "Cerys", "Leofric", "Sigrid", "Owyn"],
    "Orc": ["Brakka", "Dorga", "Rokan", "Vesh", "Dren", "Korga", "Nesh", "Grath"],
}

static func candidates(match_seed: int, faction_id: int, civilization: String, generation: int, starting_class: String,
        previously_recruited: bool, used_names: Array[String]) -> Array[Dictionary]:
    var rng := RandomNumberGenerator.new()
    rng.seed = match_seed + faction_id * 1013 + generation * 7919
    var classes := Heroes.CLASSES.keys()
    var names: Array = NAMES[civilization].duplicate()
    for hero_name: String in used_names:
        names.erase(hero_name)
    if not previously_recruited:
        classes.erase(starting_class)
    var result: Array[Dictionary] = []
    for i in range(2):
        var class_index := rng.randi_range(0, classes.size() - 1)
        var hero_class: String = classes[class_index]
        if not previously_recruited:
            classes.remove_at(class_index)
        var id := generation * 2 + i + 1
        var hero_name := "Candidate %d" % id
        if not names.is_empty():
            hero_name = names.pop_at(rng.randi_range(0, names.size() - 1))
        result.append({"id": id, "class": hero_class, "name": hero_name})
    return result
