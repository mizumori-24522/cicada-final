extends "res://observation/tree_wind.gd"
## v015だけで、基準風量に代えて共通のゆらぎを使う。
func apply_clock() -> void:
	super.apply_clock()
	if not is_instance_valid(_world):return
	var gust:Node=_world.get("_gust")
	if not is_instance_valid(gust):return
	_strength=float(gust.get_stats()["effective_strength"])
	for item in _items:
		(item["wind"] as ShaderMaterial).set_shader_parameter("wind_strength",_strength if _enabled else 0.0)

func get_stats() -> Dictionary:
	var result:=super.get_stats();result["strength_source"]="wind_gust"
	return result
