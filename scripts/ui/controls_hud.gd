extends CanvasLayer
class_name ControlsHud
## Touch controls for mobile. Desktop players keep the keyboard/mouse.

const JOY_RADIUS := 76.0
const BUTTON_RADIUS := 62.0
const JOY_MARGIN := Vector2(112.0, 132.0)
const FIRE_MARGIN := Vector2(112.0, 132.0)

var _is_seeker := false
var _mobile := false
var _stick_touch := -1
var _fire_touch := -1
var _stick_vector := Vector2.ZERO
var _overlay: Control


func show_for(is_seeker: bool) -> void:
	_is_seeker = is_seeker
	_mobile = OS.has_feature("android") or OS.has_feature("ios")
	if not _mobile:
		_show_desktop_reference()
		return

	_overlay = TouchOverlay.new()
	_overlay.is_seeker = _is_seeker
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)


func _show_desktop_reference() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.position = Vector2(14, -14)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)

	var margin := MarginContainer.new()
	for s in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + s, 12)
	for s in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 8)
	panel.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 3)
	margin.add_child(grid)

	var rows: Array = [
		["WASD", "Move"], ["Mouse", "Look"],
		["Space", "Jump"], ["LMB" if _is_seeker else "P", "Shoot" if _is_seeker else "Paint"],
	]
	for row in rows:
		var key := Label.new()
		key.text = row[0]
		key.add_theme_color_override("font_color", Color(1.0, 0.48, 0.16))
		key.add_theme_font_size_override("font_size", 15)
		grid.add_child(key)
		var desc := Label.new()
		desc.text = row[1]
		desc.add_theme_color_override("font_color", Color(0.85, 0.87, 0.93))
		desc.add_theme_font_size_override("font_size", 15)
		grid.add_child(desc)


class TouchOverlay extends Control:
	var is_seeker := false
	var stick_id := -1
	var fire_id := -1
	var stick := Vector2.ZERO

	func _ready() -> void:
		set_process_input(true)
		queue_redraw()

	func _draw() -> void:
		var size := get_viewport_rect().size
		var center := Vector2(112.0, size.y - 132.0)
		draw_circle(center, 76.0, Color(0.06, 0.07, 0.09, 0.42))
		draw_arc(center, 76.0, 0.0, TAU, 64, Color(1.0, 0.48, 0.16, 0.9), 4.0)
		var knob := center + stick * 43.0
		draw_circle(knob, 34.0, Color(1.0, 0.35, 0.10, 0.82))
		draw_arc(knob, 34.0, 0.0, TAU, 48, Color(1.0, 0.76, 0.42, 0.95), 3.0)

		if is_seeker:
			var fire_center := Vector2(size.x - 112.0, size.y - 132.0)
			draw_circle(fire_center, 62.0, Color(0.72, 0.12, 0.07, 0.82))
			draw_arc(fire_center, 62.0, 0.0, TAU, 64, Color(1.0, 0.58, 0.24, 0.98), 4.0)
			draw_string(ThemeDB.fallback_font, fire_center + Vector2(-30.0, 7.0), "ATIRAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

	func _input(event: InputEvent) -> void:
		var size := get_viewport_rect().size
		var stick_center := Vector2(112.0, size.y - 132.0)
		var fire_center := Vector2(size.x - 112.0, size.y - 132.0)

		if event is InputEventScreenTouch:
			if event.pressed:
				if stick_id == -1 and event.position.distance_to(stick_center) <= 112.0:
					stick_id = event.index
					_update_stick(event.position, stick_center)
					get_viewport().set_input_as_handled()
				elif is_seeker and fire_id == -1 and event.position.distance_to(fire_center) <= 78.0:
					fire_id = event.index
					Input.action_press("fire")
					get_viewport().set_input_as_handled()
			else:
				if event.index == stick_id:
					stick_id = -1
					stick = Vector2.ZERO
					_release_move()
					queue_redraw()
					get_viewport().set_input_as_handled()
				if event.index == fire_id:
					fire_id = -1
					Input.action_release("fire")
					get_viewport().set_input_as_handled()

		elif event is InputEventScreenDrag:
			if event.index == stick_id:
				_update_stick(event.position, stick_center)
				get_viewport().set_input_as_handled()

	func _update_stick(pos: Vector2, center: Vector2) -> void:
		var delta := pos - center
		stick = delta.limit_length(76.0) / 76.0
		Input.action_press("move_right", maxf(stick.x, 0.0))
		Input.action_press("move_left", maxf(-stick.x, 0.0))
		Input.action_press("move_back", maxf(stick.y, 0.0))
		Input.action_press("move_forward", maxf(-stick.y, 0.0))
		queue_redraw()

	func _release_move() -> void:
		for action in ["move_right", "move_left", "move_back", "move_forward"]:
			Input.action_release(action)
