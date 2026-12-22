extends RefCounted

## How a battle forecast looks (#562): one label and one color per category, shared by the map badge, the outline of the
## target tile and the attack confirmation. The category itself always comes from the engine's knowledge-safe forecast;
## nothing here measures strength, so nothing here can disclose what scouting has not.

const UNKNOWN := "unknown"
const STYLES := {
    "decisive_victory": {"label": "Decisive Victory", "color": Color("1f7a3a"), "text": Color.WHITE},
    "likely_victory": {"label": "Likely Victory", "color": Color("8fd16a"), "text": Color("17230f")},
    "close_battle": {"label": "Close Battle", "color": Color("f5cf3f"), "text": Color("2a2008")},
    "likely_defeat": {"label": "Likely Defeat", "color": Color("ec8a2c"), "text": Color("2a1505")},
    "crushing_defeat": {"label": "Crushing Defeat", "color": Color("c22f2a"), "text": Color.WHITE},
    UNKNOWN: {"label": "Unknown", "color": Color("8b9097"), "text": Color("14181d")},
}
## The odds are against the player: attacking takes a deliberate second decision.
const DEFEATS := ["likely_defeat", "crushing_defeat"]

## The engine's difficulty bands, in its own words, for predictions that carry no category of their own.
const BANDS := {"trivial": "decisive_victory", "easy": "likely_victory", "moderate": "close_battle",
    "hard": "likely_defeat", "deadly": "crushing_defeat"}

static func category(prediction: Dictionary) -> String:
    if prediction.has("category"):
        return str(prediction.category)
    # A scout who cannot tell the troop types apart has no forecast worth a color.
    if int(prediction.get("tier", 0)) <= 0:
        return UNKNOWN
    return BANDS.get(str(prediction.get("difficulty", "")), UNKNOWN)

static func style(category: String) -> Dictionary:
    return STYLES.get(category, STYLES[UNKNOWN])

static func label(category: String) -> String:
    return TranslationServer.translate(style(category).label)

static func color(category: String) -> Color:
    return style(category).color

static func text_color(category: String) -> Color:
    return style(category).text

static func is_defeat(category: String) -> bool:
    return category in DEFEATS
