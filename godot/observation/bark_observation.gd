extends "res://observation/wind_observation.gd"
const BARK_DETAIL = preload("res://observation/bark_detail.gd")
const BARK_ASSET = preload("res://models/environment/tree_bark_closeup_v001.glb")
var _bark: Node
var _bark_choice: OptionButton
var _bark_checks := {}
func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--bark-validate":_automated=true
	await super._ready()
	if not _errors.is_empty():return
	var asset:=BARK_ASSET.instantiate() as Node3D
	var flakes:=asset.find_child("BarkFlakesCloseup",true,false) as MeshInstance3D
	var wood:=_tree_game.get_node("TreeWoodGame") as MeshInstance3D
	if flakes==null:_errors.append("接写用の樹皮片がありません");asset.free();return
	flakes.owner=null
	flakes.reparent(_tree_game,false)
	asset.free()
	_bark=BARK_DETAIL.new();add_child(_bark);_bark.configure(wood,flakes,_camera)
	_manifest["cameras"]["root"]={"position":[-2.55,.53,-2.04],"target":[-2.75,.30,-2.86],"fov_deg":45.0}
	_manifest["cameras"]["branch"]={"position":[-2.5,5.5,-1.1],"target":[-3.0,5.3,-3.0],"fov_deg":45.0}
	_sync_bark_ui()
	for arg in OS.get_cmdline_user_args():
		if arg=="--bark-validate":_validate.call_deferred()
func _build_ui() -> void:
	super._build_ui()
	_bark_choice=OptionButton.new()
	_bark_choice.add_item("樹皮：根と枝にもなじむ貼り方")
	_bark_choice.add_item("樹皮：以前の貼り方と比較")
	_bark_choice.item_selected.connect(func(index:int)->void:_set_bark_mode("new" if index==0 else "previous"))
	var section:=VBoxContainer.new();section.add_child(_bark_choice)
	var row:=HBoxContainer.new()
	row.add_child(_button("根元",_set_view.bind("root")));row.add_child(_button("太枝",_set_view.bind("branch")))
	section.add_child(row);_ui_box.add_child(section);_ui_box.move_child(section,3)
func _set_bark_mode(mode: String) -> bool:
	if not is_instance_valid(_bark) or not _bark.set_mode(mode):return false
	_sync_bark_ui();return true
func _sync_bark_ui() -> void:
	if not is_instance_valid(_bark):return
	_bark_choice.select(0 if _bark.get_stats()["mode"]=="new" else 1)
	_bark_choice.disabled=_tree_mode!="game" or _environment_variant!="new"
	_wood_status.text="根と枝へも実寸で樹皮を貼ります。\nTの足場付近だけ薄い樹皮片を表示。\n離れると樹皮片を省き、画像の凹凸を使います。"
func _set_bark_relief(value:bool) -> void:
	super._set_bark_relief(value)
	if is_instance_valid(_bark):_bark.set_relief(value)
func _set_wood_part(value:bool,key:String) -> void:
	super._set_wood_part(value,key)
	if is_instance_valid(_bark):_bark.update_distance()
func _update_environment_visibility() -> void:
	super._update_environment_visibility()
	if is_instance_valid(_bark):_bark.update_distance();_sync_bark_ui()
func _reset_observation() -> void:
	super._reset_observation()
	if is_instance_valid(_bark):_set_bark_mode("new");_bark.set_relief(true)
func _report() -> Dictionary:
	var result:=super._report();result["stage"]="bark_observation_v012"
	result["bark_detail"]=_bark.get_stats() if is_instance_valid(_bark) else {}
	result["bark_checks"]=_bark_checks
	if is_instance_valid(_bark):
		var wood:Dictionary=result["wood_parts"]["new"]
		var stats:Dictionary=_bark.get_stats()
		var triangles:int=stats["flakes_triangles"]
		wood["mesh_count"]+=1;wood["triangles"]+=triangles
		wood["groups"]["flakes"]={"name":"接写の樹皮片","meshes":1,"triangles":triangles,"enabled":stats["flakes_visible"],"nodes":["BarkFlakesCloseup"]}
		if stats["flakes_visible"]:wood["enabled_mesh_count"]+=1;wood["enabled_triangles"]+=triangles
		wood["visibility_note"]="基本3部位の選択状態と、距離により表示される接写の樹皮片を含む。親の木の非表示は別管理。"
	result["bark_note"]="元の幹と衝突判定は固定。根・枝のUV伸びを三方向投影で置換。足場周辺の薄い細片は3.5mで表示・4.5mで省略。"
	return result
