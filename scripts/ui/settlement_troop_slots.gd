extends RefCounted

## The picture of a stack: which art a troop of a given or mixed origin gets.
const PORTRAITS = preload("res://assets/troops/troop-portraits.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const GUARD_CELL := Vector2(3, 2)

## Neutral and unknown cohorts use the same art as human troops.
static func dominant_origin(cohort: Dictionary) -> String:
    return "Human" if int(cohort.get("Human", 0)) > 0 else ""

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
