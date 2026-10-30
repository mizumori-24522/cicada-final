extends SkeletonModifier3D
## 既存骨の足先だけを、支持面の近くで最大4mm補正する。空中・仰向けには適用しない。
const LENGTHS={"Leg_L1_tarsus":.004879805,"Leg_R1_tarsus":.004879806,"Leg_L2_tarsus":.006006512,"Leg_R2_tarsus":.006006510,"Leg_L3_tarsus":.006793836,"Leg_R3_tarsus":.006793836}
var world:Node3D
var corrected:=0
var max_correction:=0.0
var samples:Array[Dictionary]=[]
func _process_modification()->void:
	corrected=0;max_correction=0;samples.clear()
	if not is_instance_valid(world) or world._motion.is_active() or world._motion.get_status()["action"] not in ["Idle","Sing"]:return
	var skeleton:=get_skeleton()
	if skeleton==null:return
	var normal:Vector3=world._cicada.global_basis.y.normalized()
	for name in LENGTHS:
		var index:=skeleton.find_bone(name)
		if index<0:continue
		var pose:=skeleton.get_bone_global_pose(index)
		var tail:Vector3=skeleton.to_global(pose*Vector3(0,LENGTHS[name],0))
		var hit:Dictionary=world._perch_setup._ray(tail+normal*.008,tail-normal*.012)
		if hit.is_empty() or normal.dot(hit["normal"])<.7:continue
		var gap:float=(tail-hit["position"]).dot(normal)
		if absf(gap-.0007)>.004:continue
		var base:Vector3=skeleton.to_global(pose.origin)
		var current:Vector3=tail-base
		var desired:Vector3=tail+normal*(.0007-gap)-base
		if desired.length_squared()<1e-10:continue
		var rotation:=Quaternion(current.normalized(),desired.normalized())
		var angle:=rotation.get_angle()
		if angle>deg_to_rad(20):rotation=Quaternion.IDENTITY.slerp(rotation,deg_to_rad(20)/angle)
		pose.basis=skeleton.global_basis.inverse()*Basis(rotation)*skeleton.global_basis*pose.basis
		skeleton.set_bone_global_pose(index,pose)
		var after:Vector3=skeleton.to_global(pose*Vector3(0,LENGTHS[name],0))
		corrected+=1;max_correction=maxf(max_correction,after.distance_to(tail))
		samples.append({"bone":name,"before_m":gap,"after_m":(after-hit["position"]).dot(normal)})
