extends SceneTree
## --headless --path godot --script res://observation/tests/motion_checks.gd
const Motion = preload("res://observation/cicada_motion.gd")
var failures: Array[String] = []
var checks := 0

func _init() -> void:
	_run.call_deferred()

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)

func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	var body := Node3D.new()
	fixture.add_child(body)
	var player := AnimationPlayer.new()
	fixture.add_child(player)
	var library := AnimationLibrary.new()
	for name in ["Idle", "Sing", "Fly", "Fall", "OnBack", "Final", "Dead"]:
		var animation := Animation.new()
		animation.length = 1.0
		library.add_animation(name, animation)
	player.add_animation_library("", library)
	var motion := Motion.new()
	motion.manual_step = true
	fixture.add_child(motion)
	var stump := Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0))
	var wall := Transform3D(Basis.looking_at(Vector3.UP, Vector3.FORWARD), Vector3(2, 1.2, -2))
	var ground := Transform3D(Basis.IDENTITY, Vector3(0.5, 0.02, 0.5))
	body.position = Vector3(4, 5, 6)
	motion.configure(body, player, {"stump": stump, "trunk": wall, "ground": ground})
	check(body.position == Vector3(4,5,6), "configureは移動しない")
	check(motion.place("stump"), "place有効")
	check(body.global_transform.is_equal_approx(stump), "足場へ正確に配置")
	check(not motion.place("missing"), "不存在の足場を拒否")
	check(motion.fly_to("trunk", 1.8), "飛行を開始")
	motion.step(0.9)
	check(motion.is_active() and body.global_position.y > lerpf(stump.origin.y, wall.origin.y, 0.5), "中間位置は弧の上")
	check(body.global_transform.is_finite(), "飛行姿勢が有限")
	motion.step(0.9)
	check(not motion.is_active() and body.global_transform.is_equal_approx(wall), "飛行到着transform一致")
	check(motion.get_status()["action"] == "Idle", "着地後Idle")
	check(motion.drop_to(ground, 0.9), "落下開始")
	var last_y := body.global_position.y
	for i in 90:
		motion.step(0.01)
		check(body.global_position.y <= last_y + 0.00001, "落下高さ単調減少")
		check(body.global_transform.is_finite(), "落下姿勢有限")
		last_y = body.global_position.y
	check(not motion.is_active(), "90回の.01秒で落下終了")
	check(body.global_transform.is_equal_approx(ground), "落下到着一致")
	check(motion.get_status()["action"] == "OnBack", "落下後OnBack")
	motion.place("stump")
	motion.fly_to("trunk")
	motion.step(0.3)
	motion.place("ground")
	motion.step(10.0)
	check(body.global_transform.is_equal_approx(ground), "取り消した飛行が後で到着しない")
	motion.fly_to("trunk")
	motion.step(0.4)
	var interrupted_position := body.global_position
	motion.play_action("Sing")
	motion.step(10.0)
	check(body.global_position.is_equal_approx(interrupted_position), "動作指定で移動停止")
	check(not motion.play_action("unknown") and motion.get_status()["action"] == "Sing", "未知動作は状態を変えない")
	check(not motion.drop_to(Transform3D(Basis.IDENTITY, Vector3(0, 100, 0))), "上向き落下を拒否")
	for duration in [1.8, 2.0]:
		for fps in [30, 60]:
			motion.place("stump")
			motion.fly_to("trunk", duration)
			# 特に2秒×60fps=120回で、余分な121回目を与えず確認。
			for i in roundi(duration * fps):
				motion.step(1.0 / fps)
			check(body.global_transform.is_equal_approx(wall), "%.1f秒・%dfpsで同じ到着" % [duration, fps])
			check(not motion.is_active() and motion.get_status()["action"] == "Idle", "%.1f秒・%dfpsで到着時にIdle" % [duration, fps])
	check(player.get_animation("Dead").loop_mode == Animation.LOOP_NONE, "Dead非ループ")
	check(player.get_animation("Fall").loop_mode == Animation.LOOP_NONE, "Fall非ループ")
	check(player.get_animation("Idle").loop_mode == Animation.LOOP_LINEAR, "Idleループ")
	print("MOTION_CHECKS " + JSON.stringify({"checks": checks, "failures": failures}))
	fixture.free()
	quit(0 if failures.is_empty() else 1)
