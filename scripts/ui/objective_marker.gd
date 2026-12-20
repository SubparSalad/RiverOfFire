extends Control
## The objective marker (content scope, Phase 1 roadmap): the objective line
## says what to do next, this shows where. Each stage of a quest in
## data/quests/ may name a target (QuestData.targets, parallel to stages):
##
##   "place:<id>"          a town or dungeon (data/places/): bethabara, gates
##   "spot:<id>"           a quest spot (SPOTS below says which scene it is in)
##   "region:<id>"         a world map region (data/regions/)
##   "npc:<town>/<id>"     a townsperson (data/npcs/<town>/<id>.tres)
##   "pos:<location>:x,z"  a point in a scene: "world", "town" or "gates"
##
## The marker follows the current objective (GameState.current_target(): the
## stage target of the first unfinished Main quest). Each scene turns it into
## a point with its own objective_target() -> Variant (a Vector3, or null):
## the world map points at the place or spot itself, or at the pass toward a
## neighbouring region; a town points at the person, or at its way out
## toward a target beyond the walls; the Gates point at the waystone, the
## door or the gates, or at the way out toward a target above ground. The
## static functions here are the part the scenes share.
##
## On screen: a small gold diamond floats over the target when it is in view,
## or sits pinned to the screen edge with a pointer toward it when it is
## not, with the distance in metres under it. The minimap marks the same
## point with its "objective" diamond. Hidden when the scene has no target,
## in dialogue, while the camp menu or a shop is open, and between scenes
## (battles have no marker).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Content := preload("res://scripts/data/content.gd")
const Places := preload("res://scripts/data/places.gd")

## Quest spots a stage target can name, and the scene each stands in. The
## scene's objective_spots() gives their positions.
const SPOTS := {
	"ewe": "world", # the lost ewe by the stream
	"tamsin": "world", # Tamsin's camp in the north woods
	"pack_leader": "world", # the jackal pack's leader in the eastern scrub
	"waystone": "gates", # the waystone camp inside the Gates
	"sealed_door": "gates", # the Concord bulkhead across the hall
	"gates": "gates", # the gates of Hades themselves, where the Porter waits
	# The Descent (data/realms/): the way down out of each realm. The Gates'
	# is offered at its waystone once the Porter has fallen.
	"gates_way": "gates",
	"sheol_way": "sheol",
	"chasm_way": "chasm",
	"gehenna_way": "gehenna",
	"abyss_way": "abyss",
	"tartarus_way": "tartarus",
	"shore_way": "shore",
}
const KINDS := ["place", "spot", "region", "npc", "pos"]
const LOCATIONS := ["world", "town", "gates"]

## Metres the diamond floats above the target's ground point.
const LIFT := 2.4
## Half the diamond's width in pixels (1080p layout); it is a little taller than wide.
const RADIUS := 15.0
## How far in from the screen edges the pinned marker stays (left and top,
## right and bottom): clear of the place name and objective line at the top
## and the button hints at the bottom.
const INSET_TOP_LEFT := Vector2(84.0, 150.0)
const INSET_BOTTOM_RIGHT := Vector2(84.0, 132.0)

## What the marker shows this frame: visible, pos (screen), edge (pinned),
## dir (toward the target, when pinned), metres (from the leader).
var state := {"visible": false, "pos": Vector2.ZERO, "edge": false, "dir": Vector2.ZERO, "metres": 0.0}
var distance_label: Label

var _scene: Node
var _leader: Node3D
var _time := 0.0


# --- stage targets (shared by the scenes) -------------------------------------------

## A stage target split at its colons: "spot:ewe" -> ["spot", "ewe"],
## "pos:gates:-4.5,33" -> ["pos", "gates", "-4.5,33"]. "" gives [""].
static func parse(target: String) -> PackedStringArray:
	return target.split(":")


## True when a stage target names something that exists ("" is allowed: a
## stage with no one place). The smoke test's content links check every one.
static func is_known(target: String) -> bool:
	if target == "":
		return true
	var p := parse(target)
	if p.size() < 2 or not KINDS.has(p[0]):
		return false
	match p[0]:
		"place":
			return p.size() == 2 and Places.PLACES.has(p[1])
		"spot":
			return p.size() == 2 and SPOTS.has(p[1])
		"region":
			return p.size() == 2 and Content.regions().has(p[1])
		"npc":
			var who := p[1].split("/")
			return p.size() == 2 and who.size() == 2 and Content.npcs(who[0]).has(who[1]) and not _place_with_npcs(who[0]).is_empty()
		"pos":
			if p.size() != 3 or not LOCATIONS.has(p[1]):
				return false
			var xz := p[2].split(",")
			return xz.size() == 2 and xz[0].is_valid_float() and xz[1].is_valid_float() \
				and (p[1] == "world" or not Places.for_location(p[1]).is_empty())
	return false


