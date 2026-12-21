extends RefCounted

## Immutable event stream for animated battles (TAD v0.12 section 6, #534).
## Events are derived from an already-committed battle report (its frozen rounds), so building them can never
## run combat again, consume RNG, change order or grant a reward. Folding the stream reproduces the report's
## survivors, which is what keeps animated, skipped and replayed playback identical.

static func from_report(report: Dictionary) -> Array[Dictionary]:
    var events: Array[Dictionary] = []
    if report.get("rounds_unavailable", false) or not report.get("rounds") is Array or report.rounds.is_empty() \
            or not report.get("initial") is Array or report.initial.size() != 2:
        return events
    var sides := [_counts(report.initial[0]), _counts(report.initial[1])]
    events.append({"type": "battle_start", "attacker": _copy(sides[0]), "defender": _copy(sides[1])})
    var number := 0
    for round: Dictionary in report.rounds:
        number += 1
        events.append({"type": "round_start", "round": number})
        # Both sides strike in the same simultaneous round.
        events.append({"type": "hit", "round": number, "side": "attacker", "damage": snappedf(float(round.get("attacker_raw", 0.0)), 0.01)})
        events.append({"type": "hit", "round": number, "side": "defender", "damage": snappedf(float(round.get("defender_raw", 0.0)), 0.01)})
        for entry: Array in [["defender", "defender_loss", 1], ["attacker", "attacker_loss", 0]]:
            var loss: Dictionary = round.get(entry[1], {})
            var side: Dictionary = sides[entry[2]]
            for troop: String in loss.get("troops", {}):
                var count := int(loss.troops[troop])
                side.troops[troop] = maxi(int(side.troops.get(troop, 0)) - count, 0)
                events.append({"type": "collapse", "round": number, "side": entry[0], "troop": troop, "count": count})
            var heroes: Array = loss.get("hero_ids", [])
            if not heroes.is_empty():
                side.heroes = maxi(int(side.heroes) - heroes.size(), 0)
                events.append({"type": "collapse", "round": number, "side": entry[0], "hero": true, "count": heroes.size()})
        # hp_lost is what each side lost this round (the other side's "damage inflicted" tally).
        events.append({"type": "round_end", "round": number, "attacker": _copy(sides[0]), "defender": _copy(sides[1]),
            "hp_lost": {"attacker": float(round.get("attacker_loss", {}).get("hp", 0.0)), "defender": float(round.get("defender_loss", {}).get("hp", 0.0))}})
    var saved: Dictionary = report.get("saved_troops", {})
    if not saved.is_empty():
        # Engine corrections after resolution (casualty recovery) go to the winning side.
        var winner := "attacker" if int(report.get("outcome", 1)) == 0 else "defender"
        var winning: Dictionary = sides[0] if winner == "attacker" else sides[1]
        for troop: String in saved:
            winning.troops[troop] = int(winning.troops.get(troop, 0)) + int(saved[troop])
        events.append({"type": "adjust", "side": winner, "troops": saved.duplicate(), "attacker": _copy(sides[0]),
            "defender": _copy(sides[1])})
    events.append({"type": "battle_end", "outcome": int(report.get("outcome", 0)), "attacker": _copy(sides[0]),
        "defender": _copy(sides[1])})
    return events

## Final side counts after the last event: what a skipped playback shows immediately.
static func fold(events: Array) -> Dictionary:
    var result := {}
    for event: Dictionary in events:
        if event.type in ["battle_start", "round_end", "adjust", "battle_end"]:
            result = {"attacker": _copy(event.attacker), "defender": _copy(event.defender)}
        if event.type == "battle_end":
            result.outcome = event.outcome
    return result

static func _counts(force: Dictionary) -> Dictionary:
    return {"troops": force.get("troops", {}).duplicate(), "heroes": int(force.get("heroes", 0))}

static func _copy(side: Dictionary) -> Dictionary:
    return {"troops": side.troops.duplicate(), "heroes": int(side.heroes)}
