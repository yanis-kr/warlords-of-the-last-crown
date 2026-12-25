extends RefCounted

## TAD v0.13 art integration. Every illustrated asset the Raven Crown look needs is declared in
## `assets/art-manifest.json` (path, size, transparency, anchor, footprint, gate and connection points, filtering,
## purpose and fallback). Rendering code asks this class for a texture by id: the final artwork is used when its file
## exists, otherwise the declared fallback (an existing illustration, an atlas cell or nothing so the caller paints
## procedurally). Dropping a file at the manifest path therefore replaces the temporary art with no code change.
##
## Static art never carries text, troop counts, movement indicators or faction-dependent state; those are drawn by the
## game on top of it.

const Tavern = preload("res://scripts/core/tavern.gd")
const MANIFEST_PATH := "res://assets/art-manifest.json"
const HERO_CLASSES := ["Warlord", "Warden", "Ranger"]
const TROOP_ORDER := ["spearmen", "archers", "cavalry", "giant_eagles", "heavy_shooters", "dragons"]

const OWN_KINGDOM := "own"
## The cloth of each kingdom's soldiers at medium light; Blue wears it as painted.
const DYES := {"Orange": Color("b4490f"), "Green": Color("2f6b2c"), "Purple": Color("5f2f8c"), "Yellow": Color("b08a14"),
    "Rose": Color("a82f5c")}
## The soldiers whose painted clothes are blue, and where the cloth begins, as a share of the picture's height.
const CLOTH_FROM := {"spearmen": 0.42, "cavalry": 0.32}

## Returns the color name of the kingdom whose screen is shown, such as "Orange". Set by the game.
static var own_kingdom := Callable()
static var _manifest: Dictionary = {}
static var _textures: Dictionary = {}
# Lookup caches: the board asks for the same ids and groups for every tile on every redraw.
static var _by_id: Dictionary = {}
static var _groups: Dictionary = {}
static var _exists: Dictionary = {}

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
    if _by_id.is_empty():
        for candidate: Dictionary in entries():
            _by_id[candidate.id] = candidate
    return _by_id.get(id, {})

## Ids that share a `group` (for example the three mountain clumps), in manifest order.
static func group(group_name: String) -> Array[String]:
    if _groups.has(group_name):
        return _groups[group_name]
    var ids: Array[String] = []
    for candidate: Dictionary in entries():
        if candidate.get("group", "") == group_name:
            ids.append(candidate.id)
    _groups[group_name] = ids
    return ids

static func resource_path(found: Dictionary) -> String:
    var path := String(found.get("path", ""))
    return path if path.begins_with("res://") else "res://" + path

static func file_exists(id: String) -> bool:
    if not _exists.has(id):
        var found := entry(id)
        _exists[id] = not found.is_empty() and ResourceLoader.exists(resource_path(found))
    return _exists[id]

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
    var key := str(hero["class"]).to_lower()
    var identity := Tavern.portrait_variant(hero, civilization)
    if identity == "orc":
        var orc := texture("hero_portrait_%s_orc" % key)
        return orc if orc != null else texture("hero_portrait_commander_orc")
    var original := "female" if key == "ranger" else "male"
    var id := "hero_portrait_%s_human" % key
    if identity != original:
        id += "_" + identity
    # Never substitute an unrelated face from the old class-only atlas.
    return texture(id)

## Troop names from the lowest rank to the highest; troops only old saves know come last.
static func ranked(troops: Array) -> Array:
    var known := TROOP_ORDER.filter(func(troop: String) -> bool: return troops.has(troop))
    var others := troops.filter(func(troop: String) -> bool: return not TROOP_ORDER.has(troop))
    others.sort()
    return known + others

static func has_troop_portrait(troop: String) -> bool:
    return TROOP_ORDER.has(troop)

## Shared Human troop art for every kingdom (TAD v0.14); `civilization` is the cohort origin, so restored legacy Orc
## cohorts keep their own illustrations (manifest ids `troop_portrait_<troop>_orc`). The cloth has the color of
## `kingdom`, by default the one whose screen this is; "" leaves the picture as painted.
static func troop_portrait(troop: String, civilization := "", kingdom := OWN_KINGDOM) -> Texture2D:
    if civilization.to_lower() == "orc":
        return texture("troop_portrait_%s_orc" % troop)
    var id := "troop_portrait_" + troop
    if kingdom == OWN_KINGDOM:
        kingdom = own_kingdom.call() if own_kingdom.is_valid() else ""
    if not CLOTH_FROM.has(troop) or not DYES.has(kingdom):
        return texture(id)
    var key := "%s/%s" % [id, kingdom]
    if not _textures.has(key):
        _textures[key] = _dyed(texture(id), DYES[kingdom], CLOTH_FROM[troop])
    return _textures[key]

