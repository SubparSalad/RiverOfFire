extends Node
## Music and ambience beds (style guide, "Music" and "Ambience beds").
##
## Every track is original, rendered offline by tools/audio/music.py and
## tools/audio/sfx.py into assets/audio/ (sources and licenses in
## assets/audio/CREDITS.md). Each scene names what it wants when it opens:
##   the title          play("title")
##   a town or dungeon  area(place): its data/places/ file's music and ambience
##   the world map      area(dressing): the region's data/dressings/ look for the act
##   a battle           battle(encounter), then sting("victory") on a win
## Asking for the track already playing changes nothing, so walking between
## regions with the same music never restarts it. Music plays on the Music
## bus and the beds on the Ambience bus (Sfx makes the buses), so the
## options menu can set each one's volume.

const MUSIC_DIR := "res://assets/audio/music/"
const AMBIENCE_DIR := "res://assets/audio/ambience/"
## Every track and bed the game asks for; the smoke test checks each loads.
const TRACKS := ["title", "prelude", "town", "dry", "gates", "battle", "battle_prelude", "boss", "victory", "campfire"]
const BEDS := ["meadow", "town", "wind_dry", "furnace"]
## One-shots: played once over silence, never looped.
const STINGS := ["victory"]

## What is playing now ("" for silence).
var track := ""
var bed := ""

var _music: Array[AudioStreamPlayer] = []
var _beds: Array[AudioStreamPlayer] = []
var _m := 0
var _b := 0
var _cache := {}
## The fade running on each player, so a reused player's old fade-out
## cannot stop it.
var _fades := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		_music.append(_player("Music"))
		_beds.append(_player("Ambience"))


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = -80.0
	add_child(p)
	return p


## Load a track or bed, looping unless it is a sting. Null if missing.
func stream(dir: String, id: String) -> AudioStream:
	var path := dir + id + ".ogg"
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		return null
	var s := load(path) as AudioStream
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = id not in STINGS
	_cache[path] = s
	return s


## Crossfade the music to a track ("" fades to silence).
func play(id: String, fade: float = 1.5) -> void:
	if id == track:
		return
	track = id
	_m = _swap(_music, _m, stream(MUSIC_DIR, id) if id != "" else null, fade)


## Crossfade the ambience bed ("" fades it out).
func ambience(id: String, fade: float = 2.5) -> void:
	if id == bed:
		return
	bed = id
	_b = _swap(_beds, _b, stream(AMBIENCE_DIR, id) if id != "" else null, fade)


## A short one-shot over the music, which stops (the victory sting).
func sting(id: String) -> void:
	play(id, 0.3)


## A place or dressing dictionary (Places.PLACES, a dressing's to_dict()):
## its "music" and "ambience" fields. A field left empty keeps what plays.
func area(look: Dictionary) -> void:
	var m: String = look.get("music", "")
	var a: String = look.get("ambience", "")
	if m != "":
		play(m)
	if a != "":
		ambience(a)


## The battle track for an encounter: the King's theme for a boss, the
## bright Prelude battle before the fall (act 0), else the dark battle.
func battle_track(encounter: String, act: int) -> String:
	if encounter.begins_with("boss_"):
		return "boss"
	return "battle_prelude" if act == 0 else "battle"


func battle(encounter: String) -> void:
	play(battle_track(encounter, GameState.act), 0.6)
	ambience("", 0.6)


func _swap(players: Array[AudioStreamPlayer], cur: int, s: AudioStream, fade: float) -> int:
	var old := players[cur]
	if old.playing:
		var tw := _fade(old)
		tw.tween_property(old, "volume_db", -80.0, fade)
		tw.tween_callback(old.stop)
	if s == null:
		return cur
	var nxt := (cur + 1) % players.size()
	var p := players[nxt]
	_stop_fade(p)
	p.stop()
	p.stream = s
	p.volume_db = -40.0
	p.play()
	_fade(p).tween_property(p, "volume_db", 0.0, maxf(fade * 0.6, 0.05))
	return nxt


func _stop_fade(p: AudioStreamPlayer) -> void:
	var old: Tween = _fades.get(p)
	if old != null and old.is_valid():
		old.kill()


func _fade(p: AudioStreamPlayer) -> Tween:
	_stop_fade(p)
	var tw := create_tween()
	_fades[p] = tw
	return tw
