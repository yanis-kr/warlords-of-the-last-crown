extends MarginContainer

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
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")

func _ready() -> void:
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var shell := ResponsiveShell.new()
    add_child(shell)
    shell.heading.text = tr("The Legend")
    scroll = shell.content
    story = Label.new()
    story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    story.text = "\n\n".join(PARAGRAPHS.map(func(paragraph: String) -> String: return tr(paragraph)))
    scroll.add_child(story)
    back = Button.new()
    back.text = tr("Back")
    back.pressed.connect(finished.emit)
    shell.add_action(back)

func open() -> void:
    scroll.scroll_vertical = 0
    show()
    back.grab_focus()
