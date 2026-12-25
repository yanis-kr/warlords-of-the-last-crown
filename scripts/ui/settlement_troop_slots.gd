extends RefCounted

## The picture of a stack: which art a troop of a given or mixed origin gets.
const PORTRAITS = preload("res://assets/troops/troop-portraits.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const NEUTRAL_CELL := 11
const CELLS := {
    "spearmen": [0, 5], "archers": [1, 6], "cavalry": [2, 7],
    "giant_eagles": [3, 8], "heavy_shooters": [4, 9], "dragons": [10, 10],
}

## The origin that decides the art of a mixed stack: the largest cohort, ties broken Human then Orc.
static func dominant_origin(cohort: Dictionary) -> String:
    var best := ""
    var best_count := 0
    for origin: String in ["Human", "Orc"]:
        if int(cohort.get(origin, 0)) > best_count:
            best = origin
            best_count = int(cohort[origin])
    return best

## Never null (#530): neutral, unknown and mixed stacks fall back to the Human art of that troop, and an
## unrecognised troop id shows the neutral-guard cell instead of an empty tile. `kingdom` as in ArtAssets.troop_portrait.
static func portrait_for(troop: String, origin: String, kingdom := ArtAssets.OWN_KINGDOM) -> Texture2D:
    if CELLS.has(troop):
        var art := ArtAssets.troop_portrait(troop, origin, kingdom)
        if art != null:
            return art
    var index: int = NEUTRAL_CELL if not CELLS.has(troop) else CELLS[troop][1 if origin == "Orc" else 0]
    var cell := PORTRAITS.get_size() / Vector2(4, 3)
    @warning_ignore("integer_division")
    var position := Vector2(index % 4, index / 4)
    var portrait := AtlasTexture.new()
    portrait.atlas = PORTRAITS
    portrait.region = Rect2(position * cell, cell)
    portrait.filter_clip = true
    return portrait
