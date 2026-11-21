extends Node
## 统一游戏时钟：英雄模式 1.0、战略模式 0.25、强化弹窗 0.0。
## 所有战斗系统必须使用 game_delta() 推进，不得各自读取真实时间。

signal mode_changed(mode: int, time_scale: float)

enum Mode { HERO, STRATEGY, MODAL_PAUSE }

const HERO_SCALE := 1.0
const STRATEGY_SCALE := 0.25

var mode: int = Mode.HERO
var mode_before_modal: int = Mode.HERO
var game_seconds: float = 0.0
var running: bool = false
var hitstop_until_ms: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func reset() -> void:
	mode = Mode.HERO
	mode_before_modal = Mode.HERO
	game_seconds = 0.0
	hitstop_until_ms = 0
	running = true
	mode_changed.emit(mode, time_scale())


func stop() -> void:
	running = false
	mode = Mode.HERO
	mode_before_modal = Mode.HERO


func hitstop(seconds: float) -> void:
	hitstop_until_ms = maxi(hitstop_until_ms, Time.get_ticks_msec() + int(seconds * 1000.0))


func time_scale() -> float:
	if mode != Mode.MODAL_PAUSE and Time.get_ticks_msec() < hitstop_until_ms:
		return 0.08
	match mode:
		Mode.STRATEGY:
			return STRATEGY_SCALE
		Mode.MODAL_PAUSE:
			return 0.0
		_:
			return HERO_SCALE


func is_strategy() -> bool:
	return mode == Mode.STRATEGY


func is_modal_paused() -> bool:
	return mode == Mode.MODAL_PAUSE


func set_strategy(enabled: bool) -> void:
	if mode == Mode.MODAL_PAUSE:
		mode_before_modal = Mode.STRATEGY if enabled else Mode.HERO
		return
	var next_mode: int = Mode.STRATEGY if enabled else Mode.HERO
	if next_mode == mode:
		return
	mode = next_mode
	mode_changed.emit(mode, time_scale())


func set_modal_pause(paused: bool) -> void:
	if paused:
		if mode == Mode.MODAL_PAUSE:
			return
		mode_before_modal = mode
		mode = Mode.MODAL_PAUSE
		mode_changed.emit(mode, 0.0)
	else:
		if mode != Mode.MODAL_PAUSE:
			return
		mode = mode_before_modal
		mode_changed.emit(mode, time_scale())


func game_delta(delta: float) -> float:
	if not running:
		return 0.0
	return delta * time_scale()


func _process(delta: float) -> void:
	game_seconds += game_delta(delta)