## The scene a target stands in: "world", or the location of the town or
## dungeon it is inside ("town", "gates"); "" for none or an unknown one.
static func location_of(target: String) -> String:
	var p := parse(target)
	if p.size() < 2:
		return ""
	match p[0]:
		"place":
			return String(Places.PLACES.get(p[1], {}).get("location", ""))
		"spot":
			return String(SPOTS.get(p[1], ""))
		"region":
			return "world"
		"npc":
			return String(_place_with_npcs(p[1].split("/")[0]).get("location", ""))
		"pos":
			return p[1] if LOCATIONS.has(p[1]) else ""
	return ""


## The town or dungeon a target is inside (Places.PLACES entry), or {} for
## a target out on the world map.
static func place_of(target: String) -> Dictionary:
	var p := parse(target)
	if p.size() < 2:
		return {}
	if p[0] == "place":
		return Places.PLACES.get(p[1], {})
	if p[0] == "npc":
		return _place_with_npcs(p[1].split("/")[0])
	var loc := location_of(target)
	return {} if loc == "" or loc == "world" else Places.for_location(loc)


## Where a target leads on the world map: the spot or point itself for one
## out on the map (spots: the map's objective_spots(), id -> Vector3), the
## place's map position for one inside a town or dungeon. null when the
## target is a region (the map works those out from its terrain) or unknown.
static func world_point(target: String, spots: Dictionary) -> Variant:
	var loc := location_of(target)
	if loc == "":
		return null
	if loc != "world":
		var place := place_of(target)
		if place.has("map_pos"):
			return place["map_pos"]
		return null
	var p := parse(target)
	match p[0]:
		"spot":
			return spots.get(p[1], null)
		"pos":
			if p.size() == 3:
				return _pos(p[2])
	return null


## A target's position inside the scene at `here` ("town", "gates"), from
## the scene's objective_spots() (id -> Vector3: townsfolk in a town; the
## waystone, the door and the gates in a dungeon). null when the target is
## in another scene, or is this place itself (the party is already there).
static func in_place(target: String, here: String, spots: Dictionary) -> Variant:
	if target == "" or location_of(target) != here:
		return null
	var p := parse(target)
	match p[0]:
		"spot":
			return spots.get(p[1], null)
		"npc":
			return spots.get(p[1].split("/")[-1], null)
		"pos":
			if p.size() == 3:
				return _pos(p[2])
	return null


## True when a target lies outside the scene at `here`, so the scene points
## at its way out.
static func is_elsewhere(target: String, here: String) -> bool:
	var loc := location_of(target)
	return loc != "" and loc != here


static func _place_with_npcs(town: String) -> Dictionary:
	for id: String in Places.PLACES:
		if String(Places.PLACES[id]["npcs"]) == town:
			return Places.PLACES[id]
	return {}


static func _pos(xz: String) -> Vector3:
	var v := xz.split(",")
	return Vector3(v[0].to_float(), 0.0, v[1].to_float()) if v.size() == 2 else Vector3.ZERO


# --- on screen ----------------------------------------------------------------------

## Where the marker goes for a world point: where it projects, when that is
## inside `area`; otherwise pinned to the edge of `area` on the line from
## its centre toward the target. A target behind the camera pins to the
## lower half (turn around), on the side it lies.
static func place_on_screen(cam: Camera3D, world: Vector3, area: Rect2) -> Dictionary:
	var centre := area.get_center()
	var d := Vector2.ZERO
	if not cam.is_position_behind(world):
		var p := cam.unproject_position(world)
		if area.has_point(p):
			return {"pos": p, "edge": false, "dir": Vector2.ZERO}
		d = p - centre
	else:
		# Behind the camera the projection flips; read the side from the
		# camera's own axes instead: the further behind, the lower it pins.
		var local: Vector3 = cam.global_transform.affine_inverse() * world
		d = Vector2(local.x, absf(local.y) + maxf(local.z, 0.0) + 0.5)
	if d.length() < 0.001:
		d = Vector2(0, 1)
	var half := area.size * 0.5
	var k := INF
	if absf(d.x) > 0.0001:
		k = minf(k, half.x / absf(d.x))
	if absf(d.y) > 0.0001:
		k = minf(k, half.y / absf(d.y))
	var pos := (centre + d * k).clamp(area.position, area.end)
	return {"pos": pos, "edge": true, "dir": d.normalized()}


## Put the marker on a scene's HUD layer. The scene supplies camera,
## objective_target() and, for the minimap, its own markers.
func setup(scene: Node, leader: Node3D) -> void:
	_scene = scene
	_leader = leader
	name = "ObjectiveMarker"
	add_to_group("objective_marker")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The camp menu pauses the tree; keep running so the marker hides under it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	distance_label = UiTheme.label("", 26, UiTheme.GOLD, "bold")
	distance_label.name = "Distance"
	distance_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(distance_label)
	visible = false


