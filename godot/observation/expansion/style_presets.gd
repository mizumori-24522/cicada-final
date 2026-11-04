extends Node3D
## 面の向きを5段階の明暗へ。原本の色・翅脈・白いX・リグは変更しない。
const PRESETS := {"original": "元の陰影", "faceted": "葉の簡略形＋面の明暗"}
const STACK = preload("res://observation/expansion/overlay_stack.gd")
const SHADER = preload("res://observation/expansion/faceted_overlay.gdshader")
var preset := "original"
var _host: Node3D
var _targets: Array[GeometryInstance3D] = []
var _leaf_restore: Array[Dictionary] = []
func configure(host: Node3D) -> bool:
	if is_instance_valid(_host) or not is_instance_valid(host): return false
	_host = host
	_scan(host)
	return true
func _scan(node: Node) -> void:
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		_targets.append(node)
	for child in node.get_children(): _scan(child)
func set_preset(id: String) -> bool:
	if not PRESETS.has(id): return false
	if id == "faceted" and preset == "original":
		_leaf_restore.clear()
		var trees: Variant = _host.get("_trees")
		if trees is Array:
			for tree in trees:
				if is_instance_valid(tree) and is_instance_valid(tree.leaf_detail):
					_leaf_restore.append({"tree": tree, "mode": tree.leaf_detail.get_stats()["mode"]})
					tree.set_leaf_mode("simple")
	elif id == "original" and preset == "faceted":
		for item in _leaf_restore:
			if is_instance_valid(item["tree"]): item["tree"].set_leaf_mode(item["mode"])
		_leaf_restore.clear()
	preset = id
	if _host.has_method("_sync_leaf_ui"): _host.call("_sync_leaf_ui")
	for target in _targets:
		if not is_instance_valid(target): continue
		var material: ShaderMaterial
		if id == "faceted":
			material = ShaderMaterial.new()
			material.shader = SHADER
		STACK.put(target, "style", material)
	return true
func get_stats() -> Dictionary:
	var triangles := 0
	var full_triangles := 0
	for item in _leaf_restore:
		if is_instance_valid(item["tree"]):
			var stats: Dictionary = item["tree"].leaf_detail.get_stats()
			triangles += int(stats["leaf_triangles"])
			full_triangles += int(stats["near_triangles"])
	return {"preset": preset, "leaf_triangles": triangles, "near_leaf_triangles": full_triangles, "leaf_lod_comparison": preset == "faceted", "targets": _targets.size(), "method": "葉の既存簡略メッシュ＋5階調の面方向オーバーレイ", "geometry_modified": false, "source_materials_modified": false}
