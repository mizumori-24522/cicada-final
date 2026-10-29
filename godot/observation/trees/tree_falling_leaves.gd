extends "res://observation/falling_leaves.gd"
## 世界座標で動かし、木ごとの発生点・大きさ・乱数だけを追加する。
var tree_owner: Node3D
var preview_local := Vector3.ZERO
var seed_value := 16029
var first_delay := 2.5
var leaf_size_factor := 1.0

func reset_effect() -> void:
	super.reset_effect()
	_rng.seed = seed_value
	_next_drop = first_delay

func set_enabled(value: bool) -> void:
	super.set_enabled(value)
	_next_drop = _clock + first_delay

func drop_one(prefer_low: bool = false) -> int:
	var original_sources := _sources
	if prefer_low and is_instance_valid(tree_owner) and not _sources.is_empty():
		var target := tree_owner.to_global(preview_local)
		var best := INF
		var selected: Dictionary = _sources[0]
		for sample in _sources:
			var point: Vector3 = _source.to_global(sample["position"])
			var score := point.distance_squared_to(target)
			if score < best:
				best = score
				selected = sample
		_sources = [selected]
	var id := super.drop_one(false)
	_sources = original_sources
	if id >= 0:
		# この演出Nodeは top_level。着地後も同じ世界単位の大きさを使う。
		var item: Dictionary = _active.back()
		item["scale"] = float(item["scale"]) * leaf_size_factor
		(item["node"] as MeshInstance3D).scale = Vector3.ONE * float(item["scale"])
	return id

func get_stats() -> Dictionary:
	var result := super.get_stats()
	result["seed"] = seed_value
	result["first_delay_seconds"] = first_delay
	result["tree_scale"] = leaf_size_factor
	return result
