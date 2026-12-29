extends RefCounted

## The words of the rumors in the report that opens each day (#899), and the player's choice to hear them.

const PREFERENCE_PATH := "user://preferences.cfg"
const ORDINALS: Array[String] = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]

## Per kind: the next one by its ordinal, one more, several more, one fewer, several fewer, none left.
const WORDS := {
    "crown_relics": ["The %s has secured its %s Crown relic.", "The %s has secured another Crown relic and holds %d.",
        "The %s has secured %d Crown relics and holds %d.", "The %s has lost a Crown relic and holds %d.",
        "The %s has lost %d Crown relics and holds %d.", "The %s no longer holds a Crown relic."],
    "cities": ["The %s has taken its %s city.", "The %s has taken another city and holds %d.",
        "The %s has taken %d cities and holds %d.", "The %s has lost a city and holds %d.",
        "The %s has lost %d cities and holds %d.", "The %s has lost its last city."],
    "heroes": ["The %s has welcomed its %s hero.", "The %s has welcomed another hero and has %d.",
        "The %s has welcomed %d heroes and has %d.", "The %s has lost a hero and has %d left.",
        "The %s has lost %d heroes and has %d left.", "The %s has lost its last hero."],
    "obelisks": ["The %s has found its %s obelisk.", "The %s has found another obelisk and knows %d.",
        "The %s has found %d obelisks and knows %d.", "", "", ""],  # a found obelisk stays found
}

static var override := -1  # -1 = the player's saved choice, 0 = force off, 1 = force on (tests)

static func enabled(path := PREFERENCE_PATH) -> bool:
    return override == 1 if override >= 0 else saved(path)

static func saved(path := PREFERENCE_PATH) -> bool:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return true
    var value: Variant = config.get_value("rumors", "enabled", true)
    return value if value is bool else true

static func save(on: bool, path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)  # keeps the other preferences
    config.set_value("rumors", "enabled", on)
    config.save(path)

## One change as GameState.rumors reports it; `kingdom` is a name such as "Orange Kingdom".
static func line(rumor: Dictionary, kingdom: String) -> String:
    var words: Array = WORDS[rumor.kind]
    var now: int = rumor.now
    var more: int = now - rumor.before
    if more == 1:
        return _tr(words[0]) % [kingdom, _tr(ORDINALS[now - 1])] if now <= ORDINALS.size() else _tr(words[1]) % [kingdom, now]
    if more > 1:
        return _tr(words[2]) % [kingdom, more, now]
    if now == 0:
        return _tr(words[5]) % kingdom
    return _tr(words[3]) % [kingdom, now] if more == -1 else _tr(words[4]) % [kingdom, -more, now]

static func _tr(text: String) -> String:
    return TranslationServer.translate(text)
