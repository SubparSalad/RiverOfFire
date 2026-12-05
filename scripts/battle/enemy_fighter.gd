extends "res://scripts/battle/combatant.gd"
## Common enemies of the Gates of Hades.
##   drone:  Concord rig drone. Hovers at range and fires bolts.
##   spirit: unclean spirit "wandering through waterless places" (Matt 12:43).
##           Drifts in, winds up, and lunges.
## Every counterable attack flashes red 12 ticks before it can hit (the
## Stand Firm cue), per the combat spec's "telegraph first" rule.

const Projectile := preload("res://scripts/battle/projectile.gd")

const FLASH_LEAD := 12
const KINDS := {
	"drone": {"name": "Rig Drone", "hp": 170, "atk": 34, "def": 6, "speed": 2.6, "exp": 40, "pips": 2},
	"spirit": {"name": "Unclean Spirit", "hp": 140, "atk": 38, "def": 3, "speed": 3.3, "exp": 35, "pips": 1},
}

var kind := "drone"
var exp_value := 30
var target = null
var _cd := 1.0
var _hit_done := false
var _flashed := false
var _strafe := 1.0


func setup_kind(k: String) -> void:
	kind = k
	var d: Dictionary = KINDS[k]
	display_name = d["name"]
	team = 1
	max_hp = d["hp"]
	hp = max_hp
	atk = d["atk"]
	defense = d["def"]
	move_speed = d["speed"]
	exp_value = d["exp"]
	set_ward_pips(d["pips"])
	radius = 0.5
	make_sprite(k, 0.06, 0.4)
	sprite.play([0, 1], 6.0)
	sprite.set_hover(0.7 if k == "drone" else 0.25)
	sprite.set_rim(Color(0.77, 0.29, 0.18), 1.1)
	_cd = randf_range(0.8, 2.0)
	_strafe = 1.0 if randf() < 0.5 else -1.0


func _hurt_frame() -> int:
	return 1


## Call once per windup when `ticks` reaches windup - FLASH_LEAD.
func _flash_check(windup_ticks: int) -> void:
	if not _flashed and ticks >= windup_ticks - FLASH_LEAD:
		_flashed = true
		battle.red_flash(self, target)


func _start_windup() -> void:
	set_state("windup")
	_flashed = false


func _think(delta: float) -> void:
	_cd -= delta
	if target == null or not is_instance_valid(target) or not target.is_alive():
		target = battle.nearest_opponent(self)
	if target == null:
		velocity = Vector3.ZERO
		return
	face_toward(target.position)
	var to: Vector3 = target.position - position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else Vector3.LEFT
	if kind == "drone":
		_drone(dist, dir)
	else:
		_spirit(dist, dir)


func _drone(dist: float, dir: Vector3) -> void:
	match state:
		"windup":
			velocity = Vector3.ZERO
			_flash_check(30)
			if ticks >= 30:
				var p := Projectile.new()
				p.battle = battle
				p.source = self
				p.team = team
				p.power = 1.0
				p.ward_damage = 25.0
				# Fast enough that the hit lands within the Stand Firm window.
				p.velocity = dir * 22.0
				p.position = position + Vector3(0, 1.2, 0) + dir * 0.4
				battle.add_child(p)
				p.setup(Color(0.77, 0.29, 0.18), 0.13)
				_cd = randf_range(2.2, 3.2)
				set_state("idle")
		_:
			var move := Vector3.ZERO
			if dist > 8.0:
				move = dir
			elif dist < 5.0:
				move = -dir
			move += Vector3(-dir.z, 0, dir.x) * _strafe * 0.5
			velocity = move.normalized() * move_speed if move.length() > 0.01 else Vector3.ZERO
			if _cd <= 0.0 and dist < 11.0:
				_start_windup()


func _spirit(dist: float, dir: Vector3) -> void:
	match state:
		"windup":
			velocity = -dir * 0.6
			_flash_check(33)
			if ticks >= 33:
				set_state("lunge")
				_hit_done = false
		"lunge":
			velocity = facing * 9.0
			if not _hit_done and hit_arc(1.2, 120.0, 1.0, 2.5, 0.3, 25.0) > 0:
				_hit_done = true
			if ticks >= 17:
				set_state("recover")
		"recover":
			velocity = Vector3.ZERO
			if state_time >= 0.8:
				_cd = randf_range(0.8, 1.6)
				set_state("idle")
		_:
			velocity = dir * move_speed if dist > 2.2 else Vector3(-dir.z, 0, dir.x) * _strafe * 1.5
			if _cd <= 0.0 and dist < 3.0:
				_start_windup()


func _on_hurt(_attacker, _dmg: int) -> void:
	if state == "windup" and kind == "spirit":
		set_state("idle")
		_cd = 0.6
