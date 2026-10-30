extends "res://observation/quality_observation.gd"
const CONTACT=preload("res://observation/cicada_contact.gd")
var _contact:SkeletonModifier3D
var _living_time:=0.0
var _living_enabled:=true
func _ready()->void:
	await super._ready()
	if not _errors.is_empty():return
	_contact=CONTACT.new();_contact.world=self;_skeleton.add_child(_contact)
func _build_ui()->void:
	super._build_ui()
	var toggle:=CheckButton.new();toggle.text="待機にゆっくりした間合いを加える";toggle.set_pressed_no_signal(true)
	toggle.toggled.connect(func(value:bool)->void:_living_enabled=value;_player.speed_scale=1.0)
	_observe_box.add_child(toggle)
func _process(delta:float)->void:
	super._process(delta)
	if not is_instance_valid(_motion) or _paused:return
	_living_time+=delta
	_player.speed_scale=.84+.12*sin(_living_time*.31)+.04*sin(_living_time*.73) if _living_enabled and _motion.get_status()["action"]=="Idle" else 1.0
func _reset_observation()->void:
	super._reset_observation();_living_time=0
	if is_instance_valid(_player):_player.speed_scale=1
func _report()->Dictionary:
	var result:=super._report();result["stage"]="living_observation_v019"
	result["contact"]={"corrected_feet":_contact.corrected,"max_correction_m":_contact.max_correction,"samples":_contact.samples} if is_instance_valid(_contact) else {}
	return result
