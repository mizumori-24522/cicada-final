extends SceneTree
## 手動deltaで草の停止／再開と、配置の再現性を点検する。

const GRASS = preload("res://observation/grass_patch.gd")
var _checks: Dictionary = {}


func _initialize() -> void:
	# Treeへ追加しないので、自動_processと手動deltaが混ざらない。
	var grass := GRASS.new()
	var same_seed := GRASS.new()
	grass.build()
	same_seed.build()
	var initial: Dictionary = grass.get_stats()
	var repeated: Dictionary = same_seed.get_stats()
	_check("default_instance_count", initial["instances"] == 2410)
	_check("same_seed_instances", initial["instances"] == repeated["instances"])
	_check("same_seed_checksum", is_equal_approx(initial["position_checksum"], repeated["position_checksum"]))
	_check("default_clock_zero", is_zero_approx(initial["wind_time"]))
	_check("default_unpaused", not initial["paused"])
	_check("default_wind_strength", is_equal_approx(initial["wind_strength"], 0.5))
	grass._process(0.375)
	_check("clock_uses_delta", is_equal_approx(grass.get_stats()["wind_time"], 0.375))
	_check("uniform_tracks_clock", is_equal_approx(_uniform_time(grass), 0.375))
	grass.set_paused(true)
	grass._process(1.5)
	_check("paused_clock_held", is_equal_approx(grass.get_stats()["wind_time"], 0.375))
	_check("paused_uniform_held", is_equal_approx(_uniform_time(grass), 0.375))
	_check("paused_reported", grass.get_stats()["paused"])
	grass.build()
	_check("same_build_keeps_clock", is_equal_approx(grass.get_stats()["wind_time"], 0.375))
	grass.seed_value += 1
	grass.build()
	_check("seed_build_keeps_clock", is_equal_approx(grass.get_stats()["wind_time"], 0.375))
	_check("new_material_keeps_clock", is_equal_approx(_uniform_time(grass), 0.375))
	_check("seed_build_keeps_pause", grass.get_stats()["paused"])
	grass.seed_value = same_seed.seed_value
	grass.build()
	_check("restore_seed_instances", grass.get_stats()["instances"] == initial["instances"])
	_check("restore_seed_checksum", is_equal_approx(grass.get_stats()["position_checksum"], initial["position_checksum"]))
	grass.set_paused(false)
	grass._process(0.125)
	_check("resume_without_time_jump", is_equal_approx(grass.get_stats()["wind_time"], 0.5))
	grass._process(-1.0)
	grass._process(NAN)
	_check("invalid_delta_ignored", is_equal_approx(grass.get_stats()["wind_time"], 0.5))
	grass.set_paused(true)
	grass.reset_clock()
	_check("reset_clock_zero", is_zero_approx(grass.get_stats()["wind_time"]))
	_check("reset_uniform_zero", is_zero_approx(_uniform_time(grass)))
	_check("reset_keeps_pause", grass.get_stats()["paused"])
	grass.set_paused(false)
	grass._process(0.25)
	_check("reset_then_resume", is_equal_approx(grass.get_stats()["wind_time"], 0.25))
	grass.free()
	same_seed.free()
	var failed := 0
	for passed in _checks.values():
		if not passed: failed += 1
	print("GRASS_CLOCK_CHECKS " + JSON.stringify({"count": _checks.size(), "failed": failed, "checks": _checks}))
	quit(0 if failed == 0 else 1)


func _uniform_time(grass: Node3D) -> float:
	var first := grass.get_child(0) as MultiMeshInstance3D
	var material := first.material_override as ShaderMaterial
	return float(material.get_shader_parameter("wind_time"))


func _check(key: String, passed: bool) -> void:
	_checks[key] = passed
