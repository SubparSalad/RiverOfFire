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
## Swap any of them for a recorded file by loading an AudioStream with the
## same name into `streams`.

const RATE := 22050

var streams := {}
## Extra linear gain on every effect. The player's volumes are the SFX and UI
## buses (Settings, Options > Audio).
var volume := 1.0
## Menu cues go to the UI bus, the rest to SFX.
const UI_SOUNDS := ["tick", "open", "coin"]
var _players: Array[AudioStreamPlayer] = []
var _next := 0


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


func play(id: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not streams.has(id) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.bus = "UI" if id in UI_SOUNDS else "SFX"
	p.stream = streams[id]
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.volume_db = volume_db + linear_to_db(maxf(volume, 0.0001))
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
