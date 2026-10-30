extends "res://observation/keepsake_observation.gd"
const RIVER = preload("res://models/environment/river/river_landscape_v001.glb")
const RIVER_GROUND = preload("res://observation/river_ground.gdshader")
const RIVER_WATER = preload("res://observation/river_water.gdshader")
const MEADOW_COLOR = preload("res://models/environment/meadow_ground_color_v004.png")
var _river: Node3D
var _river_ground: MeshInstance3D
var _water_material: ShaderMaterial
var _old_ground: MeshInstance3D
var _old_ground_collision: CollisionShape3D
var _river_collision: CollisionShape3D
var _river_enabled := true
var _flow_enabled := true
var _flow_time := 0.0
var _flow_speed := 0.22
var _river_toggle: CheckButton
var _flow_toggle: CheckButton
var _river_capture_dir := ""
var _river_checks: Dictionary={}

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--river-captures="): _automated=true; _river_capture_dir=arg.trim_prefix("--river-captures=")
		elif arg=="--river-validate": _automated=true
	# 川の比較設定は通常の観察設定と別ファイルに置く。
	_preferences_path="user://river_observation_v001.cfg"
	await super._ready()
	if not _errors.is_empty(): return
	_river=RIVER.instantiate();_river.name="RiverPrototype";add_child(_river)
	_river_ground=_river.find_child("RiverGround",true,false) as MeshInstance3D
	var water:=_river.find_child("RiverWater",true,false) as MeshInstance3D
	if _river_ground==null or water==null: _errors.append("小川の部品がありません"); return
	var ground_material:=ShaderMaterial.new();ground_material.shader=RIVER_GROUND;ground_material.set_shader_parameter("meadow_color",MEADOW_COLOR);_river_ground.material_override=ground_material
	_water_material=ShaderMaterial.new();_water_material.shader=RIVER_WATER;water.material_override=_water_material
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_old_ground=_environment.find_child("MeadowGround",true,false) as MeshInstance3D
	# 既存colliderは孫なので型で取り出す。
	var shapes:=_old_ground.find_children("*","CollisionShape3D",true,false)
	_old_ground_collision=shapes[0] as CollisionShape3D if not shapes.is_empty() else null
	var body:=StaticBody3D.new();body.collision_layer=2;body.collision_mask=0;_river_ground.add_child(body)
	_river_collision=CollisionShape3D.new();_river_collision.shape=_river_ground.mesh.create_trimesh_shape();body.add_child(_river_collision)
	_manifest["cameras"].merge({"river_overview":{"position":[3,8,13],"target":[5,2,-4],"fov_deg":43},"river_bank":{"position":[16.3,1.7,6],"target":[12.8,-.1,1],"fov_deg":35},"river_along":{"position":[13.7,1.6,13],"target":[12.5,-.1,-7],"fov_deg":38},"river_plan":{"position":[12.8,29,2],"target":[12.8,0,0],"fov_deg":58}},true)
	_set_river_enabled(true);_set_flow_speed(_flow_speed);_set_view("river_overview")
	if not _river_capture_dir.is_empty(): _capture_river.call_deferred(_river_capture_dir)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg=="--river-validate": _validate.call_deferred()

func _build_ui() -> void:
	super._build_ui()
	var section:=VBoxContainer.new();section.name="川";_sections.add_child(section);_sections.move_child(section,3)
	section.add_child(_button("川と大木を眺める",_set_view.bind("river_overview")))
	section.add_child(_button("岸へ寄る",_set_view.bind("river_bank")))
	section.add_child(_button("流れに沿って見る",_set_view.bind("river_along")))
	section.add_child(_button("上から川の形を見る",_set_view.bind("river_plan")))
	_river_toggle=CheckButton.new();_river_toggle.text="小川を表示（OFFで元の草原）";_river_toggle.set_pressed_no_signal(true);_river_toggle.toggled.connect(_set_river_enabled);section.add_child(_river_toggle)
	_flow_toggle=CheckButton.new();_flow_toggle.text="水面の動き";_flow_toggle.set_pressed_no_signal(true);_flow_toggle.toggled.connect(func(v:bool)->void:_flow_enabled=v);section.add_child(_flow_toggle)
	var label:=Label.new();label.text="水面の流れる速さ";section.add_child(label)
	var speed:=HSlider.new();speed.min_value=0;speed.max_value=.6;speed.step=.01;speed.value=_flow_speed;speed.value_changed.connect(_set_flow_speed);section.add_child(speed)
	var hint:=Label.new();hint.text="幅1〜2mほどの小川の試作です。\nSpaceで風景と水面を一緒に停止できます。";hint.add_theme_font_size_override("font_size",12);section.add_child(hint)
	_header.add_child(_button("川を眺める",_set_view.bind("river_overview")))

