class_name AudioManager
extends Node

## Plays synthesized dark-fantasy SFX, 1.2s cross-fading music/ambience,
## biome-modulated ambient beds, combo pitch escalation, rarity chimes,
## procedural NPC voice blips, and volume/mute controls.

const MUTE_DB: float = -80.0
const CROSSFADE_SEC: float = 1.2
const COMBO_PITCH_STEP: float = 0.02
const COMBO_PITCH_CAP: float = 0.18
const BLIP_RATE: int = 22050

const ZONE_AMB_CONFIG: Dictionary = {
	"sanctuary": {"stream": "village", "pitch": 1.0, "gain_db": 0.0},
	"courtyard": {"stream": "graveyard", "pitch": 1.0, "gain_db": 0.0},
	"nave": {"stream": "crypt", "pitch": 1.0, "gain_db": 0.0},
	"sanctum": {"stream": "crypt", "pitch": 0.90, "gain_db": 0.5},
	"swamp": {"stream": "swamp", "pitch": 1.0, "gain_db": 0.0},
	"abbey": {"stream": "swamp", "pitch": 0.92, "gain_db": -0.5},
	"bell_tower": {"stream": "swamp", "pitch": 0.84, "gain_db": 0.5},
	"cove": {"stream": "swamp", "pitch": 0.78, "gain_db": -1.5},
	"lab": {"stream": "crypt", "pitch": 1.18, "gain_db": -1.0},
	"wastes": {"stream": "graveyard", "pitch": 0.72, "gain_db": -0.5},
	"choir_core": {"stream": "crypt", "pitch": 0.64, "gain_db": 1.5},
}

var music_volume: float = 0.75
var sfx_volume: float = 0.85
var amb_volume: float = 0.65
var music_muted: bool = false
var sfx_muted: bool = false
var amb_muted: bool = false

var _sfx: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _voice_player: AudioStreamPlayer
var _voice_streams: Dictionary = {}
var _blip_queue: Array[Dictionary] = []
var _blip_timer: float = 0.0

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_active_a: bool = true
var _music_fade_tween: Tween = null
var _music_explore: AudioStream
var _music_boss: AudioStream
var _in_boss: bool = false

var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _amb_active_a: bool = true
var _amb_fade_tween: Tween = null
var _amb_streams: Dictionary = {}
var _cur_amb_zone: String = ""
var _cur_amb_gain_db: float = 0.0
var _combo_pitch_offset: float = 0.0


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

	_voice_player = AudioStreamPlayer.new()
	_voice_player.volume_db = -12.0
	add_child(_voice_player)
	_build_voice_blips()

	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	_music_a.volume_db = MUTE_DB
	_music_b.volume_db = MUTE_DB
	add_child(_music_a)
	add_child(_music_b)

	_amb_a = AudioStreamPlayer.new()
	_amb_b = AudioStreamPlayer.new()
	_amb_a.volume_db = MUTE_DB
	_amb_b.volume_db = MUTE_DB
	add_child(_amb_a)
	add_child(_amb_b)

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


func _process(delta: float) -> void:
	if _blip_queue.is_empty():
		return
	_blip_timer -= delta
	if _blip_timer <= 0.0:
		var item: Dictionary = _blip_queue.pop_front()
		if _voice_player and not sfx_muted and sfx_volume > 0.001:
			var stream_key: String = String(item.get("archetype", "warm"))
			if _voice_streams.has(stream_key):
				_voice_player.stream = _voice_streams[stream_key]
				_voice_player.pitch_scale = float(item.get("pitch", 1.0))
				_voice_player.volume_db = _scaled_db(-11.0, sfx_volume, sfx_muted)
				_voice_player.play()
		_blip_timer = float(item.get("gap", 0.075))


