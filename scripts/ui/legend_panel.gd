extends CenterContainer

signal finished

const PARAGRAPHS: Array[String] = [
    "Long ago, the First King united the rival kingdoms through the power of a magical Crown.",
    "After his death, the kingdom fell into war. To prevent the Crown from falling into the wrong hands, its guardians divided its power among legendary relics and scattered them across the land.",
    "Centuries later, rival warlords rise again. Whoever reunites the relics will awaken the Crown and command the ancient powers of the kingdom — powers no mortal army can withstand.",
    "Conquer your rivals or reclaim the Crown.",
    "The fate of the kingdom is yours to decide.",
]

var story: Label
var scroll: ScrollContainer
var back: Button

func _ready() -> void:
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    add_child(box)
    var heading := Label.new()
    heading.text = tr("The Legend")
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 24)
    box.add_child(heading)
    scroll = ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(540, 245)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    story = Label.new()
    story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    story.text = "\n\n".join(PARAGRAPHS.map(func(paragraph: String) -> String: return tr(paragraph)))
    scroll.add_child(story)
    back = Button.new()
    back.text = tr("Back")
    back.custom_minimum_size.y = 55
    back.pressed.connect(finished.emit)
    box.add_child(back)

func open() -> void:
    scroll.scroll_vertical = 0
    show()
    back.grab_focus()
