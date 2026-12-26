extends RefCounted

## The picture of a stack: which art a troop of a given or mixed origin gets.
const PORTRAITS = preload("res://assets/troops/troop-portraits.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const GUARD_CELL := Vector2(3, 2)

## The origin that decides the art of a mixed stack: the largest cohort, ties broken Human then Orc.
static func dominant_origin(cohort: Dictionary) -> String:
    var best := ""
    var best_count := 0
    for origin: String in ["Human", "Orc"]:
        if int(cohort.get(origin, 0)) > best_count:
            best = origin
            best_count = int(cohort[origin])
    return best

## Never null (#530): neutral, unknown and mixed stacks show the Human art of that troop, and an unrecognised troop id
## shows the neutral guard instead of an empty tile. `kingdom` as in ArtAssets.troop_portrait.
static func portrait_for(troop: String, origin: String, kingdom := ArtAssets.OWN_KINGDOM) -> Texture2D:
    if ArtAssets.has_troop_portrait(troop):
        return ArtAssets.troop_portrait(troop, origin, kingdom)
    var cell := PORTRAITS.get_size() / Vector2(4, 3)
    var portrait := AtlasTexture.new()
    portrait.atlas = PORTRAITS
    portrait.region = Rect2(GUARD_CELL * cell, cell)
    portrait.filter_clip = true
    return portrait
