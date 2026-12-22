extends RefCounted

## Shared presentation of one hero; it never changes the shared army.
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

const HERO_PORTRAITS = preload("res://assets/heroes/hero-portraits.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const HERO_CLASSES := ["Warlord", "Warden", "Ranger"]

## Class portrait: the Raven Crown bust (shared with the HUD), else the older sheet (Human top row, Orc below).
static func portrait(hero: Dictionary, civilization: String) -> Texture2D:
    var column: int = HERO_CLASSES.find(hero.get("class", ""))
    if column < 0:
        return null
    var painted := ArtAssets.hero_portrait(hero, civilization)
    if painted != null:
        return painted
    var cell := Vector2(HERO_PORTRAITS.get_width() / 3.0, HERO_PORTRAITS.get_height() / 2.0)
    var art := AtlasTexture.new()
    art.atlas = HERO_PORTRAITS
    art.region = Rect2(Vector2(column, 1 if civilization == "Orc" else 0) * cell, cell)
    return art

static func details(hero: Dictionary) -> String:
    var title: String = hero.class
    var milestones := Heroes.unlocked_milestones(hero)
    if not milestones.is_empty():
        title = milestones.back().title
    var capacity: int = hero.get("leadership", 0) + int(Artifacts.bonus(hero, "leadership"))
    capacity = capacity * (100 + int(Heroes.milestone_bonus(hero, "leadership_percent"))) / 100
    var lines := PackedStringArray([
        "%s · %s · Level %d · %d XP" % [hero.name, title, hero.level, hero.get("experience", 0)],
        "Personal attack %d · Defense %d · Health %d / %d" % [
            Battle.HERO_ATTACK + int(Artifacts.bonus(hero, "attack")),
            Battle.HERO_DEFENSE + int(Artifacts.bonus(hero, "defense")),
            hero.get("hp", Battle.HERO_HP), hero.get("max_hp", Battle.HERO_HP),
        ],
        "Leadership %d · Scouting %d" % [capacity, Heroes.highest([hero], "scouting")],
    ])
    var abilities := PackedStringArray()
    var attack_bonus := _highest_commander_bonus([hero], "attack_bonus")
    var defense_bonus := _highest_commander_bonus([hero], "defense_bonus")
    if attack_bonus != 0.0:
        abilities.append("Troop attack %s" % _format_percent(attack_bonus))
    if defense_bonus != 0.0:
        abilities.append("Troop defense %s" % _format_percent(defense_bonus))
    if Heroes.highest([hero], "movement_bonus") > 0:
        abilities.append("Movement +%d" % Heroes.highest([hero], "movement_bonus"))
    lines.append("Abilities · %s" % (", ".join(abilities) if not abilities.is_empty() else "None"))
    var equipped := PackedStringArray()
    for artifact_id: String in hero.get("equipment", {}).values():
        equipped.append(Artifacts.ITEMS[artifact_id].name)
    var backpack := PackedStringArray()
    for artifact_id: String in hero.get("backpack", []):
        backpack.append(Artifacts.ITEMS[artifact_id].name)
    lines.append("Equipped · %s" % (", ".join(equipped) if not equipped.is_empty() else "None"))
    lines.append("Backpack · %s" % (", ".join(backpack) if not backpack.is_empty() else "Empty"))
    var choices: Array = hero.get("level_options", [])
    if not choices.is_empty():
        lines.append("Level-up choice pending · " + ", ".join(choices.map(
            func(option: String) -> String: return Heroes.IMPROVEMENTS[option].description)))
    return "\n".join(lines)


static func _highest_commander_bonus(heroes: Array, attribute: String) -> float:
    var highest := 0.0
    for hero: Dictionary in heroes:
        highest = maxf(highest, hero.get(attribute, 0.0) + Artifacts.bonus(hero, attribute)
            + Heroes.milestone_bonus(hero, attribute))
    return highest

static func _format_percent(value: float) -> String:
    return "%d%%" % roundi(value * 100.0)
