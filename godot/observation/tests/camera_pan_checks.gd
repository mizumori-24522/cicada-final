extends SceneTree
var checks:Dictionary={}
func _initialize()->void:
	create_timer(40).timeout.connect(func()->void:push_error("pan timeout");quit(1));run.call_deferred()
func check(key:String,value:bool)->void:checks[key]=value
func run()->void:
	var s:=load("res://observation/presentation_observation.tscn").instantiate() as Node3D;s._automated=true;root.add_child(s)
	while not is_instance_valid(s._cover):await physics_frame
	s._start_observing();s._set_paused(true);s._panel.hide();s._set_view("overview")
	var target:Vector3=s._target;var angles:=Vector2(s._yaw_goal,s._pitch_goal);var dist:float=s._distance_goal
	var basis:Basis=s._camera.global_basis
	s._pan_view(Vector2(20,0));var offset:Vector3=s._target-target
	check("horizontal_screen_axis",offset.normalized().dot(-basis.x)>.999)
	check("orientation_preserved",Vector2(s._yaw_goal,s._pitch_goal)==angles)
	check("zoom_preserved",s._distance_goal==dist)
	s._target=target;s._pan_view(Vector2(0,20));check("vertical_screen_axis",(s._target-target).normalized().dot(basis.y)>.999)
	s._target=target;var body:Transform3D=s._cicada.global_transform;s._pan_view(Vector2(20,10));check("body_not_moved",s._cicada.global_transform==body)
	var saved:Vector3=s._target;s._pan_view(Vector2(NAN,0));check("rejects_nan",s._target==saved)
	s._pan_view(Vector2(INF,0));check("rejects_infinity",s._target==saved)
	s._target=target;s._distance*=2;s._pan_view(Vector2(20,0));check("distance_scales_pan",is_equal_approx(s._target.distance_to(target),offset.length()*2));s._set_view("overview")
	check("view_button_resets_pan",s._target.is_equal_approx(target))
	var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_RIGHT;press.pressed=true;press.shift_pressed=true;s._unhandled_input(press)
	var move:=InputEventMouseMotion.new();move.shift_pressed=true;move.screen_relative=Vector2(20,0);s._input(move)
	check("shift_mouse_routes_pan",s._target.distance_to(target)>0 and is_equal_approx(s._yaw_goal,angles.x))
	var single:Vector3=s._target;s._target=target;s._ui_scale=2;move.screen_relative=Vector2(40,0);s._input(move)
	check("retina_normalization",s._target.is_equal_approx(single));s._ui_scale=1
	press.pressed=false;s._input(press);check("release_ends_drag",not s._dragging)
	s._set_view("overview");press.shift_pressed=false;press.pressed=true;s._unhandled_input(press);move.shift_pressed=false;s._input(move)
	check("plain_mouse_still_orbits",s._target.is_equal_approx(target) and s._yaw_goal!=angles.x);press.pressed=false;s._input(press)
	s._set_view("overview");var gesture:=InputEventPanGesture.new();gesture.shift_pressed=true;gesture.delta=Vector2(.3,0);s._window_gesture_input(gesture)
	check("shift_gesture_routes_pan",s._target.distance_to(target)>0 and is_equal_approx(s._yaw_goal,angles.x))
	saved=s._target;s._window_gesture_input(gesture);check("gesture_duplicate_once",s._target==saved)
	s._panel.show();gesture=InputEventPanGesture.new();gesture.shift_pressed=true;gesture.delta=Vector2(.3,0);gesture.position=s.get_viewport().get_final_transform()*s._panel.get_global_rect().get_center();s._window_gesture_input(gesture)
	check("gesture_over_ui_ignored",s._target==saved)
	s._panel.hide();s._set_view("closeup");s._pan_view(Vector2(20,10));saved=s._target;s._save_bookmark(0);s._set_view("overview");s._recall_bookmark(0)
	check("bookmark_keeps_pan",s._target.is_equal_approx(saved) and s._view_name=="closeup")
	s._view_name="tree_falling_leaf";s._pan_view(Vector2(1,0));check("pan_releases_leaf_follow",s._view_name=="bookmark")
	s._reset_observation();check("reset_clears_pan",s._view_name=="overview" and s._target.is_equal_approx(target))
	s._show_title();saved=s._target;press.pressed=true;press.shift_pressed=true;s._unhandled_input(press);move.shift_pressed=true;s._input(move)
	check("title_blocks_pan",s._target==saved)
	check("no_errors",s._errors.is_empty());s.free()
	var failed:=checks.keys().filter(func(k:String)->bool:return not checks[k]);print("CAMERA_PAN_CHECKS "+JSON.stringify({"count":checks.size(),"checks":checks,"failed":failed}));quit(0 if failed.is_empty() else 1)
