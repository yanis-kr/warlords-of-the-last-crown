extends RefCounted

## What a captured city means for the player (#654), as [badge, text] rows from the engine's result and the city itself.
const Economy = preload("res://scripts/core/economy.gd")

static func rows(city: Dictionary, day: int, result: Dictionary, heroes: Array) -> Array:
    var found := []
    if Economy.is_occupied(city):
        found.append(["queued", translated("+%d gold a day from Day %d") % [Economy.normal_income(city), Economy.resume_day(city, day)]])
    else:
        found.append(["need_gold", translated("+%d gold a day") % Economy.settlement_income(city)])
    var buildings: Array = city.get("buildings", [])
    found.append(["built", translated("Buildings: %s") % ", ".join(buildings.map(translated))] if not buildings.is_empty()
        else ["available", translated("No buildings yet")])
    if city.get("garrison", {}).is_empty():
        found.append(["troops", translated("No garrison. Leave troops here to hold it.")])
    if int(result.get("capture_experience", 0)) > 0:
        found.append(["levelup", translated("%d XP shared by your heroes") % int(result.capture_experience)])
    for hero: Dictionary in heroes:
        if not hero.get("level_options", []).is_empty():
            found.append(["levelup", translated("%s can level up") % hero.name])
    return found

static func translated(text: String) -> String:
    return TranslationServer.translate(text)
