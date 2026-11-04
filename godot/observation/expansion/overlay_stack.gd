extends RefCounted
## 各比較部品のオーバーレイを重ね、すべてOFFで元の参照へ戻す。
static func put(node: GeometryInstance3D, key: String, material: Material) -> void:
	if not node.has_meta("expansion_original_overlay"):
		node.set_meta("expansion_original_overlay", {"value": node.material_overlay})
	var layers: Dictionary = node.get_meta("expansion_overlays", {})
	if material == null: layers.erase(key)
	else: layers[key] = material
	node.set_meta("expansion_overlays", layers)
	var chain: Material = node.get_meta("expansion_original_overlay")["value"]
	for slot in ["snow", "season", "style"]:
		if layers.has(slot):
			var entry: Material = layers[slot]
			entry.next_pass = chain
			chain = entry
	node.material_overlay = chain
