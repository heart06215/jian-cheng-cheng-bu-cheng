extends Node
## 音频管理：Kenney Impact Sounds（CC0）+ Freesound CC0 音效；
## 背景音乐为 ACE-Step 1.5 生成（MIT 模型，见 assets/audio/SOURCES.md）。
## 来源与许可见 assets/audio/SOURCES.md、docs/AI_USAGE_AND_ASSET_LICENSES.md。

const SFX_PATHS := {
	"ui_click": "res://assets/audio/sfx/sfx_ui_click.ogg",
	"hit_melee": "res://assets/audio/sfx/sfx_hit_melee.ogg",
	"hit_ranged": "res://assets/audio/sfx/sfx_hit_ranged.ogg",
	"attack_swing": "res://assets/audio/sfx/sfx_attack_swing.ogg",
	"attack_bow": "res://assets/audio/sfx/sfx_attack_bow.ogg",
	"attack_gun": "res://assets/audio/sfx/sfx_attack_gun.ogg",
	"skill": "res://assets/audio/sfx/sfx_skill.ogg",
	"wall_hit": "res://assets/audio/sfx/sfx_wall_hit.ogg",
	"tower_fire": "res://assets/audio/sfx/sfx_tower_fire.ogg",
	"upgrade": "res://assets/audio/sfx/sfx_upgrade.ogg",
	"boss_enter": "res://assets/audio/sfx/sfx_boss_enter.ogg",
	"victory": "res://assets/audio/sfx/sfx_victory.ogg",
	"defeat": "res://assets/audio/sfx/sfx_defeat.ogg",
}
const MUSIC_PATHS := {
	"menu": "res://assets/audio/bgm/bgm_menu.ogg",
	"prep": "res://assets/audio/bgm/bgm_prep.ogg",
	"battle_ch01": "res://assets/audio/bgm/bgm_battle_ch01.ogg",
	"battle_ch02": "res://assets/audio/bgm/bgm_battle_ch02.ogg",
	"battle_ch03": "res://assets/audio/bgm/bgm_battle_ch03.ogg",
	"boss": "res://assets/audio/bgm/bgm_boss.ogg",
	"cutscene_ch01": "res://assets/audio/bgm/bgm_cutscene_ch01.ogg",
	"results": "res://assets/audio/bgm/bgm_results.ogg",
}
const STING_PATHS := {
	"victory": "res://assets/audio/bgm/sting_victory.ogg",
	"defeat": "res://assets/audio/bgm/sting_defeat.ogg",
}
const MUSIC_FADE_SECONDS := 0.7
const MUSIC_MASTER_DB := -6.0
const SFX_PLAYER_COUNT := 8
const RATE_LIMITS := {
	"hit_melee": 0.14,
	"hit_ranged": 0.14,
	"attack_swing": 0.10,
	"attack_bow": 0.10,
	"attack_gun": 0.10,
	"wall_hit": 0.65,
	"tower_fire": 0.32,
	"ui_click": 0.08,
}
const COMBAT_PITCH_SFX := {
	"hit_melee": true,
	"hit_ranged": true,
	"attack_swing": true,
	"attack_bow": true,
	"attack_gun": true,
	"tower_fire": true,
}
# 全局音效再压低一档；用户可继续在设置里调低。
const SFX_MASTER_DB := -5.0

var sfx_volume: float = 0.8
var music_volume: float = 0.6
var sfx_players: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var music_alt_player: AudioStreamPlayer
var sting_player: AudioStreamPlayer
var current_music: String = ""
var stream_cache: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _next_player: int = 0
var _music_tween: Tween
var _alt_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sfx_volume = clampf(Meta.sfx_volume, 0.0, 1.0)
	music_volume = clampf(Meta.music_volume, 0.0, 1.0)
	for i in SFX_PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		sfx_players.append(player)
	music_player = AudioStreamPlayer.new()
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_player)
	music_alt_player = AudioStreamPlayer.new()
	music_alt_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_alt_player)
	sting_player = AudioStreamPlayer.new()
	sting_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sting_player)


func _stream(path: String, loop_music: bool = false) -> AudioStream:
	var cache_key := path + ("|loop" if loop_music else "|once")
	if stream_cache.has(cache_key):
		return stream_cache[cache_key]
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_music else AudioStreamWAV.LOOP_DISABLED
		if loop_music:
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop_music
	stream_cache[cache_key] = stream
	return stream


