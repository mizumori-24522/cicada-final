extends Node
## 保存する風量は変えず、共通時計の滑らかな包絡だけを描画へ渡す。
const PERIOD := 24.0
const DURATION := 7.0
const FIRST_START := 4.0
const TRANSITION := 1.5
const GAIN := .9
var _world: Node3D
var _enabled := true
var _manual_start := -1000.0
var _natural_start := FIRST_START
var _change_time := -1000.0
var _blend_from := 1.0
var _time := 0.0
var _base := .5
var _factor := 1.0
var _effective := .5

func configure(world:Node3D) -> void:
	_world=world;process_priority=5;apply_clock()

func _process(_delta:float) -> void:apply_clock()

static func pulse(age:float) -> float:
	if age<=0 or age>=DURATION:return 0.0
	return pow(sin(PI*age/DURATION),2)

func _raw_factor(time:float) -> float:
	if not _enabled:return 1.0
	var age:=fposmod(time-_natural_start,PERIOD)
	var natural:=pulse(age) if time>=_natural_start else 0.0
	return 1.0+GAIN*maxf(natural,pulse(time-_manual_start))

func _factor_at(time:float) -> float:
	return lerpf(_blend_from,_raw_factor(time),smoothstep(0,TRANSITION,maxf(0,time-_change_time)))

func set_enabled(value:bool) -> void:
	if value==_enabled:return
	_blend_from=_factor_at(_time);_change_time=_time;_enabled=value
	if not value:_manual_start=-1000.0
	apply_clock()

func trigger() -> void:
	_blend_from=_factor_at(_time);_change_time=_time;_enabled=true
	_manual_start=_time;_natural_start=_time+PERIOD;apply_clock()

func reset() -> void:
	_enabled=true;_natural_start=FIRST_START;_manual_start=-1000;_change_time=-1000;_blend_from=1.0
	apply_clock()

func sample(time:float,base:float) -> Dictionary:
	if not is_finite(time) or not is_finite(base) or time<0:return {}
	var factor:=_factor_at(time)
	return {"time":time,"base":clampf(base,0,2),"factor":factor,"effective":clampf(base*factor,0,2)}

func apply_clock() -> void:
	if not is_instance_valid(_world) or not is_instance_valid(_world._grass):return
	_time=float(_world._grass.get_stats()["wind_time"]);_base=float(_world._grass.wind_strength)
	var values:=sample(_time,_base)
	if values.is_empty():return
	_factor=values["factor"];_effective=values["effective"]
	for grass in [_world._new_grass,_world._legacy_grass]:
		if is_instance_valid(grass) and is_instance_valid(grass._material):
			grass._material.set_shader_parameter("wind_strength",_effective)

func get_stats() -> Dictionary:
	return {"enabled":_enabled,"wind_time":_time,"base_strength":_base,"factor":_factor,"effective_strength":_effective,
		"period_seconds":PERIOD,"duration_seconds":DURATION,"transition_seconds":TRANSITION,"persisted":false,"clock_source":"active_grass","audio":"未導入"}
