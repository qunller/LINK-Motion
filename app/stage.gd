extends Node3D

const L = Color("36ebd0")
const R = Color("ff9950")
const WHITE = Color("edf6ff")
const CHAINS = [[0,40,41],[11,40,12],[23,41,24],[11,13,15],[12,14,16],[23,25,27,31],[24,26,28,32]]
const REST = {0:Vector3(0,1.66,0),40:Vector3(0,1.43,0),41:Vector3(0,0.9,0)}
var parts := {}
var pose := {}
var cam := Camera3D.new()
var compact := true
var offset := Vector3.ZERO
var origin := Vector2.ZERO
var rooms = preload("res://rooms.gd").new()
var factory = preload("res://factory.gd").new()
var avatar = preload("res://avatar.gd").new()
var sun := DirectionalLight3D.new()

func switch_room(neon,smash=false):
	factory.visible = smash
	rooms.lodge.visible = not neon and not smash
	rooms.hall.visible = neon
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 50 if neon else 48
	cam.position = Vector3(0,3.55,3.39) if neon else Vector3(1.54,4.32,2.81)
	cam.look_at(Vector3(0,1.12,-1.26) if neon else Vector3(0,.91,-1.02))
	sun.light_color = Color("b1c3ff") if neon else Color("ffead0")
	sun.light_energy = .54 if neon else .72
	cam.environment.ambient_light_color = Color("929fff") if neon else Color("ffe1bf")
	cam.environment.ambient_light_energy = .41 if neon else .49

	if smash:
		cam.position = Vector3(.72,3.54,3.26)
		cam.look_at(Vector3(0,.96,-1.14))
		sun.light_color = Color("d4ecff")
		cam.environment.ambient_light_color = Color("acc6cf")

var facing := 0.0

var dummy := {}
var labels := {}
var last_body := {}
var last_idle := true
var stride := 0.
var swing := 0.

func calibrate():
	origin = Vector2.ZERO
	offset = Vector3.ZERO
	swing = 0.

func move_from(points):
	if not points.has_all([11,12]):
		return
	var span: float = absf(points[11].x-points[12].x)
	var x: float = (points[11].x+points[12].x)*.5
	if span<18:
		return
	if origin.y==0:
		origin = Vector2(x,span)
	var lateral := clampf((x-origin.x)*.40/span,-1.,1.)
	var depth := offset.z
	if absf(sin(facing))<.44:
		depth = clampf(-1.55*(1.-origin.y/span),-.50,.50)
	var goal := Vector3(lateral,0,depth)
	var before := offset
	if goal.distance_to(offset)>.028:
		offset = offset.lerp(goal,.23)
	var distance := offset.distance_to(before)
	stride += distance*10.
	swing = lerpf(swing,minf(1.,distance*35.),.4)

var dummy_parts := {}
var rest_positions := {}

func recoil(ms):
	var kick := sin(PI*clampf(ms/190.,0.,1.))
	for item in dummy_parts.values():
		if not rest_positions.has(item):
			rest_positions[item] = item.position
		var p: Vector3 = rest_positions[item]
		item.position = p + Vector3.FORWARD*kick*.064*p.y
var zones := {}
const REGIONS = {"头部":[0,0],"躯干":[40,41],"左臂":[11,13,15],"右臂":[12,14,16],"左腿":[23,25,27,31],"右腿":[24,26,28,32]}

func position_target():
	switch_room(false)
	var center := Vector3(0,0,-1.36)
	dummy = REST.duplicate()
	for i in 2:
		var s := 2*i-1
		dummy[11+i] = Vector3(.19*s,1.43,0)
		dummy[13+i] = Vector3(.39*s,1.28,0)
		dummy[15+i] = Vector3(.57*s,1.10,0)
		dummy[23+i] = Vector3(.10*s,.90,0)
		dummy[25+i] = Vector3(.19*s,.48,0)
		dummy[27+i] = Vector3(.27*s,.07,0)
		dummy[31+i] = Vector3(.31*s,.04,.10)
	for i in dummy:
		dummy[i] += center
	var player = parts
	parts = dummy_parts
	render_pose(dummy,true,true)
	parts = player
	zones.clear()
	for region in REGIONS:
		zones[region] = []
		for id in REGIONS[region]:
			zones[region].append(dummy[id]+(Vector3.UP*.065 if id==0 else Vector3.ZERO))

func tint_target(hp, flash):
	for region in REGIONS:
		var color := Color("b5c3db") if hp[region]>0 else Color("42526a")
		if region==flash:
			color = Color("ff535b")
		for key in dummy_parts:
			if str(key).begins_with(region):
				var piece = dummy_parts[key].material_override
				piece.albedo_color = color if region==flash or hp[region]<=0 else dummy_parts[key].get_meta("base")
				piece.emission = piece.albedo_color*.23
		var prev = -1
		for id in REGIONS[region]:
			for key in [id,str(prev,"-",id)]:
				if dummy_parts.has(key):
					var mat = dummy_parts[key].material_override
					mat.albedo_color = color
					mat.emission = color*.4
			prev = id

