extends RefCounted

## TAD v0.12 #538: standing on any interactive map object must always produce meaningful feedback.
## Every location in every scenario is visited twice: with its guards alive and with them cleared.

const Game = preload("res://scripts/core/game_state.gd")

static func _signals(g: Game) -> Array:
    var found := []
    if not g.available_artifact(g.player).is_empty(): found.append("artifact")
    if not g.improvement_visit(g.player).get("heroes", []).is_empty(): found.append("improvement")
    if not g.neutral_recruitment_site(g.player).is_empty(): found.append("neutral")
    if g.chest_status(g.player).present: found.append("chest")
    if g.site_feedback(g.player) != "": found.append("feedback")
    if not g.resurrection_options(g.player).is_empty(): found.append("resurrect")
    return found

static func run(check: Callable) -> void:
    var silent := []
    var visited := 0
    for scenario_id: String in Game.SCENARIOS:
        var g := Game.new()
        if g.scenario_id != scenario_id:
            g.reset(1, scenario_id)
        for tile: Vector2i in g.locations.keys():
            var original: Dictionary = g.locations[tile].duplicate(true)
            for cleared in [false, true]:
                # A neutral army is resolved by the offer or attack confirmation (neutral_offer_acceptance) and leaves the map once defeated; it is not a landing site.
                if cleared and original.get("neutral_encounter", false):
                    continue
                g.locations[tile] = original.duplicate(true)
                if cleared:
                    g.locations[tile].erase("guardians")
                    g.locations[tile].guarded = false
                g.selected_army(g.player).tile = tile
                visited += 1
                if _signals(g).is_empty():
                    silent.append("%s %s %s cleared=%s" % [scenario_id, tile, original.get("name", "?"), cleared])
            g.locations[tile] = original
    check.call(visited > 100 and silent.is_empty(),
        "v0.12 visit audit: every location in every scenario gives feedback when visited, guarded or cleared (%d visits, silent: %s)" % [visited, silent.slice(0, 6)])
