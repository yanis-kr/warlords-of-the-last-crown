extends RefCounted

## The words and numbers of a victory score (#802, #803), the same on the victory screen and in the Hall of Fame.

const Score = preload("res://scripts/core/campaign_score.gd")
const CampaignChoices = preload("res://scripts/ui/campaign_choices.gd")

static func number(value: int) -> String:
    var digits := str(absi(value))
    var grouped := ""
    while digits.length() > 3:
        grouped = "," + digits.right(3) + grouped
        digits = digits.left(-3)
    return ("-" if value < 0 else "") + digits + grouped

static func map_index(scenario: String) -> int:
    return maxi(0, CampaignChoices.MAP_SCENARIOS.find("seeded_small" if scenario == "small" else scenario))

static func map_name(scenario: String) -> String:
    return TranslationServer.translate(CampaignChoices.MAPS[map_index(scenario)])

static func factor(difficulty: int) -> String:
    return String.num(1.0 + Score.DIFFICULTY_PERCENT[difficulty] / 100.0, 1)

## [[words, points]], which add up to the score.
static func lines(facts: Dictionary) -> Array:
    var parts := Score.calculate(facts)
    var rivals: String = TranslationServer.translate("%s rivals") % TranslationServer.translate(CampaignChoices.DIFFICULTIES[facts.difficulty])
    if Score.DIFFICULTY_PERCENT[facts.difficulty] > 0:
        rivals += " (×%s)" % factor(facts.difficulty)
    return [
        [TranslationServer.translate("%s map") % map_name(facts.scenario_id), parts.map],
        [TranslationServer.translate("Won on day %d") % facts.day, parts.speed],
        [TranslationServer.translate("Battles lost: %d") % facts.battles_lost if facts.tracked else TranslationServer.translate("Battles lost: not recorded"), parts.defeats],
        [rivals, parts.rivals],
    ]

static func ending(outcome: int) -> String:
    return TranslationServer.translate(["", "Steel", "Crown", "Crown and Steel"][outcome] if outcome in [1, 2, 3] else "")

## How the score works, from the same table that it is calculated with.
static func rules() -> PackedStringArray:
    var maps := PackedStringArray()
    for index in CampaignChoices.MAPS.size():
        maps.append("%s %s" % [TranslationServer.translate(CampaignChoices.MAPS[index]), number(Score.MAPS[CampaignChoices.MAP_SCENARIOS[index]][0])])
    return PackedStringArray([
        TranslationServer.translate("The map: %s.") % ", ".join(maps),
        TranslationServer.translate("Days: a quick victory adds up to half as much again. Waiting never earns anything."),
        TranslationServer.translate("Battles: a bonus of a quarter, smaller with each battle you lose."),
        TranslationServer.translate("Rivals: Normal makes the sum %s times as high, Hard %s times. Rivals of different strength count as their average, rounded down.") % [factor(1), factor(2)],
        TranslationServer.translate("Steel and Crown count the same."),
    ])
