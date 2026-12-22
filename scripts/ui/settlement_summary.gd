extends RefCounted

const Economy = preload("res://scripts/core/economy.gd")
const Production = preload("res://scripts/core/production.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")

const TROOP_NAMES := {
    "spearmen": ["Spearmen", "Orc Spearmen"],
    "archers": ["Archers", "Goblin Archers"],
    "cavalry": ["Cavalry", "Wolf Riders"],
    "giant_eagles": ["Giant Eagles", "Wyverns"],
    "heavy_shooters": ["Ballista Squads", "Cyclopes"],
    "dragons": ["Dragons", "Dragons"],
}

static func troop_name(troop: String, civilization: String) -> String:
    if not TROOP_NAMES.has(troop):
        return troop.capitalize()
    return TROOP_NAMES[troop][1 if civilization == "Orc" else 0]

static func cohort_name(troop: String, origin: String) -> String:
    if origin == TroopRoster.UNKNOWN:
        return "%s (origin unknown)" % troop_name(troop, "")
    return troop_name(troop, origin)

static func stock(settlement: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray()
    if settlement.production.is_empty():
        lines.append("No recruitment buildings")
    for troop: String in settlement.production:
        var stock: Dictionary = settlement.production[troop]
        var cycle := "paused" if Economy.is_occupied(settlement) else "%dd" % stock.days_remaining
        lines.append("%s · %d / %d available · %s" % [
            troop_name(troop, settlement.civilization), stock.reserve, Production.LINES[troop].cap, cycle,
        ])
    return lines

static func development(settlement: Dictionary, day: int) -> PackedStringArray:
    var lines := PackedStringArray()
    if Economy.is_occupied(settlement):
        lines.append("Under occupation")
        lines.append("Normal income · +%d gold/day" % Economy.normal_income(settlement))
        lines.append("Current income · 0")
        lines.append("Income and production resume · Day %d" % Economy.resume_day(settlement, day))
        lines.append("Recruitment and construction paused until then")
    else:
        lines.append("Income · %d gold/day" % Economy.settlement_income(settlement))
    lines.append("No completed buildings" if settlement.buildings.is_empty() else ", ".join(settlement.buildings))
    if settlement.has("pending_construction"):
        var project: Dictionary = settlement.pending_construction
        var days: int = maxi(0, project.completes_day - day)
        lines.append("%s · %dd left" % [project.building, days])
    else:
        lines.append("No construction underway")
    for job in settlement.get("pending_recruits", []):
        lines.append("%s arrives on Day %d" % [job.hero.name, job.completes_day])
    return lines