func play_sfx(sound_name: String, volume_db: float = 0.0, pitch_override: float = -1.0) -> void:
	if sfx_volume <= 0.001 or not SFX_PATHS.has(sound_name):
		return
	var now := Time.get_ticks_msec()
	if RATE_LIMITS.has(sound_name):
		var cooldown_ms := int(float(RATE_LIMITS[sound_name]) * 1000.0)
		if now - int(_last_played_ms.get(sound_name, 0)) < cooldown_ms:
			return
		_last_played_ms[sound_name] = now
	var stream := _stream(String(SFX_PATHS[sound_name]))
	if stream == null:
		return
	var player := sfx_players[_next_player]
	_next_player = (_next_player + 1) % sfx_players.size()
	player.stream = stream
	player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) + volume_db + SFX_MASTER_DB
	if pitch_override > 0.0:
		player.pitch_scale = pitch_override
	elif COMBAT_PITCH_SFX.has(sound_name):
		player.pitch_scale = randf_range(0.93, 1.07)
	else:
		player.pitch_scale = 1.0
	player.play()


func _music_db() -> float:
	return linear_to_db(maxf(music_volume, 0.0001)) + MUSIC_MASTER_DB


func battle_music_track(chapter_id: String) -> String:
	if chapter_id == "endless":
		return "battle_ch03"
	var track := "battle_" + chapter_id
	return track if MUSIC_PATHS.has(track) else "battle_ch01"


func play_battle_music(chapter_id: String) -> void:
	play_music(battle_music_track(chapter_id))


func play_music(track: String) -> void:
	if not MUSIC_PATHS.has(track) or current_music == track:
		return
	var stream := _stream(String(MUSIC_PATHS[track]), true)
	if stream == null:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _alt_tween != null and _alt_tween.is_valid():
		_alt_tween.kill()
	# 旧曲交给备用播放器淡出，新曲从静音淡入，避免直接切断。
	if music_player != null and music_player.playing and music_player.stream != null:
		music_alt_player.stop()
		music_alt_player.stream = music_player.stream
		music_alt_player.volume_db = music_player.volume_db
		music_alt_player.play(music_player.get_playback_position())
		_alt_tween = create_tween()
		_alt_tween.tween_property(music_alt_player, "volume_db", -60.0, MUSIC_FADE_SECONDS)
		_alt_tween.tween_callback(music_alt_player.stop)
	current_music = track
	music_player.stop()
	music_player.stream = stream
	music_player.volume_db = -60.0
	music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(music_player, "volume_db", _music_db(), MUSIC_FADE_SECONDS)


func play_sting(sting: String) -> void:
	if not STING_PATHS.has(sting):
		return
	var stream := _stream(String(STING_PATHS[sting]), false)
	if stream == null:
		return
	sting_player.stop()
	sting_player.stream = stream
	sting_player.volume_db = _music_db()
	sting_player.play()


func stop_music(immediate: bool = false) -> void:
	current_music = ""
	if music_player == null:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _alt_tween != null and _alt_tween.is_valid():
		_alt_tween.kill()
	if immediate:
		music_player.stop()
		music_alt_player.stop()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(music_player, "volume_db", -60.0, 0.5)
	_music_tween.tween_callback(music_player.stop)
	if music_alt_player.playing:
		_alt_tween = create_tween()
		_alt_tween.tween_property(music_alt_player, "volume_db", -60.0, 0.5)
		_alt_tween.tween_callback(music_alt_player.stop)


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	Meta.music_volume = music_volume
	Meta.save_meta()
	if music_player != null:
		if _music_tween != null and _music_tween.is_valid():
			_music_tween.kill()
		music_player.volume_db = _music_db()
	if sting_player != null:
		sting_player.volume_db = _music_db()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	Meta.sfx_volume = sfx_volume
	Meta.save_meta()


func _exit_tree() -> void:
	shutdown()


## 测试/退出前先停掉所有播放并断开引用，避免音频服务器还持有 Ogg 播放对象。
func stop_all() -> void:
	stop_music(true)
	for player: AudioStreamPlayer in sfx_players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	for player: AudioStreamPlayer in [music_player, music_alt_player, sting_player]:
		if player != null and is_instance_valid(player):
			player.stop()
			player.stream = null


func shutdown() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _alt_tween != null and _alt_tween.is_valid():
		_alt_tween.kill()
	stream_cache.clear()
	for player: AudioStreamPlayer in sfx_players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
			player.free()
	sfx_players.clear()
	for player: AudioStreamPlayer in [music_player, music_alt_player, sting_player]:
		if player != null and is_instance_valid(player):
			player.stop()
			player.stream = null
			player.free()
	music_player = null
	music_alt_player = null
	sting_player = null
	current_music = ""
