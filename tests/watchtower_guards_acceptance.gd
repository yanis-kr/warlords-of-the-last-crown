extends RefCounted

## #775: neutral guards on new towers, and the wider sight of an army standing on one.
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const TILE := Vector2i(3, 11)

static func run(check: Callable) -> void:
    var mixes := {}
    for layout in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        for seed_value in [1, 42, 51829]:
            var world := Game.new(1, seed_value, layout)
            var first: Dictionary = world._towers.values()[0].garrison
            var valid := true
            for site: Dictionary in world._towers.values():
                valid = valid and site.owner == 0 and site.garrison == first and first.get("spearmen", 0) > 0 \
                    and first.keys().all(func(troop): return troop in ["spearmen", "archers"]) \
                    and Game.Movement.leadership_used(site.garrison) == Game.Watch.CAPACITY
            mixes[first] = true
            check.call(valid and Game.new(1, seed_value, layout)._towers == world._towers
                and Game.new().restore_snapshot(world.snapshot()),
                "%s %d: one full neutral guard on every tower, and it loads again" % [layout, seed_value])
    check.call(mixes.size() > 1, "the guard differs between maps")
    _fight(check)
    _computer(check)

static func _at_gate(troops: Dictionary) -> Game:
    var g := Game.new(1, 42)
    var army := g.selected_army(1)
    army.troops = troops
    army.erase("troop_origins")
    army.tile = TILE + g._towers[TILE].approach
    g._update_scouting(1)
    return g

static func _fight(check: Callable) -> void:
    var g := _at_gate({"spearmen": 60})
    var army := g.selected_army(1)
    var into: Vector2i = -g._towers[TILE].approach
    var marker: Dictionary = g.known_towers(1)[TILE]
    check.call(marker.owner == 0 and marker.staffed and not g.move_direction(1, into) and g.tower_garrison(1, TILE).is_empty(),
        "a guarded tower cannot be walked into")
    var far := _at_gate({"spearmen": 60})
    far.selected_army(1).tile += far._towers[TILE].approach
    far._update_scouting(1)
    var order := far.preview_targeted_attack(1, TILE)
    check.call(order.status == "ready" and order.target.kind == "tower"
        and far.commit_targeted_attack(1, TILE, order).status == "attacked" and far.selected_army(1).tile == TILE,
        "a guarded tower can be attacked from a distance")
    var copy := Game.new()
    check.call(copy.restore_snapshot(g.snapshot()) and copy._towers == g._towers, "the guard survives a save")
    var radius: int = Game.Heroes.highest(army.heroes, "scouting")
    var experience: int = army.heroes[0].experience
    var hit := g.attack_tower(1, TILE)
    check.call(hit.outcome == Game.Battle.Outcome.ATTACKER_WINS and hit.neutral_name == "Watchtower guard"
        and army.tile == TILE and army.heroes[0].experience > experience, "beating the guard takes the tower and gives experience")
    var edge := TILE + Vector2i(0, radius + 2)
    check.call(g.tile_visibility(1, edge) == Game.Visibility.VISIBLE
        and g.tile_visibility(1, edge + Vector2i.DOWN) != Game.Visibility.VISIBLE, "a hero on a tower sees two squares farther")
    check.call(g.known_towers(1)[TILE].owner == 0 and not g.known_towers(1)[TILE].staffed
        and g.transfer_at_tower(1, TILE, "spearmen", 5, false) and g.known_towers(1)[TILE].owner == 1, "the victor can leave troops")
    army.tile = TILE + g._towers[TILE].approach
    g._update_scouting(1)
    check.call(g.tile_visibility(1, edge) == Game.Visibility.EXPLORED, "the wider sight ends when the hero leaves")
    var weak := _at_gate({"spearmen": 1})
    var before: int = Game.Movement.leadership_used(weak._towers[TILE].garrison)
    weak.attack_tower(1, TILE)
    check.call(weak._towers[TILE].owner == 0 and not weak._towers[TILE].garrison.is_empty()
        and Game.Movement.leadership_used(weak._towers[TILE].garrison) <= before
        and Game.new().restore_snapshot(weak.snapshot()), "a guard that wins stays, with its losses")

static func _computer(check: Callable) -> void:
    var g := _at_gate({"spearmen": 1})
    var army := g.selected_army(1)
    for difficulty in [Game.AiDifficulty.EASY, Game.AiDifficulty.HARD]:
        g.ai_difficulties[1] = difficulty
        check.call(AI._nearby_watch(g, army, {}, {TILE: 1, army.tile: 0}) == AI.NO_TARGET
            and not AI._scouted_goals(g).any(func(goal): return goal.tile == TILE) and not AI._clear_watch(g, army),
            "a weak computer army leaves the guard alone (%d)" % difficulty)
    g = _at_gate({"spearmen": 60})
    g.ai_difficulties[1] = Game.AiDifficulty.HARD
    check.call(AI._clear_watch(g, g.selected_army(1)) and g.selected_army(1).tile == TILE, "a strong Hard army takes the tower")
