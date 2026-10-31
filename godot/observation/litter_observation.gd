extends "res://observation/keepsake_observation.gd"
const GROUND_DETAILS=preload("res://observation/ground_details.gd")
var _ground_details: Node3D
var _litter_toggle: CheckButton

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	_ground_details=GROUND_DETAILS.new(); _ground_details.name="GroundDetails"; add_child(_ground_details)
	if not _ground_details.configure(self): _errors.append("地面の小物を配置できません"); return
	_manifest["cameras"]["litter"]={"position":[.28,.52,1.77],"target":[-.14,.02,1.02],"fov_deg":43}

func _build_ui() -> void:
	super._build_ui()
	_litter_toggle=CheckButton.new(); _litter_toggle.text="根元と道端の枯れ葉・小枝・小石"; _litter_toggle.set_pressed_no_signal(true)
	_litter_toggle.toggled.connect(func(value:bool)->void: if is_instance_valid(_ground_details): _ground_details.visible=value)
	_wood_box.add_child(_litter_toggle)
	_observe_box.add_child(_button("地面の小物へ寄る",_set_view.bind("litter")))

func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_ground_details): _ground_details.show(); _litter_toggle.set_pressed_no_signal(true)

func _report() -> Dictionary:
	var result:=super._report(); result["stage"]="litter_observation_v027"
	result["ground_details"]=_ground_details.get_stats() if is_instance_valid(_ground_details) else {}
	return result