## The screen area the pinned marker stays inside.
func pin_area() -> Rect2:
	var r := get_viewport_rect()
	return Rect2(r.position + INSET_TOP_LEFT, r.size - INSET_TOP_LEFT - INSET_BOTTOM_RIGHT)


## Work out this frame's state from the scene's target and camera.
func refresh() -> void:
	state = {"visible": false, "pos": Vector2.ZERO, "edge": false, "dir": Vector2.ZERO, "metres": 0.0}
	if _scene == null or not is_instance_valid(_scene) or not _scene.has_method("objective_target"):
		return
	if GameState.dialogue_active or GameState.menu_open or GameState.is_transitioning():
		return
	var cam: Camera3D = _scene.get("camera") as Camera3D
	if cam == null or not cam.is_inside_tree():
		return
	var t: Variant = _scene.call("objective_target")
	if not (t is Vector3):
		return
	var target: Vector3 = t
	var at := place_on_screen(cam, target + Vector3(0, LIFT, 0), pin_area())
	var pos: Vector2 = at["pos"]
	if at["edge"]:
		pos = _clear_of_minimap(pos)
	state = {"visible": true, "pos": pos, "edge": at["edge"], "dir": at["dir"], "metres": 0.0}
	if _leader != null and is_instance_valid(_leader):
		state["metres"] = Vector2(target.x - _leader.global_position.x, target.z - _leader.global_position.z).length()


## A pinned marker slides out from under the minimap (top right), along
## whichever edge is nearer.
func _clear_of_minimap(p: Vector2) -> Vector2:
	if get_parent() == null:
		return p
	var mm: Control = get_parent().get_node_or_null("Minimap") as Control
	if mm == null or not mm.visible:
		return p
	var r := mm.get_global_rect().grow(RADIUS + 18.0)
	if not r.has_point(p):
		return p
	var below := Vector2(p.x, r.end.y)
	var left := Vector2(r.position.x, p.y)
	return below if p.distance_to(below) < p.distance_to(left) else left


func _process(delta: float) -> void:
	_time += delta
	refresh()
	visible = state["visible"]
	if not visible:
		return
	var pos: Vector2 = state["pos"]
	var metres: float = state["metres"]
	distance_label.text = "%d m" % roundi(metres)
	var sz := distance_label.get_combined_minimum_size()
	distance_label.size = sz
	# Under the floating diamond; beside a pinned one, on its inner side
	# (toward the middle of the screen), clear of the diamond.
	var at := pos + Vector2(0, RADIUS * 1.3 + 4.0 + sz.y * 0.5)
	if state["edge"]:
		var dir: Vector2 = state["dir"]
		at = pos - dir * (RADIUS * 1.3 + 8.0 + maxf(absf(dir.x) * sz.x, absf(dir.y) * sz.y) * 0.5)
	distance_label.position = (at - sz * 0.5).clamp(Vector2.ZERO, get_viewport_rect().size - sz)
	queue_redraw()


func _draw() -> void:
	if not state["visible"]:
		return
	var p: Vector2 = state["pos"]
	if not state["edge"]:
		p.y += sin(_time * 3.0) * 4.0
	var r := RADIUS
	var rim := UiTheme.ASH_1
	if state["edge"]:
		# A pointer on the diamond's outer side, toward the target.
		var dir: Vector2 = state["dir"]
		var side := Vector2(-dir.y, dir.x)
		var tip := p + dir * (r * 1.3 + 16.0)
		var tri := PackedVector2Array([tip, p + dir * (r + 2.0) + side * 9.0, p + dir * (r + 2.0) - side * 9.0])
		draw_colored_polygon(tri, UiTheme.GOLD)
		tri.append(tri[0])
		draw_polyline(tri, rim, 2.5)
	var pts := PackedVector2Array([p + Vector2(0, -r * 1.3), p + Vector2(r, 0), p + Vector2(0, r * 1.3), p + Vector2(-r, 0)])
	draw_colored_polygon(pts, UiTheme.GOLD)
	# A darker lower facet, so it reads as a cut gem rather than a flat square.
	draw_colored_polygon(PackedVector2Array([p + Vector2(r, 0), p + Vector2(0, r * 1.3), p + Vector2(-r, 0)]), UiTheme.BRONZE_4)
	pts.append(pts[0])
	draw_polyline(pts, rim, 3.0)
	var inner := PackedVector2Array([p + Vector2(0, -r * 0.55), p + Vector2(r * 0.42, 0), p + Vector2(0, r * 0.55), p + Vector2(-r * 0.42, 0), p + Vector2(0, -r * 0.55)])
	draw_polyline(inner, UiTheme.BRONZE_3, 1.5)
