extends "res://scripts/ui/info_window.gd"

## What the AI levels of New Campaign mean and what they do to the score (#920).

const CampaignChoices = preload("res://scripts/ui/campaign_choices.gd")
const ScoreText = preload("res://scripts/ui/score_text.gd")
const GameState = preload("res://scripts/core/game_state.gd")
const LEVELS: Array[String] = [
    "Rivals explore and seldom attack, but take undefended cities. They leave treasure chests alone.",
    "Rivals attack when the odds are in their favor. On maps above Extra Small they come looking for you. Neutral cities are better defended.",
    "Rivals take even fights. On maps above Extra Small they set out within days. Neutral cities are defended best.",
]

## What only a Hard rival gets, in numbers (#961).
static func hard_advantage(scenario: String) -> String:
    var percent := GameState.HARD_SETTLEMENT_INCOME_PERCENT if scenario == GameState.EXTRA_SMALL else GameState.HARD_WIDE_INCOME_PERCENT
    return TranslationServer.translate("Hard rivals have an advantage: %s more gold and %d more troops at the start, and %d%% more income from cities.") \
        % [ScoreText.number(GameState.HARD_OPENING_GOLD_BONUS), GameState.hard_opening_troops(), percent]

func _init() -> void:
    super()
    name = "AiHelp"

func open(css_unit: float, scenario := GameState.SEEDED_SMALL) -> void:
    var column := begin(tr("AI Levels"), css_unit)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(scroll)
    var list := VBoxContainer.new()
    list.add_theme_constant_override("separation", int(4 * unit))
    scroll.add_child(list)
    for level in LEVELS.size():
        list.add_child(paragraph(tr("%s · score ×%s") % [tr(CampaignChoices.DIFFICULTIES[level]), ScoreText.factor(level)], 16, RealmUi.GOLD, true))
        list.add_child(paragraph(tr(LEVELS[level]), 15))
        if level == CampaignChoices.FactionSetup.AiDifficulty.HARD:
            list.add_child(paragraph(hard_advantage(scenario), 15))
    list.add_child(paragraph(tr("Different levels together"), 16, RealmUi.GOLD, true))
    list.add_child(paragraph(tr("The score uses their average, rounded down. Neutral cities are defended as for the strongest."), 15))
    list.add_child(paragraph(tr("Two or more humans"), 16, RealmUi.GOLD, true))
    list.add_child(paragraph(tr("A shared campaign has no score and no place in the Hall of Fame."), 15))
    present(column)
    # As tall as the words, or as the screen allows; wrapped lines know their height once they have their width.
    var most := Styles.room(self).y - 150.0 * unit
    scroll.custom_minimum_size = Vector2(width, most)
    await get_tree().process_frame
    if is_instance_valid(list) and list.is_inside_tree():
        scroll.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, most)