func _ready():
	add_child(cam)
	cam.fov = 47
	cam.position = Vector3(0.32,1.36,3.15)
	cam.look_at(Vector3(0.32,1.01,0))
	var light := sun
	add_child(light)
	light.rotation_degrees = Vector3(-38,-32,0)
	light.light_energy = .78
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 18.
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4c6ee")
	env.ambient_light_energy = .45
	cam.environment = env
	add_child(rooms)
	add_child(factory)
	add_child(avatar)
	avatar.load_model(get_parent().root.path_join("runtime/hero.vrm"))
	position_target()
	reset()

func reset():
	pose.clear()
	facing = 0.
	var rest := REST.duplicate()
	for i in 2:
		var s := 2*i-1
		rest[11+i] = Vector3(.21*s,1.43,0)
		rest[13+i] = Vector3(.46*s,1.26,0)
		rest[15+i] = Vector3(.69*s,1.10,0)
		rest[23+i] = Vector3(.12*s,.9,0)
		rest[25+i] = Vector3(.17*s,.49,0)
		rest[27+i] = Vector3(.22*s,.075,0)
		rest[31+i] = Vector3(.27*s,.04,.14)
	render_pose(rest,true)

func follow(world, visible_ids, mirrored):
	move_from(visible_ids)
	var next := {}
	var low := 0.86
	var has_feet := false
	for i in visible_ids:
		if i>=33:
			continue
		var v = world[i]
		var target := Vector3(-v[0] if mirrored else v[0], -v[1], -v[2])
		next[i] = pose.get(i,target).lerp(target,.68)
		if i in [27,28,31,32]:
			if not has_feet:
				low = -next[i].y
				has_feet = true
			low = maxf(low,-next[i].y)
	pose = next.duplicate()
	if compact:
		low = .86
	for i in next:
		next[i].y += low+.04
	if compact:
		for i in 2:
			var s := (2*i-1)*(1 if mirrored else -1)
			next[23+i] = Vector3(.12*s,.90,0)
			var lift := maxf(0.,sin(stride)*s)*swing
			next[25+i] = Vector3(.17*s,.49+.06*lift,.09*lift)
			next[27+i] = Vector3(.22*s,.075+.10*lift,0)
			next[31+i] = Vector3(.27*s,.04+.10*lift,.14)
	for pair in [[11,12,40],[23,24,41],[7,8,0]]:
		if next.has_all([pair[0],pair[1]]):
			next[pair[2]] = next[pair[0]].lerp(next[pair[1]],.5)
	if next.has_all([11,12]):
		var axis: Vector3 = (next[12]-next[11])*(1 if mirrored else -1)
		facing = lerp_angle(facing,atan2(-axis.z,axis.x),.36)
	render_pose(next,false)

func part(key, ball, color):
	if not parts.has(key):
		var item := MeshInstance3D.new()
		if ball:
			item.mesh = SphereMesh.new()
		else:
			var tube := CylinderMesh.new()
			tube.top_radius = .5
			tube.bottom_radius = .5
			item.mesh = tube
		var material := StandardMaterial3D.new()
		material.roughness = .78
		item.material_override = material
		parts[key] = item
		add_child(item)
	var node = parts[key]
	node.visible = true
	node.material_override.albedo_color = color
	node.material_override.emission_enabled = true
	node.material_override.emission = color * .17
	node.set_meta("base",color)
	return node


const SKIN = Color("f5bc91")
const HAIR = Color("392332")
const BLACK = Color("212336")
const STEEL = Color("758bab")
const GOLD = Color("ffbe56")

func oval(key, center, size, color, basis=Basis.IDENTITY):
	var mesh = part(key,true,color)
	mesh.transform = Transform3D(basis.scaled_local(size),center)

func mark(key, text, pos, rot):
	if not labels.has(key):
		var badge := Label3D.new()
		var font := SystemFont.new()
		font.font_names = ["Microsoft YaHei UI","Microsoft YaHei"]
		font.font_weight = 800
		badge.font = font
		badge.text = text
		badge.modulate = Color("153359")
		badge.font_size = 64
		badge.pixel_size = .0026 if key==1 else .00158
		badge.outline_size = 0
		badge.double_sided = false
		add_child(badge)
		labels[key] = badge
	labels[key].transform = Transform3D(rot,pos)
	labels[key].show()

