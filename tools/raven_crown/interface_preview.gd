extends SceneTree
## Renders actual StyleBoxTexture resources at the intended phone sizes.

const ART := "res://assets/raven_crown/"
var failures := 0


func _initialize() -> void:
    call_deferred("_preview")


func _preview() -> void:
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
    var backdrop := ColorRect.new()
    backdrop.color = Color("#242018")
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(backdrop)

    var toolbar := _panel("toolbar", Rect2(0, 0, 390, 53), backdrop)
    var title := Label.new()
    title.text = "450 gold     Day 8     End Turn"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.custom_minimum_size.y = 44
    toolbar.add_child(title)

    var carousel := _panel("carousel", Rect2(8, 115, 54, 224), backdrop)
    var tiles := VBoxContainer.new()
    carousel.add_child(tiles)
    for name: String in ["city-human-castle", "city-village", "city-town", "city-orc-fortress"]:
        tiles.add_child(_portrait(name))

    for index: int in range(6):
        var x := 12 + 56 * index
        var names := ["spearmen", "archers", "cavalry", "fliers", "heavy-shooters", "dragons"]
        var portrait := _portrait("troop-" + names[index])
        backdrop.add_child(portrait)
        portrait.position = Vector2(x, 62)
        portrait.size = Vector2(44, 44)
        _panel("slot-frame", Rect2(x, 62, 44, 44), backdrop)

    var parchment := _panel("parchment", Rect2(76, 115, 304, 224), backdrop)
    var message := Label.new()
    message.add_theme_color_override("font_color", Color("#282014"))
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    message.text = "Dawn of Day 8\nMarket complete"
    parchment.add_child(message)

    var button := _panel("navy-button", Rect2(96, 352, 168, 44), backdrop)
    var caption := Label.new()
    caption.text = "Continue"
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    button.add_child(caption)

    await process_frame
    await process_frame
    _verify(toolbar, Vector2(390, 53), "toolbar")
    _verify(carousel, Vector2(54, 224), "carousel")
    for child: Control in tiles.get_children():
        _verify(child, Vector2(44, 44), "carousel tile")
    for child: Control in backdrop.get_children():
        if child.get_meta("style", "") == "slot-frame":
            _verify(child, Vector2(44, 44), "troop slot")

    var arguments := OS.get_cmdline_user_args()
    if arguments.size() == 1 and failures == 0:
        await RenderingServer.frame_post_draw
        if root.get_texture().get_image().save_png(arguments[0]) != OK:
            failures += 1
    quit(failures)


func _panel(style: String, bounds: Rect2, parent: Control) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.set_meta("style", style)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var skin := load(ART + "interface/" + style + "-style.tres") as StyleBoxTexture
    if skin == null:
        push_error("Could not load " + style)
        failures += 1
    else:
        panel.add_theme_stylebox_override("panel", skin)
    parent.add_child(panel)
    panel.position = bounds.position
    panel.size = bounds.size
    return panel


func _portrait(name: String) -> TextureRect:
    var image := TextureRect.new()
    image.texture = load(ART + "portraits/" + name + ".png")
    image.custom_minimum_size = Vector2(44, 44)
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    return image


func _verify(control: Control, expected: Vector2, part: String) -> void:
    if not control.size.is_equal_approx(expected):
        push_error("%s expected %s, got %s" % [part, expected, control.size])
        failures += 1
