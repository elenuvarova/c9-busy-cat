class_name Sound
extends Node
## Sound effects and music, adapted from Quack. A small pool of players lets
## effects overlap. The music is one party loop in two mixes, full and muffled,
## started together and kept in sync; only their volumes change (no bus
## effects, which the web build lacks). Missing files are skipped, so the game
## runs silently without assets and in tests.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_FULL := "res://assets/audio/music/party.mp3"
const MUSIC_MUFFLED := "res://assets/audio/music/party_muffled.mp3"
const POOL := 8
const SFX_DB := -4.0
## Music while the cat works: the muffled mix, as if from its headphones.
const MUSIC_DB := -14.0
## Each fun tier turns the full mix up this much.
const TIER_DB := 2.0
const SILENT_DB := -80.0
## The browser build has no limiter (see _limit_master), so its whole mix sits lower.
const WEB_HEADROOM_DB := -2.0
## Seconds for a mix change to fade.
const FADE := 0.15

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _full: AudioStreamPlayer
var _muffled: AudioStreamPlayer
var _want_full := SILENT_DB
var _want_muffled := MUSIC_DB
## Master volume 0..1, from the operator menu.
var volume := 1.0:
	set(value):
		volume = clampf(value, 0.0, 1.0)
		AudioServer.set_bus_volume_db(0, volume_db(volume, OS.has_feature("web")))
## Names played, newest last; tests read it.
var played: Array[StringName] = []
var _want_music := false
## Set from the operator menu. Turned back on during a day, the day gets its
## music back.
var music_enabled := true:
	set(value):
		var was := music_enabled
		music_enabled = value
		if value != was:
			music(_want_music)
## True while the operator menu is open: the music holds where it is.
var hushed := false:
	set(value):
		hushed = value
		for p: AudioStreamPlayer in [_full, _muffled]:
			if p != null:
				p.stream_paused = value


static func volume_db(v: float, web := false) -> float:
	return SILENT_DB if v <= 0.001 else linear_to_db(v) + (WEB_HEADROOM_DB if web else 0.0)


func _ready() -> void:
	_limit_master()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.volume_db = SFX_DB
		add_child(p)
		_players.append(p)
	# Load every effect now: no hitch on a first play, and memory stays flat.
	for f in DirAccess.get_files_at(SFX_DIR):
		if f.ends_with(".wav") or f.ends_with(".wav.import"):
			_stream(StringName(f.get_slice(".", 0)))
	_full = _music_player(MUSIC_FULL)
	_muffled = _music_player(MUSIC_MUFFLED)


## Without it the ×5 party with a catch on top crackles on loud speakers.
## Effects do not run in the browser build. There the peak at full volume was 0.90 to 1.10
## of full scale, by how the sounds fell together (tools/web_flows.cjs, loudness): hence
## WEB_HEADROOM_DB.
static func _limit_master() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(bus, limiter)


func _music_player(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = SILENT_DB
	if ResourceLoader.exists(path):
		var s: AudioStream = load(path)
		if s is AudioStreamMP3:
			s = s.duplicate()
			s.loop = true
		p.stream = s
	add_child(p)
	return p


func play(sfx: StringName, pitch := 1.0) -> void:
	played.append(sfx)
	if played.size() > 64:
		played.pop_front()
	var stream := _stream(sfx)
	if stream == null or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.play()


## Starts or stops both mixes together, from the start of the loop.
func music(on: bool) -> void:
	if _full == null:
		return
	_want_music = on
	if not on or not music_enabled:
		_full.stop()
		_muffled.stop()
		return
	if _full.playing:
		return
	mix(false, 0)
	_full.volume_db = _want_full
	_muffled.volume_db = _want_muffled
	if _full.stream != null and _muffled.stream != null:
		_full.play()
		_muffled.play()
		hushed = hushed # music started under the menu waits for it to close


func music_playing() -> bool:
	return _full != null and _full.playing and not _full.stream_paused


## Which mix is heard: the full one while the cat plays (louder per tier),
## else the muffled one.
func mix(playing: bool, tier: int) -> void:
	_want_full = MUSIC_DB + 6.0 + TIER_DB * tier if playing else SILENT_DB
	_want_muffled = SILENT_DB if playing else MUSIC_DB


func full_level() -> float:
	return _want_full


func muffled_level() -> float:
	return _want_muffled


func _process(delta: float) -> void:
	if _full == null or not _full.playing:
		return
	var k := clampf(delta / FADE, 0.0, 1.0)
	_full.volume_db = lerpf(_full.volume_db, _want_full, k)
	_muffled.volume_db = lerpf(_muffled.volume_db, _want_muffled, k)
	# Keep the muffled mix on the full one's beat.
	if absf(_muffled.get_playback_position() - _full.get_playback_position()) > 0.05:
		_muffled.seek(_full.get_playback_position())


func _stream(sfx: StringName) -> AudioStream:
	if not _streams.has(sfx):
		var path := SFX_DIR + String(sfx) + ".wav"
		_streams[sfx] = load(path) if ResourceLoader.exists(path) else null
	return _streams[sfx]
