extends Node
## 音频管理：项目自制的程序化音效与循环音乐。
## 所有素材由 scripts_tooling/gen_audio.py 生成，授权为项目自制。

const SFX_PATHS := {
	"ui_click": "res://assets/audio/sfx/sfx_ui_click.wav",
	"hit_melee": "res://assets/audio/sfx/sfx_hit_melee.wav",
	"hit_ranged": "res://assets/audio/sfx/sfx_hit_ranged.wav",
	"dodge": "res://assets/audio/sfx/sfx_dodge.wav",
	"skill": "res://assets/audio/sfx/sfx_skill.wav",
	"wall_hit": "res://assets/audio/sfx/sfx_wall_hit.wav",
	"tower_fire": "res://assets/audio/sfx/sfx_tower_fire.wav",
	"upgrade": "res://assets/audio/sfx/sfx_upgrade.wav",
	"boss_enter": "res://assets/audio/sfx/sfx_boss_enter.wav",
	"victory": "res://assets/audio/sfx/sfx_victory.wav",
	"defeat": "res://assets/audio/sfx/sfx_defeat.wav",
}
const MUSIC_PATHS := {
	"prep": "res://assets/audio/bgm/bgm_prep.wav",
	"battle": "res://assets/audio/bgm/bgm_battle.wav",
	"boss": "res://assets/audio/bgm/bgm_boss.wav",
}
const SFX_PLAYER_COUNT := 8
const RATE_LIMITS := {
	"hit_melee": 0.14,
	"hit_ranged": 0.14,
	"wall_hit": 0.65,
}

var sfx_volume: float = 0.8
var music_volume: float = 0.6
var sfx_players: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var current_music: String = ""
var stream_cache: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _next_player: int = 0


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


func _stream(path: String) -> AudioStream:
	if stream_cache.has(path):
		return stream_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
	stream_cache[path] = stream
	return stream


func play_sfx(sound_name: String, volume_db: float = 0.0) -> void:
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
	player.volume_db = linear_to_db(maxf(sfx_volume, 0.0001)) + volume_db
	player.play()


func play_music(track: String) -> void:
	if not MUSIC_PATHS.has(track) or current_music == track:
		return
	var stream := _stream(String(MUSIC_PATHS[track]))
	if stream == null:
		return
	current_music = track
	music_player.stream = stream
	music_player.volume_db = linear_to_db(maxf(music_volume, 0.0001)) - 6.0
	music_player.play()


func stop_music() -> void:
	current_music = ""
	if music_player != null:
		music_player.stop()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	Meta.music_volume = music_volume
	Meta.save_meta()
	if music_player != null:
		music_player.volume_db = linear_to_db(maxf(music_volume, 0.0001)) - 6.0


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	Meta.sfx_volume = sfx_volume
	Meta.save_meta()


func _exit_tree() -> void:
	shutdown()


func shutdown() -> void:
	stream_cache.clear()
	for player: AudioStreamPlayer in sfx_players:
		player.stop()
		player.stream = null
	if music_player != null:
		music_player.stop()
		music_player.stream = null
