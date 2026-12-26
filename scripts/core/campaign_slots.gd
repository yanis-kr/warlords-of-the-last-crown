extends RefCounted

## A slot is a complete, self-contained CampaignSave. No separate index needs to
## commit alongside it. Only one previous verified generation is kept per slot.
const Save = preload("res://scripts/core/campaign_save.gd")
const Game = preload("res://scripts/core/game_state.gd")
const BACKUP := ".previous"

## Even if two campaigns draw the same random ID, a new campaign must
## never adopt an existing slot. Include files with unreadable contents.
static func unused_id(root: String, requested: int) -> int:
    var id := requested if requested > 0 else randi_range(1, 2147483647)
    var legacy := read(root)
    while exists(auto_path(root, id)) or exists("%s.%d.manual" % [root, id]) \
            or (legacy.error == OK and legacy.state.campaign_id == id):
        id = id % 2147483647 + 1
    return id

static func auto_path(root: String, id: int) -> String:
    return "%s.%d.auto" % [root, id]

## Keep the existing manual file usable in place. The first manual save on a
## fresh device also occupies that path. Other campaigns get their own file.
static func manual_path(root: String, id: int) -> String:
    var path := "%s.%d.manual" % [root, id]
    if exists(path):
        return path
    if not exists(root):
        return root
    var first := read(root)
    return root if first.error == OK and first.state.campaign_id == id else path

static func exists(path: String) -> bool:
    return FileAccess.file_exists(path) or FileAccess.file_exists(path + BACKUP)

static func read(path: String) -> Dictionary:
    var current := Save.read(path)
    if current.error != OK and FileAccess.file_exists(path + BACKUP):
        var prior := Save.read(path + BACKUP)
        if prior.error == OK:
            prior.recovered = true
            return prior
    return current

static func write(state: Game, handoff: bool, path: String) -> Error:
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
    return Save.write(state, handoff, path, int(Time.get_unix_time_from_system() * 1000000))

static func paths(root: String) -> Array[String]:
    var folder := root.get_base_dir()
    var prefix := root.get_file()
    var result: Array[String] = []
    for file in DirAccess.get_files_at(folder):
        var name := file.trim_suffix(BACKUP)
        if name != prefix:
            if not name.begins_with(prefix + "."):
                continue
            var parts := name.trim_prefix(prefix + ".").split(".")
            if parts.size() != 2 or not parts[0].is_valid_int() or parts[1] not in ["auto", "manual"]:
                continue
        var path := folder.path_join(name)
        if path not in result:
            result.append(path)
    return result

## Retain only public summaries, never another seat's army, income or reports.
static func catalog(root: String) -> Array[Dictionary]:
    var entries: Array[Dictionary] = []
    for path in paths(root):
        var saved := read(path)
        if saved.error != OK:
            continue
        var game: Game = saved.state
        entries.append({"path": path, "automatic": path.ends_with(".auto"), "stamp": saved.stamp,
            "recovered": saved.get("recovered", false), "id": game.campaign_id, "map": game.scenario_id,
            "day": game.day, "kingdom": game.faction_label(game.player)})
    entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.stamp > b.stamp)
    return entries
