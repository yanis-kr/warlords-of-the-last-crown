extends RefCounted

const Economy = preload("res://scripts/core/economy.gd")
const Production = preload("res://scripts/core/production.gd")

static func stock(settlement: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray()
    if settlement.production.is_empty():
        lines.append("No recruitment buildings")
    for troop: String in settlement.production:
        var stock: Dictionary = settlement.production[troop]
        var cycle := "paused" if Economy.is_occupied(settlement) else "%dd" % stock.days_remaining
        lines.append("%s · %d / %d available · %s" % [
            troop.capitalize(), stock.reserve, Production.LINES[troop].cap, cycle,
        ])
    return lines

static func development(settlement: Dictionary, day: int) -> PackedStringArray:
    var lines := PackedStringArray(["Income · %d gold/day" % Economy.settlement_income(settlement)])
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
