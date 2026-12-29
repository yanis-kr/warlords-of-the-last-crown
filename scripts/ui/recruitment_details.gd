extends RefCounted

const Battle = preload("res://scripts/core/battle.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")

## One sentence on what these troops are good for.
func role(troop: String) -> String:
    return {
        "spearmen": tr("Low-cost defense for gates and armies."),
        "archers": tr("More attack than Spearmen, with less protection."),
        "cavalry": tr("Fast ground troops for long marches."),
        "giant_eagles": tr("Fly over mountains and water with an all-flying force."),
        "heavy_shooters": tr("Heavy firepower at a slow marching pace."),
        "dragons": tr("Powerful flying troops for high-leadership armies."),
    }.get(troop, "")

func describe(troop: String) -> String:
    var stats: Dictionary = Battle.TROOPS[troop]
    var pace: Dictionary = Movement.TROOPS[troop]
    return tr("Attack %d · Defense %d · HP %d\nMove %d · Leadership %d") % [
        stats.attack, stats.defense, stats.hp, pace.points, pace.leadership] + "\n" + role(troop)

func stack(line: Dictionary) -> String:
    return tr("Stack alone · %d power · %d leadership") % [line.stack_power, line.stack_leadership]

func changes(side: Dictionary) -> String:
    var lines := PackedStringArray()
    if side.has("remaining_before"):
        lines.append(tr("Daily move %d to %d · Left %s to %s") % [side.movement_before, side.movement_after,
            MovementFormat.from_units(side.remaining_before),
            MovementFormat.from_units(side.remaining_after)])
        lines.append(tr("Leadership %d to %d / %d") % [side.capacity_used, side.capacity_after, side.capacity])
        lines.append(tr("Army Power %d to %d") % [side.power_before, side.power_after])
    else:
        lines.append(tr("Garrison room used %d to %d / %d") % [side.capacity_used, side.capacity_after, side.capacity])
        lines.append(tr("Garrison power %d to %d") % [side.power_before, side.power_after])
    return "\n".join(lines)