func _set_river_enabled(value:bool) -> void:
	_river_enabled=value;_river_toggle.set_pressed_no_signal(value)
	if not is_instance_valid(_river):return
	if value and _environment_variant!="new":_apply_environment_variant("new")
	_river.visible=value;_old_ground.visible=not value
	if is_instance_valid(_old_ground_collision):_old_ground_collision.set_deferred("disabled",value)
	_river_collision.set_deferred("disabled",not value)
	_variant_choice.disabled=value;_ground_choice.disabled=value

func _set_flow_speed(value:float) -> void:
	if not is_finite(value):return
	_flow_speed=clampf(value,0,.6)
	if is_instance_valid(_water_material):_water_material.set_shader_parameter("flow_speed",_flow_speed)

func _process(delta:float) -> void:
	super._process(delta)
	if not is_instance_valid(_water_material):return
	if not _paused and _flow_enabled and _river_enabled and is_finite(delta) and delta>0:_flow_time+=delta
	_water_material.set_shader_parameter("flow_time",_flow_time)

func _update_environment_visibility() -> void:
	super._update_environment_visibility()
	if is_instance_valid(_river) and is_instance_valid(_old_ground):_old_ground.visible=not _river_enabled

func _reset_observation() -> void:
	super._reset_observation()
	_flow_time=0
	if is_instance_valid(_river):_set_river_enabled(true);_set_view("river_overview")

func _ground_stats() -> Dictionary:
	var result:=super._ground_stats();result["geometry_changed"]=_river_enabled;result["river_comparison"]=true;return result

func _report() -> Dictionary:
	var result:=super._report();result["stage"]="river_prototype_v001"
	result["comparison_note"]="草原右側の小川の配置・岸・水面を比べる独立した試作。通常の観察はv026のまま。"
	result["benchmark_note"]="小川あり／なしの描画時間比較は未計測。部品数・三角形数は資産manifestを参照。"
	result["measurement_note"]="今回は構造・停止・衝突・実表示を確認。フレーム時間の採取は実施していない。"
	result["river"]={"enabled":_river_enabled,"flow_enabled":_flow_enabled,"flow_time":_flow_time,"flow_speed":_flow_speed,"asset":"res://models/environment/river/river_landscape_v001.glb","checks":_river_checks}
	return result

func _capture_river(directory:String) -> void:
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path():get_tree().quit(1);return
	DirAccess.make_dir_recursive_absolute(directory);await get_tree().create_timer(1).timeout
	await _input_smoke();_set_paused(true);_panel.hide();_restore_button.hide()
	for key in ["river_overview","river_bank","river_along","river_plan"]:
		_set_view(key);await get_tree().create_timer(.3).timeout
		await _save_frame(directory.path_join(key+".png"))
	_set_view("river_bank");_set_paused(false)
	for i in 12:
		await get_tree().create_timer(.16).timeout
		await _save_frame(directory.path_join("flow_%02d.png"%i))
	_set_paused(true);var time_before:=_flow_time;await get_tree().create_timer(.2).timeout
	_river_checks["pause_freezes_water"]=is_equal_approx(_flow_time,time_before)
	_set_view("river_overview");_set_river_enabled(false);await _save_frame(directory.path_join("original_meadow.png"));_set_river_enabled(true)
	_panel.show();_details.show();_sections.current_tab=3;_fit_panel();await _save_frame(directory.path_join("river_controls.png"))
	_write_report(directory)
	print("RIVER_DONE "+JSON.stringify(_river_checks))
	# --river-stay-openなら作業画面を残して、人間が引き続き比較できる。
	if "--river-stay-open" not in OS.get_cmdline_user_args():get_tree().quit(0 if _errors.is_empty() else 1)
