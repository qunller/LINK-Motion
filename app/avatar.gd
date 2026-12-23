extends Node3D

var rig: Skeleton3D
var hands := {}

func load_model(path):
	var loader := GLTFDocument.new()
	var data := GLTFState.new()
	if loader.append_from_buffer(FileAccess.get_file_as_bytes(path),"",data)!=OK:
		return
	var model = loader.generate_scene(data)
	if not model:
		return
	add_child(model)
	var skeletons = model.find_children("*","Skeleton3D",true,false)
	if skeletons.is_empty():
		model.queue_free()
		return
	rig = skeletons[0]
	print("Avatar bones ",rig.get_bone_count()," left ",rig.find_bone("J_Bip_L_UpperArm"))
	for node in model.find_children("*","MeshInstance3D",true,false):
		for j in node.mesh.get_surface_count():
			var mat = node.mesh.surface_get_material(j)
			if mat is StandardMaterial3D:
				if "Tops" in mat.resource_name:
					mat.albedo_color = Color("7292c4")
				elif "Shoes" in mat.resource_name:
					mat.albedo_color = Color("3b3348")
				elif "SKIN" in mat.resource_name:
					mat.albedo_color = Color("efddd1")
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				mat.emission_enabled = true
				mat.emission = mat.albedo_color
				mat.emission_texture = mat.albedo_texture
				mat.emission_energy_multiplier = .13
				mat.roughness = .86
	scale = Vector3.ONE*1.075

func aim(key,child,dir):
	var id := rig.find_bone("J_Bip_"+key)
	var end := rig.find_bone("J_Bip_"+child)
	if id<0 or end<0 or dir.length()<.01:
		return
	var parent := rig.get_bone_parent(id)
	var base := rig.get_bone_global_pose(parent).basis.orthonormalized()
	var from := rig.get_bone_rest(end).origin.normalized()
	var local: Vector3 = base.inverse()*dir.normalized()
	rig.set_bone_pose_rotation(id,Quaternion(from,local))

func sync(body,offset,yaw):
	if not rig:
		return
	position = offset
	hands.clear()
	rig.reset_bone_poses()
	rig.set_bone_pose_rotation(rig.find_bone("J_Bip_C_Hips"),Quaternion(Vector3.UP,-yaw))
	if body.has_all([41,40]):
		aim("C_Spine","C_Chest",body[40]-body[41])
	for i in 2:
		var prefix := "L_" if i==0 else "R_"
		var sign_x := i*2-1
		var upper := Vector3(sign_x*.36,-1,0)
		var lower := Vector3(0,-1,-.4)
		if body.has_all([11+i,13+i]):
			upper = body[13+i]-body[11+i]
		if body.has_all([13+i,15+i]):
			lower = body[15+i]-body[13+i]
		aim(prefix+"UpperArm",prefix+"LowerArm",upper)
		aim(prefix+"LowerArm",prefix+"Hand",lower)
		if body.has_all([23+i,25+i,27+i]):
			aim(prefix+"UpperLeg",prefix+"LowerLeg",body[25+i]-body[23+i])
			aim(prefix+"LowerLeg",prefix+"Foot",body[27+i]-body[25+i])
		var wrist := rig.find_bone("J_Bip_"+prefix+"Hand")
		if wrist>=0:
			hands[i] = rig.to_global(rig.get_bone_global_pose(wrist).origin)

