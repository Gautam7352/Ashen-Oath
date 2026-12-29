class_name AudioManager
extends Node

## Plays synthesized dark-fantasy SFX and cross-fading ambient/boss music.

var _sfx: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _amb_player: AudioStreamPlayer
var _amb_streams: Dictionary = {}
var _music_explore: AudioStream
var _music_boss: AudioStream
var _in_boss: bool = false
var _cur_amb: String = ""


func _ready() -> void:
	var names := [
		"swing_1", "swing_2", "swing_heavy",
		"hit_light", "hit_heavy", "hit_crit", "hit_resisted", "ethereal_slash",
		"dodge", "takedown", "potion", "coin", "secret", "levelup", "crate",
	]
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_sfx[n] = load(path)

	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -14.0
	add_child(_music_player)

	_amb_player = AudioStreamPlayer.new()
	_amb_player.volume_db = -20.0
	add_child(_amb_player)
	for aid in ["village", "graveyard", "crypt", "swamp"]:
		var ap := "res://assets/audio/amb_%s.wav" % aid
		if ResourceLoader.exists(ap):
			var st: AudioStream = load(ap)
			if st is AudioStreamWAV:
				st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			_amb_streams[aid] = st

	if ResourceLoader.exists("res://assets/audio/music_explore.wav"):
		_music_explore = load("res://assets/audio/music_explore.wav")
		if _music_explore is AudioStreamWAV:
			_music_explore.loop_mode = AudioStreamWAV.LOOP_FORWARD
	if ResourceLoader.exists("res://assets/audio/music_boss.wav"):
		_music_boss = load("res://assets/audio/music_boss.wav")
		if _music_boss is AudioStreamWAV:
			_music_boss.loop_mode = AudioStreamWAV.LOOP_FORWARD

	set_boss_music(false)


func play(sfx_name: String, pitch_jitter: float = 0.08, vol_db: float = -6.0) -> void:
	if not _sfx.has(sfx_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _sfx[sfx_name]
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.volume_db = vol_db
			p.play()
			return
	# Fallback reuse slot 0
	if not _players.is_empty():
		var p0 := _players[0]
		p0.stream = _sfx[sfx_name]
		p0.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
		p0.volume_db = vol_db
		p0.play()


func set_boss_music(is_boss: bool) -> void:
	if _music_player.playing and _in_boss == is_boss:
		return
	_in_boss = is_boss
	var target: AudioStream = _music_boss if is_boss else _music_explore
	if target:
		_music_player.stream = target
		_music_player.volume_db = -12.0 if is_boss else -15.0
		_music_player.play()


func set_zone_ambience(zone_id: String) -> void:
	var key := "crypt"
	if zone_id == "sanctuary": key = "village"
	elif zone_id == "courtyard": key = "graveyard"
	elif zone_id in ["swamp", "bell_tower"]: key = "swamp"
	if _cur_amb == key and _amb_player.playing:
		return
	_cur_amb = key
	if _amb_streams.has(key):
		_amb_player.stream = _amb_streams[key]
		_amb_player.play()
