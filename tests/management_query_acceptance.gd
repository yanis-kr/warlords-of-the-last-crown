extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Movement = preload("res://scripts/core/movement.gd")

static func run(check: Callable) -> void:
    var game := GameState.new()
    var id: int = game.factions[1].armies.keys()[0]
    var army: Dictionary = game.factions[1].armies[id]
    var before := game.snapshot()
    var strength := game.army_strength(1, id, 1)
    var expected := int(floor(Battle._power(Battle._combatants(army), 0, false, false) / 10.0 + 0.5))
    check.call(strength.available and strength.value == expected and strength.scale == 10,
        "explicit army strength uses field combat power")
    check.call(game.army_strength(1, id, 2) == game.army_strength(1, -1, 2),
        "strength query does not expose hidden army existence")
    army.movement_spent = Vector2i(1000, 1001)
    var movement := game.army_movement(1, id, 1)
    check.call(movement.remaining_numerator == Movement.army_allowance(army)
        and movement.remaining_denominator == 1001 and movement.spendable_units == 0,
        "movement query preserves positive unspendable fractions")
    army.movement_spent = Vector2i(0, 1)
    check.call(game.snapshot() == before, "management queries do not mutate campaign state")
