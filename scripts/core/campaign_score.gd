extends RefCounted

## The victory score (#802): a pure function of recorded facts, in whole numbers. The design and its reasons are on the
## issue. Nothing a player can collect counts, so waiting never pays: the reachable score only stays equal or falls.

const GameState = preload("res://scripts/core/game_state.gd")
const FORMULA := 1
## [points for the map, last day worth points, points for each day before it, most for days, start of the bonus for few
## defeats, what each lost battle takes from it]
const MAPS := {
    "extra_small": [1000, 30, 20, 500, 250, 50],
    "small": [2000, 40, 40, 1000, 500, 50],
    "seeded_small": [2000, 40, 40, 1000, 500, 50],
    "standard": [4000, 55, 50, 2000, 1000, 100],
    "large": [8000, 100, 50, 4000, 2000, 100],
    "classic": [8000, 100, 50, 4000, 2000, 100],
}
const DIFFICULTY_PERCENT := [0, 50, 150]  # index = FactionSetup.AiDifficulty
const TITLES := [[24000, "Sovereign"], [14000, "Regent"], [8000, "Duke"], [4000, "Baron"], [2000, "Knight"], [0, "Squire"]]

## What the score and the Hall of Fame need to know about a campaign that its one human player has won; {} for any other.
static func facts(state: GameState) -> Dictionary:
    if state.campaign_outcome not in [GameState.CampaignOutcome.STEEL, GameState.CampaignOutcome.CROWN,
            GameState.CampaignOutcome.STEEL_AND_CROWN] or not MAPS.has(state.scenario_id):
        return {}
    var humans: Array = state.factions.keys().filter(func(seat: int) -> bool: return not state.ai_difficulties.has(seat))
    if humans != [state.winner] or state.ai_difficulties.is_empty():
        return {}
    var stats: Dictionary = state.campaign_stats(state.winner)
    var found := {"scenario_id": state.scenario_id, "difficulty": average(state.ai_difficulties.values()), "day": state.day,
        "tracked": bool(stats.tracked), "outcome": int(state.campaign_outcome), "rivals": state.factions.size() - 1,
        "color": str(state.factions[state.winner].get("color", "")), "campaign_id": state.campaign_id,
        "match_seed": state.match_seed, "first_seat": state._first_player, "seat": state.winner}
    for key: String in GameState._empty_stats():
        found[key] = int(stats.get(key, 0))
    return found

## Rivals of different strength count as their average, rounded down: one Hard rival among Easy ones adds nothing (#920).
static func average(levels: Array) -> int:
    @warning_ignore("integer_division")
    return levels.reduce(func(sum: int, level: int) -> int: return sum + level, 0) / levels.size()

## {"score": total, "map", "speed", "defeats", "rivals": the four parts, which add up to it}
static func calculate(found: Dictionary) -> Dictionary:
    var rule: Array = MAPS[found.scenario_id]
    var speed := mini(rule[3], maxi(0, rule[1] - int(found.day)) * rule[2])
    var defeats: int = maxi(0, rule[4] - int(found.battles_lost) * rule[5]) if found.tracked else 0
    var subtotal: int = rule[0] + speed + defeats
    @warning_ignore("integer_division")
    var extra: int = subtotal * DIFFICULTY_PERCENT[found.difficulty] / 100
    return {"score": subtotal + extra, "map": rule[0], "speed": speed, "defeats": defeats, "rivals": extra}

static func title(score: int) -> String:
    for step: Array in TITLES:
        if score >= step[0]:
            return step[1]
    return TITLES.back()[1]
