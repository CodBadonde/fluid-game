class_name Screen
extends Node2D
## Base for menu screens: centres a 720 x 1440 frame on any screen shape and
## paints the world's background colours edge to edge.

var top_y := 0.0
var bottom_y := 1440.0
var safe_top := 0.0
var safe_bottom := 1440.0
var left_x := 0.0
var right_x := 720.0
var ui: Control


func _enter_tree() -> void:
	_layout()


func _ready() -> void:
	SaveData.load_data()
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	build()
	place()
	get_viewport().size_changed.connect(func():
		_layout()
		place()
		queue_redraw())


func _layout() -> void:
	var vis := get_viewport().get_visible_rect().size
	var ox := (vis.x - 720.0) * 0.5
	var oy := (vis.y - 1440.0) * 0.5
	position = Vector2(ox, oy)
	left_x = -ox
	right_x = 720.0 + ox
	top_y = -oy
	bottom_y = 1440.0 + oy
	# Keep text and buttons clear of the camera hole and rounded corners.
	var ins := Pal.safe_insets(get_viewport())
	safe_top = top_y + ins.x
	safe_bottom = bottom_y - ins.y


## Override: create controls.
func build() -> void:
	pass


## Override: position controls (called again when the screen size changes).
func place() -> void:
	pass


func draw_background() -> void:
	var r := Rect2(left_x, top_y, right_x - left_x, bottom_y - top_y)
	var w: Dictionary = Levels.WORLDS[0]
	var c0: Color = w.bg
	var c1: Color = w.bg2
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([c0, c0, c1, c1]))
	var hills := PackedVector2Array()
	for i in 25:
		var x := left_x + (right_x - left_x) * i / 24.0
		hills.append(Vector2(x, bottom_y - 220 + sin(x * 0.012) * 30 + cos(x * 0.005) * 20))
	hills.append(Vector2(right_x, bottom_y))
	hills.append(Vector2(left_x, bottom_y))
	draw_colored_polygon(hills, Pal.BG3)


static func star_pill(ci: CanvasItem, pos: Vector2, text: String) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.WHITE
	sb.set_corner_radius_all(32)
	sb.set_border_width_all(4)
	sb.border_color = Pal.INK
	sb.anti_aliasing = true
	var f := Pal.get_font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var r := Rect2(pos - Vector2(tw + 92, 0), Vector2(tw + 92, 64))
	ci.draw_style_box(sb, r)
	UI.draw_star(ci, r.position + Vector2(38, 32), 20, true)
	ci.draw_string(f, r.position + Vector2(66, 44), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Pal.INK)
