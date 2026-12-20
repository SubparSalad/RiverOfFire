extends Control
## The minimap in the top-right corner of the town, the world map and the
## field: a live top-down view of the scene from an orthographic camera,
## north up, with markers for people, quests and exits on top, and the
## leader's arrow in the middle. Toggle with the "minimap" action.
##
## A scene sets it up with setup(leader, span) and supplies its markers
## through markers_fn: a Callable returning an Array of
## [Vector3 position, Color, String shape] where shape is "dot", "star"
## (quest or Unique), "door" (an exit) or "objective" (where the current
## objective sends the party: a gold diamond on its point with a slow pulse
## ring, scripts/ui/objective_marker.gd).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

const SIZE := 248.0
const VIEW_PX := 192

var leader: Node3D
## Metres shown across the map.
var span := 60.0
var markers_fn := Callable()

var _vp: SubViewport
var _cam: Camera3D
var _view: TextureRect
var _overlay: Control
var _frame_tick := 0


func setup(target: Node3D, metres: float) -> void:
	leader = target
	span = metres
	name = "Minimap"
	add_to_group("minimap")
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -SIZE - 28
	offset_right = -28
	offset_top = 24
	offset_bottom = 24 + SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.frame("panel"))
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_vp = SubViewport.new()
	_vp.size = Vector2i(VIEW_PX, VIEW_PX)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.positional_shadow_atlas_size = 0
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = span
	_cam.near = 1.0
	_cam.far = 140.0
	_cam.rotation_degrees = Vector3(-90, 0, 0)
	# A flat, fog-free look so the ground reads clearly from above.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.72, 0.66)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_cam.environment = env
	_vp.add_child(_cam)
	_view = TextureRect.new()
	_view.texture = _vp.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.offset_left = 10
	_view.offset_top = 10
	_view.offset_right = -10
	_view.offset_bottom = -10
	_view.modulate = Color(0.9, 0.88, 0.82)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	# gameplay/minimap is the default; M (the minimap action) flips it and
	# writes it back, and the options screen's change shows at once.
	visible = bool(Settings.get_value("gameplay/minimap"))
	if not Settings.changed.is_connected(_on_setting_changed):
		Settings.changed.connect(_on_setting_changed)


func _on_setting_changed(key: String, value: Variant) -> void:
	if key == "gameplay/minimap":
		visible = bool(value)


func _process(_delta: float) -> void:
	if leader == null or not is_instance_valid(leader):
		return
	if InputMap.has_action("minimap") and Input.is_action_just_pressed("minimap") and GameState.can_interact():
		Settings.set_value("gameplay/minimap", not visible)
	_cam.position = Vector3(leader.global_position.x, leader.global_position.y + 70.0, leader.global_position.z)
	_overlay.queue_redraw()


## Map pixel (inside the frame) for a world position.
func to_map(world: Vector3) -> Vector2:
	var inner := _overlay.size - Vector2(20, 20)
	var rel := Vector2(world.x - leader.global_position.x, world.z - leader.global_position.z) / span
	return Vector2(10, 10) + inner * 0.5 + rel * inner


func marker_count() -> int:
	return markers_fn.call().size() if markers_fn.is_valid() else 0


func _draw_overlay() -> void:
	if leader == null or not is_instance_valid(leader):
		return
	var inner := Rect2(Vector2(10, 10), _overlay.size - Vector2(20, 20))
	if markers_fn.is_valid():
		for m: Array in markers_fn.call():
			var p := to_map(m[0])
			var col: Color = m[1]
			var shape: String = m[2] if m.size() > 2 else "dot"
			# Off-map markers sit on the edge so the way to them shows.
			var clamped := Vector2(clampf(p.x, inner.position.x + 6, inner.end.x - 6), clampf(p.y, inner.position.y + 6, inner.end.y - 6))
			var edge := clamped != p
			match shape:
				"star":
					_star(clamped, 8.0 if not edge else 6.0, col)
				"door":
					_overlay.draw_rect(Rect2(clamped - Vector2(6, 6), Vector2(12, 12)), col)
					_overlay.draw_rect(Rect2(clamped - Vector2(6, 6), Vector2(12, 12)), Color(0.05, 0.04, 0.04), false, 2.0)
				"objective":
					_diamond(clamped, 9.0 if not edge else 7.0, col)
				_:
					_overlay.draw_circle(clamped, 5.5 if not edge else 4.0, Color(0.05, 0.04, 0.04))
					_overlay.draw_circle(clamped, 4.0 if not edge else 3.0, col)
	# The leader: an arrow pointing the way they face.
	var c := inner.get_center()
	var fwd := Vector2(0, 1)
	if "heading" in leader:
		var h: Vector3 = leader.get("heading")
		if Vector2(h.x, h.z).length() > 0.01:
			fwd = Vector2(h.x, h.z).normalized()
	var side := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([c + fwd * 11.0, c - fwd * 7.0 + side * 7.0, c - fwd * 3.0, c - fwd * 7.0 - side * 7.0])
	_overlay.draw_colored_polygon(pts, UiTheme.GOLD)
	_overlay.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.05, 0.04, 0.04), 2.0)
	# North.
	_overlay.draw_string(UiTheme.font("bold"), Vector2(inner.get_center().x - 6, inner.position.y + 20), "N",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiTheme.PARCHMENT)


func _star(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	_overlay.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	_overlay.draw_polyline(pts, Color(0.05, 0.04, 0.04), 1.5)


## The objective: a diamond set on its point, taller than a door's square,
## with a dark rim and a ring that pulses outward so it reads at a glance.
func _diamond(p: Vector2, r: float, col: Color) -> void:
	var pulse := fmod(Time.get_ticks_msec() / 1000.0, 1.4) / 1.4
	_overlay.draw_arc(p, r + 3.0 + pulse * 6.0, 0.0, TAU, 24, Color(col, 0.75 * (1.0 - pulse)), 2.0)
	var pts := PackedVector2Array([p + Vector2(0, -r * 1.3), p + Vector2(r, 0), p + Vector2(0, r * 1.3), p + Vector2(-r, 0)])
	_overlay.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	_overlay.draw_polyline(pts, Color(0.05, 0.04, 0.04), 2.0)
