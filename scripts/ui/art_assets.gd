extends RefCounted

## TAD v0.13 art integration. Every illustrated asset the Raven Crown look needs is declared in
## `assets/art-manifest.json` (path, size, transparency, anchor, footprint, gate and connection points, filtering,
## purpose and fallback). Rendering code asks this class for a texture by id: the final artwork is used when its file
## exists, otherwise the declared fallback (an existing illustration, an atlas cell or nothing so the caller paints
## procedurally). Dropping a file at the manifest path therefore replaces the temporary art with no code change.
##
## Static art never carries text, troop counts, movement indicators or faction-dependent state; those are drawn by the
## game on top of it.

const MANIFEST_PATH := "res://assets/art-manifest.json"
const HERO_CLASSES := ["Warlord", "Warden", "Ranger"]
const TROOP_ORDER := ["spearmen", "archers", "cavalry", "giant_eagles", "heavy_shooters", "dragons"]

static var _manifest: Dictionary = {}
static var _textures: Dictionary = {}

## The parsed manifest: {"version", "assets": [entry...]}.
static func manifest() -> Dictionary:
    if _manifest.is_empty():
        var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
        if file != null:
            var parsed: Variant = JSON.parse_string(file.get_as_text())
            if parsed is Dictionary:
                _manifest = parsed
        if _manifest.is_empty():
            _manifest = {"version": 0, "assets": []}
    return _manifest

static func entries() -> Array:
    return manifest().assets

static func entry(id: String) -> Dictionary:
    for candidate: Dictionary in entries():
        if candidate.id == id:
            return candidate
    return {}

## Ids that share a `group` (for example the three mountain clumps), in manifest order.
static func group(group_name: String) -> Array[String]:
    var ids: Array[String] = []
    for candidate: Dictionary in entries():
        if candidate.get("group", "") == group_name:
            ids.append(candidate.id)
    return ids

static func resource_path(found: Dictionary) -> String:
    var path := String(found.get("path", ""))
    return path if path.begins_with("res://") else "res://" + path

static func file_exists(id: String) -> bool:
    var found := entry(id)
    return not found.is_empty() and ResourceLoader.exists(resource_path(found))

## "final" when approved artwork is in the repository, "temporary" when the file at the manifest path is a stand-in,
## "fallback" while another existing illustration is used, "procedural" when the caller paints it in code.
static func source_of(id: String) -> String:
    if file_exists(id):
        return "final" if entry(id).get("status", "") == "final" else "temporary"
    var found := entry(id)
    if found.is_empty():
        return "unknown"
    return "procedural" if found.get("fallback", {}).get("kind", "procedural") == "procedural" else "fallback"

## The texture to draw for `id`, or null when the manifest says the caller should paint it procedurally.
static func texture(id: String) -> Texture2D:
    if _textures.has(id):
        return _textures[id]
    var found := entry(id)
    var result: Texture2D = null
    if not found.is_empty():
        if ResourceLoader.exists(resource_path(found)):
            result = load(resource_path(found))
        else:
            result = _fallback_texture(found.get("fallback", {}))
    _textures[id] = result
    return result

## One of a group's textures chosen by a stable `seed_value` (for example a tile hash), so scenery varies but never flickers.
static func variant(group_name: String, seed_value: int) -> Texture2D:
    var ids := group(group_name)
    if ids.is_empty():
        return null
    return texture(ids[absi(seed_value) % ids.size()])

## CanvasItem.TextureFilter the manifest asks for: "linear" for painted art, "nearest" for pixel art.
static func filter_for(id: String) -> int:
    var found := entry(id)
    return CanvasItem.TEXTURE_FILTER_NEAREST if found.get("filter", "linear") == "nearest" else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func _fallback_texture(fallback: Dictionary) -> Texture2D:
    match fallback.get("kind", "procedural"):
        "file":
            return load(String(fallback.path)) if ResourceLoader.exists(String(fallback.path)) else null
        "atlas":
            var atlas: Texture2D = load(String(fallback.atlas))
            if atlas == null:
                return null
            var columns: int = fallback.columns
            var rows: int = fallback.rows
            var cell: Array = fallback.cell
            var size := Vector2(atlas.get_width() / float(columns), atlas.get_height() / float(rows))
            var region := AtlasTexture.new()
            region.atlas = atlas
            region.region = Rect2(Vector2(float(cell[0]), float(cell[1])) * size, size)
            region.filter_clip = true
            return region
    return null

# ---- typed lookups used by the HUD and the board -----------------------------------------------------------------------

static func hero_portrait(hero: Dictionary, civilization: String) -> Texture2D:
    if not HERO_CLASSES.has(hero.get("class", "")):
        return null
    # A1 delivers one orc commander bust for every orc hero class and a bust per human class.
    if civilization.to_lower() == "orc":
        return texture("hero_portrait_commander_orc")
    return texture("hero_portrait_%s_human" % String(hero["class"]).to_lower())

static func has_troop_portrait(troop: String) -> bool:
    return TROOP_ORDER.has(troop)

## A1's pack styles every troop portrait as a human unit, so Orc stacks keep the older Orc illustrations (manifest ids
## `troop_portrait_<troop>_orc`) until A1 delivers matching Orc art.
static func troop_portrait(troop: String, civilization := "") -> Texture2D:
    return texture("troop_portrait_%s%s" % [troop, "_orc" if civilization.to_lower() == "orc" else ""])

## Thumbnail for the Cities carousel: "castle" (human capital), "fortress" (orc capital), "town" (hamlet with buildings) or "village".
static func city_thumbnail_kind(kind: String) -> Texture2D:
    return texture("city_thumbnail_%s" % kind)

static func city_thumbnail(hamlet: bool) -> Texture2D:
    return city_thumbnail_kind("village" if hamlet else "castle")

## Mounted hero sprite (faces east). Humans have a rider per class, every orc hero uses the commander.
static func hero_sprite(civilization: String, hero_class := "Warlord") -> Texture2D:
    if civilization.to_lower() == "orc":
        return texture("hero_mounted_commander_orc")
    var key := hero_class.to_lower() if HERO_CLASSES.has(hero_class) else "warlord"
    return texture("hero_mounted_%s_human" % key)

## Hamlet/town/castle/fortress sprite for a gate facing ("north", "east", "south" or "west").
static func settlement_sprite(kind: String, facing: String) -> Texture2D:
    return texture("%s_%s" % [kind, facing])
