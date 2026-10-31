extends Node
## 世界の時計は止めず、ウィンドウの状態に応じて描画上限を下げる。
var enabled:=false
var state:="headless"
var cap:=0
var transitions: Array[Dictionary]=[]
var measurement_mode:=false
var _window: Window
var _previous_cap:=0
var _timer:=0.0

static func target_cap(focused:bool,minimized:bool) -> int:
	return 60 if focused and not minimized else 12

func configure(window:Window) -> void:
	_window=window
	if DisplayServer.get_name()=="headless": return
	enabled=true; _previous_cap=Engine.max_fps
	_window.focus_entered.connect(_sync)
	_window.focus_exited.connect(_sync)
	_sync()

func _process(delta:float) -> void:
	if not enabled:return
	_timer+=delta
	if _timer>=.25: _timer=0; _sync()

func _sync() -> void:
	if not enabled or not is_instance_valid(_window): return
	apply_state(_window.has_focus() or measurement_mode,_window.mode==Window.MODE_MINIMIZED)

func apply_state(focused:bool,minimized:bool) -> void:
	var next_cap:=target_cap(focused,minimized)
	var next_state:="minimized" if minimized else ("foreground" if focused else "background")
	if next_state!=state:
		transitions.append({"state":next_state,"cap":next_cap,"ticks_ms":Time.get_ticks_msec()})
		if transitions.size()>24:transitions.pop_front()
	state=next_state;cap=next_cap
	if enabled:Engine.max_fps=cap

func get_stats() -> Dictionary:
	return {"enabled":enabled,"state":state,"fps_cap":cap,"foreground":60,"background":12,"minimized":12,"events":transitions.duplicate(true)}

func _exit_tree() -> void:
	if enabled:Engine.max_fps=_previous_cap