func _exit_tree() -> void:
	if _music_fade_tween and _music_fade_tween.is_valid():
		_music_fade_tween.kill()
	_music_fade_tween = null
	if _amb_fade_tween and _amb_fade_tween.is_valid():
		_amb_fade_tween.kill()
	_amb_fade_tween = null
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_players.clear()
	for ap in [_voice_player, _music_a, _music_b, _amb_a, _amb_b]:
		if is_instance_valid(ap):
			ap.stop()
			ap.stream = null
	_sfx.clear()
	_amb_streams.clear()
	_voice_streams.clear()
	_blip_queue.clear()
	_music_explore = null
	_music_boss = null


func _scaled_db(base_db: float, linear_vol: float, muted: bool) -> float:
	if muted or linear_vol <= 0.001:
		return MUTE_DB
	return clampf(base_db + linear_to_db(clampf(linear_vol, 0.001, 1.5)), MUTE_DB, 6.0)


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_refresh_active_music_vol()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)


func set_amb_volume(v: float) -> void:
	amb_volume = clampf(v, 0.0, 1.0)
	_refresh_active_amb_vol()


func set_muted(channel: String, muted: bool) -> void:
	match channel:
		"music":
			music_muted = muted
			_refresh_active_music_vol()
		"sfx":
			sfx_muted = muted
		"amb":
			amb_muted = muted
			_refresh_active_amb_vol()


func _refresh_active_music_vol() -> void:
	var active := _music_a if _music_active_a else _music_b
	if active and active.playing:
		var base := -12.0 if _in_boss else -15.0
		active.volume_db = _scaled_db(base, music_volume, music_muted)


func _refresh_active_amb_vol() -> void:
	var active := _amb_a if _amb_active_a else _amb_b
	if active and active.playing:
		active.volume_db = _scaled_db(-20.0 + _cur_amb_gain_db, amb_volume, amb_muted)


func set_combo_count(count: int) -> void:
	if count < 2:
		_combo_pitch_offset = 0.0
	else:
		_combo_pitch_offset = minf(COMBO_PITCH_CAP, float(count - 1) * COMBO_PITCH_STEP)


func play(sfx_name: String, pitch_jitter: float = 0.08, vol_db: float = -6.0) -> void:
	if sfx_muted or sfx_volume <= 0.001 or not _sfx.has(sfx_name):
		return
	var combo_boost := _combo_pitch_offset if sfx_name in ["hit_light", "hit_heavy", "hit_crit", "ethereal_slash"] else 0.0
	var final_pitch := clampf(randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) + combo_boost, 0.85, 1.25)
	var final_db := _scaled_db(vol_db, sfx_volume, sfx_muted)
	for p in _players:
		if not p.playing:
			p.stream = _sfx[sfx_name]
			p.pitch_scale = final_pitch
			p.volume_db = final_db
			p.play()
			return
	if not _players.is_empty():
		var p0 := _players[0]
		p0.stream = _sfx[sfx_name]
		p0.pitch_scale = final_pitch
		p0.volume_db = final_db
		p0.play()


func play_loot_chime(rarity: String) -> void:
	match rarity:
		"rare":
			play("coin", 0.03, -6.5)
		"epic", "relic", "mythic":
			play("coin", 0.02, -6.0)
			play("secret", 0.04, -11.0 if rarity == "epic" else -8.0)
		_:
			play("coin", 0.06, -10.0)


func play_voice_blip(npc_id: String) -> void:
	if sfx_muted or sfx_volume <= 0.001:
		return
	var nid := npc_id.to_lower()
	var arch := "warm"
	var base_pitch := 1.0
	var count := 2
	if nid.contains("pip"):
		arch = "bright"
		base_pitch = 1.05
		count = 3
	elif nid.contains("maren") or nid.contains("oracle") or nid.contains("scribe"):
		arch = "mystic"
		base_pitch = 0.98
		count = 2
	elif nid.contains("sunbell") or nid.contains("sovereign") or nid.contains("ghost") or nid.contains("warden"):
		arch = "hollow"
		base_pitch = 0.92
		count = 3
	_blip_queue.clear()
	for i in range(count):
		_blip_queue.append({
			"archetype": arch,
			"pitch": clampf(base_pitch + float(i) * 0.05 + randf_range(-0.04, 0.04), 0.85, 1.25),
			"gap": 0.07 + float(i) * 0.012,
		})
	_blip_timer = 0.0


