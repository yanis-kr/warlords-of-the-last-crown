extends RefCounted

## One autosave and three manual slots for this device (#830). Each is a complete, self-contained CampaignSave, so no
## index needs to commit alongside it. Only one previous verified generation is kept per slot.
const Save = preload("res://scripts/core/campaign_save.gd")
const Game = preload("res://scripts/core/game_state.gd")
const BACKUP := ".previous"

const MANUAL_SLOTS := 3

static func auto_path(root: String) -> String:
    return root + ".auto"

## Slot 1 is the one save of released versions, in its old place.
static func slot_path(root: String, number: int) -> String:
    return root if number == 1 else "%s.%d" % [root, number]

static func paths(root: String) -> Array[String]:
    var result: Array[String] = [auto_path(root)]
    for number in range(1, MANUAL_SLOTS + 1):
        result.append(slot_path(root, number))
    return result

static func any_exists(root: String) -> bool:
    return paths(root).any(exists)

static func exists(path: String) -> bool:
    return FileAccess.file_exists(path) or FileAccess.file_exists(path + BACKUP)

static func read(path: String) -> Dictionary:
    var current := Save.read(path)
    # Unsupported campaign content is intentional. Do not silently load a different generation.
    if current.get("incompatible_campaign", false):
        return current
    if current.error != OK and FileAccess.file_exists(path + BACKUP):
        var prior := Save.read(path + BACKUP)
        if prior.error == OK:
            prior.recovered = true
            return prior
    return current

static func write(state: Game, handoff: bool, path: String, stamp := 0) -> Error:
    # Do not rotate a damaged file over the last good generation.
    if FileAccess.file_exists(path) and Save.read(path).error == OK:
        var backup := path + BACKUP
        var staging := backup + ".tmp"
        var error := DirAccess.copy_absolute(path, staging)
        if error == OK:
            error = DirAccess.rename_absolute(staging, backup)
        if error != OK:
            DirAccess.remove_absolute(staging)
            return error
    return Save.write(state, handoff, path, stamp if stamp > 0 else int(Time.get_unix_time_from_system() * 1000000))

## Always the autosave and then every slot, also when one is empty or cannot be read.
## Retain only public summaries, never another seat's army, income or reports.
static func catalog(root: String) -> Array[Dictionary]:
    var entries: Array[Dictionary] = []
    for path in paths(root):
        var entry := {"path": path, "slot": entries.size(), "automatic": entries.is_empty(), "status": "empty"}
        entries.append(entry)
        if not exists(path):
            continue
        var saved := read(path)
        if saved.error != OK:
            entry.status = "unreadable"
            continue
        var game: Game = saved.state
        entry.merge({"status": "saved", "stamp": saved.stamp, "recovered": saved.get("recovered", false),
            "id": game.campaign_id, "map": game.scenario_id, "day": game.day,
            "kingdom": game.faction_label(game.player)}, true)
    return entries

static func newest(entries: Array[Dictionary]) -> Dictionary:
    var best := {}
    for entry in entries:
        if entry.status == "saved" and (best.is_empty() or entry.stamp > best.stamp):
            best = entry
    return best

## The autosave when it holds progress that no slot has: an unfinished campaign past its first day, saved after every
## slot of that campaign. The next autosave of another or an older game would destroy it.
static func unkept_autosave(root: String) -> Dictionary:
    if not exists(auto_path(root)):
        return {}
    var saved := read(auto_path(root))
    if saved.error != OK or saved.state.day <= 1 or saved.state.campaign_outcome != Game.CampaignOutcome.ONGOING:
        return {}
    for number in range(1, MANUAL_SLOTS + 1):
        var path := slot_path(root, number)
        if exists(path):
            var slot := read(path)
            if slot.error == OK and slot.state.campaign_id == saved.state.campaign_id and slot.stamp >= saved.stamp \
                    and slot.state.day >= saved.state.day:
                return {}
    return {"day": saved.state.day, "kingdom": saved.state.faction_label(saved.state.player)}

static func keep_autosave(root: String, path: String) -> Error:
    var saved := read(auto_path(root))
    return saved.error if saved.error != OK else write(saved.state, saved.awaiting_handoff, path, saved.stamp)
