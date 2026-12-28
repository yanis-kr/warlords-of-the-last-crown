extends RefCounted

const Heroes = preload("res://scripts/core/heroes.gd")
const REFRESH_DAYS := 3
const BASE_PRICE := 500
# Insertion order is part of seeded generation. These are authored characters,
# including ambiguous names, never linguistic guesses about player input.
const NAMES := {
    "Human": {
        "Alden": "male", "Mara": "female", "Rowan": "male", "Elin": "female",
        "Corin": "male", "Lysa": "female", "Gareth": "male", "Tessa": "female",
        "Cedric": "male", "Valerian": "male", "Edric": "male", "Alaric": "male",
        "Roderic": "male", "Godric": "male", "Roland": "male", "Tristan": "male",
        "Elowen": "female", "Rowena": "female", "Rosamund": "female", "Aveline": "female",
        "Osric": "male", "Emrys": "male", "Gawain": "male", "Bryn": "female",
        "Maelis": "female", "Helena": "female", "Ansel": "male", "Beatrix": "female",
        "Cerys": "female", "Lucan": "male", "Sigrid": "female", "Owyn": "male",
    },
    "Orc": {
        "Brakka": "orc", "Dorga": "orc", "Rokan": "orc", "Vesh": "orc",
        "Dren": "orc", "Korga": "orc", "Nesh": "orc", "Grath": "orc",
    },
}
const FOUNDERS := {
    "Aldric": "male", "Isolde": "female", "Berengar": "male",
    "Morwen": "female", "Hadrian": "male", "Ysolda": "female",
}
# Names no longer given to new heroes (#866); old saves can still hold them.
const RETIRED := {"Leofric": "male", "Lyanna": "female"}

# Old saves and historical UI records may only have a name and class.
static func portrait_variant(hero: Dictionary, civilization: String) -> String:
    if civilization.to_lower() == "orc":
        return "orc"
    var saved: Variant = hero.get("portrait_variant")
    if saved in ["male", "female", "orc"]:
        return saved
    var hero_name := str(hero.get("name", ""))
    if NAMES.Human.has(hero_name):
        return NAMES.Human[hero_name]
    if RETIRED.has(hero_name):
        return RETIRED[hero_name]
    var founder := hero_name.trim_suffix(" of Westmere").trim_suffix(" of Eastmere")
    if FOUNDERS.has(founder):
        return FOUNDERS[founder]
    # Uncatalogued custom names retain the original class artwork.
    return "female" if hero.get("class") == "Ranger" else "male"

static func candidates(match_seed: int, faction_id: int, civilization: String, generation: int, starting_class: String,
        previously_recruited: bool, used_names: Array[String]) -> Array[Dictionary]:
    var rng := RandomNumberGenerator.new()
    rng.seed = match_seed + faction_id * 1013 + generation * 7919
    var classes := Heroes.CLASSES.keys()
    var names: Array = NAMES[civilization].keys()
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
        var candidate := {"id": id, "class": hero_class, "name": hero_name}
        candidate.portrait_variant = portrait_variant(candidate, civilization)
        result.append(candidate)
    return result
