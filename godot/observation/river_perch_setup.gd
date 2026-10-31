extends "res://observation/perch_setup.gd"
## 当たり判定は既存のまま引き継ぎ、カメラの最低高度だけ現在の川床へ合わせる。
func adopt(previous:Node) -> void:
	_root=previous._root;_foot_distance=previous._foot_distance
	_perches=previous._perches.duplicate();_info=previous._info.duplicate(true)
	_camera_shape.radius=CAMERA_RADIUS
	_info["camera_floor"]="active_ground_mesh_and_water_surface"

func constrain_camera(proposed:Vector3,target:Vector3,previous_eye:Variant=null) -> Vector3:
	var eye:=proposed
	if not eye.is_finite():return Vector3(0,.5,1)
	if is_instance_valid(_root):eye.y=maxf(eye.y,float(_root.river_camera_floor(eye))+.05)
	if not previous_eye is Vector3 or not is_instance_valid(_root):return eye
	var start:Vector3=previous_eye
	var movement:=eye-start
	if not start.is_finite() or movement.length_squared()<.000001:return eye
	var query:=PhysicsShapeQueryParameters3D.new();query.shape=_camera_shape
	query.transform=Transform3D(Basis.IDENTITY,start);query.collision_mask=COLLISION_LAYER;query.margin=.002
	var space:=_root.get_world_3d().direct_space_state
	if not space.intersect_shape(query,1).is_empty():return eye
	query.motion=movement
	var fractions:=space.cast_motion(query)
	if not fractions.is_empty() and fractions[0]<1:
		return start+movement*maxf(0,float(fractions[0])-.001/movement.length())
	return eye