func render_pose(source, idle, armor=false):
	for item in parts.values():
		item.hide()
	var body: Dictionary = source.duplicate()
	var rot := Basis.IDENTITY
	if not armor:
		last_body = source
		last_idle = idle
		for badge in labels.values():
			badge.hide()
		var flip := Basis.from_scale(Vector3(1,1,-1))
		rot = Basis(Vector3.UP,PI-facing)
		for i in body:
			body[i] = flip*body[i]+offset
		if body.has(40) and not body.has(0):
			body[0] = body[40]+Vector3.UP*.24
		if avatar.rig:
			avatar.sync(body,offset,facing)
			return
	for index in CHAINS.size():
		var chain = CHAINS[index]
		var color := STEEL if armor else (WHITE if index<5 else BLACK)
		for i in chain:
			if body.has(i):
				var skin: bool = i in [0,15,16] and not armor
				var size := .197 if index>=5 else .174
				if i in [15,16]: size = .199
				if i==0:
					size = .37 if armor else .40
				oval(i,body[i],Vector3.ONE*size,SKIN if skin else color)
		for j in range(1,chain.size()):
			var a = chain[j-1]
			var b = chain[j]
			if body.has_all([a,b]):
				var delta: Vector3 = body[b]-body[a]
				if delta.length()<.001:
					continue
				var rod = part(str(a,"-",b),false,color)
				var align := Basis(Quaternion(Vector3.UP,delta.normalized()))
				var width := .19 if index>=5 else .17
				rod.transform = Transform3D(align.scaled_local(Vector3(width,delta.length()/2,width)),body[a]+delta*.5)
	if body.has_all([40,41]):
		var chest: Vector3 = body[40].lerp(body[41],.40)
		oval("躯干胸",chest,Vector3(.56,.69,.435),STEEL if armor else WHITE,rot)
		oval("躯干腰",body[41]+Vector3.UP*.015,Vector3(.425,.23,.32),BLACK,rot)
		if armor:
			oval("躯干章",chest+Vector3(0,.05,.222),Vector3(.17,.19,.043),GOLD)
			oval("躯干芯",chest+Vector3(0,.05,.246),Vector3(.08,.10,.024),BLACK)
			for i in 2:
				oval(("左臂" if i==0 else "右臂")+"甲",body[11+i]+Vector3((2*i-1)*.06,0,0),Vector3(.29,.24,.29),STEEL)
				oval(("左臂" if i==0 else "右臂")+"边",body[11+i]+Vector3((2*i-1)*.06,-.054,0),Vector3(.291,.078,.291),GOLD)
				oval(("左腿" if i==0 else "右腿")+"膝",body[25+i]+Vector3(0,0,.055),Vector3(.216,.236,.16),Color("39465b"))
		else:
			for sign_x in [-1,1]:
				oval("领"+str(sign_x),chest+rot*Vector3(.062*sign_x,.205,.125),Vector3(.13,.11,.06),Color("95b6ce"),rot)
			mark(1,"正",chest+rot*Vector3(0,0,.225),rot)
			mark(-1,"BACK",chest+rot*Vector3(0,0,-.225),rot*Basis(Vector3.UP,PI))
	if body.has(0):
		var head: Vector3 = body[0]+Vector3.UP*.065
		parts[0].position = head
		if armor:
			oval("头部盔",head+Vector3.UP*.055,Vector3(.405,.36,.40),STEEL)
			oval("头部面罩",head+Vector3(0,0,.135),Vector3(.35,.137,.165),BLACK)
			oval("头部目",head+Vector3(0,0,.214),Vector3(.234,.036,.026),GOLD)
			oval("头部缨",head+Vector3(0,.223,-.025),Vector3(.063,.12,.31),Color("dd5647"))
		else:
			oval("背带",head+rot*Vector3(0,-.212,-.04),Vector3(.425,.107,.422),Color("ec6d39"),rot)
			oval("发",head+rot*Vector3(0,.099,-.037),Vector3(.455,.33,.436),HAIR,rot)
			for j in 7:
				var a := j*.46-1.38
				oval("蓬"+str(j),head+rot*Vector3(.145*sin(a),.068+.02*cos(3*j),-.118*cos(a)-.045),Vector3(.177,.209,.15),HAIR,rot)
			for j in 5:
				var x := (j-2)*.074
				oval("卷"+str(j),head+rot*Vector3(x,.15-.025*cos(j*2.),.122-3*x*x),Vector3(.151,.16,.14),HAIR,rot)
			for side in [-1,1]:
				oval("眼"+str(side),head+rot*Vector3(side*.076,.012,.183),Vector3(.034,.063,.027),BLACK,rot)
				oval("耳"+str(side),head+rot*Vector3(side*.19,0,0),Vector3(.082,.11,.077),SKIN,rot)
			oval("嘴",head+rot*Vector3(0,-.066,.188),Vector3(.065,.015,.012),HAIR,rot)
	for i in 2:
		if body.has(27+i):
			oval(("左腿" if i==0 else "右腿")+"靴",body[27+i]+rot*Vector3(0,.02,.055),Vector3(.215,.19,.32),BLACK,rot)
