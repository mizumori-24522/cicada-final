extends RefCounted
## 木の部位と、新版だけの樹皮の凹凸を切り替える。木全体の表示は呼び出し側で管理する。

const VARIANTS := ["new", "legacy", "reference"]
const PART_NAMES := {
	"trunk": "幹・太枝", "branches": "細枝・葉柄", "leaves": "葉", "flakes": "樹皮片（原型のみ）",
}
const BARK_MATERIAL := "Bark_Closeup_v003"

var _parts: Dictionary = {}
var _metrics: Dictionary = {}
var _enabled := {"trunk": true, "branches": true, "leaves": true, "flakes": true}
var _bark_materials: Array[BaseMaterial3D] = []
var _bark_relief_enabled := true


func configure(trees: Dictionary) -> void:
	_parts.clear()
	_metrics.clear()
	_bark_materials.clear()
	for variant in VARIANTS:
		var tree := trees.get(variant) as Node3D
		if not is_instance_valid(tree): continue
		var indexed: Dictionary = {}
		var groups: Dictionary = {}
		for key in PART_NAMES:
			indexed[key] = []
			groups[key] = {"name": PART_NAMES[key], "meshes": 0, "triangles": 0, "nodes": []}
		var mesh_count := 0
		var triangles := 0
		var ungrouped: Array[String] = []
		for child in tree.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			if mesh.mesh == null: continue
			mesh_count += 1
			var triangle_count := _triangles(mesh.mesh)
			triangles += triangle_count
			var key := _part_for_name(str(mesh.name))
			if key.is_empty():
				ungrouped.append(str(mesh.name))
			else:
				indexed[key].append(mesh)
				groups[key]["meshes"] += 1
				groups[key]["triangles"] += triangle_count
				groups[key]["nodes"].append(str(mesh.name))
			if variant == "new": _make_private_bark_materials(mesh)
		_parts[variant] = indexed
		_metrics[variant] = {"mesh_count": mesh_count, "triangles": triangles, "groups": groups, "ungrouped_nodes": ungrouped}
	# configureをやり直しても、利用者が選んだ部位・凹凸の状態を引き継ぐ。
	for key in PART_NAMES:
		set_part_enabled(key, bool(_enabled[key]))
	set_bark_relief_enabled(_bark_relief_enabled)


func set_part_enabled(key: String, value: bool) -> bool:
	if not PART_NAMES.has(key): return false
	_enabled[key] = value
	for variant in _parts:
		for mesh in _parts[variant][key]:
			if is_instance_valid(mesh): (mesh as MeshInstance3D).visible = value
	return true


func reset_parts() -> void:
	for key in PART_NAMES:
		set_part_enabled(key, true)
	set_bark_relief_enabled(true)


func set_bark_relief_enabled(value: bool) -> void:
	_bark_relief_enabled = value
	for material in _bark_materials:
		material.normal_enabled = value


func get_stats(variant: String) -> Dictionary:
	if not _metrics.has(variant): return {}
	var result: Dictionary = _metrics[variant].duplicate(true)
	var visible_meshes := 0
	var visible_triangles := 0
	for key in PART_NAMES:
		result["groups"][key]["enabled"] = bool(_enabled[key])
		if _enabled[key]:
			visible_meshes += int(result["groups"][key]["meshes"])
			visible_triangles += int(result["groups"][key]["triangles"])
	result["enabled_mesh_count"] = visible_meshes
	result["enabled_triangles"] = visible_triangles
	result["bark_relief_enabled"] = _bark_relief_enabled
	result["bark_relief_available"] = variant == "new" and not _bark_materials.is_empty()
	result["bark_material_count"] = _bark_materials.size() if variant == "new" else 0
	result["visibility_note"] = "部位のローカル表示状態。親の木全体の表示や、カメラによる描画範囲は含まない"
	return result


func _part_for_name(node_name: String) -> String:
	var lower := node_name.to_lower()
	if lower.contains("shallow physical bark flakes"): return "flakes"
	if lower == "treewoodgame" or lower.contains("fused trunk"): return "trunk"
	if lower == "treebranchesgame" or lower.contains("secondary branches") or lower.contains("fine connected leaf sprays"):
		return "branches"
	if lower == "treeleavesgame" or lower.contains("individual folded leaves"): return "leaves"
	return ""


func _make_private_bark_materials(mesh: MeshInstance3D) -> void:
	for surface in mesh.mesh.get_surface_count():
		var original := mesh.get_active_material(surface) as BaseMaterial3D
		if original == null or original.resource_name != BARK_MATERIAL: continue
		# インポートしたMesh/Materialや、比較用の旧版・原型の共有資源を書き換えない。
		var private_material := original.duplicate(true) as BaseMaterial3D
		mesh.set_surface_override_material(surface, private_material)
		_bark_materials.append(private_material)


func _triangles(mesh: Mesh) -> int:
	var count := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		count += (indices.size() if not indices.is_empty() else vertices.size()) / 3
	return count
