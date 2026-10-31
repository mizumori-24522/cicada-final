extends "res://observation/litter_observation.gd"
var _exuvia: MeshInstance3D
var _exuvia_toggle: CheckButton
var _shell_anchor:=Transform3D.IDENTITY

func _ready() -> void:
	await super._ready()
	if not _errors.is_empty(): return
	var library:=GROUND_DETAILS.ASSETS.instantiate()
	var source:=library.find_child("Exuvia",true,false) as MeshInstance3D
	if source==null: library.free(); _errors.append("抜け殻の素材がありません"); return
	_exuvia=MeshInstance3D.new(); _exuvia.name="Exuvia"; _exuvia.mesh=source.mesh; library.free()
	# 既存の生体足場から少し横・下へずらし、幹へ再びレイを出す。
	var perch: Transform3D=_tree_perches["main"]
	var query:=perch.origin+perch.basis*Vector3(.065,0,.10)
	var hit: Dictionary=_perch_setup._ray(query+perch.basis.y*.2,query-perch.basis.y*.2)
	if hit.is_empty() or _perch_setup._hit_mesh_name(hit)!="TreeWoodGame": _exuvia.free(); _errors.append("抜け殻を幹へ配置できません"); return
	var normal: Vector3=hit["normal"]
	var tangent:=Vector3.UP-normal*normal.dot(Vector3.UP)
	_shell_anchor=Transform3D(Basis.looking_at(tangent.normalized(),normal),hit["position"]+normal*.0007)
	_trees[0].wood.add_child(_exuvia); _exuvia.global_transform=_shell_anchor
	var target:=_shell_anchor*Vector3(0,.006,-.001)
	var eye:=target+_shell_anchor.basis*Vector3(.040,.068,.032)
	_manifest["cameras"]["exuvia"]={"position":[eye.x,eye.y,eye.z],"target":[target.x,target.y,target.z],"fov_deg":36}
	var middle: Vector3=(target+perch.origin)*.5
	var compare_eye:=middle+perch.basis*Vector3(.13,.25,.12)
	_manifest["cameras"]["shell_and_cicada"]={"position":[compare_eye.x,compare_eye.y,compare_eye.z],"target":[middle.x,middle.y,middle.z],"fov_deg":42}

func _build_ui() -> void:
	super._build_ui()
	_exuvia_toggle=CheckButton.new(); _exuvia_toggle.text="主木の幹に抜け殻を表示"; _exuvia_toggle.set_pressed_no_signal(true)
	_exuvia_toggle.toggled.connect(func(value:bool)->void: if is_instance_valid(_exuvia): _exuvia.visible=value)
	_wood_box.add_child(_exuvia_toggle)
	_observe_box.add_child(_button("幹の抜け殻へ寄る",_view_exuvia))
	_observe_box.add_child(_button("生体と抜け殻を見比べる",_view_shell_pair))

func _view_exuvia() -> void:
	if not is_instance_valid(_exuvia): return
	_show_tree=true; _tree_mode="game"; _apply_environment_variant("new"); _update_environment_visibility()
	_tree_toggle.set_pressed_no_signal(true); _tree_choice.select(0); _set_wood_part(true,"trunk")
	_trees[0].set_part_enabled("trunk",true)
	_exuvia.show(); _exuvia_toggle.set_pressed_no_signal(true); _set_view("exuvia")

func _view_shell_pair() -> void:
	if _watch_running: return
	_view_exuvia(); _set_paused(false); _motion.place("trunk"); _set_view("shell_and_cicada")

func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_exuvia): _exuvia.show(); _exuvia_toggle.set_pressed_no_signal(true)

func _report() -> Dictionary:
	var result:=super._report(); result["stage"]="exuvia_observation_v028"
	result["exuvia"]={"present":is_instance_valid(_exuvia),"visible":is_instance_valid(_exuvia) and _exuvia.is_visible_in_tree(),"body_length_m":.030,"animated":false,"collisions_added":0}
	return result
