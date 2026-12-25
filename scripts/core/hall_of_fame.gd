extends RefCounted

## The best victories on this device (#803), ten for each map. Each entry keeps the facts behind its score, so that a
## later formula can recalculate the whole list and never compares scores of two formulas.

const Score = preload("res://scripts/core/campaign_score.gd")
const PATH := "user://hall-of-fame.json"
const KEPT := 10
const NAME_LENGTH := 16
const DEFAULT_NAME := "Player"
const NUMBERS := ["difficulty", "day", "outcome", "rivals", "campaign_id", "match_seed", "first_seat", "seat", "finished_at",
    "captured", "lost_settlements", "battles_won", "battles_lost", "heroes_defeated", "artifacts_found"]

## The name the list was last given.
var player := DEFAULT_NAME
var entries: Array[Dictionary] = []
var _path: String

static func open(path := PATH) -> RefCounted:
    var hall := new()
    hall._path = path
    if not FileAccess.file_exists(path):
        return hall
    var parser := JSON.new()
    if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary or not parser.data.get("entries") is Array:
        DirAccess.rename_absolute(path, path + ".unreadable")  # kept for a rescue; the list starts again
        return hall
    hall.player = clean_name(str(parser.data.get("player", DEFAULT_NAME)))
    for raw: Variant in parser.data.entries:
        var entry := _read(raw)
        if not entry.is_empty():
            hall.entries.append(entry)
    hall._settle()
    return hall

static func clean_name(text: String) -> String:
    var name := ""
    for letter: String in text.strip_edges():
        var code := letter.unicode_at(0)
        # No control characters, line breaks or changes of the writing direction.
        if code >= 32 and (code < 127 or code > 159) and (code < 0x2028 or code > 0x202e) and (code < 0x2066 or code > 0x2069):
            name += letter
    name = name.left(NAME_LENGTH).strip_edges()
    return name if not name.is_empty() else DEFAULT_NAME

static func _read(raw: Variant) -> Dictionary:
    if not raw is Dictionary or not Score.MAPS.has(raw.get("scenario_id")) or not raw.get("tracked") is bool:
        return {}
    var entry := {"scenario_id": str(raw.scenario_id), "tracked": raw.tracked, "color": str(raw.get("color", "")),
        "player": clean_name(str(raw.get("player", "")))}
    for key: String in NUMBERS:
        var value: Variant = raw.get(key, 0)
        if not (value is float or value is int) or value < 0 or value > 9007199254740991.0:
            return {}
        entry[key] = int(value)
    if entry.difficulty >= Score.DIFFICULTY_PERCENT.size() or entry.day < 1:
        return {}
    entry.score = Score.calculate(entry).score
    return entry

## Enters a won campaign and saves the list. The same campaign has one entry, its best. Returns the entry's place in the
## list, or -1 when it is not among the best of its map.
func enter(facts: Dictionary, now: int) -> int:
    var entry := facts.duplicate()
    entry.finished_at = now
    entry.player = player
    entry.score = Score.calculate(entry).score
    var known := entries.find_custom(func(other: Dictionary) -> bool: return same_campaign(other, entry))
    if known >= 0:
        if not _better(entry, entries[known], false):
            return known
        entry.player = entries[known].player
        entries.remove_at(known)
    entries.append(entry)
    _settle()
    save()
    return find(entry)

func find(facts: Dictionary) -> int:
    return entries.find_custom(func(other: Dictionary) -> bool: return same_campaign(other, facts))

func rename(index: int, text: String) -> void:
    player = clean_name(text)
    entries[index].player = player
    save()

## Best first; `scenario` and `difficulty` narrow the list.
func best(scenarios: Array = [], difficulty := -1) -> Array[Dictionary]:
    return entries.filter(func(entry: Dictionary) -> bool:
        return (scenarios.is_empty() or entry.scenario_id in scenarios) and (difficulty < 0 or entry.difficulty == difficulty))

## 1 for the best entry on its map.
func place(index: int) -> int:
    return best(_same_map(entries[index].scenario_id)).find(entries[index]) + 1

static func _same_map(scenario: String) -> Array:
    return ["small", "seeded_small"] if scenario in ["small", "seeded_small"] else [scenario]

static func same_campaign(a: Dictionary, b: Dictionary) -> bool:
    if a.campaign_id > 0 or b.campaign_id > 0:
        return a.campaign_id == b.campaign_id
    return ["scenario_id", "match_seed", "first_seat", "seat", "difficulty"].all(func(key: String) -> bool: return a[key] == b[key])

static func _better(a: Dictionary, b: Dictionary, settle_ties := true) -> bool:
    for order: Array in [[b.score, a.score], [a.day, b.day], [int(b.tracked), int(a.tracked)], [a.battles_lost, b.battles_lost]]:
        if order[0] != order[1]:
            return order[0] < order[1]
    if not settle_ties:
        return false
    return [a.finished_at, a.campaign_id, a.match_seed] < [b.finished_at, b.campaign_id, b.match_seed]

func _settle() -> void:
    entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _better(a, b))
    var held := {}
    entries = entries.filter(func(entry: Dictionary) -> bool:
        var map: String = _same_map(entry.scenario_id)[0]
        held[map] = held.get(map, 0) + 1
        return held[map] <= KEPT)

func save() -> Error:
    var temporary := _path + ".tmp"
    var file := FileAccess.open(temporary, FileAccess.WRITE)
    if file == null:
        return FileAccess.get_open_error()
    file.store_string(JSON.stringify({"formula": Score.FORMULA, "player": player, "entries": entries}))
    file.flush()
    var error := file.get_error()
    file.close()
    if error == OK:
        error = DirAccess.rename_absolute(temporary, _path)
    if error != OK:
        DirAccess.remove_absolute(temporary)
    return error
