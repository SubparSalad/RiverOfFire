extends Node
## Placeholder sound effects, synthesized at startup so the slice has the
## combat spec's signature cues before recorded audio exists:
##   ring   Stand Firm (a struck anvil with a bright tail)
##   scrape the red-flash warning before a counterable attack
##   break  a Ward Break (cracking iron and a low thump)
##   bell   a Petition of Prayer filling
##   hit    a weapon impact (thump plus noise)
##   gift   a gift resolving (soft chord)
##   slam   the gates slamming
## Each id now loads its original recorded-style file from
## assets/audio/sfx/<id>.wav (rendered by tools/audio/sfx.py, credits in
## assets/audio/CREDITS.md); the synthesized tone stays as the fallback.
##
## Sfx also makes the audio buses (style guide, "Sound effects", Technical
## specs): Master, Music, SFX, Ambience, Voice and UI, each with its own
## volume (set_bus_volume, saved in settings as <bus>_volume). Realm reverb
## lives on the SFX and Ambience buses. Effects play on SFX, menu sounds on UI.

const RATE := 22050
const SFX_DIR := "res://assets/audio/sfx/"
const BUSES := ["Music", "SFX", "Ambience", "Voice", "UI"]
## Ids played on the UI bus rather than SFX.
const UI_IDS := ["tick", "open", "cancel", "coin"]
## Every id with a file in assets/audio/sfx/ (the smoke test loads each).
const FILES := ["ring", "scrape", "break", "bell", "hit", "gift", "slam", "tick", "open", "coin",
		"cancel", "swing", "heal", "enemy_down", "step", "loot"]

var streams := {}
## Linear volume of the SFX bus (camp menu Options).
var volume := 0.8:
	set(v):
		volume = v
		set_bus_volume("SFX", v)
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _enter_tree() -> void:
	make_buses()


## Add the game's buses after Master, once. SFX and Ambience get the realm
## reverb (dry and small by default; set_reverb changes it per place).
static func make_buses() -> void:
	for b: String in BUSES:
		if AudioServer.get_bus_index(b) != -1:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_send(i, "Master")
		if b in ["SFX", "Ambience"]:
			var r := AudioEffectReverb.new()
			r.room_size = 0.35
			r.damping = 0.6
			r.wet = 0.12
			r.dry = 1.0
			AudioServer.add_bus_effect(i, r)


## Linear volume (0 to 1) of a bus by name.
static func set_bus_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


static func bus_volume(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	if i == -1 or AudioServer.is_bus_mute(i):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(i))


## The realm's reverb on the SFX and Ambience buses: 0 dry (open sky) to 1
## (the Gates' stone halls).
static func set_reverb(amount: float) -> void:
	for b: String in ["SFX", "Ambience"]:
		var i := AudioServer.get_bus_index(b)
		if i == -1 or AudioServer.get_bus_effect_count(i) == 0:
			continue
		var r := AudioServer.get_bus_effect(i, 0) as AudioEffectReverb
		if r != null:
			r.room_size = lerpf(0.2, 0.85, amount)
			r.wet = lerpf(0.06, 0.35, amount)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	streams["ring"] = _tone([1760.0, 2637.0, 3520.0, 4186.0], 1.1, 9.0, 0.0, 0.5)
	streams["scrape"] = _tone([1200.0, 1900.0], 0.18, 20.0, 0.6, 0.35)
	streams["break"] = _tone([70.0, 140.0, 523.0, 830.0], 0.7, 6.0, 0.5, 0.7)
	streams["bell"] = _tone([523.25, 1046.5, 1568.0, 2093.0], 1.6, 3.0, 0.0, 0.4)
	streams["hit"] = _tone([90.0, 180.0], 0.16, 26.0, 0.8, 0.6)
	streams["gift"] = _tone([392.0, 493.9, 587.3, 784.0], 1.0, 3.5, 0.0, 0.3)
	streams["slam"] = _tone([45.0, 60.0, 90.0], 1.2, 3.0, 0.7, 0.9)
	streams["tick"] = _tone([1318.5, 2637.0], 0.06, 40.0, 0.1, 0.25)
	streams["open"] = _tone([196.0, 293.7, 392.0], 0.5, 6.0, 0.15, 0.3)
	streams["coin"] = _tone([1567.98, 2093.0, 3135.96], 0.35, 12.0, 0.0, 0.3)
	for id: String in FILES:
		var path := SFX_DIR + id + ".wav"
		if ResourceLoader.exists(path):
			streams[id] = load(path)


func play(id: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not streams.has(id) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = streams[id]
	p.bus = "UI" if id in UI_IDS else "SFX"
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.volume_db = volume_db
	p.play()


## Sum of decaying sine partials plus optional noise, as 16-bit mono PCM.
func _tone(freqs: Array, length: float, decay: float, noise: float, gain: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freqs[0] * 100.0)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * decay) * minf(1.0, t * 400.0)
		var v := 0.0
		for k in freqs.size():
			var f: float = freqs[k]
			v += sin(TAU * f * t) / float(k + 1)
		v /= 1.6
		if noise > 0.0:
			lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.35)
			v = lerpf(v, lp * 2.0, noise)
		var s := int(clampf(v * env * gain, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
