extends "res://observation/organized_observation.gd"
const QUALITY={"low":{"label":"軽め","density":16.0,"shadow":40.0},"standard":{"label":"標準","density":32.0,"shadow":65.0},"high":{"label":"細かめ","density":44.0,"shadow":85.0}}
var _quality:="standard"
var _quality_choice:OptionButton
var _benchmarks:Array[Dictionary]=[]
func _build_ui()->void:
	super._build_ui()
	_quality_choice=OptionButton.new()
	for key in QUALITY:_quality_choice.add_item("画質："+QUALITY[key]["label"])
	_quality_choice.select(1);_quality_choice.item_selected.connect(func(i:int)->void:_set_quality(QUALITY.keys()[i]))
	_wood_box.add_child(_quality_choice)
func _set_quality(mode:String)->bool:
	if not QUALITY.has(mode):return false
	_quality=mode;_quality_choice.select(QUALITY.keys().find(mode))
	_new_grass.density=QUALITY[mode]["density"];_new_grass.build()
	_gust.apply_clock();_tick_trees();_apply_quality_shadow();return true
func _process(delta:float)->void:
	super._process(delta)
	if is_instance_valid(_shadow_detail):_apply_quality_shadow()
func _apply_quality_shadow()->void:
	var sun:DirectionalLight3D=$Sun
	var first:float=_shadow_detail.get_stats()["first_split_m"]
	var distance:float=QUALITY[_quality]["shadow"]
	sun.directional_shadow_max_distance=distance
	sun.directional_shadow_split_1=minf(first/distance,.15)
func _reset_observation()->void:
	super._reset_observation()
	if is_instance_valid(_quality_choice) and _trees_ready:_set_quality("standard")
func _report()->Dictionary:
	var result:=super._report();result["stage"]="quality_observation_v018";result["quality"]=_quality;result["quality_benchmarks"]=_benchmarks
	result["benchmark_note"]="1本/3本×3画質の同一全景。0.5秒準備後1.5秒採取。通常のVSync、1試行で性能を保証しない。"
	return result