## A copy of `art` whose deep blue cloth has the color `dye`; the folds keep their light and shade (#712).
static func _dyed(art: Texture2D, dye: Color, from: float) -> Texture2D:
    var image: Image = art.get_image() if art != null else null
    if image == null or image.is_empty():
        return art
    image = image.duplicate()  # without a display the engine hands out the original
    if image.is_compressed():
        image.decompress()
    image.clear_mipmaps()
    image.convert(Image.FORMAT_RGBA8)
    for y in range(int(image.get_height() * from), image.get_height()):
        for x in image.get_width():
            var pixel := image.get_pixel(x, y)
            if pixel.b <= pixel.r or pixel.b <= pixel.g:
                continue
            var hue := smoothstep(0.54, 0.58, pixel.h) * (1.0 - smoothstep(0.74, 0.78, pixel.h))
            # The sky behind the soldiers is blue too, but pale; dark folds are cloth even when they are nearly gray.
            var least := lerpf(0.25, 0.42, smoothstep(0.40, 0.70, pixel.v))
            var share := hue * smoothstep(least, least + 0.12, pixel.s)
            if share > 0.0:
                var light := pixel.v / 0.45
                var cloth := Color(minf(dye.r * light, 1.0), minf(dye.g * light, 1.0), minf(dye.b * light, 1.0), pixel.a)
                image.set_pixel(x, y, pixel.lerp(cloth, share))
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

## Thumbnail for the Cities carousel: "castle" (human capital), "fortress" (orc capital), "town" (hamlet with buildings) or "village".
static func city_thumbnail_kind(kind: String) -> Texture2D:
    return texture("city_thumbnail_%s" % kind)

## The thumbnail for the settlement at `tile`: a capital is its civilization's castle or fortress, a hamlet is a village
## until it has a building and then a town. Uses only what the player may know (an owned hamlet's buildings).
static func settlement_thumbnail(state, tile: Vector2i) -> Texture2D:
    for faction: Dictionary in state.factions.values():
        if faction.capital.tile == tile:
            return city_thumbnail_kind("fortress" if faction.civilization == "Orc" else "castle")
    var hamlet: Dictionary = state.hamlets.get(tile, {})
    var built: bool = not hamlet.get("buildings", []).is_empty() and hamlet.get("owner", -1) == state.player
    return city_thumbnail_kind("town" if built else "village")

static func city_thumbnail(hamlet: bool) -> Texture2D:
    return city_thumbnail_kind("village" if hamlet else "castle")

## Mounted hero sprite (faces east). Humans have a rider per class; restored legacy Orc heroes use the commander.
static func hero_sprite(civilization: String, hero_class := "Warlord", hero: Dictionary = {}) -> Texture2D:
    if civilization.to_lower() == "orc":
        return texture("hero_mounted_commander_orc")
    var key := hero_class.to_lower() if HERO_CLASSES.has(hero_class) else "warlord"
    var id := "hero_mounted_%s_human" % key
    if not hero.is_empty():
        var identity := Tavern.portrait_variant(hero, civilization)
        if identity == "orc":
            return texture("hero_mounted_commander_orc")
        if (key == "warlord" and identity == "female") or (key == "ranger" and identity == "male"):
            id += "_" + identity
    return texture(id)

## Hamlet/town/castle/fortress sprite for a gate facing ("north", "east", "south" or "west").
static func settlement_sprite(kind: String, facing: String) -> Texture2D:
    return texture("%s_%s" % [kind, facing])

## Map object art for a site key such as "dragon_lair", "fountain" or "treasure_chest" (A1, PR #583), or null.
static func site(key: String) -> Texture2D:
    return texture("site_" + key) if file_exists("site_" + key) else null

## Map figure of a neutral army led by this troop (#613), or null.
static func neutral_army(troop: String) -> Texture2D:
    return texture("neutral_army_" + troop) if file_exists("neutral_army_" + troop) else null

## Inventory illustration for an Artifacts.ITEMS id, or null when none was delivered.
static func artifact_icon(artifact_id: String) -> Texture2D:
    return texture("artifact_" + artifact_id) if file_exists("artifact_" + artifact_id) else null

## Screen plate such as "battle_field", "city_human", "journal_spread" or "report_seal", or null.
static func plate(key: String) -> Texture2D:
    return texture("plate_" + key) if file_exists("plate_" + key) else null