func _build_voice_blips() -> void:
	_voice_streams["warm"] = _synth_blip(185.0, 0.048, "tri")
	_voice_streams["bright"] = _synth_blip(430.0, 0.042, "sine")
	_voice_streams["mystic"] = _synth_blip(305.0, 0.055, "sine")
	_voice_streams["hollow"] = _synth_blip(132.0, 0.064, "wobble")


func _synth_blip(freq: float, dur_sec: float, wave: String) -> AudioStreamWAV:
	var sample_count := maxi(64, int(float(BLIP_RATE) * dur_sec))
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(BLIP_RATE)
		var env := sin(PI * (float(i) / float(sample_count - 1)))
		var phase := TAU * freq * t
		var s := 0.0
		if wave == "tri":
			s = (2.0 / PI) * asin(sin(phase))
		elif wave == "wobble":
			s = sin(phase + 0.35 * sin(TAU * 18.0 * t))
		else:
			s = sin(phase)
		var pcm := int(clampf(s * env * 0.36, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = BLIP_RATE
	wav.stereo = false
	wav.data = data
	return wav


func set_boss_music(is_boss: bool) -> void:
	var cur := _music_a if _music_active_a else _music_b
	if cur and cur.playing and _in_boss == is_boss:
		return
	_in_boss = is_boss
	var target_stream: AudioStream = _music_boss if is_boss else _music_explore
	if not target_stream:
		return
	var next_p := _music_b if _music_active_a else _music_a
	_music_active_a = not _music_active_a
	next_p.stream = target_stream
	next_p.volume_db = MUTE_DB
	next_p.play()
	var target_db := _scaled_db(-12.0 if is_boss else -15.0, music_volume, music_muted)
	if _music_fade_tween and _music_fade_tween.is_valid():
		_music_fade_tween.kill()
	if not is_inside_tree():
		next_p.volume_db = target_db
		if cur: cur.stop()
		return
	_music_fade_tween = create_tween().set_parallel(true)
	_music_fade_tween.tween_property(next_p, "volume_db", target_db, CROSSFADE_SEC)
	if cur and cur.playing:
		_music_fade_tween.tween_property(cur, "volume_db", -42.0, CROSSFADE_SEC)
		_music_fade_tween.chain().tween_callback(cur.stop)


func set_zone_ambience(zone_id: String) -> void:
	if _cur_amb_zone == zone_id:
		var cur_check := _amb_a if _amb_active_a else _amb_b
		if cur_check and cur_check.playing:
			return
	var cfg: Dictionary = ZONE_AMB_CONFIG.get(zone_id, {"stream": "crypt", "pitch": 1.0, "gain_db": 0.0})
	var key := String(cfg.get("stream", "crypt"))
	if not _amb_streams.has(key):
		return
	_cur_amb_zone = zone_id
	_cur_amb_gain_db = float(cfg.get("gain_db", 0.0))
	var old_p := _amb_a if _amb_active_a else _amb_b
	var next_p := _amb_b if _amb_active_a else _amb_a
	_amb_active_a = not _amb_active_a
	next_p.stream = _amb_streams[key]
	next_p.pitch_scale = float(cfg.get("pitch", 1.0))
	next_p.volume_db = MUTE_DB
	next_p.play()
	var target_db := _scaled_db(-20.0 + _cur_amb_gain_db, amb_volume, amb_muted)
	if _amb_fade_tween and _amb_fade_tween.is_valid():
		_amb_fade_tween.kill()
	if not is_inside_tree():
		next_p.volume_db = target_db
		if old_p: old_p.stop()
		return
	_amb_fade_tween = create_tween().set_parallel(true)
	_amb_fade_tween.tween_property(next_p, "volume_db", target_db, CROSSFADE_SEC)
	if old_p and old_p.playing:
		_amb_fade_tween.tween_property(old_p, "volume_db", -45.0, CROSSFADE_SEC)
		_amb_fade_tween.chain().tween_callback(old_p.stop)
