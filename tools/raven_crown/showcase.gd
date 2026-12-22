extends Control
## Standalone art review. Launch showcase.tscn at 390 × 844.

const PACK := "res://assets/raven_crown"
const CATEGORIES := ["settlements", "terrain", "mounted", "portraits", "interface", "objects", "artifacts", "plates"]

var grid: GridContainer
var current_category := "settlements"
var tile_size := 32


func _ready() -> void:
    get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
    var layout := VBoxContainer.new()
    add_child(layout)
    layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)

    var categories := OptionButton.new()
    for category: String in CATEGORIES:
        categories.add_item(category.capitalize())
    categories.item_selected.connect(func(index: int) -> void:
        current_category = CATEGORIES[index]
        _populate()
    )
    layout.add_child(categories)

    var zoom := OptionButton.new()
    for label: String in ["Minimum · 24 px", "Normal · 32 px", "Maximum · 48 px"]:
        zoom.add_item(label)
    zoom.select(1)
    zoom.item_selected.connect(func(index: int) -> void:
        tile_size = [24, 32, 48][index]
        _populate()
    )
    layout.add_child(zoom)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(scroll)
    grid = GridContainer.new()
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(grid)
    var arguments := OS.get_cmdline_user_args()
    if arguments.size() == 4 and arguments[0] == "--capture":
        current_category = arguments[2]
        tile_size = arguments[3].to_int()
        if current_category not in CATEGORIES or tile_size not in [24, 32, 48]:
            push_error("Expected a showcase category and cell size of 24, 32 or 48.")
            get_tree().quit(ERR_INVALID_PARAMETER)
            return
        categories.select(CATEGORIES.find(current_category))
        zoom.select([24, 32, 48].find(tile_size))
        _populate()
        _capture(arguments[1])
        return
    _populate()


func _capture(destination: String) -> void:
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var error := get_viewport().get_texture().get_image().save_png(destination)
    if error != OK:
        push_error("Could not save showcase screenshot to " + destination)
    get_tree().quit(error)


func _populate() -> void:
    for child: Node in grid.get_children():
        grid.remove_child(child)
        child.queue_free()
    grid.columns = 2

    var directory := PACK.path_join(current_category)
    var filenames := ResourceLoader.list_directory(directory)
    filenames.sort()
    for filename: String in filenames:
        if filename.get_extension().to_lower() != "png":
            continue
        var texture := load(directory.path_join(filename)) as Texture2D
        if texture == null:
            push_error("Could not load " + filename)
            continue
        var column := VBoxContainer.new()
        grid.add_child(column)

        var preview := SettlementGrid.new()
        preview.texture = texture
        preview.meadow = preload("res://assets/raven_crown/terrain/meadow-1.png")
        preview.cell_size = tile_size
        preview.show_grid = current_category == "settlements"
        var source_extent := Vector2(texture.get_size())
        if current_category in ["settlements", "terrain", "mounted", "objects"]:
            preview.custom_minimum_size = source_extent * (tile_size / 128.0)
        else:
            preview.custom_minimum_size = Vector2.ONE * tile_size * 2
        column.add_child(preview)

        var caption := Label.new()
        caption.text = filename.get_basename()
        caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        caption.add_theme_font_size_override("font_size", 12)
        column.add_child(caption)


class SettlementGrid extends Control:
    var texture: Texture2D
    var meadow: Texture2D
    var cell_size: float
    var show_grid: bool

    func _draw() -> void:
        var bounds := Rect2(Vector2.ZERO, custom_minimum_size)
        draw_rect(bounds, Color("#485639"))
        if show_grid:
            for column: int in range(3):
                for row: int in range(3):
                    draw_texture_rect(meadow, Rect2(Vector2(column, row) * cell_size, Vector2.ONE * cell_size), false)
            draw_texture_rect(texture, bounds, false)
            for index: int in range(4):
                var position := minf(index * cell_size, bounds.size.x - 1.0)
                draw_line(Vector2(position, 0), Vector2(position, bounds.size.y), Color("#24231f80"))
                draw_line(Vector2(0, position), Vector2(bounds.size.x, position), Color("#24231f80"))
        else:
            var image_size := Vector2(texture.get_size())
            image_size *= minf(bounds.size.x / image_size.x, bounds.size.y / image_size.y)
            draw_texture_rect(texture, Rect2((bounds.size - image_size) / 2.0, image_size), false)
