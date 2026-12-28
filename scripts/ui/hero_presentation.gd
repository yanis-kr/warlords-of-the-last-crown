extends RefCounted

## Shared presentation of one hero; it never changes the shared army.
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const IMPROVEMENT_NAMES := {"attack_bonus": "Troop attack", "defense_bonus": "Troop defense",
    "leadership": "Leadership", "movement_bonus": "Movement bonus", "scouting": "Scouting range"}
## What a level-up choice does, in the player's words.
const IMPROVEMENT_EFFECTS := {"attack_bonus": "Your troops deal more damage", "defense_bonus": "Your troops take less damage",
    "leadership": "Room for more troops", "movement_bonus": "Travel farther each day", "scouting": "See farther on the map"}

static func portrait(hero: Dictionary, civilization: String) -> Texture2D:
    return ArtAssets.hero_portrait(hero, civilization)

## The hero's rank: the class until a milestone gives a title such as "Captain".
static func title(hero: Dictionary) -> String:
    var milestones := Heroes.unlocked_milestones(hero)
    return hero.class if milestones.is_empty() else milestones.back().title

## What this hero gives the army, for the hero sheet: bonuses, earned ranks, the next rank and a waiting choice.
static func abilities(hero: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray()
    for line: String in details(hero).split("\n"):
        if line.begins_with("Abilities") and not line.ends_with("None"):
            lines.append(line)
    var ranks: Dictionary = Heroes.MILESTONES.get(hero.class, {})
    for level: int in ranks:
        if level <= hero.get("level", 1):
            lines.append("%s · %s" % [tr_static(ranks[level].title), tr_static(ranks[level].description)])
        else:
            lines.append(tr_static("%s at level %d · %s") % [tr_static(ranks[level].title), level, tr_static(ranks[level].description)])
            break
    for line: String in details(hero).split("\n"):
        if line.begins_with("Level-up"):
            lines.append(line)
    return lines

## The rank this hero reaches with the next level, or {}.
static func next_rank(hero: Dictionary) -> Dictionary:
    return Heroes.MILESTONES.get(hero.get("class", ""), {}).get(int(hero.get("level", 1)) + 1, {})

## "140 XP to Captain · +15% leadership": the next rank and what is missing for it; "" after the last one.
static func next_milestone(hero: Dictionary) -> String:
    var ranks: Dictionary = Heroes.MILESTONES.get(hero.get("class", ""), {})
    for level: int in ranks:
        if level > int(hero.get("level", 1)):
            var missing := Heroes.experience_for_level(level) - int(hero.get("experience", 0))
            var rank := tr_static(ranks[level].title)
            return "%s · %s" % [tr_static("%d XP to %s") % [missing, rank] if missing > 0 else tr_static("%s at level %d") % [rank, level],
                tr_static(ranks[level].description)]
    return ""

## Class, then the earned rank: "Warlord · Captain".
static func class_and_rank(hero: Dictionary) -> String:
    var rank := title(hero)
    return tr_static(hero.class) if rank == hero.class else "%s · %s" % [tr_static(hero.class), tr_static(rank)]

static func tr_static(text: String) -> String:
    return TranslationServer.translate(text)

## One level-up choice as "what, from, to" for this hero, from the same rules that apply it. The new level counts:
## a rank earned with it is part of "to".
static func improvement(hero: Dictionary, attribute: String) -> Dictionary:
    var after := hero.duplicate(true)
    after[attribute] = after.get(attribute, 0) + Heroes.IMPROVEMENTS[attribute].amount
    after.level = int(after.get("level", 1)) + 1
    var values: Array[String] = []
    for candidate: Dictionary in [hero, after]:
        match attribute:
            "attack_bonus", "defense_bonus":
                values.append("+" + _format_percent(commander_bonus([candidate], attribute)))
            "leadership":
                values.append(str(capacity(candidate)))
            "movement_bonus":
                values.append("+%d" % Heroes.highest([candidate], attribute))
            _:
                values.append(str(Heroes.highest([candidate], attribute)))
    return {"name": IMPROVEMENT_NAMES[attribute], "before": values[0], "after": values[1]}

## What the choice changes for the hero's army. Only leadership adds up; of the rest the best hero counts, so a choice
## that another hero in the army already matches says so. In battles for a settlement the siege rank counts as well, and
## there this hero may lead although the other one leads in the field.
static func improvement_effect(hero: Dictionary, attribute: String, army_heroes: Array) -> String:
    var after := hero.duplicate(true)
    after[attribute] = after.get(attribute, 0) + Heroes.IMPROVEMENTS[attribute].amount
    after.level = int(after.get("level", 1)) + 1
    var others := army_heroes.filter(func(other: Dictionary) -> bool: return other.id != hero.id)
    if attribute != "leadership" and not others.is_empty():
        var gains := false
        for siege: String in {"attack_bonus": ["", "siege_attack"], "defense_bonus": ["", "siege_defense"]}.get(attribute, [""]):
            var rival := 0.0
            for other: Dictionary in others:
                rival = maxf(rival, _contribution(other, attribute, siege))
            var own := _contribution(after, attribute, siege)
            gains = gains or (own > rival and not is_equal_approx(own, rival))
        if not gains:
            return tr_static("No gain beside another hero")
    return tr_static(IMPROVEMENT_EFFECTS[attribute])

static func _contribution(hero: Dictionary, attribute: String, siege: String) -> float:
    if not attribute in ["attack_bonus", "defense_bonus"]:
        return Heroes.highest([hero], attribute)
    return commander_bonus([hero], attribute) + (Heroes.milestone_bonus(hero, siege) if siege != "" else 0.0)

static func capacity(hero: Dictionary) -> int:
    var base: int = hero.get("leadership", 0) + int(Artifacts.bonus(hero, "leadership"))
    return base * (100 + int(Heroes.milestone_bonus(hero, "leadership_percent"))) / 100

static func details(hero: Dictionary) -> String:
    var lines := PackedStringArray([
        "%s · %s · Level %d · %d XP" % [hero.name, title(hero), hero.level, hero.get("experience", 0)],
        "Personal attack %d · Defense %d · Health %d / %d" % [
            Battle.HERO_ATTACK + int(Artifacts.bonus(hero, "attack")),
            Battle.HERO_DEFENSE + int(Artifacts.bonus(hero, "defense")),
            hero.get("hp", Battle.HERO_HP), hero.get("max_hp", Battle.HERO_HP),
        ],
        "Leadership %d · Scouting %d" % [capacity(hero), Heroes.highest([hero], "scouting")],
    ])
    var abilities := PackedStringArray()
    var attack_bonus := commander_bonus([hero], "attack_bonus")
    var defense_bonus := commander_bonus([hero], "defense_bonus")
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
            func(option: String) -> String: return Heroes.IMPROVEMENTS[option].description.replace(" percentage points", "%"))))
    return "\n".join(lines)


## The bonus battles use: the best commander counts, class bonus included (Battle.COMMANDERS).
static func commander_bonus(heroes: Array, attribute: String) -> float:
    var highest := 0.0
    for hero: Dictionary in heroes:
        highest = maxf(highest, Battle.COMMANDERS.get(hero.get("class", ""), {}).get(attribute, 0.0)
            + hero.get(attribute, 0.0) + Artifacts.bonus(hero, attribute)
            + Heroes.milestone_bonus(hero, attribute))
    return highest

static func _format_percent(value: float) -> String:
    return "%d%%" % roundi(value * 100.0)
