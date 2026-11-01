extends "res://observation/riverside_flower_observation.gd"
## 川辺の観察 v039：飛んでいる蝉を後ろから追うカメラ（案123）。
## - 操作試作で飛んでいる間（飛び立ち・飛行・着地・幹へ羽ばたき）だけ、カメラが蝉の後ろへゆっくり回り込む
## - 右ドラッグ・2本指・ホイールで視点を動かすと、1.6秒は追うのをやめる（自分で見回せる）
## - 地上・幹では今まで通り自由に見る。詳細→観察 の「飛んでいる間は後ろから追う」で ON／OFF
const FOLLOW_MODES := ["takeoff", "flying", "landing", "hop"]
const FOLLOW_DISTANCE := 0.34     # 蝉からの距離（m）
const FOLLOW_PITCH := 0.30        # 見下ろす角度（ラジアン）
const FOLLOW_TURN_RATE := 3.5     # 後ろへ回り込む速さ（大きいほど早く追いつく）
const HOLD_AFTER_USER := 1.6      # 視点を動かしたあと、追うのを休む秒数
var follow_enabled := true
var following := false
var _last_user_orbit := -100.0
var _follow_check: CheckButton

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	_follow_check = CheckButton.new()
	_follow_check.text = "飛んでいる間は後ろから追う"
	_follow_check.set_pressed_no_signal(follow_enabled)
	_follow_check.toggled.connect(func(on: bool) -> void: follow_enabled = on)
	var at := _profile_select.get_index() + 1 if is_instance_valid(_profile_select) else _observe_box.get_child_count()
	_observe_box.add_child(_follow_check)
	_observe_box.move_child(_follow_check, at)

func _input(event: InputEvent) -> void:
	if _is_user_view_input(event): _last_user_orbit = Time.get_ticks_msec() / 1000.0
	super._input(event)

func _is_user_view_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion: return (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
	if event is InputEventPanGesture or event is InputEventMagnifyGesture: return true
	if event is InputEventMouseButton: return event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	return false

func _process(delta: float) -> void:
	_follow_step(delta)
	super._process(delta)

func _follow_step(delta: float) -> void:
	following = false
	if not follow_enabled or not is_instance_valid(_pilot) or not _pilot.enabled: return
	if str(_pilot.get_stats().get("mode", "")) not in FOLLOW_MODES: return
	if Time.get_ticks_msec() / 1000.0 - _last_user_orbit < HOLD_AFTER_USER: return
	if _view_name != "closeup": _set_view("closeup")
	var h: Vector3 = _pilot._heading
	h.y = 0.0
	if h.length_squared() < 0.0001: return
	h = h.normalized()
	var behind := atan2(-h.x, -h.z)                 # カメラは蝉の後ろ（進む向きの反対側）
	var blend := 1.0 - exp(-FOLLOW_TURN_RATE * delta)
	_yaw_goal += wrapf(behind - _yaw_goal, -PI, PI) * blend
	_pitch_goal = lerpf(_pitch_goal, FOLLOW_PITCH, blend)
	_distance_goal = lerpf(_distance_goal, FOLLOW_DISTANCE, blend)
	following = true
