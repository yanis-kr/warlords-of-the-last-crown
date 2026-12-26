extends "res://tests/invasion_benchmark.gd"

# Same arguments and policies as invasion_benchmark. Trade day one for a ranged batch,
# leaving two guards behind. The normal policy takes over after the ranged purchase.
func _script(g: MatchGame, policy: String) -> void:
    var p := g.player
    var gate: Vector2i = g.factions[p].capital.tile
    if g.day == 1:
        if not g.recruit_troops(p, gate, "spearmen", 12, true) \
                or not g.transfer_at_capital(p, "spearmen", 8, true) \
                or not g.start_construction(p, gate, "Archery Range"):
            g.rejected.ranged = true
        return
    if g.day == 2 and not g.recruit_troops(p, gate, "archers", 8, true):
        g.rejected.ranged = true
    super(g, policy)
