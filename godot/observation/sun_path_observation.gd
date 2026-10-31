extends "res://observation/exuvia_observation.gd"
const SUN_CYCLE_SECONDS:=720.0
var _sun_elapsed:=0.0
var _sun_motion_enabled:=true
var _sun_path_ready:=false
var _sun_motion_toggle: CheckButton

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	_manifest["cameras"]["shade"]={"position":[-.15,1.6,2.25],"target":[-2.2,0,-1.5],"fov_deg":43}
	_sun_path_ready=true; _apply_sun_path()

func _build_ui() -> void:
	super._build_ui()
	_sun_motion_toggle=CheckButton.new(); _sun_motion_toggle.text="木漏れ日がゆっくり移る"; _sun_motion_toggle.set_pressed_no_signal(true)
	_sun_motion_toggle.toggled.connect(_set_sun_motion); _wood_box.add_child(_sun_motion_toggle)
	_observe_box.add_child(_button("木陰の地面を見る",_set_view.bind("shade")))
	_observe_box.add_child(_button("光だけ2分進めて比べる",_preview_sun_path))

func _process(delta:float) -> void:
	super._process(delta)
	if not _sun_path_ready: return
	_advance_sun_clock(delta); _apply_sun_path()

func _advance_sun_clock(delta:float) -> void:
	if not _paused and _sun_motion_enabled and is_finite(delta) and delta>0:
		_sun_elapsed=fposmod(_sun_elapsed+delta,SUN_CYCLE_SECONDS)

func _apply_sun_path() -> void:
	if not _sun_path_ready: return
	var base: Vector3=LIGHT_PRESETS[_lighting]["rotation"]
	if _watch_running: base=LIGHT_PRESETS["noon"]["rotation"].lerp(LIGHT_PRESETS["evening"]["rotation"],smoothstep(120,165,_watch_elapsed))
	var offset:=Vector3(1.25,5,0)*sin(TAU*_sun_elapsed/SUN_CYCLE_SECONDS) if _sun_motion_enabled else Vector3.ZERO
	($Sun as DirectionalLight3D).rotation_degrees=base+offset

func _set_sun_motion(value:bool) -> void:
	_sun_motion_enabled=value; _sun_motion_toggle.set_pressed_no_signal(value); _apply_sun_path()

func _preview_sun_path() -> void:
	_set_sun_motion(true)
	_sun_elapsed=fposmod(_sun_elapsed+120,SUN_CYCLE_SECONDS); _apply_sun_path()

func _apply_lighting(name:String) -> bool:
	var ok:=super._apply_lighting(name)
	if ok: _apply_sun_path()
	return ok

func _reset_observation() -> void:
	super._reset_observation(); _sun_elapsed=0; _set_sun_motion(true)

func _report() -> Dictionary:
	var result:=super._report(); result["stage"]="sun_path_observation_v029"
	result["sun_path"]={"enabled":_sun_motion_enabled,"elapsed":_sun_elapsed,"cycle_seconds":SUN_CYCLE_SECONDS,"max_rotation_degrees":[1.25,5.0],"paused":_paused,"clock_saved":false}
	return result
